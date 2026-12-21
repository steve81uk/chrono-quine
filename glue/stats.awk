# AWK: quick statistics over the glyph stream.
{ for (i = 1; i <= NF; i++) g[++n] = $i }
END {
  if (n == 0) { print "no glyphs yet"; exit }
  for (i = 1; i <= n; i++) {
    c[g[i]]++
    split(g[i], p, "_")
    m[p[1]]++
    if (i > 1 && g[i] == g[i - 1]) run++; else run = 1
    if (run > best) { best = run; bg = g[i] }
  }
  for (k in c) { pr = c[k] / n; H -= pr * log(pr) / log(2); kinds++ }
  printf "glyphs %d, kinds %d, entropy %.2f bits, longest run %d of %s\n", n, kinds, H, best, bg
  for (t = 1; t <= 3; t++) {
    mx = 0; mk = ""
    for (k in c) if (!(k in used) && c[k] > mx) { mx = c[k]; mk = k }
    if (mx == 0) break
    used[mk] = 1
    printf "top %d: %s x%d\n", t, mk, mx
  }
  printf "motion: still %d%%, walk %d%%, shake %d%%\n", 100 * m["still"] / n, 100 * m["walk"] / n, 100 * m["shake"] / n
}
