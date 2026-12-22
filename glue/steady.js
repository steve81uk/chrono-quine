// Steady space-weather mood: RoninHealthEngine's DriftCalculator method (engine/drift.ts), tuned for Kp.
//   node glue/steady.js <world.json> <steady.json> [now_epoch_s]
// Ronin smooths a score with an asymmetric exponential filter (true half-lives) and names its tier with
// hysteresis, so one reading can't flip it. Here the score is Kp, which should rise fast (storm onset)
// and settle slowly (recovery): 1 h half-life up, 6 h down. Stormy starts at a steady Kp of 5 and ends
// below 4.5; "unsettled" is 4 with the same 0.5 gap. Prints the state it saved.
const fs = require('fs');
const [, , worldFile, steadyFile, nowArg] = process.argv;
const UP_H = 1, DOWN_H = 6, STORM = [5, 4.5], UNSETTLED = [4, 3.5];
const now = Number(nowArg) || Math.floor(Date.now() / 1000);
let world = {}, st = null;
try { world = JSON.parse(fs.readFileSync(worldFile, 'utf8')); } catch { /* no world data yet */ }
try { st = JSON.parse(fs.readFileSync(steadyFile, 'utf8')); } catch { /* first run */ }
const raw = Number(world?.kp?.kp);
if (!Number.isFinite(raw)) { if (st) process.stdout.write(JSON.stringify(st)); process.exit(0); }

function level(kp, was) {               // hysteresis: entering needs the higher line, leaving the lower one
  if (kp >= STORM[0] || (was === 'storm' && kp >= STORM[1])) return 'storm';
  if (kp >= UNSETTLED[0] || ((was === 'storm' || was === 'unsettled') && kp >= UNSETTLED[1])) return 'unsettled';
  return 'quiet';
}
let kp = raw;
if (st && Number.isFinite(st.kp) && now > st.t) {
  const half = (raw > st.kp ? UP_H : DOWN_H) * 3600;
  kp = raw + (st.kp - raw) * Math.pow(2, -(now - st.t) / half);
}
const out = { t: now, raw, kp: Math.round(kp * 100) / 100, level: level(kp, st?.level), since: st?.since ?? now };
if (!st || st.level !== out.level) out.since = now;
fs.writeFileSync(steadyFile, JSON.stringify(out));
process.stdout.write(JSON.stringify(out));
