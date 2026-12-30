#!/bin/sh
# Catch rate, miss step and (for caught winners) how the first purchase ended, by thirds of the winner's own volatility.
# Thirds are cut on all winners of the same family. Usage: volatility_split.sh <flat-dir>
set -eu
flat=$1
for fam in textbook plain; do
  grep "	$fam-" "$flat/vol.tsv" | sort -t'	' -k5,5n > "$flat/vol-$fam.tmp"
  awk -F'\t' -v fam="$fam" '
    FILENAME ~ /caught-trades/ { k = $1 "," $2; sumheld[k] += $16; if ($7 != 1) next; h[k] = ($9 == "open" || $9 > $6) ? "held" : ($13 == "stop_loss" ? ($15 == 0 ? "first" : "raised") : "laggard"); next }
    FILENAME ~ /recount/ { mv[$1 "," $2] = $16; kp[$1 "," $2] = $15; next }
    { i++; L[i] = $0 }
    END { for (j = 1; j <= i; j++) { split(L[j], a, "\t"); t = int((j - 1) * 3 / i) + 1; k = a[1] "," a[2]; v[t] += a[5]; if (!(t in lo)) lo[t] = a[5]; hi[t] = a[5]; dd[t] += a[7]; n[t]++; if (a[4] == "caught") { c[t]++; e[t, h[k]]++; HH[t] += sumheld[k]; MV[t] += mv[k] } else if (a[4] == "missed") { m[t]++; s[t, a[8]]++ } }
      printf "%-9s %-13s %5s %14s %11s | %21s | %s\n", fam, "volatility", "n", "caught", "deepest fall", "stop / breakout miss", "first purchase: held to end, first stop, raised stop, laggard; pooled kept"
      for (t = 1; t <= 3; t++) printf "%-9s %4.0f%% - %4.0f%% %5d %4d (%5.1f%%) %11.0f%% | %8.1f%% / %8.1f%% | %3d %3d %3d %3d   %.2f\n", "", 100 * lo[t], 100 * hi[t], n[t], c[t], 100 * c[t] / n[t], 100 * (1 - exp(-dd[t] / n[t])), 100 * s[t, "stop_check"] / m[t], 100 * s[t, "breakout_check"] / m[t], e[t, "held"], e[t, "first"], e[t, "raised"], e[t, "laggard"], HH[t] / MV[t] }' "$flat/caught-trades.tsv" "$flat"/recount-*.tsv "$flat/vol-$fam.tmp"
  rm -f "$flat/vol-$fam.tmp"
done
