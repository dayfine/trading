#!/bin/sh
# Adds the logged stage (rows-<seed>.tsv column 5) to every weekly row of the planted and placebo stocks,
# so the stage gate can be split into Stage 2 and Stage 4. Writes swj-<seed>.tsv = sw-<seed>.tsv + stage + rs_trend + resistance + score + grade.
# Usage: stage_join.sh <flat-dir>
set -eu
flat=$1
for f in "$flat"/sw-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^sw-//')
  awk -F'\t' -v OFS='\t' 'NR == FNR { k = $1 SUBSEP $2; st[k] = $5; rt[k] = $15; rz[k] = $16; sc[k] = $10; gr[k] = $11; next }
    { k = $8 SUBSEP $2; print $0, (k in st ? st[k] : "-"), (k in rt ? rt[k] : "-"), (k in rz ? rz[k] : "-"), (k in sc ? sc[k] : "-"), (k in gr ? gr[k] : "-") }' "$flat/rows-$s.tsv" "$f" > "$flat/swj-$s.tsv"
done
wc -l "$flat"/swj-*.tsv | tail -1
