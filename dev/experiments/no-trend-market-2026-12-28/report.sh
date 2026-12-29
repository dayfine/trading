#!/bin/sh
# report.sh -- the plan's "also reported, not decisive" numbers, from run.sh's artifacts.
#
# usage: sh report.sh <table.csv>       (art/ must sit beside the table)
#
# Per arm: the gain of the markets as a spread, the gain per trade (exit fill / entry fill - 1, commission excluded), and
# where fills sit in that day's bar, entries and stop exits apart. A mean's z uses the spread of the per-market means,
# since trades of one market share its moves. A kind fill shows as entries below, or stop exits above, the day's open
# and middle (position has no useful z: its z is against 0). Position is (fill - low) / (high - low): 0 is the day's low, 1 its high.
set -eu
[ $# -eq 1 ] && [ -s "$1" ] || { echo "usage: report.sh <table.csv>, a table run.sh wrote" >&2; exit 2; }
TABLE=$1; ART=$(dirname "$TABLE")/art

echo "== spread of the 10-year gain across markets, %"
echo "arm n min p10 median p90 max sd"
for arm in nt tr; do
  awk -F, -v arm=$arm 'NR > 1 && $2 == arm { print 100 * $10 }' "$TABLE" | LC_ALL=C sort -g | awk -v arm=$arm '
    function q(p,  h, k) { h = 1 + (NR - 1) * p; k = int(h); return k >= NR ? v[NR] : v[k] + (h - k) * (v[k + 1] - v[k]) }
    { v[NR] = $1; s += $1; ss += $1 * $1 }
    END { if (NR > 1) printf "%s %d %+.1f %+.1f %+.1f %+.1f %+.1f %.1f\n", arm, NR, v[1], q(.1), q(.5), q(.9), v[NR],
      sqrt((ss - s * s / NR) / (NR - 1)) }'
done

# Input lines: <arm> <market> <measure> <value>. One row per arm and measure.
means() {
  echo "arm measure count mean z_over_markets"
  awk '{ k = $1 " " $3; n[k]++; s[k] += $4; c = k SUBSEP $2; mn[c]++; ms[c] += $4 }
    END { for (c in mn) { split(c, p, SUBSEP); m = ms[c] / mn[c]; g[p[1]]++; a[p[1]] += m; b[p[1]] += m * m }
      for (k in n) { v = g[k] > 1 ? (b[k] - a[k] ^ 2 / g[k]) / (g[k] - 1) / g[k] : 0
        printf "%s %d %+.4f %s\n", k, n[k], s[k] / n[k], (v > 0 ? sprintf("%+.2f", a[k] / g[k] / sqrt(v)) : "-") } }' | LC_ALL=C sort
}

echo "== gain per closed trade, %"
for f in "$ART"/*-trades.csv; do
  tag=$(basename "$f" -trades.csv)
  awk -F, -v tag="$tag" 'NR == 1 { for (i = 1; i <= NF; i++) c[$i] = i; next }
    { if ($c["side"] != "LONG") { print tag ": a short trade, not handled" > "/dev/stderr"; exit 1 }
      print substr(tag, 1, 2), tag, "gain_pct", 100 * ($c["exit_price"] / $c["entry_price"] - 1) }' "$f"
done | means

echo "== fills against that day's bar (vs_* in %)"
for f in "$ART"/*-fills.csv; do
  awk -F, '$2 == "symbol" || $6 == "" { next }
    $3 == "entry" || $11 == "stop_loss" {
      leg = $3 == "entry" ? "entry" : "stop_exit"; a = substr($1, 1, 2) " " $1 " " leg
      print a "_vs_open", 100 * log($5 / $6); print a "_vs_middle", 100 * log($5 / (($7 + $8) / 2))
      print a "_vs_close", 100 * log($5 / $9)
      if ($7 > $8) print a "_position", ($5 - $8) / ($7 - $8)
      print a "_outside_by_over_a_cent", ($5 > $7 + 0.0101 || $5 < $8 - 0.0101) }' "$f"
done | means
