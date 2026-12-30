#!/bin/sh
# The strategy's own stage for each planted and placebo stock around its start week, from stage-<seed>.tsv.
# Usage: stage_at_start.sh <flat-dir>
set -eu
flat=$1
for f in "$flat"/recount-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^recount-//')
  awk -F'\t' -v OFS='\t' 'function jd(d,  y, m, dd, a) { y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3; return dd + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
    NR == FNR { g[$2] = ($3 == "placebo") ? "placebo-" ($4 ~ /^textbook/ ? "text" : "plain") : ($3 ~ /^textbook/ ? "textbook" : "plain"); b[$2] = jd($5); o[$2] = $11; p[$2] = $13; next }
    ($1 in g) { d = jd($2) - b[$1]; if (d < 0) w = -int((-d + 6) / 7); else w = int(d / 7); if (w >= -1 && w <= 7) print "'"$s"'", $1, g[$1], o[$1], p[$1], w, $3, $4, $5, $7, $8, $9, $6 }' "$f" "$flat/stage-$s.tsv"
done > "$flat/start-stage.tsv"
echo "stage by week from the start (share of stocks, %); Stage 2 split by true age"
awk -F'\t' '$6 == -1 || $6 == 0 || $6 == 3 || $6 == 7 { k = $3 "\t" $6; t[k]++; s = ($7 == 2) ? ($8 <= 4 ? "2young" : "2old") : $7; n[k, s]++; if ($7 == 2 && $11 > 1.005 * $12) hi[k]++; if ($11 > 1.005 * $12) hh[k]++ }
  END { printf "%-14s %4s %6s %6s %8s %8s %6s %6s %14s\n", "group", "week", "n", "St1", "St2<=4w", "St2>4w", "St3", "St4", "close above E"; for (k in t) { split(k, a, "\t"); printf "%-14s %4d %6d %6.1f %8.1f %8.1f %6.1f %6.1f %14.1f\n", a[1], a[2], t[k], 100 * n[k, 1] / t[k], 100 * n[k, "2young"] / t[k], 100 * n[k, "2old"] / t[k], 100 * n[k, 3] / t[k], 100 * n[k, 4] / t[k], 100 * hh[k] / t[k] } }' "$flat/start-stage.tsv" | sort -k1,1 -k2,2n
