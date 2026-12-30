#!/bin/sh
# When did each planted winner reach the entry checks: in the eight Fridays the start week's volume counts for
# (weeks 0-7), later, or never. "Reached" = passed every breakout gate and the top-20 cut (N Z M A X P states).
# Also splits the unlogged weeks by the strategy's own stage. Usage: second_look.sh <flat-dir>
set -eu
flat=$1
echo "A. missed winners by furthest step, with when they reached the entry checks"
cat "$flat"/swj-*.tsv | awk -F'\t' '$3 != "placebo" && $5 == "missed" { k = $1 "," $2; g = ($3 ~ /^textbook/) ? "textbook" : "plain"; grp[k] = g; step[k] = $6; if ($9 ~ /[NZMAXP]/) { if ($7 <= 7) { e[k]++; if (!(k in fe) || $7 < fe[k]) fe[k] = $7 } else { l[k]++; if (!(k in fl) || $7 < fl[k]) fl[k] = $7 } } if ($7 <= 7) { early[k]++; if ($9 == "B") be[k]++; if ($9 == "S") se[k]++; if ($9 == ".") de[k]++ } }
  END { for (k in grp) { c = grp[k] "\t" step[k]; n[c]++; both[c] += (e[k] > 0 && l[k] > 0); eo[c] += (e[k] > 0 && !l[k]); lo[c] += (!e[k] && l[k] > 0); no[c] += (!e[k] && !l[k]); ew[c] += e[k]; lw[c] += l[k]; w0[c] += (k in fe && fe[k] == 0) }
    printf "%-10s %-16s %5s %10s %9s %6s %8s %12s %10s %8s\n", "group", "step", "n", "wk0-7only", "both", "late", "never", "first in wk0", "wks 0-7", "wks 8+"; for (c in n) { split(c, a, "\t"); printf "%-10s %-16s %5d %10d %9d %6d %8d %12d %10d %8d\n", a[1], a[2], n[c], eo[c], both[c], lo[c], no[c], w0[c], ew[c], lw[c] } }' | sort
echo
echo "B. caught and missed textbook winners: number of the first eight Fridays that were bearish"
cat "$flat"/swj-*.tsv | awk -F'\t' '$3 ~ /^textbook/ && $7 <= 7 { k = $1 "," $2; o[k] = $5; n[k]++; if ($9 == "B") b[k]++ } END { for (k in o) { x = b[k] + 0; c = (x == 0) ? "0" : (x < 8) ? "1-7" : "8"; t[c]++; q[c] += (o[k] == "caught") } for (c in t) printf "bearish Fridays %-4s stocks %4d caught %3d (%.1f%%)\n", c, t[c], q[c], 100 * q[c] / t[c] }' | sort
echo
echo "C. unlogged weeks (0-7) by the strategy's own stage"
for f in "$flat"/swj-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^swj-//')
  awk -F'\t' -v OFS='\t' 'NR == FNR { st[$1, $2] = $3; tw[$1, $2] = $4; next } $7 <= 7 && $9 == "." { g = ($3 == "placebo") ? "placebo-" ($4 ~ /^textbook/ ? "text" : "plain") : ($3 ~ /^textbook/ ? "textbook" : "plain"); print g, st[$2, $8], $5 }' "$flat/stage-$s.tsv" "$f"
done | awk -F'\t' '{ n[$1]++; c[$1, $2]++ } END { for (g in n) printf "%-14s weeks %6d  Stage1 %.1f%%  Stage2 %.1f%%  Stage3 %.1f%%  Stage4 %.1f%%\n", g, n[g], 100 * c[g, 1] / n[g], 100 * c[g, 2] / n[g], 100 * c[g, 3] / n[g], 100 * c[g, 4] / n[g] }' | sort
