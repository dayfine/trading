#!/bin/sh
# Independent recount of every planted stock from the raw files (planted.csv, trades.csv, open_positions.csv,
# macro_trend.sexp, and the flattened candidate log), then a cell-by-cell comparison with capture.csv.
# Usage: recount.sh <art-dir> <flat-dir>     writes <flat-dir>/recount-<seed>.tsv, prints mismatches.
# Columns: seed symbol kind window start half end eve half_close end_close outcome entry_date step gate kept
#          log_move weeks weeks_bearish logged_weeks last_step_week
set -eu
art=$1; flat=$2
for f in "$art"/pw-*-planted.csv; do
  seed=$(basename "$f" | sed 's/pw-//; s/-planted.*//')
  tr '\n' ' ' < "$art/pw-$seed-macro_trend.sexp" | tr -s ' ' | sed 's/((date /\
((date /g' | awk '/^\(\(date /{ d=substr($0,8,10); t=$0; sub(/.*\(trend /,"",t); sub(/\).*/,"",t); print d "\t" t }' > "$flat/macro-$seed.tsv"
  awk -v seed="$seed" -v OFS='\t' '
    function ln(x) { return log(x) }
    FILENAME ~ /macro-/  { split($0, m, "\t"); nm++; md[nm] = m[1]; mt[nm] = m[2]; next }
    FILENAME ~ /trades\.csv$/ { if (FNR > 1) { split($0, a, ","); if (a[2] ~ /^(LONG|Long|long)$/) { n = ++np[a[1]]; pe[a[1], n] = a[3]; px[a[1], n] = a[4]; ppe[a[1], n] = a[6]; ppx[a[1], n] = a[7] } } next }
    FILENAME ~ /open_positions\.csv$/ { if (FNR > 1) { split($0, a, ","); if (a[2] ~ /^(LONG|Long|long)$/) { n = ++np[a[1]]; pe[a[1], n] = a[3]; px[a[1], n] = ""; ppe[a[1], n] = a[4] } } next }
    FILENAME ~ /planted\.csv$/ { if (FNR > 1) { split($0, a, ","); s = a[1]; order[++ns] = s; kind[s] = a[2]; win[s] = a[3]; st[s] = a[4]; ha[s] = a[5]; en[s] = a[6]; eve[s] = a[7]; hc[s] = a[8]; ec[s] = a[9] } next }
    # flattened rows: date symbol outcome gate stage weeks late rs vol score grade rank walk ...
    { split($0, a, "\t"); s = a[2]; if (!(s in st) || a[1] < st[s] || a[1] >= ha[s]) next
      lw[s]++
      o = a[3]; g = a[4]; w = a[13]
      if (o == "Dropped_at_breakout") { step = 3; gd = (g=="Price_floor"?0:g=="Stage_setup"?1:g=="Breakout_volume"?2:g=="Rs_declining"?3:g=="Failed_breakout"?4:5) }
      else { gd = -1
        if (o == "Dropped_at_macro") step = 2
        else if (o == "Dropped_at_sector") step = 4
        else if (o == "Dropped_at_grade") step = 5
        else if (o == "Dropped_at_top_n") step = 6
        else if (w == "Not_reached") step = 7
        else if (w == "No_structural_stop" || w == "Stop_too_wide") step = 8
        else if (w == "Funded") step = 10
        else if (w != "") step = 9
        else { print "UNKNOWN ROW " $0 > "/dev/stderr"; exit 1 } }
      v = step * 10 + (gd < 0 ? 0 : gd)
      if (!(s in best) || v >= best[s]) { if (!(s in best) || v > best[s]) { bg[s] = g } ; best[s] = v; bd[s] = a[1] }
    }
    END {
      split("not_in_log market_filter breakout_check sector grade top_n_cut not_reached stop_check cash_or_limits order_placed", nm2, " ")
      for (i = 1; i <= ns; i++) { s = order[i]
        held = ""; bought = ""; kept = 0
        for (k = 1; k <= np[s]; k++) { e = pe[s, k]; x = px[s, k]
          if (e < st[s] && (x == "" || x >= st[s]) && (held == "" || e < held)) held = e
          if (e >= st[s] && e < ha[s] && (bought == "" || e < bought)) bought = e
          if (e >= st[s] && e <= en[s]) kept += ln(((x != "" && x <= en[s]) ? ppx[s, k] : ec[s]) / ppe[s, k]) }
        lm = ln(ec[s] / eve[s]); wk = 0; wb = 0
        for (j = 1; j <= nm; j++) if (md[j] >= st[s] && md[j] < ha[s]) { wk++; if (mt[j] == "Bearish") wb++ }
        step = ""; gate = ""; ks = ""; d = ""
        if (held != "") { o = "held"; d = held }
        else if (bought != "") { o = "caught"; d = bought; if (lm > 0) ks = sprintf("%.6f", kept / lm) }
        else { o = "missed"; ks = "0.000000"
          if (s in best) { q = int(best[s] / 10); step = nm2[q]; if (q == 3) gate = tolower(bg[s]) } else step = "not_in_log" }
        print seed, s, kind[s], win[s], st[s], ha[s], en[s], eve[s], hc[s], ec[s], o, d, step, gate, ks, sprintf("%.6f", lm), wk, wb, lw[s] + 0, bd[s]
      }
    }' "$flat/macro-$seed.tsv" "$art/pw-$seed-trades.csv" "$art/pw-$seed-open_positions.csv" "$art/pw-$seed-planted.csv" "$flat/rows-$seed.tsv" > "$flat/recount-$seed.tsv"
done
cat "$flat"/recount-*.tsv | awk -F'\t' '{print $1 "|" $2}' | wc -l
awk -v OFS=, '
  FILENAME ~ /capture\.csv$/ { if (FNR == 1) next; n = split($0, a, ","); m = a[1]; gsub(/[^0-9]/, "", m)
    cap[m, a[2]] = a[5] "," a[6] "," a[7] "," a[8] "," a[9] "," a[11] "," a[12] "," a[13]; ck[m, a[2]] = a[10]; if (a[12] + 0 < a[13] + 0) bad++; total++; next }
  { split($0, a, "\t"); r = (a[11]=="caught") "," (a[11]=="held") "," a[12] "," a[13] "," a[14] "," a[16] "," a[17] "," a[18]; seen++
    c = cap[a[1], a[2]]; split(c, cc, ","); split(r, rr, ","); ok = 1
    for (i = 1; i <= 8; i++) if (i == 6 ? (cc[i] - rr[i] > 2e-6 || rr[i] - cc[i] > 2e-6) : cc[i] != rr[i]) ok = 0
    k = ck[a[1], a[2]]; if ((k == "") != (a[15] == "") || k - a[15] > 2e-6 || a[15] - k > 2e-6) ok = 0
    if (!ok) { mis++; if (mis <= 10) print "MISMATCH " a[1], a[2], "capture=" c "," k, "mine=" r "," a[15] } }
  END { print "capture rows", total, "recounted", seen, "mismatched", mis + 0, "rows with weeks < weeks_bearish", bad + 0 }' "$art"/pw-*-capture.csv "$flat"/recount-*.tsv
