#!/bin/sh
# The gates stand one behind the other. For each stock: on how many of the first eight Fridays (and of all Fridays up
# to half-way) was it in Stage 2 by the re-derived classifier, and on how many of those did the re-derived stop search
# give a usable stop? Then: which gate stood in front of the usable-stop weeks? Access only, nothing about profit.
# Usage: gates_in_series.sh <flat-dir>
set -eu
F=$1
for seed in $(seq 100 119); do
  awk -F'\t' 'NR == FNR { st[$1 "," $2] = $3 "\t" $4; next } { k = $2 "," $8; print $0 "\t" ((k in st) ? st[k] : "NA\tNA") }' "$F/stage-$seed.tsv" "$F/sw-$seed.tsv"
done | awk -F'\t' '
  { g = ($3 == "placebo") ? ($4 ~ /^textbook/ ? "placebo-text" : "placebo-plain") : ($3 ~ /^textbook/) ? "textbook" : "plain"
    k = $1 "," $2; grp[k] = g; out[k] = $5
    s2 = ($23 ~ /2/); ok = ($10 == "ok"); early = ($7 <= 7)
    for (w = early; w >= 0; w--) { if (s2) { a[w, k]++; if (ok) { b[w, k]++; c[w, k, $9]++ } } if (ok) u[w, k]++ } }
  END { split("textbook plain placebo-text placebo-plain", G, " "); L = "B.SVROAMP"
    for (w = 1; w >= 0; w--) { print (w ? "== first eight Fridays" : "== start to half-way")
      for (k in grp) for (z = 0; z <= 1; z++) if (z == 0 || out[k] == "missed") { g = grp[k]; n[w, z, g]++; if ((w, k) in a) s[w, z, g]++; if ((w, k) in b) t[w, z, g]++; if ((w, k) in u) v[w, z, g]++
          for (j = 1; j <= length(L); j++) { q = substr(L, j, 1); if ((w, k, q) in c) d[w, z, g, q]++ } }
      printf "%-22s %6s %14s %20s %22s | usable-stop stocks by what stood in front (a stock can count under several)\n", "", "stocks", "Stage 2 ever", "usable stop ever", "both on one Friday"
      for (z = 0; z <= 1; z++) for (i = 1; i <= 4; i++) { g = G[i]; m = n[w, z, g]
        printf "%-13s %-8s %6d %7d %5.1f%% %11d %5.1f%% %13d %5.1f%%    |", g, z ? "missed" : "all", m, s[w, z, g], 100 * s[w, z, g] / m, v[w, z, g], 100 * v[w, z, g] / m, t[w, z, g], 100 * t[w, z, g] / m
        for (j = 1; j <= length(L); j++) { q = substr(L, j, 1); printf " %s %d", q, d[w, z, g, q] } print "" } } }'
