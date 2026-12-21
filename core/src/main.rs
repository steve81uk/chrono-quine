use serde_json::{json, Value};
use std::collections::{BTreeMap, BTreeSet};
use std::io::Write;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::time::{SystemTime, UNIX_EPOCH};
use std::{env, fs};

const NL: &str = "\n";

fn arg(a: &[String], name: &str, d: &str) -> String {
    a.iter()
        .position(|x| x == name)
        .and_then(|i| a.get(i + 1))
        .cloned()
        .unwrap_or_else(|| d.to_string())
}

fn num(v: &Value) -> Option<f64> {
    v.as_f64().or_else(|| v.as_str().and_then(|s| s.trim().parse().ok()))
}

pub fn motion_bucket(m: f64) -> &'static str {
    let d = (m - 9.81).abs();
    if d < 0.6 {
        "still"
    } else if d < 3.0 {
        "walk"
    } else {
        "shake"
    }
}

pub fn light_bucket(l: Option<f64>) -> &'static str {
    match l {
        None => "unk",
        Some(x) if x < 10.0 => "dark",
        Some(x) if x < 200.0 => "dim",
        Some(_) => "bright",
    }
}

pub fn heading_bucket(h: Option<f64>) -> &'static str {
    const N: [&str; 8] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"];
    match h {
        None => "x",
        Some(d) => N[((((d % 360.0) + 360.0) % 360.0 + 22.5) / 45.0) as usize % 8],
    }
}

pub fn parse_triplet(s: &str) -> Option<(f64, f64, f64)> {
    let v: Vec<f64> = s.split(',').filter_map(|p| p.trim().parse().ok()).collect();
    if v.len() == 3 {
        Some((v[0], v[1], v[2]))
    } else {
        None
    }
}

pub fn glyph(p: &Value) -> Option<String> {
    let mag = match p.get("accel")? {
        Value::String(s) => {
            let (x, y, z) = parse_triplet(s)?;
            (x * x + y * y + z * z).sqrt()
        }
        Value::Array(arr) => {
            let v: Vec<f64> = arr.iter().filter_map(num).collect();
            if v.len() != 3 {
                return None;
            }
            (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]).sqrt()
        }
        _ => return None,
    };
    Some(format!(
        "{}_{}_{}",
        motion_bucket(mag),
        light_bucket(p.get("lux").and_then(num)),
        heading_bucket(p.get("hdg").and_then(num))
    ))
}

/// Guard: self-mutation may only touch these prefixes.
pub fn path_allowed(p: &str) -> bool {
    !p.contains("..")
        && !p.contains(92 as char)
        && !p.starts_with('/')
        && (p.starts_with("reflex/") || p.starts_with("cipher/rules/"))
}

pub fn budget_ok(state: &Path, now: u64) -> bool {
    let t = fs::read_to_string(state.join("budget.json")).unwrap_or_default();
    let v: Value = serde_json::from_str(&t).unwrap_or(Value::Null);
    let n = v
        .get("mutations")
        .and_then(|m| m.as_array())
        .map(|a| a.iter().filter_map(|x| x.as_u64()).filter(|&x| now.saturating_sub(x) < 86400).count())
        .unwrap_or(0);
    n < 6
}

fn run_cmd(cmd: &mut Command) -> String {
    match cmd.output() {
        Ok(o) => {
            let mut s = String::from_utf8_lossy(&o.stdout).to_string();
            if !o.status.success() {
                let e: String = String::from_utf8_lossy(&o.stderr).chars().take(300).collect();
                s.push_str(&format!("[exit {}] {}{}", o.status, e, NL));
            }
            s
        }
        Err(e) => format!("[unavailable: {}]{}", e, NL),
    }
}

