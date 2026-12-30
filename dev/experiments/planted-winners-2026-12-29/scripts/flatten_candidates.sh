#!/bin/sh
# Flatten each market's candidates.sexp.gz to one TSV row per long stock-week,
# and one per week. Usage: flatten_candidates.sh <art-dir> <out-dir> [seed ...]
# rows-<seed>.tsv : date symbol outcome gate stage weeks late rs volume_ratio
#                   score grade rank walk stop_distance rs_trend resistance
# weeks-<seed>.tsv: date long_rows tickets_placed long_cash_left reserved
set -eu
art=$1; out=$2; shift 2
[ $# -gt 0 ] || set -- $(cd "$art" && ls pw-*-candidates.sexp.gz | sed 's/pw-//; s/-cand.*//')
mkdir -p "$out"
for seed in "$@"; do
  gzip -dc "$art/pw-$seed-candidates.sexp.gz" | tr '\n' ' ' |
  sed 's/((symbol /\
((symbol /g; s/((date /\
((date /g' | tr -s ' ' |
  awk -v OFS='\t' -v rows="$out/rows-$seed.tsv" -v weeks="$out/weeks-$seed.tsv" '
    function field(re, skip,   s) {
      if (match($0, re)) { s = substr($0, RSTART + skip, RLENGTH - skip); return s }
      return ""
    }
    function num(re, skip,   s) { s = field(re, skip); gsub(/[()]/, "", s); return s }
    BEGIN { printf "" > rows; printf "" > weeks }
    /^\(\(date / { date = substr($0, 8, 10); n = 0 }
    /^\(\(symbol / {
      sym = field("symbol [^)]*", 7)
      if (index($0, "(side Long)")) {
        n++
        outcome = field("\\(outcome [A-Za-z_]*", 9)
        gate = field("\\(breakout_gate [A-Za-z_]*", 15)
        stage = field("\\(stage \\(Stage[0-9]", 13)
        wk = num("\\(stage \\(Stage[0-9] \\(weeks_[a-z]* [0-9]+", 0); sub(/.* /, "", wk)
        late = index($0, "(late true)") ? 1 : 0
        rs = num("\\(rs_value \\([-0-9.e]*", 11)
        vol = num("\\(volume_ratio \\([-0-9.e]*", 15)
        score = num("\\(score [-0-9]*", 7)
        grade = field("\\(grade [A-Za-z_]*", 7)
        rank = num("\\(rank [0-9]*", 6)
        walk = field("\\(walk \\(\\(result \\(?[A-Za-z_ ]*", 15)
        gsub(/[()]/, "", walk); sub(/^Skipped /, "", walk); gsub(/ /, "", walk)
        dist = num("\\(stop_distance_pct [-0-9.e]*", 19)
        trend = field("\\(rs_trend [A-Za-z_]*", 10)
        res = field("\\(resistance_quality [A-Za-z_]*", 20)
        print date, sym, outcome, gate, stage, wk, late, rs, vol, score, grade, rank, walk, dist, trend, res > rows
      }
    }
    /tickets_placed/ {
      print date, n, num("\\(tickets_placed [0-9]*", 16), num("\\(long_cash_left_pct [-0-9.e]*", 20), num("\\(long_resting_reserved_pct [-0-9.e]*", 27) > weeks
    }'
  echo "$seed $(wc -l < "$out/rows-$seed.tsv") rows, $(wc -l < "$out/weeks-$seed.tsv") weeks"
done
