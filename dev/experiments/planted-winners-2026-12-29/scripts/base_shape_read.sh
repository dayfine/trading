#!/bin/sh
# What the 40 weeks before each start look like, from base_shape.sh: total move, high-low range, and how often the start week closes
# above every high of those 40 weeks or above the entry level. Usage: base_shape_read.sh <flat-dir>
set -eu
cat "$1"/base-1*.tsv | awk -F'\t' '
  function pct(g, c, p,  i, j, t, m, v) { m = 0; for (i = 1; i <= n[g]; i++) v[++m] = q[g, c, i]; asort_(v, m); return v[int(p * (m - 1)) + 1] }
  function asort_(v, m,  gap, i, j, t) { for (gap = int(m / 2); gap > 0; gap = int(gap / 2)) for (i = gap + 1; i <= m; i++) { t = v[i]; for (j = i - gap; j > 0 && v[j] > t; j -= gap) v[j + gap] = v[j]; v[j + gap] = t } }
  $5 == "NA" { na[$3]++; next }
  { g = $3; n[g]++; q[g, 1, n[g]] = $5 + 0; q[g, 2, n[g]] = $6 + 0; hi[g] += ($7 >= 1); e[g] += ($8 >= 1) }
  END { split("textbook plain placebo-text placebo-plain", G, " ")
    printf "%-14s %7s %9s | %-32s | %-32s | %-26s %s\n", "", "stocks", "too early", "40-week move (log) p10 p50 p90", "40-week range (log) p10 p50 p90", "start week above 40w high", "above entry level"
    for (i = 1; i <= 4; i++) { g = G[i]; printf "%-14s %7d %9d | %10.3f %10.3f %10.3f | %10.3f %10.3f %10.3f | %8d %6.1f%% %18d %6.1f%%\n", g, n[g], na[g], pct(g,1,.1), pct(g,1,.5), pct(g,1,.9), pct(g,2,.1), pct(g,2,.5), pct(g,2,.9), hi[g], 100*hi[g]/n[g], e[g], 100*e[g]/n[g] } }'
