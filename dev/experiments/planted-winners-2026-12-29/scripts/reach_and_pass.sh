#!/bin/sh
# Stock-weeks from the start to before half-way: how often each group reaches the entry checks and how often it gets
# through the stop part of them. Usage: reach_and_pass.sh <flat-dir>
set -eu
cat "$1"/swj-*.tsv | awk -F'\t' '
  { g = ($3 == "placebo") ? "placebo-" ($4 ~ /^textbook/ ? "text" : "plain") : ($3 ~ /^textbook/ ? "textbook" : "plain"); for (z = 1; z <= 2; z++) { if (z == 2 && $7 > 7) continue; k = g SUBSEP z; n[k]++; s[k, $1, $2] = 1; if (!((k, $1, $2) in seen)) { seen[k, $1, $2] = 1; st[k]++ } if ($9 ~ /[NZMAXP]/) { r[k]++; if ($9 ~ /[NZ]/) f[k]++; if ($9 == "P") o[k]++ ; if ($9 ~ /[MAX]/) m[k]++ } G[g] = 1 } }
  END { for (z = 1; z <= 2; z++) { print (z == 1) ? "start to half-way" : "weeks 0-7"; printf "%-14s %7s %9s %8s %12s %9s %8s %7s %7s\n", "group", "stocks", "weeks", "reached", "per stock", "no stop", "%", "money", "orders"; for (g in G) { k = g SUBSEP z; printf "%-14s %7d %9d %8d %12.3f %9d %7.1f%% %7d %7d\n", g, st[k], n[k], r[k], r[k] / st[k], f[k], 100 * f[k] / r[k], m[k], o[k] } } }'
