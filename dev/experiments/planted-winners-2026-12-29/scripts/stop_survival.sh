#!/bin/sh
# First purchases of caught winners: how far the price fell under the purchase price before the window ended, and after a
# stop sale how much further it fell and how soon it was back above the sale and the purchase price. Says nothing about
# profit: wider stops also hold the losers longer. Writes survival.tsv: 1 seed 2 symbol 3 family 4 class 5 stop_width
# 6 worst fall under the purchase price to window end 7 further fall after the sale 8 days to regain sale price
# 9 days to regain purchase price (trading days, -1 = not inside the window) 10 max close-to-low drawdown from peak in window after entry
# Usage: stop_survival.sh <flat-dir>
set -eu
flat=$1
for f in "$flat"/bars-*.tsv.gz; do s=$(basename "$f" .tsv.gz | sed 's/^bars-//')
  gzip -dc "$f" | awk -F'\t' -v OFS='\t' -v s="$s" -v cf="$flat/caught-trades.tsv" '
    BEGIN { while ((getline line < cf) > 0) { split(line, a, "\t"); if (a[1] == s && a[7] == 1) { k = a[2]; F[k] = (a[3] ~ /^textbook/) ? "textbook" : "plain"; E[k] = a[6]; N[k] = a[8]; X[k] = a[9]; P[k] = a[11]; Q[k] = a[12]; W[k] = a[14]
        C[k] = (a[9] == "open" || a[9] > a[6]) ? "held" : (a[13] == "stop_loss") ? (a[15] == 0 ? "first" : "raised") : "laggard" } } }
    $1 != sym { out(); sym = $1; n = 0; lo = 1e18; la = 1e18; rs = rp = -1; t = 0; pk = 0; dd = 0 }
    (sym in F) && $2 > N[sym] && $2 <= E[sym] { if ($5 < lo) lo = $5; if ($4 > pk) pk = $4; if (pk > 0 && 1 - $5 / pk > dd) dd = 1 - $5 / pk
      if (C[sym] != "held" && $2 > X[sym]) { t++; if (rs < 0 && $4 >= Q[sym]) rs = t; if (rp < 0) { if ($5 < la) la = $5; if ($4 >= P[sym]) rp = t } } }
    function out() { if ((sym in F) && lo < 1e17) print s, sym, F[sym], C[sym], W[sym], 1 - lo / P[sym], (C[sym] == "held" || la > 1e17) ? "" : 1 - la / Q[sym], (C[sym] == "held") ? "" : rs, (C[sym] == "held") ? "" : rp, dd }
    END { out() }' > "$flat/surv-$s.part" &
  case $s in *3|*7) wait ;; esac
done; wait
cat "$flat"/surv-*.part > "$flat/survival.tsv"; rm -f "$flat"/surv-*.part
awk -F'\t' '
  { g = $3; n[g]++; for (w = 5; w <= 40; w += 5) if ($6 * 100 < w) ok[g, w]++; for (w = 8; w <= 12; w += 4) if ($6 * 100 < w) ok[g, w]++
    if ($4 == "first" || $4 == "raised" || $4 == "laggard") { c = g " " $4; G[c] = 1; m[c]++; fall[c] += $7; if ($8 > 0 && $8 <= 20) s20[c]++; if ($8 > 0) sany[c]++; if ($9 > 0 && $9 <= 20) p20[c]++; if ($9 > 0 && $9 <= 65) p65[c]++; if ($9 > 0) pany[c]++ } }
  END { for (g in n) { printf "%s, %d first purchases never traded this far under the purchase price before the window ended:", g, n[g]; split("5 8 10 12 15 20 25 30 35 40", z, " "); for (i = 1; i <= 10; i++) printf "  %d%%: %d (%.0f%%)", z[i], ok[g, z[i]], 100 * ok[g, z[i]] / n[g]; print "" }
    for (c in G) printf "%-18s n %2d  mean further fall before regaining the purchase price %.1f%%; back at the sale price within 20 days %d, ever %d; back at the purchase price within 20 days %d, 65 days %d, ever %d\n", c, m[c], 100 * fall[c] / m[c], s20[c], sany[c], p20[c], p65[c], pany[c] }' "$flat/survival.tsv"
