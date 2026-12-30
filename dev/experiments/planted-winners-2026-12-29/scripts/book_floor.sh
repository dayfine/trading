#!/bin/sh
# The book puts the first stop under the base: here the lowest low of the four weeks before the latest week that closed
# above the highest high of the 13 weeks before it, less 4 % (the N = 13, M = 4 cell of the real-data screen in
# dev/experiments/entry-timing-screen-2026-11-12/README.md section F1). For every Friday on which a stock was refused
# for the stop (states N and Z), would that stop have sat within 15 % under the buy level E? And within 15 % under the
# close? Weekly bars, no half-dollar nudge, latest breakout looked for in the last 26 weeks. Access only.
# Usage: book_floor.sh <flat-dir>
set -eu
F=$1
for seed in $(seq 100 119); do
  { cut -f1 "$F/macro-$seed.tsv" | sed 's/^/F	/'; awk '$9 ~ /^[NZ]$/' FS='\t' "$F/swj-$seed.tsv" | sed 's/^/W	/'; gzip -dc "$F/bars-$seed.tsv.gz" | awk '{ print "B\t" $1 "\t" $2 "\t" $4 "\t" $5 "\t" $6 }'; } |
  awk -F'\t' '
    $1 == "F" { fri[$2] = 1; next }
    $1 == "W" { n++; row[n] = substr($0, 3); key[n] = $3 "," $9; need[$3 "," $9] = 1; next }
    { if ($2 != sym) { sym = $2; w = 0; h = 0; l = 1e18; bw = 0 }
      if ($4 > h) h = $4; if ($5 < l) l = $5
      if (!($3 in fri)) next
      w++; H[w] = h; L[w] = l; c = $6; h = 0; l = 1e18
      if (w > 13) { m = 0; for (o = 1; o <= 13; o++) if (H[w-o] > m) m = H[w-o]; now = (c > m); if (now && !was) bw = w; was = now }
      k = $2 "," $3
      if ((k in need) && bw && w - bw <= 26 && bw > 4) { x = 1e18; for (o = 1; o <= 4; o++) if (L[bw-o] < x) x = L[bw-o]; fl[k] = sprintf("%.6f\t%d", 0.96 * x, w - bw) } }
    END { for (i = 1; i <= n; i++) print row[i] "\t" ((key[i] in fl) ? fl[key[i]] : "-\t-") }'
done | awk -F'\t' '
  { g = ($3 == "placebo") ? ($4 ~ /^textbook/ ? "placebo-text" : "placebo-plain") : ($3 ~ /^textbook/) ? "textbook" : "plain"
    if ($5 != "missed") next
    k = $1 "," $2; early = ($7 <= 7) ? 0 : 1; r[g, early]++; S[early, k] = g
    if ($28 == "-") { no[g, early]++; next }
    e = $22; c = $21; p = $28
    if (p < e && 1 - p / e <= 0.15) { a[g, early]++; A[early, k] = 1 }
    if (p < c && 1 - p / c <= 0.15) { b[g, early]++; B[early, k] = 1 } }
  END { split("textbook plain placebo-text placebo-plain", G, " ")
    for (q in S) { split(q, z, SUBSEP); g = S[q]; ns[g, z[1]]++; as[g, z[1]] += (q in A); bs[g, z[1]] += (q in B) }
    for (t = 0; t <= 1; t++) { print (t ? "== later, up to half-way" : "== first eight Fridays") " (missed stocks, Fridays refused for the stop)"
      printf "%-14s %8s %14s %26s %26s | %8s %24s %24s\n", "", "rows", "no breakout", "stop within 15 % of E", "within 15 % of the close", "stocks", "ever within 15 % of E", "ever of the close"
      for (i = 1; i <= 4; i++) { g = G[i]; if (r[g, t]) printf "%-14s %8d %14d %18d %5.1f%% %18d %5.1f%% | %8d %16d %5.1f%% %16d %5.1f%%\n", g, r[g,t], no[g,t], a[g,t], 100*a[g,t]/r[g,t], b[g,t], 100*b[g,t]/r[g,t], ns[g,t], as[g,t], 100*as[g,t]/ns[g,t], bs[g,t], 100*bs[g,t]/ns[g,t] } } }'
