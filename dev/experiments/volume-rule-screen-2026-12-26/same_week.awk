# listings.tsv: mean of group A minus group B within the listing week, weeks weighted by nA*nB/(nA+nB); SE clustered by quarter.
# -v mode=ratio (A: ratio >= T) | age (A: peak age <= 1, ratio >= 2 only)  -v c=column  -v CLIP=0|60
BEGIN { FS = "\t" }
$c == "NA" || $c == "" { next }
mode == "age" && ($2 < 2 || $4 == "NA") { next }
{ v = $c; if (CLIP && v > CLIP) v = CLIP; if (CLIP && v < -CLIP) v = -CLIP; g = mode == "age" ? $4 <= 1 : $2 >= T
  if (g) { a[$1] += v; na[$1]++; NA++ } else { b[$1] += v; nb[$1]++; NB++ } }
END { for (w in a) if (nb[w]) { d[w] = a[w] / na[w] - b[w] / nb[w]; g = na[w] * nb[w] / (na[w] + nb[w]); G[w] = g; W += g; S += g * d[w]; y = substr(w, 1, 4); YW[y] += g; YS[y] += g * d[w]; n++ }
  m = S / W; for (w in d) Q[substr(w, 1, 4) "-" int((substr(w, 6, 2) - 1) / 3)] += G[w] * (d[w] - m); for (i in Q) q += Q[i] ^ 2
  lo = 1e9; hi = -1e9; for (y in YW) { v = (S - YS[y]) / (W - YW[y]); if (v < lo) lo = v; if (v > hi) hi = v }
  printf "%d\t%d\t%d\t%.2f\t%.2f\t%.2f\t%.2f\n", NA, NB, n, m, sqrt(q) / W, lo, hi }
