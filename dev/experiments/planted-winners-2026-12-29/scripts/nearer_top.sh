#!/bin/sh
# Access count for the default-off "count freshness from the range top" clock (entry_freshness_basis = Range_top_breakout
# with a 4-week anchor, trading/analysis/weinstein/stock_analysis/lib/entry_freshness.ml). For every stock-week from the
# start to half-way that is in the log and not in a bearish market: does it pass the armed stage arm (Stage 2, not late,
# close within 5 % under the highest high of the last four weeks, or it already passed the stage gate as it is), the
# volume and relative-strength gates, and then the stop check with the buy level at that nearer high x 1.005?
# Says nothing about profit. The half-dollar nudge is ignored. Usage: nearer_top.sh <flat-dir>
set -eu
F=$1
for seed in $(seq 100 119); do
  { cut -f1 "$F/macro-$seed.tsv" | sed 's/^/F	/'; sed 's/^/W	/' "$F/swj-$seed.tsv"; gzip -dc "$F/bars-$seed.tsv.gz" | awk '{ print "B\t" $1 "\t" $2 "\t" $4 }'; } |
  awk -F'\t' '
    $1 == "F" { fri[$2] = 1; next }
    $1 == "W" { n++; row[n] = $0; need[$3 "," $9] = 1; next }
    { if ($2 != sym) { sym = $2; h = 0; a = b = c = 0 } if ($4 > h) h = $4
      if ($3 in fri) { m = h; if (a > m) m = a; if (b > m) m = b; if (c > m) m = c; if (($2 "," $3) in need) top[$2 "," $3] = m; c = b; b = a; a = h; h = 0 } }
    END { for (i = 1; i <= n; i++) { split(row[i], f, "\t"); t = top[f[3] "," f[9]]; if (t == "") t = "NA"; print substr(row[i], 3) "\t" t } }'
done | awk -F'\t' '
  { g = ($3 == "placebo") ? ($4 ~ /^textbook/ ? "placebo-text" : "placebo-plain") : ($3 ~ /^textbook/) ? "textbook" : "plain"
    if ($5 != "missed") next
    k = $1 "," $2; grp[k] = g; early = ($7 <= 7)
    if ($9 !~ /^[SNZMA]$/ || $28 == "NA") next
    old = ($9 == "S"); if (old && $23 !~ /2/) next
    if ($17 + 0 < 1.5) next
    if ($24 ~ /declin/ && $24 ~ /[Nn]egative/) next
    top4 = $28; e = top4 * 1.005; close_ = $21
    arm = old ? ($16 != 1 && close_ >= 0.95 * top4) : 1
    if (!arm) next
    low = $19 * $22 * (1 - $13); has = ($12 > 0); stop = 0.96 * low
    ok = has && $13 >= 0.08 && stop < e && 1 - stop / e <= 0.15
    r[g, early, old]++; p[g, early, old] += ok
    if (early) { R8[k] = 1; if (ok) P8[k] = 1 } RA[k] = 1; if (ok) PA[k] = 1; if (ok && old && early) O8[k] = 1; if (ok && old) OA[k] = 1 }
  END { for (k in grp) { g = grp[k]; n[g]++; r8[g] += (k in R8); p8[g] += (k in P8); ra[g] += (k in RA); pa[g] += (k in PA); o8[g] += (k in O8); oa[g] += (k in OA) }
    printf "%-14s %7s | %-34s | %-34s\n", "missed stocks", "n", "first eight Fridays", "start to half-way"
    printf "%-14s %7s | %10s %11s %11s | %10s %11s %11s\n", "", "", "reach stop", "usable stop", "of these old", "reach stop", "usable stop", "of these old"
    split("textbook plain placebo-text placebo-plain", G, " ")
    for (i = 1; i <= 4; i++) { g = G[i]; printf "%-14s %7d | %4d %4.1f%% %5d %4.1f%% %11d | %4d %4.1f%% %5d %4.1f%% %11d\n", g, n[g], r8[g], 100 * r8[g] / n[g], p8[g], 100 * p8[g] / n[g], o8[g], ra[g], 100 * ra[g] / n[g], pa[g], 100 * pa[g] / n[g], oa[g] }
    print "stock-weeks: rows already past the stage gate, then rows admitted only by the armed clock (usable stop / rows)"
    for (i = 1; i <= 4; i++) { g = G[i]; printf "%-14s weeks 0-7: %d/%d (%.1f%%) and %d/%d (%.1f%%)   later: %d/%d and %d/%d\n", g, p[g,1,0], r[g,1,0], r[g,1,0] ? 100*p[g,1,0]/r[g,1,0] : 0, p[g,1,1], r[g,1,1], r[g,1,1] ? 100*p[g,1,1]/r[g,1,1] : 0, p[g,0,0], r[g,0,0], p[g,0,1], r[g,0,1] } }'
