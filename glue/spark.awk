# AWK: reads numbers (one per line) and prints a sparkline.
BEGIN { c[1]="▁"; c[2]="▂"; c[3]="▃"; c[4]="▄"; c[5]="▅"; c[6]="▆"; c[7]="▇"; c[8]="█" }
{ v[++n] = $1 + 0; if (n == 1 || $1 + 0 < lo) lo = $1 + 0; if (n == 1 || $1 + 0 > hi) hi = $1 + 0 }
END {
  s = ""
  for (i = 1; i <= n; i++) {
    k = (hi == lo) ? 4 : int((v[i] - lo) / (hi - lo) * 7) + 1
    s = s c[k]
  }
  print s
}
