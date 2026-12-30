#!/bin/sh
# Infers each sector's rating week by week: a sector is Weak on a Friday when none of its Stage 2 stocks is in the
# candidate log (the code drops Stage 2 stocks of a Weak sector before the log). Then splits the unlogged Stage 2
# weeks of planted and placebo stocks into weak sector and held-or-waiting.
# Usage: sector_split.sh <art-dir> <flat-dir> [seeds...]
set -eu
art=$1; flat=$2; shift 2
[ $# -gt 0 ] || set -- $(ls "$flat"/swj-*.tsv | sed 's/.*swj-//; s/\.tsv//')
for s in "$@"; do
  if [ ! -s "$flat/sector-$s.tsv" ]; then
    gzip -dc "$art/pw-$s-candidates.sexp.gz" | awk '
      match($0, /\(symbol [^)]*\)/) { sym = substr($0, RSTART + 8, RLENGTH - 9) }
      match($0, /\(sector_name ("[^"]*"|[^)]*)\)/) { n = substr($0, RSTART + 13, RLENGTH - 14); gsub(/"/, "", n); if (sym != "" && !(sym in m)) m[sym] = n }
      END { for (k in m) print k "\t" m[k] }' > "$flat/sector-$s.tsv"
  fi
  awk -F'\t' -v OFS='\t' -v s="$s" '
    FILENAME ~ /sector-/ { sec[$1] = $2; next }
    FILENAME ~ /rows-/ { if ($5 == 2 || $5 ~ /Stage2/) logged[$1, $2] = 1; next }
    FILENAME ~ /macro-/ { mac[$1] = $2; next }
    $3 == 2 && ($1 in sec) { k = $2 SUBSEP sec[$1]; s2[k]++; if (($2, $1) in logged) lg[k]++ }
    END { for (k in s2) { split(k, a, SUBSEP); print s, a[1], a[2], s2[k], lg[k] + 0, mac[a[1]] } }' "$flat/sector-$s.tsv" "$flat/rows-$s.tsv" "$flat/macro-$s.tsv" "$flat/stage-$s.tsv" | sort > "$flat/sector-weeks-$s.tsv"
done
