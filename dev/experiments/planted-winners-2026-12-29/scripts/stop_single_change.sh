#!/bin/sh
# For stocks that reached the stop check before half-way but never got an order: would changing ONE condition of the
# stop search have produced a usable stop on at least one of those weeks? Counts access only; it says nothing about
# what such a trade would have earned. The half-dollar nudge is ignored. Usage: stop_single_change.sh <flat-dir>
set -eu
cat "$1"/swj-*.tsv | awk -F'\t' '
  { g = ($3 == "placebo") ? "placebo" : ($3 ~ /^textbook/) ? "textbook" : "plain"; k = $1 "," $2; if ($9 == "P") ord[k] = 1
    if ($9 !~ /[NZ]/) next; grp[k] = g; early[k] += ($7 <= 7)
    has = ($12 > 0); lowE = $19 * (1 - $13); stopE = 0.96 * lowE; cE = $11
    a = has && stopE < 1 && 1 - stopE <= 0.15                       # no minimum dip
    b = has && $13 >= 0.08 && stopE < 1 && 1 - stopE <= 0.25         # 25 % instead of 15 %
    c = has && $13 >= 0.08 && stopE < cE && 1 - stopE / cE <= 0.15   # stop measured from the current price, bought there
    d = has && stopE < cE && 1 - stopE / cE <= 0.15                  # both of a and c
    w[g]++; wa[g] += a; wb[g] += b; wc[g] += c; wd[g] += d; wn[g] += !has
    sa[k] += a; sb[k] += b; sc[k] += c; sd[k] += d; if (has) sh[k]++ }
  END { for (k in grp) if (!(k in ord)) { g = grp[k]; n[g]++; na[g] += (sa[k] > 0); nb[g] += (sb[k] > 0); nc[g] += (sc[k] > 0); nd[g] += (sd[k] > 0); nh[g] += !(k in sh) }
    printf "%-10s %7s | %22s %22s %22s %22s %22s\n", "", "stocks", "never a low after high", "no minimum dip", "15% -> 25%", "from current price", "price and no min dip"
    for (g in n) printf "%-10s %7d | %15d %5.1f%% %15d %5.1f%% %15d %5.1f%% %15d %5.1f%% %15d %5.1f%%\n", g, n[g], nh[g], 100 * nh[g] / n[g], na[g], 100 * na[g] / n[g], nb[g], 100 * nb[g] / n[g], nc[g], 100 * nc[g] / n[g], nd[g], 100 * nd[g] / n[g]
    print "refused weeks:"; for (g in w) printf "%-10s %7d | %15d %5.1f%% %15d %5.1f%% %15d %5.1f%% %15d %5.1f%% %15d %5.1f%%\n", g, w[g], wn[g], 100 * wn[g] / w[g], wa[g], 100 * wa[g] / w[g], wb[g], 100 * wb[g] / w[g], wc[g], 100 * wc[g] / w[g], wd[g], 100 * wd[g] / w[g] }'
