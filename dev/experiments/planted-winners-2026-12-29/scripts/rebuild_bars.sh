#!/bin/sh
# Rebuild the test's own markets to get their deleted price bars back (approved by the dispatcher after the run was
# finished and committed). Same generator binary, run.sh's own arguments, no new seeds, no backtest.
# Usage: rebuild_bars.sh <worktree> <scratch-dir> <first-seed> <last-seed>
# Stops at the first market whose planted.csv is not byte-identical to the committed one.
# Output: <scratch-dir>/bars-<seed>.tsv.gz = symbol date open high low close volume (every stock, plus GSPC.INDX);
# the generator's own output is deleted before the next seed.
set -eu
W=$1; out=$2; i=$3; last=$4
GEN=$W/trading/_build/default/analysis/data/synthetic/bin/generate_fair_market.exe
RES=$W/dev/experiments/planted-winners-2026-12-29/results
[ -z "$(git -C "$W" diff --stat f2c04672e -- trading)" ] || { echo "code differs from f2c04672e"; exit 1; }
mkdir -p "$out/bars"
while [ "$i" -le "$last" ]; do
  case $i in 1[01][0-9]) ;; *) echo "seed $i is not one of the test's"; exit 1 ;; esac
  d=$out/bars/m$i
  if [ ! -s "$out/bars-$i.tsv.gz" ]; then
    [ -s "$d/planted.csv" ] || nice -n 5 "$GEN" -seed "$i" -index-drift 0.12 -winners -continuous-extremes -output-dir "$d" > "$out/bars/gen-$i.log" 2>&1
    cmp -s "$d/planted.csv" "$RES/pw-$i-planted.csv" || { echo "MISMATCH seed $i: planted.csv differs, stopping"; exit 1; }
    cmp -s "$d/market_config.sexp" "$RES/pw-$i-market_config.sexp" || { echo "MISMATCH seed $i: market_config differs, stopping"; exit 1; }
    find "$d" -name data.csv | sort | grep -E '/(NT[0-9]+|GSPC\.INDX)/data\.csv$' | tr '\n' '\0' |
      xargs -0 awk -F, -v OFS='\t' 'FNR == 1 { n = split(FILENAME, p, "/"); s = p[n - 1]; next } { print s, $1, $2, $3, $4, $5, $7 }' |
      gzip -1 > "$out/bars-$i.part"
    mv "$out/bars-$i.part" "$out/bars-$i.tsv.gz"
  fi
  [ -d "$d" ] && rm -r "$d"
  echo "seed $i identical, rows $(gzip -dc "$out/bars-$i.tsv.gz" | wc -l | tr -d ' '), stocks $(gzip -dc "$out/bars-$i.tsv.gz" | cut -f1 | uniq | wc -l | tr -d ' ')"
  i=$((i + 1))
done
