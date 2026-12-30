#!/bin/sh
# Where real big winners are lost, gate by gate. Read from the one real candidate log on disk: cell sa-E0-k0 of the
# 12-07 scoring-axes wave (one seed, the record settings and yearly top-3000 lists of that date, NOT the current
# baseline). No backtest is run. The log, the reference list of 6,144 real big winners and the trades are private
# (trading-results); only counts are printed.
# This is an access count: it says at which step each winner stopped. It says nothing about how the refused stocks as a
# whole did afterwards, which is what a real check has to measure.
# Needs episodes.tsv from real_baseline.sh in the work folder.
# Usage: real_ladder.sh <trading-results> <yearly-lists-dir> <work-dir>
set -eu
tr=$1; comp=$2; work=$3; AWK=${AWK:-awk}; export LC_ALL=C
D=$tr/dev/experiments/scoring-axes-2026-12-07/results/k0; P=sa-E0-k0-s0

# winners on the yearly list in force at the breakout week (list of year Y runs from 31 May of Y)
for y in $($AWK 'BEGIN { for (y = 1999; y <= 2025; y++) print y }'); do
  tr '()' '\n\n' < "$comp/top-3000-$y.sexp" | $AWK -v y="$y" '$1 == "symbol" { print y "\t" $2 }'; done > "$work/yearly.tsv"
$AWK -F'\t' -v OFS='\t' 'FNR == NR { on[$1, $2] = 1; next } { y = substr($2, 1, 4) + 0; if (substr($2, 6) < "05-31") y--; if ($2 < "2000-01-01") next; print $1, $2, $3, $4, (((y, $1) in on) ? 1 : 0) }' "$work/yearly.tsv" "$work/episodes.tsv" > "$work/e0-episodes.tsv"

