#!/bin/sh
# What stopped each planted or placebo stock in every one of its first eight Fridays, one reason per stock-week,
# in the strategy's own order. Unlogged weeks are resolved with the re-derived stage and the inferred sector rating.
# Writes early-weeks.tsv: seed symbol group outcome step week reason true_age close_vs_E blocked_high.
# Usage: early_weeks.sh <flat-dir>
set -eu
flat=$1
for f in "$flat"/swj-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^swj-//')
  awk -F'\t' -v OFS='\t' '
    FILENAME ~ /sector-weeks-/ { w[$2, $3] = ($5 == 0); next }
    FILENAME ~ /sector-1/ { sec[$1] = $2; next }
    FILENAME ~ /stage-/ { st[$1, $2] = $3; age[$1, $2] = $4; next }
    $7 <= 7 { g = ($3 == "placebo") ? "placebo-" ($4 ~ /^textbook/ ? "text" : "plain") : ($3 ~ /^textbook/ ? "textbook" : "plain")
      x = st[$2, $8]; a = age[$2, $8]
      if ($9 == "B") r = "market"
      else if ($9 == ".") r = (x == 2) ? (w[$8, sec[$2]] ? "weak-sector" : "held-or-waiting") : (x == 1) ? "stage1" : (x == 3) ? "stage3" : "stage4-unlogged"
      else if ($9 == "S") r = ($23 == 4) ? "stage4" : (a <= 4) ? "stage2-gate-age<=4" : "stage2-old"
      else if ($9 == "N") r = "stop:" $10
      else if ($9 == "Z") r = "stop:" $10
      else if ($9 == "V") r = "volume"
      else if ($9 == "R") r = "rs"
      else if ($9 == "O") r = "grade-or-top20"
      else if ($9 == "M") r = "cash"
      else if ($9 == "A") r = "volume-share"
      else if ($9 == "X") r = "not-reached"
      else if ($9 == "P") r = "order"
      else r = "?" $9
      print $1, $2, g, $5, $6, $7, r, a, $11, x, $23 }' "$flat/sector-$s.tsv" "$flat/sector-weeks-$s.tsv" "$flat/stage-$s.tsv" "$f"
done > "$flat/early-weeks.tsv"
echo "share of stock-weeks 0-7 by what stopped the stock (all outcomes), %"
awk -F'\t' '{ n[$3]++; c[$7, $3]++; r[$7] = 1 } END { m = split("textbook plain placebo-text placebo-plain", g, " "); printf "%-26s", "reason"; for (i = 1; i <= m; i++) printf "%15s", g[i]; print ""; for (k in r) { printf "%-26s", k; for (i = 1; i <= m; i++) printf "%8d %5.1f%%", c[k, g[i]], 100 * c[k, g[i]] / n[g[i]]; print "" } printf "%-26s", "total"; for (i = 1; i <= m; i++) printf "%8d %6s", n[g[i]], ""; print "" }' "$flat/early-weeks.tsv" | (read -r h; echo "$h"; sort -k2,2nr)
