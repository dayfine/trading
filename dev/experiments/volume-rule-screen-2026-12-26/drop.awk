# trades.tsv -> effect on log account value of dropping entries below T. -v T=2
BEGIN { FS = "\t" }
$4 != "NA" { if ($4 < T) { n++; u[$1] = 1; a = -$6 * $5 / 100; k = $2; y = $3; I[k] += a; IY[y] += a; I0 += a; A[k] += $6 * $8; AY[y] += $6 * $8; F[k] += $6 * $9; FY[y] += $6 * $9; days += $8; over += $9; YS[y] = 1 }
             else { P += $5; D += $8 } }
END { r = P / D / 100; for (i in u) q++
  for (m = 1; m <= 3; m++) { s = 0; lo = 1e9; hi = -1e9; pos = 0; ly = 1e9; hy = -1e9
    for (k = 0; k < 5; k++) { v = I[k] + (m == 2 ? r * F[k] : m == 3 ? r * A[k] : 0); s += v / 5; if (v < lo) lo = v; if (v > hi) hi = v; pos += v > 0 }
    for (y in YS) { v = s - (IY[y] + (m == 2 ? r * FY[y] : m == 3 ? r * AY[y] : 0)) / 5; if (v < ly) ly = v; if (v > hy) hy = v }
    printf "%s\t%s\t%d\t%d\t%.0f\t%.3f\t%d\t%.3f\t%.3f\t%.3f\t%.3f\n", T, (m == 1 ? "idle" : m == 2 ? "full" : "always"), n, q, 100 * over / days, s, pos, lo, hi, ly, hy } }
