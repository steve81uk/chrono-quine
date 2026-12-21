// Node: draws the glyph constellation as SVG frames (frame k shows the first k/N of the stream).
const fs = require("fs");
const seq = fs.readFileSync(process.argv[2], "utf8").trim().split(/\s+/).filter(Boolean);
const prefix = process.argv[3], frames = +process.argv[4] || 1, W = 1080, H = 1080;
if (seq.length < 2) process.exit(0);
const hash = s => { let x = 2166136261; for (const c of s) { x ^= c.charCodeAt(0); x = Math.imul(x, 16777619) >>> 0; } return x >>> 0; };
const pos = g => { const a = (hash(g) % 3600) / 3600 * Math.PI * 2, r = 150 + ((hash(g + "r") % 1000) / 1000) * 330; return [W / 2 + Math.cos(a) * r, H / 2 + Math.sin(a) * r]; };
const hue = g => ({ still: 210, walk: 150, shake: 20 }[g.split("_")[0]] || 280) + (hash(g + "h") % 40);
const lum = g => ({ dark: 38, dim: 55, bright: 72 }[g.split("_")[1]] || 55);
function render(n) {
  const s = seq.slice(0, n), cnt = {}, edges = {};
  s.forEach((g, i) => { cnt[g] = (cnt[g] || 0) + 1; if (i) { const k = s[i - 1] + ">" + g; edges[k] = (edges[k] || 0) + 1; } });
  let o = `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><defs><radialGradient id="bg"><stop offset="0" stop-color="#101436"/><stop offset="1" stop-color="#03040c"/></radialGradient><filter id="glow"><feGaussianBlur stdDeviation="6"/></filter></defs><rect width="${W}" height="${H}" fill="url(#bg)"/>`;
  for (let i = 0; i < 140; i++) { const x = hash("sx" + i) % W, y = hash("sy" + i) % H; o += `<circle cx="${x}" cy="${y}" r="${(hash("sr" + i) % 3) * 0.4 + 0.5}" fill="#9fb4ff" opacity="${0.2 + (hash("so" + i) % 50) / 100}"/>`; }
  for (const k in edges) {
    const [a, b] = k.split(">"), [x1, y1] = pos(a), [x2, y2] = pos(b), cx = (x1 + x2) / 2 + (y2 - y1) * 0.18, cy = (y1 + y2) / 2 - (x2 - x1) * 0.18;
    o += `<path d="M${x1.toFixed(1)} ${y1.toFixed(1)} Q${cx.toFixed(1)} ${cy.toFixed(1)} ${x2.toFixed(1)} ${y2.toFixed(1)}" fill="none" stroke="hsl(${hue(b)},70%,65%)" stroke-opacity="${Math.min(0.15 + edges[k] * 0.07, 0.8)}" stroke-width="${(0.6 + Math.log(1 + edges[k]) * 1.4).toFixed(2)}"/>`;
  }
  for (const g in cnt) {
    const [x, y] = pos(g), r = 5 + Math.sqrt(cnt[g]) * 4.5, c = `hsl(${hue(g)},80%,${lum(g) + 10}%)`;
    o += `<circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${(r * 1.8).toFixed(1)}" fill="${c}" opacity="0.35" filter="url(#glow)"/><circle cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="${r.toFixed(1)}" fill="${c}"/>`;
    if (cnt[g] >= 7) o += `<text x="${(x + r + 6).toFixed(1)}" y="${(y + 4).toFixed(1)}" font-family="monospace" font-size="15" fill="#c9d4ff" opacity="0.85">${g}</text>`;
  }
  const [lx, ly] = pos(s[s.length - 1]);
  o += `<circle cx="${lx.toFixed(1)}" cy="${ly.toFixed(1)}" r="26" fill="none" stroke="#ffd966" stroke-width="2.5"/>`;
  o += `<text x="40" y="1040" font-family="monospace" font-size="22" fill="#ffd966">GLYPHWAKE  ${n} glyphs  ${Object.keys(cnt).length} kinds</text></svg>`;
  return o;
}
for (let k = 1; k <= frames; k++) {
  const n = Math.max(2, Math.ceil(seq.length * k / frames));
  fs.writeFileSync(`${prefix}${String(k).padStart(3, "0")}.svg`, render(n));
}
