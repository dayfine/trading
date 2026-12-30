#!/bin/sh
# First purchases of planted winners that the laggard rule sold inside the window: how far the stock was behind the index
# over 13 weeks on the second lagging Friday, and what the stock did from the sale to the end of its window.
# Usage: laggard_shortfall.sh <flat-dir>     (needs caught_trades.sh and laggard_check.sh to have run)
set -eu
awk -F'\t' '
  function sort_(v, m,  i, j, t) { for (i = 2; i <= m; i++) { t = v[i]; for (j = i - 1; j > 0 && v[j] > t; j--) v[j + 1] = v[j]; v[j + 1] = t } }
  FILENAME ~ /laggard-check/ { if ($4 == 1 && $12 == "lag") { k = $1 SUBSEP $2; fr[k] = $9; a[k] = $10; b[k] = $11; rb[k] = $14 } next }
  FNR == 1 { next }
  $7 == 1 && $13 ~ /laggard/ && $9 <= $6 { k = $1 SUBSEP $2; g = ($3 ~ /^textbook/) ? "textbook" : "plain"; n[g]++; s = b[k] - a[k]; v[g, n[g]] = s; up[g] += (a[k] > 0)
    af[g] += $20; dn[g] += ($20 < -0.02); fl[g] += ($20 >= -0.02 && $20 <= 0.02); x[g, n[g]] = $20; sh[g] += ($10 <= 91)
    printf "%s %s %-12s bought %s at %s sold %s at %s days %4d  gain %+.3f | second lagging Friday %s stock %+.1f%% index %+.1f%% behind %.1f pts (%s) | sale to window end %+.3f log = %.2fx\n", $1, $2, $3, $8, $11, $9, $12, $10, $16, fr[k], 100*a[k], 100*b[k], 100*s, rb[k], $20, exp($20) }
  END { for (g in n) { m = n[g]; for (i = 1; i <= m; i++) { t[i] = v[g, i]; u[i] = x[g, i] } sort_(t, m); sort_(u, m); med = (m % 2) ? t[(m + 1) / 2] : (t[m / 2] + t[m / 2 + 1]) / 2
      top = 0; for (i = m; i > m - 3 && i > 0; i--) top += u[i]
      printf "%s: %d sales; behind by median %.1f pts (%.1f to %.1f); stock still up over 13 weeks %d; sold within 91 days %d; sale to window end: sum %.2f log, below the sale price %d, flat %d, the three largest carry %.2f\n", g, m, 100*med, 100*t[1], 100*t[m], up[g], sh[g], af[g], dn[g], fl[g], top } }' "$1/laggard-check.tsv" "$1/caught-trades.tsv"
