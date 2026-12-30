#!/bin/sh
# Read survival.tsv: how wide a first stop would have had to be to keep each first purchase of a caught winner to the
# end of its window, how many first-stop sales a minimum width would have avoided, and how soon the price came back.
# Descriptive only: it ignores that a raised stop could still have sold the stock, and it says nothing about profit.
# Usage: stop_survival_read.sh <flat-dir>
set -eu
f=$1/survival.tsv
echo "first purchases whose price never fell this far under the purchase price before the window ended:"
awk -F'\t' '{ n[$3]++; for (w = 5; w <= 40; w++) if ($6 < w / 100) k[$3, w]++ } END { split("5 8 10 12 15 20 25 30 35 40", W, " "); for (g in n) { printf "  %-9s n=%d ", g, n[g]; for (i = 1; i <= 10; i++) printf " %s%%:%d (%.0f%%)", W[i], k[g, W[i]], 100 * k[g, W[i]] / n[g]; printf "\n" } }' "$f"
echo "of the sales on a first stop that had never been raised, how many a minimum width of this size would have avoided:"
awk -F'\t' '$4 == "first" { n[$3]++; for (w = 5; w <= 40; w++) if ($6 < w / 100 && $5 < w / 100) k[$3, w]++ } END { split("8 10 12 15 20 25 30", W, " "); for (g in n) { printf "  %-9s n=%d ", g, n[g]; for (i = 1; i <= 7; i++) printf " %s%%:%d", W[i], k[g, W[i]]; printf "\n" } }' "$f"
echo "after the sale: mean further fall, then how many closed back at the sale price and at the purchase price (within 20 days / 65 days / ever):"
awk -F'\t' '$4 != "held" { c = $3 " " $4; n[c]++; s[c] += $7; if ($8 != -1) { if ($8 <= 20) a[c]++; if ($8 <= 65) a2[c]++; a3[c]++ } if ($9 != -1) { if ($9 <= 20) b[c]++; if ($9 <= 65) b2[c]++; b3[c]++ } } END { for (c in n) printf "  %-18s n=%2d further fall %5.1f %%  sale price %d/%d/%d  purchase price %d/%d/%d\n", c, n[c], 100 * s[c] / n[c], a[c], a2[c], a3[c], b[c], b2[c], b3[c] }' "$f" | sort
echo "held to the end: largest fall from the running high after entry:"
awk -F'\t' '$4 == "held" { n[$3]++; v[$3, n[$3]] = $10 } END { for (g in n) { m = n[g]; for (i = 1; i <= m; i++) for (j = i + 1; j <= m; j++) if (v[g, j] < v[g, i]) { t = v[g, i]; v[g, i] = v[g, j]; v[g, j] = t } printf "  %-9s n=%d min %.0f %% median %.0f %% max %.0f %%\n", g, m, 100 * v[g, 1], 100 * v[g, int((m + 1) / 2)], 100 * v[g, m] } }' "$f"
