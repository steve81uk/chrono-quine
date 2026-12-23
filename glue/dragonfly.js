// Glyphwake dragonfly: SDF ray-marcher with toon shading, outlines and an oil-paint (Kuwahara) finish.
// usage: node dragonfly.js <outprefix> <size> <stage 0-3> <mood> <frames> <moments> [--state <verified_state.json>] [--require-verified]
const fs = require('fs'), zlib = require('zlib');
const rawArgs = process.argv.slice(2), pos = [];
let statePath = process.env.VERIFIED_STATE_FILE || (fs.existsSync('world/verified_state.json') ? 'world/verified_state.json' : ''), requireVerified = false;
for (let i = 0; i < rawArgs.length; i++) {
  if (rawArgs[i] === '--state' && i + 1 < rawArgs.length) { statePath = rawArgs[++i]; }
  else if (rawArgs[i] === '--require-verified') { requireVerified = true; }
  else { pos.push(rawArgs[i]); }
}
function loadVerifiedState(p) {
  if (!p) return null;
  try {
    const s = JSON.parse(fs.readFileSync(p, 'utf8'));
    const ok = s && s.schema === 'constellation.verified-state/1'
      && s.provenance && s.provenance.verified === true
      && typeof s.provenance.rmx_sha256 === 'string' && s.provenance.rmx_sha256.length >= 16;
    if (!ok) {
      if (requireVerified) { console.error('dragonfly: refusing unverified state file:', p); process.exit(2); }
      return null;
    }
    return s;
  } catch (e) {
    if (requireVerified) { console.error('dragonfly: failed to read verified state:', e.message); process.exit(2); }
    return null;
  }
}
const VSTATE = loadVerifiedState(statePath);
if (requireVerified && !VSTATE) { console.error('dragonfly: --require-verified set but no valid state loaded'); process.exit(2); }
const [OUT = 'out/pet', SZ = '512', STG, MOOD_ARG, FR = '1', MOM = '0'] = pos;
const W = parseInt(SZ), H = W;
const STAGE = STG !== undefined ? +STG : (VSTATE && Number.isFinite(VSTATE.stage) ? VSTATE.stage : 2);
const MOOD = MOOD_ARG !== undefined ? MOOD_ARG : (VSTATE && VSTATE.mood ? VSTATE.mood : 'calm');
const FRAMES = Math.max(1, +FR), MOMENTS = +MOM || 0;
const WING_CYCLES = VSTATE && Number.isFinite(VSTATE.wing_cycles) ? Math.max(0.5, Math.min(3.0, VSTATE.wing_cycles)) : 1.0;
const AURORA_BOOST = VSTATE && Number.isFinite(VSTATE.aurora_intensity) ? Math.max(0, Math.min(1, VSTATE.aurora_intensity)) : 0;
const PAL = {
  calm:   { b: [.24,.62,.80], w1: [.70,.88,1.0], w2: [.90,.80,1.0], g: [1,.85,.45], iris: [.15,.75,.85], t: [.05,.07,.20], u: [.20,.12,.38] },
  happy:  { b: [.30,.78,.70], w1: [1.0,.92,.70], w2: [.70,1.0,.90], g: [1,.88,.35], iris: [.95,.70,.20], t: [.14,.10,.30], u: [.55,.30,.35] },
  sleepy: { b: [.22,.30,.64], w1: [.55,.62,.95], w2: [.75,.65,.98], g: [.65,.75,1], iris: [.45,.40,.90], t: [.02,.03,.12], u: [.10,.08,.30] },
  stormy: { b: [.52,.32,.72], w1: [.80,.65,.95], w2: [1.0,.70,.80], g: [1,.55,.40], iris: [.85,.25,.50], t: [.08,.04,.15], u: [.28,.12,.30] },
  rainy:  { b: [.32,.52,.64], w1: [.65,.78,.90], w2: [.75,.90,.95], g: [.60,.92,1], iris: [.30,.60,.95], t: [.06,.09,.18], u: [.16,.22,.34] },
  lonely: { b: [.42,.47,.60], w1: [.62,.68,.82], w2: [.72,.70,.86], g: [.70,.75,.95], iris: [.45,.55,.78], t: [.05,.06,.14], u: [.14,.14,.26] },
};
const P = PAL[MOOD] || PAL.calm;
const mix = (a, b, t) => a + (b - a) * t, cl = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const sstep = (a, b, x) => { const t = cl((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const mixc = (a, b, t) => [mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t)];
const hash = (a, b = 0) => { const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return s - Math.floor(s); };
const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
const ell = (x, y, z, rx, ry, rz) => {
  const a = Math.hypot(x / rx, y / ry, z / rz), b = Math.hypot(x / (rx * rx), y / (ry * ry), z / (rz * rz));
  return b < 1e-9 ? -Math.min(rx, ry, rz) : a * (a - 1) / b;
};
const seg = (px, py, pz, ax, ay, az, bx, by, bz, r) => {
  const dx = bx - ax, dy = by - ay, dz = bz - az, qx = px - ax, qy = py - ay, qz = pz - az;
  const h = cl((qx * dx + qy * dy + qz * dz) / (dx * dx + dy * dy + dz * dz));
  return Math.hypot(qx - dx * h, qy - dy * h, qz - dz * h) - r;
};
let YO = 0, PH = 0, gm = 0;
const WS = STAGE === 0 ? 0 : STAGE === 1 ? 0.55 : 1;
const droop = MOOD === 'lonely' || MOOD === 'sleepy' ? -0.38 : 0;
const wingDefs = () => {
  const amp = (0.24 + 0.08 * AURORA_BOOST) * (MOOD === 'sleepy' || MOOD === 'lonely' ? 0.4 : 1);
  const f = amp * Math.sin(PH * 2 * Math.PI * WING_CYCLES);
  return [{ y0: .55, z0: .25, L: 1.30 * WS, Wd: .34 * WS, a: .22 + f + droop }, { y0: .15, z0: .36, L: 1.15 * WS, Wd: .30 * WS, a: -.12 - f * .8 + droop }];
};
let WD = wingDefs();
const wingLocal = (ax, y, z, w) => {
  const u = ax - 0.30 - Math.cos(w.a) * w.L, v = y - w.y0 - Math.sin(w.a) * w.L, c = Math.cos(w.a), s = Math.sin(w.a);
  return [u * c + v * s, -u * s + v * c, z - w.z0];
};
const tailN = STAGE === 0 ? 3 : 7;
const tailC = i => [0, -1.0 - 0.30 * i, 0.18 + 0.10 * i + 0.05 * Math.sin(PH * 6.283 + i * .5), Math.max(0.08, 0.24 - 0.028 * i)];
const HS = STAGE === 0 ? 1.12 : 1;
function map(x, y, z) {
  const ax = Math.abs(x); y -= YO;
  let d = smin(ell(ax, y - .25, z, .80 * HS, .70 * HS, .68 * HS), ell(ax, y + .55, z - .12, .38, .5, .38), .35); gm = 0;
  const e = ell(ax - .35, y - .28, z + .55, .27 * HS, .31 * HS, .17); if (e < d) { d = e; gm = 1; }
  let t = 1e9; for (let i = 0; i < tailN; i++) { const c = tailC(i); t = smin(t, Math.hypot(ax - c[0], y - c[1], z - c[2]) - c[3], .15); }
  if (t < d) { d = smin(d, t, .12); if (t < d + .02) gm = 3; }
  const c = tailC(tailN - 1), tip = Math.hypot(ax, y - (c[1] - .3), z - (c[2] + .1)) - (STAGE === 0 ? .1 : .15);
  if (tip < d) { d = tip; gm = 4; }
  const an = seg(ax, y, z, .18, .88, -.1, .36, 1.22, -.12, .035); if (an < d) { d = an; gm = 0; }
  const ab = Math.hypot(ax - .36, y - 1.24, z + .12) - .075; if (ab < d) { d = ab; gm = 4; }
  if (WS > 0) for (let i = 0; i < 2; i++) {
    const w = WD[i], l = wingLocal(ax, y, z, w), wd = ell(l[0], l[1], l[2], w.L, w.Wd, .03);
    if (wd < d) { d = wd; gm = 2; }
  }
  if (STAGE >= 3) { const r = Math.hypot(Math.hypot(ax, z - .1) - .5, y - 1.45) - .035; if (r < d) { d = r; gm = 5; } }
  return d;
}
const nrm = (x, y, z) => {
  const e = .004, a = map(x + e, y - e, z - e), b = map(x - e, y - e, z + e), c = map(x - e, y + e, z - e), d = map(x + e, y + e, z + e);
  const nx = a - b - c + d, ny = -a - b + c + d, nz = -a + b - c + d, l = Math.hypot(nx, ny, nz) || 1; return [nx / l, ny / l, nz / l];
};
const LD = (() => { const l = Math.hypot(-.5, .7, -.6); return [-.5 / l, .7 / l, -.6 / l]; })();
const toon = (base, n, rd, p, strength = 1) => {
  const t = (n[0] * LD[0] + n[1] * LD[1] + n[2] * LD[2]) * .5 + .5, k = sstep(.36, .62, t), k2 = sstep(.62, .85, t);
  const sh = [base[0] * .52, base[1] * .48, base[2] * .85], li = [base[0] * 1.05, base[1] * 1.0, base[2] * .95];
  let c = mixc(sh, li, k); c = [c[0] + .10 * k2, c[1] + .08 * k2, c[2] + .05 * k2];
  const ao = .55 + .45 * cl(map(p[0] + n[0] * .3, p[1] + n[1] * .3, p[2] + n[2] * .3) / .3);
  const fr = Math.pow(1 - cl(-(n[0] * rd[0] + n[1] * rd[1] + n[2] * rd[2])), 3) * .55 * strength;
  return [c[0] * ao + fr * .55, c[1] * ao + fr * .7, c[2] * ao + fr * 1.0];
};
const MK = { calm: 1.2, happy: 3.2, sleepy: .9, stormy: -2.6, rainy: .5, lonely: -1.3 }[MOOD] ?? 1.2;
function shade(p, n, rd, mat) {
  const ax = Math.abs(p[0]), y = p[1] - YO, z = p[2];
  if (mat === 4) return [P.g[0] * 1.4, P.g[1] * 1.4, P.g[2] * 1.4];
  if (mat === 5) return [1.3, 1.1, .6];
  if (mat === 1) {
    const u = (ax - .35) / (.27 * HS), v = (y - .28) / (.31 * HS), r = Math.hypot(u, v);
    const lidBase = toon(mixc(P.b, [.1, .1, .3], .25), n, rd, p);
    const cut = MOOD === 'sleepy' ? -.1 + .12 * u * u : MOOD === 'stormy' ? .55 + .5 * u : MOOD === 'lonely' ? .7 - .4 * u : 9;
    if (n[2] > -.15 && cut < 5) { if (Math.abs(v - cut) < .08) return [.10, .04, .18]; if (v > cut) return lidBase; }
    if (n[2] > -.05) return toon([.9, .9, 1], n, rd, p, .5);
    let c;
    if (r > .84) c = toon([.96, .95, 1], n, rd, p, .3);
    else {
      const f = .45 + .6 * (.5 - .5 * v); c = [P.iris[0] * f, P.iris[1] * f, P.iris[2] * f];
      if (r > .68) c = [c[0] * .55, c[1] * .55, c[2] * .6];
      if (r < .34) c = [.04, .02, .10];
      if (Math.hypot(u + .30, v - .34) < .21) c = [1, 1, 1];
      if (Math.hypot(u - .32, v + .30) < .09) c = [.9, .95, 1];
    }
    return c;
  }
  if (mat === 2) {
    let wi = 0, bd = 1e9; for (let i = 0; i < 2; i++) { const l = wingLocal(ax, y, z, WD[i]), d = ell(l[0], l[1], l[2], WD[i].L, WD[i].Wd, .03); if (d < bd) { bd = d; wi = i; } }
    const w = WD[wi], l = wingLocal(ax, y, z, w), t = cl((l[0] / w.L + 1) / 2);
    let c = mixc(P.w1, P.w2, t); const sh = .12 * Math.sin(t * 9 + l[1] * 3); c = [c[0] + sh, c[1] + sh * .6, c[2] - sh * .3];
    const cr = Math.abs(((t * 15) % 1) - .5), vn = Math.abs(l[1]) < .014 || cr > .47 || Math.abs(Math.abs(l[1]) - w.Wd * .55) < .008;
    if (vn) c = mixc(c, [.35, .30, .62], .55);
    if (Math.abs(l[1]) < .06 * WS + .02 && [.2, .4, .6, .8].some(q => Math.abs(t - q) < .028)) c = [P.g[0] * 1.4, P.g[1] * 1.3, P.g[2] * 1.1];
    if (t > .78 && t < .86 && l[1] > w.Wd * .35 && l[1] < w.Wd * .7) c = mixc(c, [.30, .20, .40], .65);
    return toon(c, n, rd, p, .6);
  }
  let base = mixc(P.b, [.45, .62, .34], STAGE === 0 ? .55 : 0);
  if (mat === 3) {
    base = mixc(base, [base[0] * .75, base[1] * .75, base[2] * .9], .5);
    if (Math.sin(y * 21) > .72) { const g = mixc(base, P.g, .7); return [g[0] * 1.1, g[1] * 1.1, g[2] * 1.05]; }
    return toon(base, n, rd, p);
  }
  if (y < -.15 && Math.sin(y * 14) > .65) base = mixc(base, P.g, .35);
  if (n[2] < -.2 && y < .1) base = mixc(base, [1, .97, .88], .30 * sstep(-.3, .2, -y));
  let c = toon(base, n, rd, p);
  if (n[2] < -.25) {
    const cd = Math.hypot((ax - .52) / .17, (y - .02) / .11); if (cd < 1) c = mixc(c, [1, .55, .62], .75 * (1 - cd));
    const ym = -.26 + MK * ax * ax; if (ax < .15 && y < .05 && Math.abs(y - ym) < .013) c = mixc(c, [.30, .08, .20], .9);
  }
  return c;
}
const stars = Array.from({ length: 18 + Math.min(70, Math.floor(MOMENTS / 4)) }, (_, i) => [hash(i * 3.1) * 2 - 1, hash(i * 7.7) * 2 - 1, .004 + hash(i) * .006, hash(i * 1.3)]);
const bok = Array.from({ length: 16 }, (_, i) => [hash(i * 5.3 + 1) * 2 - 1, hash(i * 9.1 + 2) * 2 - 1, .05 + hash(i * 2.2) * .09, .05 + hash(i + 8) * .1]);
function bg(sx, sy) {
  let c = mixc(P.u, P.t, cl(sy * .5 + .5));
  const gl = Math.exp(-(sx * sx + (sy + .1) * (sy + .1)) * 2.2) * .35; c = [c[0] + P.g[0] * gl * .5, c[1] + P.g[1] * gl * .5, c[2] + P.g[2] * gl * .5];
  for (const b of bok) { const d = Math.hypot(sx - b[0], sy - b[1]); const a = sstep(b[2], b[2] * .55, d) * b[3]; c = [c[0] + P.g[0] * a, c[1] + P.g[1] * a, c[2] + P.g[2] * a]; }
  for (const s of stars) { const d = Math.hypot(sx - s[0], sy - s[1]); const a = sstep(s[2], 0, d) * (.6 + .4 * Math.sin(PH * 6.283 + s[3] * 20)); c = [c[0] + a, c[1] + a, c[2] + a * .9]; }
  if (MOOD === 'sleepy') { const d1 = Math.hypot(sx - .62, sy - .62), d2 = Math.hypot(sx - .70, sy - .68); const m = sstep(.17, .16, d1) * (1 - sstep(.15, .14, d2)); c = mixc(c, [1, .95, .7], m); }
  if (MOOD === 'happy') { const d = Math.hypot(sx + .6, sy - .65); const a = Math.exp(-d * d * 6) * .6; c = [c[0] + a, c[1] + a * .8, c[2] + a * .3]; }
  return c;
}
function trace(ro, rd, depth, sx, sy, info) {
  const cx = 0, cy = -.3, cz = .2, R = 3.2, oc = [ro[0] - cx, ro[1] - cy, ro[2] - cz], b = oc[0] * rd[0] + oc[1] * rd[1] + oc[2] * rd[2];
  const cc = oc[0] ** 2 + oc[1] ** 2 + oc[2] ** 2 - R * R, disc = b * b - cc;
  if (disc > 0) {
    let t = Math.max(0, -b - Math.sqrt(disc)); const tmax = -b + Math.sqrt(disc);
    for (let i = 0; i < 110 && t < tmax; i++) {
      const x = ro[0] + rd[0] * t, y = ro[1] + rd[1] * t, z = ro[2] + rd[2] * t, d = map(x, y, z);
      if (d < .0012 + t * .0004) {
        const mat = gm, p = [x, y, z], n = nrm(x, y, z); let c = shade(p, n, rd, mat);
        if (info && depth === 0) { info.id = mat === 2 ? 0 : mat + 1; info.z = t; }
        if (mat === 2 && depth < 2) { const nx = trace([x + rd[0] * .06, y + rd[1] * .06, z + rd[2] * .06], rd, depth + 1, sx, sy, null); return mixc(c, nx, .38); }
        return c;
      }
      t += d * .85;
    }
  }
  return bg(sx, sy);
}
const crcT = new Int32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1; return c; });
const crc = b => { let c = -1; for (const v of b) c = crcT[(c ^ v) & 255] ^ (c >>> 8); return (c ^ -1) >>> 0; };
const chunk = (t, d) => { const l = Buffer.alloc(4); l.writeUInt32BE(d.length); const td = Buffer.concat([Buffer.from(t), d]), c = Buffer.alloc(4); c.writeUInt32BE(crc(td)); return Buffer.concat([l, td, c]); };
const png = (px) => {
  const raw = Buffer.alloc((W * 3 + 1) * H);
  for (let y = 0; y < H; y++) { raw[y * (W * 3 + 1)] = 0; for (let x = 0; x < W * 3; x++) raw[y * (W * 3 + 1) + 1 + x] = px[y * W * 3 + x]; }
  const ih = Buffer.alloc(13); ih.writeUInt32BE(W, 0); ih.writeUInt32BE(H, 4); ih[8] = 8; ih[9] = 2;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ih), chunk('IDAT', zlib.deflateSync(raw)), chunk('IEND', Buffer.alloc(0))]);
};
function blur(buf, r) {
  const tmp = new Float32Array(buf.length), out = new Float32Array(buf.length);
  for (const [src, dst, sx, sy] of [[buf, tmp, 3, W * 3], [tmp, out, W * 3, 3]]) {
    const n = sx === 3 ? W : H, m = sx === 3 ? H : W;
    for (let j = 0; j < m; j++) for (let ch = 0; ch < 3; ch++) {
      let acc = 0; const base = j * sy + ch;
      for (let i = -r; i <= r; i++) acc += src[base + cl(i, 0, n - 1) * sx];
      for (let i = 0; i < n; i++) { dst[base + i * sx] = acc / (2 * r + 1); acc += src[base + cl(i + r + 1, 0, n - 1) * sx] - src[base + cl(i - r, 0, n - 1) * sx]; }
    }
  }
  return out;
}
function kuwahara(img, r) {
  const S = (W + 1) * (H + 1), I = [0, 1, 2, 3].map(() => new Float64Array(S));
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const k = (y * W + x) * 3, v = [img[k], img[k + 1], img[k + 2]], l = (v[0] + v[1] + v[2]) / 3, ix = (y + 1) * (W + 1) + x + 1, u = y * (W + 1) + x + 1, lf = (y + 1) * (W + 1) + x, ul = y * (W + 1) + x;
    const vals = [v[0], v[1], v[2], l * l];
    for (let c = 0; c < 4; c++) I[c][ix] = vals[c] + I[c][u] + I[c][lf] - I[c][ul];
  }
  const box = (c, x0, y0, x1, y1) => I[c][(y1 + 1) * (W + 1) + x1 + 1] - I[c][y0 * (W + 1) + x1 + 1] - I[c][(y1 + 1) * (W + 1) + x0] + I[c][y0 * (W + 1) + x0];
  const out = new Float32Array(img.length), q = [[-r, -r, 0, 0], [0, -r, r, 0], [-r, 0, 0, r], [0, 0, r, r]];
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    let best = 1e18, bc = null;
    for (const [a, b, c, d] of q) {
      const x0 = cl(x + a, 0, W - 1), y0 = cl(y + b, 0, H - 1), x1 = cl(x + c, 0, W - 1), y1 = cl(y + d, 0, H - 1), n = (x1 - x0 + 1) * (y1 - y0 + 1);
      const mr = box(0, x0, y0, x1, y1) / n, mg = box(1, x0, y0, x1, y1) / n, mb = box(2, x0, y0, x1, y1) / n, ml = (mr + mg + mb) / 3, vr = box(3, x0, y0, x1, y1) / n - ml * ml;
      if (vr < best) { best = vr; bc = [mr, mg, mb]; }
    }
    const k = (y * W + x) * 3; out[k] = bc[0]; out[k + 1] = bc[1]; out[k + 2] = bc[2];
  }
  return out;
}
function renderFrame(fi) {
  PH = fi / FRAMES; YO = .07 * Math.sin(PH * 2 * Math.PI); WD = wingDefs();
  const img = new Float32Array(W * H * 3), ids = new Uint8Array(W * H), zb = new Float32Array(W * H), ro = [0, -.35, -6], foc = 2.4;
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const sx = (x + .5) / W * 2 - 1, sy = 1 - (y + .5) / H * 2, l = Math.hypot(sx, sy, foc), rd = [sx / l, sy / l, foc / l], info = { id: 0, z: 99 };
    const c = trace(ro, rd, 0, sx, sy, info), k = (y * W + x) * 3; img[k] = c[0]; img[k + 1] = c[1]; img[k + 2] = c[2]; ids[y * W + x] = info.id; zb[y * W + x] = info.z;
  }
  const br = new Float32Array(img.length); for (let i = 0; i < img.length; i++) br[i] = Math.max(0, img[i] - .85);
  const bl = blur(blur(br, Math.max(3, W >> 6)), Math.max(3, W >> 6));
  for (let i = 0; i < img.length; i++) img[i] = img[i] + bl[i] * 1.4;
  for (let y = 1; y < H - 1; y++) for (let x = 1; x < W - 1; x++) {
    const i = y * W + x; let e = 0;
    for (const j of [i - 1, i + 1, i - W, i + W]) if (ids[j] !== ids[i] || Math.abs(zb[j] - zb[i]) > .4) e = 1;
    if (e && ids[i] !== 4 && ids[i] !== 6) for (let c = 0; c < 3; c++) img[i * 3 + c] = mix(img[i * 3 + c], [.07, .04, .18][c], .72);
  }
  const pa = Kuw(img);
  const px = new Uint8Array(W * H * 3);
  for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
    const nx = x / W * 2 - 1, ny = y / H * 2 - 1, vg = 1 - .28 * (nx * nx + ny * ny);
    const weave = .035 * Math.sin(x * 1.9) * Math.sin(y * 1.9) + .03 * (hash(Math.floor(x / 3), Math.floor(y / 14)) - .5) + .02 * (hash(Math.floor(y / 3), Math.floor(x / 14) + 9) - .5);
    for (let c = 0; c < 3; c++) {
      let v = pa[(y * W + x) * 3 + c] * vg * (1 + weave); v = v / (1 + .12 * v);
      if (MOOD === 'rainy') { const q = x * .9 + y * .3, f = Math.abs(q / 14 - Math.round(q / 14)); if (f < .02 && hash(Math.round(q / 14), Math.floor(y / (H / 9))) > .75) v += .12; }
      px[(y * W + x) * 3 + c] = Math.round(cl(Math.pow(cl(v * 1.12), .95)) * 255);
    }
  }
  return px;
}
function Kuw(img) { return kuwahara(img, Math.max(2, Math.round(W / 110))); }
for (let f = 0; f < FRAMES; f++) { const name = FRAMES === 1 ? OUT + '.png' : OUT + String(f).padStart(3, '0') + '.png'; fs.writeFileSync(name, png(renderFrame(f))); }
