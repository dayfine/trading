#!/bin/sh
# One row per planted stock and Friday from the start to before half-way: what the log says happened, and the entry level
# and stop search re-derived from the rebuilt bars whether or not the stock got that far (same formulas as
# stop_rederive.sh). Usage: stock_weeks.sh <flat-dir> [seed ...]    writes <flat-dir>/sw-<seed>.tsv
# Columns: 1 seed 2 symbol 3 kind 4 window 5 outcome 6 step 7 week 8 date 9 state 10 verdict 11 close/E 12 days_since_high
#          13 dip 14 signed_stop_dist 15 stage_weeks 16 late 17 volume_ratio 18 low/E 19 high90/E 20 close/eve 21 close 22 E
# state: B bearish week, . not logged, S stage gate, V volume gate, R rs, O grade/top-20, N no structural stop,
#        Z sized to zero, M cash, A volume-share cap, X not reached, P order placed
set -eu
flat=$1; shift
[ $# -gt 0 ] || set -- $(ls "$flat"/bars-*.tsv.gz | sed 's/.*bars-//; s/\.tsv.*//')
for seed in "$@"; do
  gzip -dc "$flat/bars-$seed.tsv.gz" | awk -F'\t' -v OFS='\t' -v seed="$seed" '
    BEGIN { OFMT = "%.5f"; CONVFMT = "%.6f" }
    function abs(x) { return x < 0 ? -x : x }
    function nudge(p,   f, c, k) { f = int(p / 0.5) * 0.5; c = f + 0.5; k = (abs(p - c) < abs(p - f)) ? c : f
      return (abs(p - k) <= 0.125 && p >= k) ? k - 0.125 : p }
    function flush(   s, q, j, k, d, hi, ho, lo, dip, stp, dist, v, e, w, m, wk, c) {
      s = cur; wk = 0
      for (q = 1; q <= nm; q++) { d = md[q]; if (d < st[s] || d >= ha[s]) continue
        k = ix[d]; hi = -1; ho = -1
        for (j = 0; j < 90 && k - j >= 1; j++) if (H[k - j] > hi) { hi = H[k - j]; ho = j }
        lo = ""; for (j = 0; j < ho; j++) if (lo == "" || L[k - j] < lo) lo = L[k - j]
        m = -1
        for (w = 8; w <= 51; w++) { if (k - 5 * w < 1) break; for (j = 0; j < 5 && k - 5 * w - j >= 1; j++) if (H[k - 5 * w - j] > m) m = H[k - 5 * w - j] }
        e = int(m * 1.005 * 100 + 0.5) / 100
        dip = (lo == "") ? "" : (hi - lo) / hi; stp = ""; dist = ""
        if (lo == "") v = "high_today"; else if (dip < 0.08) v = "dip_under_8"
        else { stp = nudge(lo * 0.96); dist = (e - stp) / e
          v = (dist > 0.15) ? "low_too_far_below" : (dist < -0.15) ? "low_too_far_above" : (dist <= 0) ? "above_entry" : "ok" }
        if (e <= 0) continue   # a few made-up stocks decay to a price of 0.0001, where E rounds to zero
        c = ((s, d) in r) ? r[s, d] : ((mt[q] == "Bearish") ? "B" : ".")
        print seed, s, kd[s], wn[s], oc[s], sp[s], wk, d, c, v, C[k] / e, ho, dip, dist, sg[s, d], lt[s, d], vr[s, d], (lo == "" ? "" : lo / e), hi / e, C[k] / ev[s], C[k], e
        wk++ } }
    FILENAME ~ /macro-/ { nm++; md[nm] = $1; mt[nm] = $2; next }
    FILENAME ~ /recount-/ { s = $2; kd[s] = $3; wn[s] = $4; st[s] = $5; ha[s] = $6; ev[s] = $8; oc[s] = $11; sp[s] = $13; next }
    FILENAME ~ /rows-/ { if (!($2 in st) || $1 < st[$2] || $1 >= ha[$2]) next
      c = "?"; if ($3 == "Dropped_at_breakout") c = ($4 == "Stage_setup") ? "S" : ($4 == "Breakout_volume") ? "V" : ($4 == "Rs_declining") ? "R" : "O"
      else if ($3 != "Admitted") c = "O"; else if ($13 == "No_structural_stop") c = "N"; else if ($13 == "Sized_to_zero") c = "Z"
      else if ($13 == "Insufficient_cash") c = "M"; else if ($13 == "Adv_participation_cap") c = "A"; else if ($13 == "Not_reached") c = "X"; else if ($13 == "Funded") c = "P"
      r[$2, $1] = c; sg[$2, $1] = $6; lt[$2, $1] = $7; vr[$2, $1] = $9; next }
    { if ($1 != cur) { if (cur in st) flush(); cur = $1; n = 0; split("", H); split("", L); split("", C); split("", ix) }
      if (!(cur in st)) next
      n++; H[n] = $4 + 0; L[n] = $5 + 0; C[n] = $6 + 0; ix[$2] = n }
    END { if (cur in st) flush() }' "$flat/macro-$seed.tsv" "$flat/recount-$seed.tsv" "$flat/rows-$seed.tsv" - > "$flat/sw-$seed.tsv"
done
