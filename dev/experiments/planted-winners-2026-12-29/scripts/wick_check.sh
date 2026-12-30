#!/bin/sh
# How much of the stop-check refusals comes from the way the generator draws daily highs and lows?
# Part 1 reruns the validated stop search (stop_rederive.sh) on the same stock-weeks that reached the stop check, with the
# day's wicks (the part of the high-low range outside the open and close) redrawn: none, as generated, 1.5 and 2 times as
# long. The entry level is recomputed from the redrawn highs too. The set of stock-weeks is held fixed, so this is not a
# rerun of the strategy. Part 2 compares the size of the generated daily range with real bars: over the 90 daily bars before
# each purchase, the average log(high/low) divided by the standard deviation of the daily log close change.
# Usage: wick_check.sh <flat-dir> <work-dir> <trading-results> <data-dir> <seed ...>
set -eu
flat=$1; work=$2; tr=$3; data=$4; shift 4; export LC_ALL=C
one() { seed=$1
  gzip -dc "$flat/bars-$seed.tsv.gz" | awk -F'\t' -v OFS='\t' -v seed="$seed" '
    function abs(x) { return x < 0 ? -x : x }
    function nudge(p,   f, c, k) { f = int(p / 0.5) * 0.5; c = f + 0.5; k = (abs(p - c) < abs(p - f)) ? c : f
      return (abs(p - k) <= 0.125 && p >= k) ? k - 0.125 : p }
    function verdict(k, v,   j, hi, ho, lo, dip, w, m, e, stp, dist) {
      hi = -1; ho = -1; for (j = 0; j < 90 && k - j >= 1; j++) if (H[v, k - j] > hi) { hi = H[v, k - j]; ho = j }
      lo = ""; for (j = 0; j < ho; j++) if (lo == "" || L[v, k - j] < lo) lo = L[v, k - j]
      if (lo == "") return "high_today"; dip = (hi - lo) / hi; if (dip < 0.08) return "dip_under_8"
      m = -1; for (w = 8; w <= 51; w++) { if (k - 5 * w < 1) break; for (j = 0; j < 5 && k - 5 * w - j >= 1; j++) if (H[v, k - 5 * w - j] > m) m = H[v, k - 5 * w - j] }
      e = int(m * 1.005 * 100 + 0.5) / 100; stp = nudge(lo * 0.96); dist = (e - stp) / e
      return (dist > 0.15) ? "too_far_below" : (dist < -0.15) ? "too_far_above" : (dist <= 0) ? "at_or_above_entry" : "ok" }
    function flush(   i, k, v) { for (i = 1; i <= nd[cur]; i++) { k = ix[dd[cur, i]]; if (k == "") continue; for (v = 0; v <= 4; v++) print seed, cur, dd[cur, i], G[cur, dd[cur, i]], v, verdict(k, v), old[cur, i] }
      split("", H); split("", L); split("", ix); n = 0 }
    FILENAME ~ /sw-/ { if ($7 >= 0 && $7 <= 7) G[$2, $8] = ($3 ~ /^textbook/) ? "textbook, weeks 0-7" : ($3 ~ /^plain/) ? "plain, weeks 0-7" : "ordinary"; next }
    FILENAME ~ /stops-/ { i = ++nd[$2]; dd[$2, i] = $3; old[$2, i] = $15; if (!(($2, $3) in G)) G[$2, $3] = "rest"; next }
    { if ($1 != cur) { if (cur in nd) flush(); cur = $1; n = 0; split("", H); split("", L); split("", ix) } if (!(cur in nd)) next
      n++; o = $3 + 0; h = $4 + 0; l = $5 + 0; c = $6 + 0; t = (o > c) ? o : c; b = (o > c) ? c : o; if (h < t) h = t; if (l > b) l = b
      H[0, n] = h; L[0, n] = l; H[1, n] = c; L[1, n] = c; H[2, n] = t; L[2, n] = b; H[3, n] = t * exp(1.5 * log(h / t)); L[3, n] = b * exp(1.5 * log(l / b)); H[4, n] = t * exp(2 * log(h / t)); L[4, n] = b * exp(2 * log(l / b)); ix[$2] = n }
    END { if (cur in nd) flush() }' "$flat/sw-$seed.tsv" "$flat/stops-$seed.tsv" - > "$work/wick-$seed.tsv"; }
# a seed already computed in <work-dir> is not computed again, so the 20 markets can be done in batches
running=0; for seed in "$@"; do [ ! -s "$work/wick-$seed.tsv" ] || continue; one "$seed" & running=$((running + 1)); [ $running -lt 4 ] || { wait; running=0; }; done; wait
echo "== 1. Share of the stock-weeks at the stop check, by how the day's highs and lows are drawn (seeds: $*)"
for seed in "$@"; do cat "$work/wick-$seed.tsv"; done | awk -F'\t' '
  $5 == 0 { t++; o = $7; sub(/^low_/, "", o); if (o == "above_entry") o = "at_or_above_entry"; same += (o == $6) } { g = ($4 ~ /^textbook/) ? "textbook winners, first eight weeks" : ($4 ~ /^plain/) ? "plain winners, first eight weeks" : "all other rows"; n[g, $5]++; c[g, $5, $6]++; G[g] = 1 }
  END { printf "search on the bars as generated agrees with the earlier search on %d of %d rows\n", same, t; nm[1] = "closes only"; nm[2] = "open and close only"; nm[0] = "as generated"; nm[3] = "wicks 1.5 times as long"; nm[4] = "wicks twice as long"; split("1 2 0 3 4", ord, " ")
    for (g in G) { printf "%s (%d rows)\n", g, n[g, 0]; for (i = 1; i <= 5; i++) { v = ord[i]; printf "   %-24s usable stop %5.1f%%   high that day %5.1f%%   dip under 8%% %5.1f%%   too far below %5.1f%%   too far above %4.1f%%   at or above entry %4.1f%%\n", nm[v], 100 * c[g, v, "ok"] / n[g, v], 100 * c[g, v, "high_today"] / n[g, v], 100 * c[g, v, "dip_under_8"] / n[g, v], 100 * c[g, v, "too_far_below"] / n[g, v], 100 * c[g, v, "too_far_above"] / n[g, v], 100 * c[g, v, "at_or_above_entry"] / n[g, v] } } }'
echo; echo "== 2. Average daily range over the spread of daily changes, 90 bars before each purchase"
R=$tr/dev/experiments/live-rule-rerun-2026-12-28/results/k0/lrr-LR-k0-s0-trades.csv
awk -F, 'NR > 1 && $2 == "LONG" { print $1 "\t" $3 }' "$R" > "$work/real-buys.tsv"
cut -f1 "$work/real-buys.tsv" | sort -u | while read -r s; do f=$(printf '%s' "$s" | cut -c1); l=$(printf '%s' "$s" | tail -c 1); p="$data/$f/$l/$s/data.csv"; [ -f "$p" ] || continue
  awk -F, -v s="$s" 'FNR > 1 && $5 > 0 && $3 > 0 && $4 > 0 { print s "\t" $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 }' "$p"; done > "$work/real-bars.tsv"
ratio() { awk -F'\t' -v who="$1" 'FNR == NR { b[$1] = b[$1] " " $2; next }
  function flush(   m, a, i, k, j, s1, s2, r, x, q, w, bd) { m = split(b[cur], a, " "); for (i = 1; i <= m; i++) { k = ix[a[i]]; if (k == "" || k < 92) continue; s1 = s2 = r = w = 0; for (j = k - 90; j < k; j++) { x = log(A[j] / A[j - 1]); s1 += x; s2 += x * x; r += log(H[j] / L[j]); bd = O[j] > C[j] ? log(O[j] / C[j]) : log(C[j] / O[j]); w += log(H[j] / L[j]) - bd }
      q = sqrt(s2 / 90 - (s1 / 90) ^ 2); if (q > 0) print r / 90 / q "\t" w / 90 / q "\t" q * sqrt(252) } split("", ix); n = 0 }
  { if ($1 != cur) { if (cur in b) flush(); cur = $1; split("", ix); n = 0 } if (!(cur in b)) next; n++; O[n] = $3; H[n] = $4; L[n] = $5; C[n] = $6; A[n] = $7 == "" ? $6 : $7; if (H[n] < L[n] || L[n] <= 0 || O[n] <= 0) { H[n] = C[n]; L[n] = C[n]; O[n] = C[n] } ix[$2] = n } END { if (cur in b) flush() }' "$2" "$3" ; }
ratio real "$work/real-buys.tsv" "$work/real-bars.tsv" > "$work/ratio-real.tsv"
: > "$work/ratio-gen.tsv"; for seed in "$@"; do awk -F'\t' -v OFS='\t' -v s="$seed" '$1 == s { print $2, $4 }' "$flat/all-trades.tsv" > "$work/gen-buys.tsv"
  gzip -dc "$flat/bars-$seed.tsv.gz" | awk -F'\t' -v OFS='\t' '{ print $1, $2, $3, $4, $5, $6, "" }' > "$work/gen-bars.tsv"; ratio gen "$work/gen-buys.tsv" "$work/gen-bars.tsv" >> "$work/ratio-gen.tsv"; done
q() { sort -n | awk '{ a[NR] = $1 } END { printf "10%% %.2f, 25%% %.2f, median %.2f, 75%% %.2f, 90%% %.2f (n %d)", a[int(NR * .1) + 1], a[int(NR * .25) + 1], a[int(NR * .5) + 1], a[int(NR * .75) + 1], a[int(NR * .9) + 1], NR }'; }
for w in real gen; do printf "%s: range / daily spread %s\n" "$([ $w = real ] && echo 'real stocks bought by the current baseline (seed k0)' || echo 'generated stocks bought in the test')" "$(cut -f1 "$work/ratio-$w.tsv" | q)"; printf "   wicks only / daily spread %s\n   yearly volatility before the purchase %s\n" "$(cut -f2 "$work/ratio-$w.tsv" | q)" "$(cut -f3 "$work/ratio-$w.tsv" | q)"; done