pub fn dot(seq: &[String]) -> String {
    let tail = &seq[seq.len().saturating_sub(300)..];
    let mut out = String::new();
    out.push_str(r##"digraph G {
  bgcolor="#05060f"; layout=neato; overlap=false;
  node [shape=circle, style=filled, fillcolor="#ffd966", color="#ffd966", width=0.15, fixedsize=true, label="", fontcolor="#9fb4ff", fontsize=9];
  edge [color="#4a5a9a", arrowsize=0.5];
"##);
    if tail.is_empty() {
        out.push_str(r##"  "awaiting_first_packet" [xlabel="awaiting first sensor packet"];
"##);
    }
    let nodes: BTreeSet<&String> = tail.iter().collect();
    for g in nodes {
        out.push_str(&format!(r##"  "{}" [xlabel="{}"];
"##, g, g));
    }
    let mut edges: BTreeMap<(String, String), u32> = BTreeMap::new();
    for w in tail.windows(2) {
        *edges.entry((w[0].clone(), w[1].clone())).or_insert(0) += 1;
    }
    for ((a, b), c) in edges {
        out.push_str(&format!(r##"  "{}" -> "{}" [penwidth={:.1}];
"##, a, b, 0.5 + (c as f64).ln()));
    }
    out.push_str("}");
    out.push_str(NL);
    out
}

fn tick(a: &[String]) -> Result<(), String> {
    let inbox = arg(a, "--inbox", "inbox");
    let state = arg(a, "--state", "state");
    let out = arg(a, "--out", "out");
    fs::create_dir_all(&state).map_err(|e| e.to_string())?;
    fs::create_dir_all(&out).map_err(|e| e.to_string())?;
    let now = SystemTime::now().duration_since(UNIX_EPOCH).map(|d| d.as_secs()).unwrap_or(0);

    let mut files: Vec<PathBuf> = fs::read_dir(&inbox)
        .map(|d| {
            d.filter_map(|e| e.ok())
                .map(|e| e.path())
                .filter(|p| p.extension().map_or(false, |x| x == "json"))
                .collect()
        })
        .unwrap_or_default();
    files.sort();

    let mut fresh: Vec<String> = Vec::new();
    let mut heard: Vec<String> = Vec::new();
    for f in &files {
        let Ok(t) = fs::read_to_string(f) else { continue };
        let Ok(v) = serde_json::from_str::<Value>(&t) else { continue };
        if let Some(g) = glyph(&v) {
            fresh.push(g);
        } else if let Some(s) = v.get("text").and_then(|x| x.as_str()) {
            if !s.is_empty() {
                heard.push(s.chars().take(200).collect());
            }
        }
    }

    let seq_path = Path::new(&state).join("glyph_seq.txt");
    let mut seq: Vec<String> = fs::read_to_string(&seq_path)
        .unwrap_or_default()
        .split_whitespace()
        .filter(|t| t.chars().all(|c| c.is_ascii_alphanumeric() || c == '_'))
        .map(String::from)
        .collect();
    seq.extend(fresh.iter().cloned());
    if seq.len() > 2000 {
        let cut = seq.len() - 2000;
        seq.drain(0..cut);
    }
    fs::write(&seq_path, seq.join(" ")).map_err(|e| e.to_string())?;
    let pl = format!("glyph_seq([{}]).{}", seq.iter().map(|g| format!("'{}'", g)).collect::<Vec<_>>().join(","), NL);
    fs::write(Path::new(&state).join("glyph_seq.pl"), pl).map_err(|e| e.to_string())?;

    let last = seq.last().cloned().unwrap_or_else(|| "none".to_string());

    let mut reflex = String::new();
    if let Ok(rd) = fs::read_dir("reflex/active") {
        let mut ls: Vec<PathBuf> = rd
            .filter_map(|e| e.ok())
            .map(|e| e.path())
            .filter(|p| p.extension().map_or(false, |x| x == "lua"))
            .collect();
        ls.sort();
        for l in ls {
            reflex.push_str(&run_cmd(Command::new("lua5.4").arg(&l).arg(&last)));
        }
    }

    let goal = format!("analyse('{}/glyph_seq.pl')", state);
    let cipher = run_cmd(Command::new("swipl").args(["-q", "-s", "cipher/rules/core.pl", "-g"]).arg(&goal).args(["-t", "halt"]));

    let ex_goal = format!(r#"Hypotheses.Branch.report("../{}/glyph_seq.txt")"#, state);
    let hyp = run_cmd(Command::new("mix").current_dir("hypotheses").arg("run").arg("-e").arg(&ex_goal));

    let mut r = String::new();
    r.push_str(&format!("Glyphwake tick: {} new glyphs, {} total{}last glyph: {}{}", fresh.len(), seq.len(), NL, last, NL));
    if !heard.is_empty() {
        r.push_str(&format!("you said: {}{}", heard.join(" | "), NL));
    }
    let open = if budget_ok(Path::new(&state), now) { "open" } else { "exhausted" };
    r.push_str(&format!("mutation budget: {}{}", open, NL));
    r.push_str(&format!("-- reflexes --{}{}", NL, reflex));
    r.push_str(&format!("-- cipher --{}{}", NL, cipher));
    r.push_str(&format!("-- hypotheses --{}{}", NL, hyp));
    fs::write(Path::new(&out).join("report.txt"), r).map_err(|e| e.to_string())?;
    fs::write(Path::new(&out).join("map.dot"), dot(&seq)).map_err(|e| e.to_string())?;

    if let Ok(mut f) = fs::OpenOptions::new().create(true).append(true).open(Path::new(&state).join("ledger.ndjson")) {
        let _ = writeln!(f, "{}", json!({"t": now, "new": fresh.len(), "total": seq.len(), "last": last}));
    }
    Ok(())
}

fn main() {
    let a: Vec<String> = env::args().collect();
    match a.get(1).map(|s| s.as_str()) {
        Some("tick") => {
            if let Err(e) = tick(&a) {
                eprintln!("tick failed: {}", e);
                std::process::exit(1);
            }
        }
        _ => {
            eprintln!("usage: chrono-quine tick --inbox DIR --state DIR --out DIR");
            std::process::exit(2);
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn still_dark_north() {
        let p = json!({"accel": "0.1,0.2,9.8", "lux": 3, "hdg": 2.0});
        assert_eq!(glyph(&p).unwrap(), "still_dark_N");
    }

    #[test]
    fn shake_bright_unknown_heading() {
        let p = json!({"accel": "15,10,9.8", "lux": "500"});
        assert_eq!(glyph(&p).unwrap(), "shake_bright_x");
    }

    #[test]
    fn null_payload_is_ignored() {
        assert!(glyph(&Value::Null).is_none());
    }

    #[test]
    fn mutation_allowlist() {
        assert!(path_allowed("reflex/active/00_dark_room.lua"));
        assert!(path_allowed("cipher/rules/core.pl"));
        assert!(!path_allowed("core/src/main.rs"));
        assert!(!path_allowed(".github/workflows/heartbeat.yml"));
        assert!(!path_allowed("reflex/../core/src/main.rs"));
    }

    #[test]
    fn dot_handles_empty() {
        assert!(dot(&[]).contains("awaiting"));
    }

    #[test]
    fn dot_has_edges() {
        let s = vec!["a".to_string(), "b".to_string(), "a".to_string()];
        assert!(dot(&s).contains("->"));
    }
}
