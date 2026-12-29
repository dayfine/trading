#!/bin/sh
# decompose.sh -- explains the no-trend markets' mean gain. Written AFTER the result was read: it decides nothing.
#
# usage: sh decompose.sh <table.csv>    (art/ must sit beside the table)
#
# Per market, as a share of starting capital:
#   closed      profit of closed trades
#   open        the rest of the gain: positions still held on the last day
#   stop_cost   what stop exits gave up against a fill at the stop level, or at the open when the day opened below it
#   entry_cost  what entries paid above that day's close. In a fair game the close is on average the price of a fair fill
# Prints each mean with its standard error over markets and a 95 % bootstrap interval (10,000 resamples, fixed seed),
# then the capital in closed trades, the share of Bearish weeks and the pooled self-checks.
set -eu
[ $# -eq 1 ] && [ -s "$1" ] || { echo "usage: decompose.sh <table.csv>, a table run.sh wrote" >&2; exit 2; }
TABLE=$1; ART=$(dirname "$TABLE")/art; TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
for f in "$ART"/nt-*-trades.csv; do
  tag=$(basename "$f" -trades.csv)
  awk -F, -v tag="$tag" '
    FNR == 1 { file++ }
    file == 1 { if ($1 == tag) { start = $5; gain = $10 }; next }
    file == 2 { if ($3 == "exit") open[$2, $4] = $6
      if ($3 == "entry" && $9 != "") entry += ($5 - $9) * $10; next }
    FNR == 1 { for (i = 1; i <= NF; i++) c[$i] = i; next }
    { closed += $c["pnl_dollars"]; held += $c["entry_price"] * $c["quantity"] * $c["days_held"]
      o = open[$1, $c["exit_date"]]
      if ($c["exit_trigger"] == "stop_loss" && o != "") {
        s = $c["exit_stop"]; fair = o < s ? o : s
        cost += (fair - $c["exit_price"]) * $c["quantity"]; n++; pct += 100 * ($c["exit_price"] / fair - 1) } }
    END { printf "%.6f %.6f %.6f %.6f %d %.6f %.6f\n", gain, closed / start, cost / start, entry / start, n, pct, held / start / 3651 }' \
    "$TABLE" "$ART/$tag-fills.csv" "$f"
done > "$TMP"
echo "part mean se lo95 hi95"
for part in 'gain $1' 'closed $2' 'open $1-$2' 'stop_cost $3' 'entry_cost $4' 'gain_without_stop_cost $1+$3' 'gain_without_both_costs $1+$3+$4'; do
  awk "{ print ${part#* } }" "$TMP" | awk -v name="${part%% *}" '
    { x[NR] = $1; s += $1; q += $1 * $1 }
    END { srand(20261228); m = s / NR; printf "%s %+.4f %.4f\n", name, m, sqrt((q / NR - m * m) / (NR - 1))
      for (b = 0; b < 10000; b++) { t = 0; for (i = 0; i < NR; i++) t += x[int(rand() * NR) + 1]; printf "%.8f\n", t / NR } }' |
    { read -r head; LC_ALL=C sort -g | awk -v h="$head" '{ v[NR] = $1 }
      END { printf "%s %+.4f %+.4f\n", h, (v[250] + v[251]) / 2, (v[9750] + v[9751]) / 2 }'; }
done
awk '{ n += $5; p += $6; h += $7 } END { printf "stop exits: %d, mean fill against a fair one %+.3f %%\n", n, p / n
  printf "closed trades held %.1f %% of starting capital on average, at cost\n", 100 * h / NR }' "$TMP"
for f in "$ART"/nt-*-macro_trend.sexp; do
  awk '{ while (match($0, /\(trend [A-Za-z]+\)/)) { n++; if (substr($0, RSTART + 7, 7) == "Bearish") b++; $0 = substr($0, RSTART + RLENGTH) } }
    END { print 100 * b / n }' "$f"
done | LC_ALL=C sort -g | awk '{ v[NR] = $1 }
  END { printf "Bearish weeks per market: min %.1f median %.1f max %.1f %%\n", v[1], (v[int((NR + 1) / 2)] + v[int(NR / 2) + 1]) / 2, v[NR] }'
for m in "weekly autocorrelation" "gain per stop filled at its trigger"; do
  awk -v m="$m" 'index($0, m) { for (i = 1; i < NF; i++) { if ($i == "value") v += $(i + 1); if ($i == "se") s += $(i + 1) ^ 2 }; n++ }
    END { printf "self-check, mean of %d markets: %s %+.6f, z %+.2f\n", n, m, v / n, v / sqrt(s) }' "$ART"/nt-*-selfcheck.txt
done
