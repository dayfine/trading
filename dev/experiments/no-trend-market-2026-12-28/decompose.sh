#!/bin/sh
# decompose.sh -- splits the no-trend markets' mean gain into parts. Written AFTER the result was read: it explains the
# number and decides nothing.
#
# usage: sh decompose.sh <table.csv>    (art/ must sit beside the table)
#
# Per market, as a share of starting capital: closed = profit of closed trades; open = the rest of the gain (positions
# still held on the last day); stop_cost = what stop exits gave up against a fill at the stop level, or at the open when
# the day opened below it. Prints the mean and its standard error over markets.
set -eu
[ $# -eq 1 ] && [ -s "$1" ] || { echo "usage: decompose.sh <table.csv>, a table run.sh wrote" >&2; exit 2; }
TABLE=$1; ART=$(dirname "$TABLE")/art
for f in "$ART"/nt-*-trades.csv; do
  tag=$(basename "$f" -trades.csv)
  awk -F, -v tag="$tag" '
    FNR == 1 { file++ }
    file == 1 { if ($1 == tag) { start = $5; gain = $10 }; next }
    file == 2 { if ($3 == "exit") open[$2, $4] = $6; next }
    FNR == 1 { for (i = 1; i <= NF; i++) c[$i] = i; next }
    { closed += $c["pnl_dollars"]
      o = open[$1, $c["exit_date"]]
      if ($c["exit_trigger"] == "stop_loss" && o != "") {
        s = $c["exit_stop"]; fair = o < s ? o : s
        cost += (fair - $c["exit_price"]) * $c["quantity"]; n++; pct += 100 * ($c["exit_price"] / fair - 1) } }
    END { printf "%.6f %.6f %.6f %d %.6f\n", gain, closed / start, cost / start, n, pct }' \
    "$TABLE" "$ART/$tag-fills.csv" "$f"
done | awk '
  function add(k, x) { s[k] += x; q[k] += x * x }
  function show(k) { m = s[k] / NR; printf "%-24s %+.4f  se %.4f\n", k, m, sqrt((q[k] / NR - m * m) / (NR - 1)) }
  { add("gain", $1); add("closed", $2); add("open", $1 - $2); add("stop_cost", $3); add("gain_plus_stop_cost", $1 + $3)
    n += $4; p += $5 }
  END { show("gain"); show("closed"); show("open"); show("stop_cost"); show("gain_plus_stop_cost")
    printf "stop exits: %d, mean fill against a fair one %+.3f %%\n", n, p / n }'
