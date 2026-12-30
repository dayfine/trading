#!/bin/sh
# "Too old" weeks: Stage 2 rows refused at the stage gate. How many would have passed the volume and relative-strength
# gates and had a usable stop with every other rule unchanged? By group, first eight Fridays and later.
# Access only, nothing about profit. Usage: age_limit_lifted.sh <flat-dir>
set -eu
cat "$1"/swj-*.tsv | awk -F'\t' '
  { g = ($3 == "placebo") ? ($4 ~ /^textbook/ ? "placebo-text" : "placebo-plain") : ($3 ~ /^textbook/) ? "textbook" : "plain"
    k = $1 "," $2; grp[k] = g; miss[k] = ($5 == "missed"); e = ($7 <= 7)
    if ($9 ~ /[NZMAPO]/) { reach[g, e]++; if ($10 == "ok") reachok[g, e]++ }
    if ($9 != "S" || $23 !~ /2/) next
    n[g, e]++; ok = ($10 == "ok"); v = ($17 + 0 >= 1.5 && $24 !~ /Negative_declining/)
    o[g, e] += ok; vv[g, e] += v; ov[g, e] += (ok && v)
    if (ok) so[e, k] = 1; if (v) sv[e, k] = 1; if (ok && v) sov[e, k] = 1 }
  END { split("textbook plain placebo-text placebo-plain", G, " ")
    for (k in grp) { g = grp[k]; N[g]++; M[g] += miss[k]; for (e = 0; e <= 1; e++) { a[g, e] += ((e, k) in so); b[g, e] += ((e, k) in sv); c[g, e] += ((e, k) in sov); d[g, e] += (((e, k) in sov) && miss[k]) } }
    for (e = 1; e >= 0; e--) { print (e ? "== first eight Fridays" : "== later, up to half-way")
      printf "%-14s %8s %10s %16s %16s %16s | stocks: %14s %18s %18s %14s\n", "", "stocks", "too-old wks", "volume+RS ok", "usable stop", "both", "volume+RS ok", "usable stop", "both", "both, missed"
      for (i = 1; i <= 4; i++) { g = G[i]; m = n[g, e]; q = N[g]
        printf "%-14s %8d %10d %7d %6.1f%% %8d %6.1f%% %8d %6.1f%% |         %6d %5.1f%%  %8d %5.1f%%  %8d %5.2f%% %8d %5.2f%%   reach rows ok %d/%d\n", g, q, m, vv[g,e], 100*vv[g,e]/m, o[g,e], 100*o[g,e]/m, ov[g,e], 100*ov[g,e]/m, b[g,e], 100*b[g,e]/q, a[g,e], 100*a[g,e]/q, c[g,e], 100*c[g,e]/q, d[g,e], 100*d[g,e]/M[g], reachok[g,e], reach[g,e] } } }'
