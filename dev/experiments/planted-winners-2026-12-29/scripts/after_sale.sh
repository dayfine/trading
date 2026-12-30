#!/bin/sh
# After the FIRST sale of a caught winner inside its window: what happened on each Friday up to the end of the window?
# Reads caught-trades.tsv, rows-*.tsv, macro-*.tsv, stage-*.tsv, stops-*.tsv. Writes after-sale.tsv:
# 1 seed 2 symbol 3 family 4 sale_date 5 trigger 6 friday 7 state 8 logged_age 9 true_age 10 stop_verdict 11 raises
# Usage: after_sale.sh <flat-dir>
set -eu
flat=$1
for m in "$flat"/macro-*.tsv; do s=$(basename "$m" .tsv | sed 's/^macro-//')
  awk -F'\t' -v OFS='\t' -v s="$s" '
    FILENAME ~ /caught-trades/ { if ($1 != s) next; k = $2; if ($7 == 1 && $9 != "open" && $9 <= $6) { K[k] = $9; T[k] = $13; E[k] = $6; F[k] = ($3 ~ /^textbook/) ? "textbook" : "plain"; R[k] = $15 } if ($7 == 2) again[k] = $8; next }
    FILENAME ~ /macro-/ { fr[++nf] = $1; tr[$1] = $2; next }
    FILENAME ~ /stops-/ { if ($2 in K) sv[$2, $3] = $15; next }
    FILENAME ~ /rows-/ { if ($2 in K) { st[$2, $1] = ($3 ~ /[Bb]reakout/) ? (($4 ~ /Stage_setup/) ? "S" : ($4 ~ /[Vv]olume/) ? "V" : "R") : ($3 ~ /[Aa]dmitted/) ? (($13 ~ /No_structural/) ? "N" : ($13 ~ /Sized/) ? "Z" : ($13 ~ /Funded/) ? "P" : "M") : "O"; ag[$2, $1] = $6 } next }
    { if ($1 in K) ta[$1, $2] = $3 ":" $4 }
    END { for (k in K) for (i = 1; i <= nf; i++) { d = fr[i]; if (d <= K[k] || d > E[k]) continue; x = ((k, d) in st) ? st[k, d] : (tr[d] ~ /Bear/) ? "B" : "."; print s, k, F[k], K[k], T[k], d, x, ag[k, d], ta[k, d], sv[k, d], R[k] } }' "$flat/caught-trades.tsv" "$m" "$flat/stops-$s.tsv" "$flat/rows-$s.tsv" "$flat/stage-$s.tsv"
done > "$flat/after-sale.tsv"
wc -l "$flat/after-sale.tsv"
