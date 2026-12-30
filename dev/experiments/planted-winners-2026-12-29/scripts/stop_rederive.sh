#!/bin/sh
# Re-derive the entry level and the structural-stop search from the rebuilt bars, for every candidate row that reached
# the stop check, next to what the audits recorded. Follows support_floor.ml (90 daily bars, highest high, latest day on
# ties, lowest low after it, 8 % minimum dip), floor_stop.ml (4 % under the low, 0.125 round-number nudge), and the 15 %
# limit in entry_audit_helpers.ml. E follows stock_analysis_scans.ml (highest weekly high 8..51 weeks back) x 1.005.
# Usage: stop_rederive.sh <flat-dir> [seed ...]      writes <flat-dir>/stops-<seed>.tsv
# Columns: seed symbol date walk audit_E my_E close high90 days_since_high low_after days_since_low dip my_stop
#          my_signed_dist verdict audit_dist audit_stop
# verdict: ok | high_today | dip_under_8 | low_too_far_below | low_too_far_above | above_entry
set -eu
flat=$1; shift
[ $# -gt 0 ] || set -- $(ls "$flat"/bars-*.tsv.gz | sed 's/.*bars-//; s/\.tsv.*//')
for seed in "$@"; do
  gzip -dc "$flat/bars-$seed.tsv.gz" | awk -F'\t' -v OFS='\t' -v seed="$seed" '
    BEGIN { OFMT = "%.6f"; CONVFMT = "%.6f" }
    function abs(x) { return x < 0 ? -x : x }
    function nudge(p,   f, c, k) { f = int(p / 0.5) * 0.5; c = f + 0.5; k = (abs(p - c) < abs(p - f)) ? c : f
      return (abs(p - k) <= 0.125 && p >= k) ? k - 0.125 : p }
    function flush(   i, j, k, d, r, hi, ho, lo, lof, dip, stp, dist, v, e, w, m, a) {
      for (i = 1; i <= nd[cur]; i++) { d = dd[cur, i]; k = ix[d]; if (k == "") continue
        hi = -1; ho = -1
        for (j = 0; j < 90 && k - j >= 1; j++) if (H[k - j] > hi) { hi = H[k - j]; ho = j }
        lo = ""; lof = ""
        for (j = 0; j < ho; j++) if (lo == "" || L[k - j] < lo) { lo = L[k - j]; lof = j }
        # weekly highs: week w back ends on day k - 5w (every weekday has a bar)
        m = -1
        for (w = 8; w <= 51; w++) { if (k - 5 * w < 1) break; for (j = 0; j < 5 && k - 5 * w - j >= 1; j++) if (H[k - 5 * w - j] > m) m = H[k - 5 * w - j] }
        e = int(m * 1.005 * 100 + 0.5) / 100
        a = (de[cur, i] != "") ? de[cur, i] : e
        dip = (lo == "") ? "" : (hi - lo) / hi; stp = ""; dist = ""
        if (lo == "") v = "high_today"
        else if (dip < 0.08) v = "dip_under_8"
        else { stp = nudge(lo * 0.96); dist = (a - stp) / a
          v = (dist > 0.15) ? "low_too_far_below" : (dist < -0.15) ? "low_too_far_above" : (dist <= 0) ? "above_entry" : "ok" }
        print seed, cur, d, dw[cur, i], de[cur, i], e, C[k], hi, ho, lo, lof, dip, stp, dist, v, ds[cur, i], dt[cur, i] }
      split("", H); split("", L); split("", C); split("", ix); n = 0 }
    FILENAME ~ /refused-/ { E[$2, $1] = $3; next }
    FILENAME ~ /orders-/ { E[$1, $2] = $9; T[$1, $2] = $12; next }
    FILENAME ~ /rows-/ { if ($3 == "Admitted" && $13 != "Not_reached") { i = ++nd[$2]; dd[$2, i] = $1; dw[$2, i] = $13; ds[$2, i] = $14; de[$2, i] = E[$2, $1]; dt[$2, i] = T[$2, $1] } next }
    { if ($1 != cur) { if (cur in nd) flush(); cur = $1; n = 0; split("", H); split("", L); split("", C); split("", ix) }
      if (!(cur in nd)) next
      n++; H[n] = $4 + 0; L[n] = $5 + 0; C[n] = $6 + 0; ix[$2] = n }
    END { if (cur in nd) flush() }' "$flat/refused-$seed.tsv" "$flat/orders-$seed.tsv" "$flat/rows-$seed.tsv" - > "$flat/stops-$seed.tsv"
done
