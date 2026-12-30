#!/bin/sh
# Re-derives the weekly stage of every stock (30-week weighted average, stage.ml) from the rebuilt bars, starting on
# 2012-01-06, the first Friday of the simulator's warm-up. Writes stage-<seed>.tsv:
#   1 symbol 2 date 3 stage 4 weeks 5 late 6 ma 7 slope_pct 8 close 9 highest_high_52_lagged_8 (E before the 0.5 %)
# and prints how often it agrees with the stage, weeks and late flag the run logged.
# Usage: stage_rederive.sh <flat-dir> [seeds...]
set -eu
flat=$1; shift
[ $# -gt 0 ] || set -- $(cd "$flat" && ls rows-*.tsv | sed 's/[^0-9]//g')
for s in "$@"; do
  gzip -dc "$flat/bars-$s.tsv.gz" | awk -F'\t' -v OFS='\t' '
    function jd(d,  y, m, dd, a) { y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3; return dd + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
    function reset() { n = 0; st = 0; wk = 0; hh = 0; delete c; delete ma }
    function week_end(date,  j, sum, w, cur, lb, slope, dir, above, exam, below, late, o, m, os, ns, e) {
      n++; c[n] = close_; hi[n] = hh; hh = 0
      if (n >= 30) { sum = 0; for (j = 0; j < 30; j++) sum += (j + 1) * c[n - 29 + j]; ma[n] = sum / 465 }
      if (date < "2012-01-06") return
      if (!(n in ma)) { st = 1; wk = 0; emit(date, 0, 0, 0); return }
      cur = ma[n]; lb = ((n - 4) in ma) ? ma[n - 4] : ma[30]; slope = (lb == 0) ? 0 : (cur - lb) / (lb < 0 ? -lb : lb)
      dir = (slope > 0.005) ? 1 : (slope < -0.005) ? -1 : 0
      above = 0; exam = 0; for (j = 0; j < 6; j++) { if (!((n - j) in ma)) break; exam++; if (c[n - j] > ma[n - j]) above++ }
      below = exam - above; late = 0
      if (((n - 7) in ma) && ((n - 3) in ma)) { o = ma[n - 7]; m = ma[n - 3]; os = (o == 0) ? 0 : (m - o) / o; ns = (m == 0) ? 0 : (cur - m) / m; if (os > 0 && ns < os * 0.5) late = 1 }
      if (dir == 1 && above > below) { wk = (st == 2) ? wk + 1 : 1; st = 2 }
      else if (dir == -1 && below > above) { wk = (st == 4) ? wk + 1 : 1; st = 4 }
      else if (dir == 0 && st != 0) { if (st == 1 || st == 4) st = 1; else st = 3; wk++ }
      else if (st == 0) { wk = 0; if (dir == 1) st = (6 - above <= 1) ? 2 : 1; else if (dir == -1) st = (above <= 1) ? 4 : 3; else st = 1; late = 0 }
      else wk++
      if (st == 2 && !(dir == 1 && above > below)) late = lastlate
      lastlate = late
      emit(date, late, cur, slope) }
    function emit(date, late, cur, slope,  j, e) { e = 0; for (j = 8; j <= 51; j++) if ((n - j) in hi && hi[n - j] > e) e = hi[n - j]; print sym, date, st, wk, late, cur, slope, close_, e }
    { if ($1 != sym) { reset(); sym = $1 } ; close_ = $6 + 0; if ($4 + 0 > hh) hh = $4 + 0; if (jd($2) % 7 == 4) week_end($2) }
  ' > "$flat/stage-$s.tsv"
  awk -F'\t' -v s="$s" 'NR == FNR { k = $2 SUBSEP $1; a[k] = $3; b[k] = $4; l[k] = $5; next }
    $1 != "GSPC.INDX" { k = $1 SUBSEP $2; if (!(k in a)) { miss++; next } n++; if (a[k] == $5) x++; if (a[k] == $5 && b[k] == $6) y++; if (a[k] == $5 && b[k] == $6 && ($5 != 2 || l[k] == $7)) z++ }
    END { printf "seed %s: logged rows %d, stage equal %d, stage+weeks equal %d, +late equal %d, not derived %d\n", s, n, x, y, z, miss }' "$flat/stage-$s.tsv" "$flat/rows-$s.tsv"
done
