#!/bin/sh
# First Friday from the start on which each winner passed the stage gate in a market and sector that allowed buying,
# and what happened to it that week. Usage: first_pass.sh <flat-dir>
set -eu
cat "$1"/swj-*.tsv | sort -t "$(printf '\t')" -k1,1n -k2,2 -k7,7n | awk -F'\t' '
  $3 == "placebo" { next }
  { k = $1 "," $2; g[k] = ($3 ~ /^textbook/) ? "textbook" : "plain"; o[k] = $5
    if (!(k in f) && $9 ~ /[VRONZMAXP]/) { f[k] = $7; s[k] = $9 } }
  END { for (k in g) { b = !(k in f) ? "never" : (f[k] == 0) ? "week 0" : (f[k] <= 3) ? "weeks 1-3" : (f[k] <= 7) ? "weeks 4-7" : (f[k] <= 15) ? "weeks 8-15" : "week 16 on"; t[g[k], b]++; n[g[k]]++; if (k in f) { st = (s[k] ~ /[NZ]/) ? "stop" : (s[k] == "V") ? "vol" : (s[k] == "P") ? "order" : "oth"; c[g[k], b, st]++ } q[g[k], b] += (o[k] == "caught") }
    split("week 0|weeks 1-3|weeks 4-7|weeks 8-15|week 16 on|never", B, "|"); printf "%-9s %-12s %5s %7s | %6s %6s %6s %6s | %7s\n", "group", "first pass", "n", "%", "stop", "volume", "order", "other", "caught"
    for (i = 1; i <= 2; i++) { G = (i == 1) ? "textbook" : "plain"; for (j = 1; j <= 6; j++) { b = B[j]; printf "%-9s %-12s %5d %6.1f%% | %6d %6d %6d %6d | %3d %4.1f%%\n", G, b, t[G, b], 100 * t[G, b] / n[G], c[G, b, "stop"], c[G, b, "vol"], c[G, b, "order"], c[G, b, "oth"], q[G, b], t[G, b] ? 100 * q[G, b] / t[G, b] : 0 } } }'