# one pass over the log: rows of the reference symbols, and counts over all long rows
if [ ! -s "$work/e0-rows.tsv" ]; then
cat "$D/$P-candidates.sexp.gz.part-aa" "$D/$P-candidates.sexp.gz.part-ab" | gzip -dc | $AWK -v OFS='\t' -v rows="$work/e0-rows.tsv" -v pop="$work/e0-population.tsv" '
  function word(re, skip,   s) { if (match(rec, re)) { s = substr(rec, RSTART + skip, RLENGTH - skip); gsub(/[()]/, "", s); return s } return "" }
  function flush(   out, gate, st, wk, vol, rs, w, sh, v) {
    if (rec == "") return
    if (index(rec, "(side Long)")) {
      out = word("[(]outcome [A-Za-z_]*", 9); gate = word("[(]breakout_gate [A-Za-z_]*", 15); st = word("[(]stage [(]Stage[0-9]", 8)
      wk = ""; if (match(rec, /[(]stage [(]Stage[0-9] [(]weeks_[a-z_]* [0-9]+/)) { wk = substr(rec, RSTART, RLENGTH); sub(/.* /, "", wk) }
      vol = word("[(]volume_ratio [(][-0-9.e]*", 14); rs = word("[(]rs_trend [A-Za-z_]*", 10)
      w = word("[(]walk [(][(]result [(]*[A-Za-z_ ]*", 15); sub(/^Skipped /, "", w); gsub(/ /, "", w)
      sh = word("[(]shadow [(]*[A-Za-z_ ]*", 8); sub(/^Skipped /, "", sh); gsub(/ /, "", sh)
      v = (vol + 0 >= 1.5 && rs != "Negative_declining") ? 1 : 0
      N[out, gate, (gate == "Stage_setup") ? st (st == "Stage2" ? (wk + 0 > 4 ? " over 4 weeks" : " up to 4 weeks") : "") : "", (out == "Dropped_at_top_n") ? sh : w, (gate == "Stage_setup") ? v : ""]++
      if (sym in want) print date, sym, out, gate, st, wk, vol, rs, w, sh > rows }
    rec = "" }
  BEGIN { while ((getline l < "'"$work"'/e0-episodes.tsv") > 0) { split(l, a, "\t"); want[a[1]] = 1 } }
  /[(][(]date [0-9]/ { flush(); match($0, /[(]date [-0-9]*/); date = substr($0, RSTART + 6, RLENGTH - 6) }
  /[(][(]symbol / { flush(); match($0, /[(]symbol [^)]*/); sym = substr($0, RSTART + 8, RLENGTH - 8); on = 1 }
  /[(]tickets_placed/ { flush(); on = 0 }
  on { sub(/^ +/, ""); if ($0 != "") rec = rec " " $0 }
  END { flush(); for (k in N) { split(k, q, SUBSEP); print q[1], q[2], q[3], q[4], q[5], N[k] > pop } }'
fi
echo "rows of reference symbols in the log: $(wc -l < "$work/e0-rows.tsv" | tr -d ' ')"
$AWK -F'\t' '{ n += $6; o[$1] += $6; if ($2 != "") g[$2] += $6; if ($1 == "Dropped_at_top_n") { c += $6; s[$4] += $6 } if ($1 == "Admitted") { a += $6; w[$4] += $6 } if ($3 == "Stage2 over 4 weeks") { t += $6; if ($5 == 1) tv += $6 } }
  END { printf "all long rows in the log: %d\n", n; for (k in o) printf "  %-22s %9d %5.1f%%\n", k, o[k], 100 * o[k] / n; for (k in g) printf "  gate %-20s %9d\n", k, g[k]
    printf "cut at the top 20: %d, of which the log says the stop check would have refused %.1f%% and passed %.1f%%\n", c, 100 * s["No_structural_stop"] / c, 100 * s["Buyable"] / c
    printf "admitted: %d;", a; for (k in w) printf " %s %d (%.1f%%);", k, w[k], 100 * w[k] / a
    printf "\nStage 2 over 4 weeks old and refused at the stage gate: %d rows, volume and relative strength fine in %.1f%%\n", t, 100 * tv / t }' "$work/e0-population.tsv"

# the ladder: one class per open Friday from the breakout week on; the furthest one is the winner's class
tr '()' '\n\n' < "$D/$P-macro_trend.sexp" | $AWK '$1 == "date" { d = $2 } $1 == "trend" { print d "\t" $2 }' > "$work/e0-macro.tsv"
ladder() { # $1 = weeks to look at (8) or "peak"
$AWK -F'\t' -v span="$1" '
  function jd(s,   y, m, d, a) { y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3
    return d + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
  function cls(o, g, st, wk, vol, rs, w, sh) {
    if (o == "Dropped_at_breakout") return (g == "Stage_setup") ? (st == "Stage2" ? 4 : 2) : (g == "Breakout_volume") ? 5 : (g == "Rs_declining") ? 6 : 7
    if (o == "Dropped_at_grade" || o == "Dropped_at_rs") return 7
    if (o == "Dropped_at_top_n") return 8
    if (w == "Funded") return 11; if (w == "No_structural_stop" || w == "Sized_to_zero") return 10; return 9 }
  FILENAME ~ /e0-macro/ { j = jd($1); bear[j] = ($2 == "Bearish"); wk[j] = 1; next }
  FILENAME ~ /entries.tsv/ { if (FNR > 1 && $4 == "placed" && $5 == "Long") { pd[$1] = jd($3); ps[$1] = $2 } next }
  FILENAME ~ /trades.csv/ { split($0, a, ","); if (FNR > 1 && a[2] == "LONG") { nh[a[1]]++; hs[a[1], nh[a[1]]] = jd(a[3]); he[a[1], nh[a[1]]] = jd(a[4]); fill[a[20]] = jd(a[3]) } next }
  FILENAME ~ /e0-rows/ { k = $2 SUBSEP jd($1); c[k] = cls($3, $4, $5, $6, $7, $8, $9, $10); sh[k] = $10; w9[k] = $9; old[k] = ($4 == "Stage_setup" && $5 == "Stage2" && $6 + 0 > 4) ? (($7 + 0 >= 1.5 && $8 != "Negative_declining") ? 2 : 1) : 0; next }
  { if (!built) { built = 1; for (p in pd) { s = ps[p]; nw[s]++; ws[s, nw[s]] = pd[p]; we[s, nw[s]] = (p in fill) ? fill[p] : pd[p] + 364 } }
    if ($5 != 1) next; tot++; s = $1; b = $3; e = (span == "peak") ? $4 : b + 49; best = 0; buy = 0; ref = 0; sawold = 0; oldok = 0; open = 0
    for (d = b; d <= e; d++) { if (!(d in wk)) continue
      if (bear[d]) { if (best < 1) best = 1; continue } open++
      k = s SUBSEP d; x = 0
      if (k in c) { x = c[k]; if (x == 8) { T8++; if (sh[k] == "Buyable") { buy = 1; B8++ } else if (sh[k] == "No_structural_stop") { ref = 1; N8++ } } if (x == 10 || x == 11 || x == 9) { T10++; if (x == 10) N10++; if (x == 11) F10++ } if (old[k]) { sawold = 1; Or++; if (old[k] == 2) { oldok = 1; Ov++ } } }
      else { x = 3; for (i = 1; i <= nh[s]; i++) if (hs[s, i] <= d && d <= he[s, i]) x = 12; if (x == 3) for (i = 1; i <= nw[s]; i++) if (ws[s, i] < d && d < we[s, i]) x = 12 }
      R[x]++; RW++; if (x > best) best = x }
    M[best]++; if (best == 8) { if (buy) M8b++; else M8n++ } if (oldok) Sok++; if (oldok && best == 4) Sok4++; if (sawold) Sold++ }
  END { split("market bearish throughout|only Stage 4 (or bearish)|not on the log: Stage 1 or 3, or a weak sector|Stage 2 over four weeks old, not at new high ground|volume under 1.5 times|relative strength falling|grade or another entry gate|lost in the cut to the top 20|not reached or no cash|refused for the stop|order placed|held or order waiting", nm, "|")
    printf "%d winners on the yearly list, %s\n", tot, (span == "peak") ? "breakout week to the peak" : "first eight weeks"
    printf "  %-55s %8s %7s   %s\n", "furthest step reached", "winners", "", "share of open stock-weeks spent there"
    for (i = 1; i <= 12; i++) printf "  %-55s %8d %6.1f%%   %6.1f%%\n", nm[i], M[i], 100 * M[i] / tot, 100 * R[i] / RW
    printf "  of the %d lost in the cut: %d (%.1f%%) had at least one week in which the log says the stop check would have passed them\n", M[8], M8b, 100 * M8b / M[8]
    printf "  weeks in the cut: %d, stop check would have refused %.1f%%, passed %.1f%%\n", T8, 100 * N8 / T8, 100 * B8 / T8
    printf "  weeks that reached the entry walk: %d, refused for the stop %.1f%%, ordered %.1f%%\n", T10, 100 * N10 / T10, 100 * F10 / T10
    printf "  weeks refused for age: %d, volume and relative strength fine in %.1f%%; winners with at least one such fine week %d (%.1f%%), of whom %d got no further than the stage gate\n", Or, 100 * Ov / Or, Sok, 100 * Sok / tot, Sok4 }' "$work/e0-macro.tsv" "$D/$P-entries.tsv" "$D/$P-trades.csv" "$work/e0-rows.tsv" "$work/e0-episodes.tsv"; }
echo; ladder 8; echo; ladder peak
