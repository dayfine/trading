#!/bin/sh
# How often what was worked out again from the rebuilt bars agrees with what the run itself recorded, over all 20 markets.
#   1 capture.csv against the independent recount (recount.sh), cell by cell
#   2 the stop search and the entry level (stop_rederive.sh) against the audits and the candidate log
#   3 the weekly stage and its age (stage_rederive.sh) against the candidate log
# Usage: agreement.sh <art-dir> <flat-dir>
set -eu
art=$1; flat=$2
echo "1. capture.csv against the recount"
awk -v OFS=, '
  FILENAME ~ /capture\.csv$/ { if (FNR == 1) next; split($0, a, ","); m = a[1]; gsub(/[^0-9]/, "", m)
    cap[m, a[2]] = a[5] "," a[6] "," a[7] "," a[8] "," a[9] "," a[11] "," a[12] "," a[13]; ck[m, a[2]] = a[10]; if (a[12] + 0 < a[13] + 0) bad++; total++; next }
  { split($0, a, "\t"); r = (a[11]=="caught") "," (a[11]=="held") "," a[12] "," a[13] "," a[14] "," a[16] "," a[17] "," a[18]; seen++
    c = cap[a[1], a[2]]; split(c, cc, ","); split(r, rr, ","); ok = 1
    for (i = 1; i <= 8; i++) if (i == 6 ? (cc[i] - rr[i] > 2e-6 || rr[i] - cc[i] > 2e-6) : cc[i] != rr[i]) ok = 0
    k = ck[a[1], a[2]]; if ((k == "") != (a[15] == "") || k - a[15] > 2e-6 || a[15] - k > 2e-6) ok = 0
    if (!ok) mis++ }
  END { printf "  rows in capture.csv %d, recounted %d, different %d; rows with fewer weeks than bearish weeks %d\n", total, seen, mis + 0, bad + 0 }' "$art"/pw-*-capture.csv "$flat"/recount-*.tsv
echo "2. stop search and entry level, every row that reached the stop check"
cat "$flat"/stops-*.tsv | awk -F'\t' '
  function abs(x) { return x < 0 ? -x : x }
  { n++; w = $4; v = $15; c[w, v]++; W[w]; V[v]
    if (w == "No_structural_stop") { r++; ok += (v == "high_today" || v == "dip_under_8" || v ~ /^low_too_far/) }
    else { p++; ok2 += (v == "ok" || v == "above_entry") }
    if ($5 != "") { e++; eok += (abs($5 - $6) < 0.006) }
    if (w == "Sized_to_zero") { z++; za += (v == "above_entry") }
    if (w == "Funded" && $17 != "") { f++; fok += (abs($17 - $13) <= 1e-4 * $13 + 1e-6) }
    if ($16 != "" && w != "No_structural_stop") { d++; dok += (abs($16 - abs($14)) < 2e-4) } }
  END { printf "  refused for the stop: %d rows, my search also refuses %d; not refused: %d rows, my search also accepts %d\n", r, ok, p, ok2
    printf "  verdict agreement %d of %d\n  entry level recorded %d, equal %d\n  installed stop recorded %d, equal %d\n  stop distance recorded %d, equal %d\n  Sized_to_zero %d, of which my stop is at or above the entry level %d\n", ok + ok2, r + p, e, eok, f, fok, d, dok, z, za
    for (w in W) for (v in V) if (c[w, v]) printf "    %-24s %-20s %6d\n", w, v, c[w, v] }' | sort -s -k1,1
echo "3. weekly stage and age against the candidate log"
for f in "$flat"/stage-1*.tsv; do s=$(basename "$f" .tsv | sed 's/stage-//'); awk -F'\t' '
    NR == FNR { k = $2 SUBSEP $1; a[k] = $3; b[k] = $4; next }
    $1 != "GSPC.INDX" { k = $1 SUBSEP $2; if (!(k in a)) { miss++; next } n++; if (a[k] == $5) { x++; if (b[k] == $6) y++ } }
    END { print n + 0, x + 0, y + 0, miss + 0 }' "$f" "$flat/rows-$s.tsv"; done |
  awk '{ n += $1; x += $2; y += $3; m += $4 } END { printf "  logged long rows %d, same stage %d, same stage and age %d, not derived %d\n", n, x, y, m }'
