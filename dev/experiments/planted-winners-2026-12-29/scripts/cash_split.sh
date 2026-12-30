#!/bin/sh
# Missed winners whose furthest step was "cash_or_limits": what the log really says on their Fridays from the start to
# half-way. In this run that label covers three verdicts: Sized_to_zero (the stop sits at or above the entry level, so
# no share count is possible), Insufficient_cash, and the share-of-volume cap. Then: how many textbook and plain
# misses are stop geometry once those rows are put where they belong.
# Usage: cash_split.sh <flat-dir>      (reads swj-<seed>.tsv, column 9 = verdict letter: Z, M, A, N)
set -eu
F=$1
cat $(seq 100 119 | sed "s|^|$F/swj-|; s|\$|.tsv|") | awk -F'\t' '
  $5 != "missed" || $3 == "placebo" { next }
  { g = ($3 ~ /^textbook/) ? "textbook" : "plain"; k = $1 "," $2; G[k] = g; step[k] = $6; seen[k, $9] = 1 }
  END { for (k in G) { g = G[k]; n[g]++; if (step[k] == "stop_check") sc[g]++
      if (step[k] != "cash_or_limits") continue
      z = ((k, "Z") in seen); m = ((k, "M") in seen); a = ((k, "A") in seen)
      t = (z ? "stop at or above entry level" : "") (z && (m || a) ? " + " : "") (m ? "cash" : "") (m && a ? " + " : "") (a ? "volume-share cap" : "")
      c[g, t]++; tot[g]++; T[t] = 1; if (z) anyz[g]++; if (z && !m && !a) onlyz[g]++ }
    split("textbook plain", O, " ")
    for (i = 1; i <= 2; i++) { g = O[i]; printf "%s: %d missed, %d labelled cash_or_limits\n", g, n[g], tot[g]
      for (t in T) if ((g, t) in c) printf "   %-45s %4d\n", t, c[g, t]
      printf "   stop_check %d; plus the ones that met only a stop at or above the entry level: %d = %.1f%% of misses; plus every one that ever did: %d = %.1f%%\n", sc[g], sc[g] + onlyz[g], 100 * (sc[g] + onlyz[g]) / n[g], sc[g] + anyz[g], 100 * (sc[g] + anyz[g]) / n[g] } }'
