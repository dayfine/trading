#!/bin/sh
# read.sh -- the plan's measures from the finished cells: void checks, then rates with 95 % intervals.
#
# usage: sh read.sh <art dir> [markets expected, default 20]
#
# Every figure is one number per market, averaged over markets; the interval resamples markets 10,000 times (fixed
# random seed). A market without the denominator (no miss, no catch) is left out of that figure; `n` counts the rest.
#   catch    caught / stocks not already held at the start
#   diff     textbook catch rate - catch rate of placebo windows of the textbook lengths
#   miss     share of the group's misses whose furthest step is this one. A stock not in the log splits in three:
#            order_waiting (an order placed before the start was still open), market_filter (every week Bearish), not_in_log
#   gate     breakout_check misses by sub-reason, as a share of all the group's misses
#   kept     caught winners pooled within a market: sum of kept log gains / sum of log price changes. Caught winners whose
#            price did not rise have no kept share and are left out; they are counted on the last line.
set -eu
[ $# -ge 1 ] || { sed -n '3,15p' "$0" >&2; exit 2; }
ART=$1; WANT=${2:-20}
set -- "$ART"/pw-*.ok
[ -f "$1" ] || { echo "read.sh: no finished cell in $ART" >&2; exit 1; }
[ $# -eq "$WANT" ] || { echo "read.sh: $# finished cells, expected $WANT" >&2; exit 1; }
[ "$(cut -d' ' -f1-4 "$ART"/pw-*.ok | sort -u | wc -l)" -eq 1 ] \
  || { echo "read.sh: the cells mix builds or drifts" >&2; exit 1; }
echo "cells $# $(cut -d' ' -f1-4 "$1")"

for f in "$ART"/pw-*-macro_trend.sexp; do
  awk '{ n += gsub(/\(trend /, "&"); b += gsub(/\(trend Bearish\)/, "&") } END { printf "%.4f\n", b / n }' "$f"
done | sort -n | awk '{ a[NR] = $1 }
  END { m = NR % 2 ? a[(NR + 1) / 2] : (a[NR / 2] + a[NR / 2 + 1]) / 2
        printf "void bearish_weeks median %.3f (limit 0.400) %s\n", m, (m > 0.4 ? "VOID" : "ok") }'

awk -F, '
  FNR == 1 { m++; for (i = 1; i <= NF; i++) c[$i] = i; next }
  function add(key, num, den) { N[key, m] += num; D[key, m] += den; if (!(key in seen)) { seen[key] = 1; order[++nk] = key } }
  function miss_step(   s) {
    s = $c["furthest_step"]
    if (s != "not_in_log") return s
    if ($c["order_pending_at_start"] == 1) return "order_waiting"
    if ($c["weeks"] > 0 && $c["weeks"] == $c["weeks_bearish"]) return "market_filter"
    return s
  }
  {
    kind = $c["kind"]; caught = $c["caught"]; held = $c["held_at_start"]; move = $c["log_move"]
    text = $c["window_kind"] ~ /^textbook/
    if (kind == "placebo") g = text ? "placebo_textbook" : "placebo_plain"
    else { g = text ? "textbook" : "plain"; mult[kind] += exp(move); cnt[kind]++ }
    heldn[g] += held; tot[g]++
    if (held) next
    add("catch " g, caught, 1); if (kind != "placebo") add("catch " kind, caught, 1)
    if (caught) {
      if (kind == "placebo") next
      if ($c["kept_share"] == "") { flat++; next }
      add("kept all", $c["kept_share"] * move, move); add("kept " g, $c["kept_share"] * move, move)
      add("kept " kind, $c["kept_share"] * move, move)
    } else {
      s = miss_step(); misses[g, m]++
      add("miss " g " " s, 1, 0)
      if ($c["breakout_gate"] != "") add("gate " g " " $c["breakout_gate"], 1, 0)
    }
  }
  function value(key, i,   p) {   # the figure for market i, or "" when it has none
    if (key == "diff textbook-placebo") return N["catch textbook", i] / D["catch textbook", i] \
      - N["catch placebo_textbook", i] / D["catch placebo_textbook", i]
    if (key ~ /^(miss|gate) /) { split(key, p, " "); return misses[p[2], i] ? N[key, i] / misses[p[2], i] : "" }
    return D[key, i] ? N[key, i] / D[key, i] : ""
  }
  function sort_num(a, n,   gap, i, j, t) {
    for (gap = int(n / 2); gap > 0; gap = int(gap / 2)) for (i = gap + 1; i <= n; i++) {
      t = a[i]; for (j = i; j > gap && a[j - gap] > t; j -= gap) a[j] = a[j - gap]; a[j] = t }
  }
  function report(key,   i, v, n, s, r, b, x) {
    n = s = 0
    for (i = 1; i <= m; i++) { v = value(key, i); if (v != "") { x[++n] = v; s += v } }
    if (!n) return
    srand(20261229)
    for (r = 1; r <= 10000; r++) { b[r] = 0; for (i = 1; i <= n; i++) b[r] += x[1 + int(rand() * n)]; b[r] /= n }
    sort_num(b, 10000)
    printf "%-44s %8.4f %8.4f %8.4f %4d\n", key, s / n, b[250], b[9751], n
  }
  END {
    for (k in mult) {
      t = k ~ /3x$/ ? 3 : 8; a = mult[k] / cnt[k]
      printf "void multiple %s mean %.2f target %d %s\n", k, a, t, (k !~ /^textbook/ ? "info" : (a < t / 2 || a > 2 * t ? "VOID" : "ok"))
    }
    for (g in tot) printf "held_at_start %s %d of %d\n", g, heldn[g], tot[g]
    printf "%-44s %8s %8s %8s %4s\n", "figure", "mean", "low", "high", "n"
    order[++nk] = "diff textbook-placebo"
    for (i = 2; i <= nk; i++) { key = order[i]; for (j = i; j > 1 && order[j - 1] > key; j--) order[j] = order[j - 1]; order[j] = key }
    for (i = 1; i <= nk; i++) report(order[i])
    printf "caught winners without a kept share (price did not rise): %d\n", flat
  }' "$ART"/pw-*-capture.csv
