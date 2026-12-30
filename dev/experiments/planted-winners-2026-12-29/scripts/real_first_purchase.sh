#!/bin/sh
# Second half of the real-data comparison: the first purchases of real big winners listed by real_baseline.sh (part D),
# cut to those made before the stock had completed half of its advance (the planted test's own definition of "caught"),
# with the half-way day, the deepest fall below the purchase price before the peak, and what the stock did after a sale,
# all read from the daily bars on disk (split- and dividend-adjusted closes; lows scaled by the same day's ratio).
# Usage: real_first_purchase.sh <work-dir with real-first.tsv> <data-dir>
set -eu
work=$1; data=$2; export LC_ALL=C
cut -f2 "$work/real-first.tsv" | sort -u | while read -r s; do f=$(printf '%s' "$s" | cut -c1); l=$(printf '%s' "$s" | tail -c 1)
  awk -F, -v s="$s" 'FNR > 1 && $5 > 0 { q = $6 / $5; print s "\t" $1 "\t" $4 * q "\t" $3 * q "\t" $6 "\t" $4 "\t" $3 "\t" q }' "$data/$f/$l/$s/data.csv"; done > "$work/first-bars.tsv"
awk -F'\t' -v OFS='\t' '
  function jd(s,   y, m, d, a) { y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3
    return d + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
  FNR == NR { n[$1]++; i = n[$1]; J[$1, i] = jd($2); D[$1, i] = $2; LO[$1, i] = $3; C[$1, i] = $5; RL[$1, i] = $6; RH[$1, i] = $7; Q[$1, i] = $8; next }
  { s = $2; b = $16; p = $17; ej = jd($4); xj = ($5 == "open") ? 9999999 : jd($5); cb = 0; half = 0; ent = 0
    for (i = 1; i <= n[s]; i++) { if (J[s, i] <= b) cb = C[s, i]; if (J[s, i] == ej) { ent = i } }
    if (!ent || !cb) { print "no bar", s, $3, $4 > "/dev/stderr"; next }
    pe = $15; if (pe >= RL[s, ent] * .99 && pe <= RH[s, ent] * 1.01) { pa = pe * Q[s, ent]; how = "raw" } else if (pe >= LO[s, ent] * .97 && pe <= RH[s, ent] * Q[s, ent] * 1.03) { pa = pe; how = "adj" } else { pa = C[s, ent]; how = "close" }
    pc = C[s, ent - 1]; mae = 0; mx = 0; after = 0; xc = 0; back = -1
    for (i = 1; i <= n[s]; i++) { j = J[s, i]; if (j > b && j <= p + 4 && !half && log(C[s, i] / cb) >= $8 / 2) half = j; if (j > ej && j <= p + 4) { f = LO[s, i] / pa - 1; if (f < mae) mae = f }
      if (j == xj) xc = C[s, i]; if (xc && j > xj && j <= p + 4 && C[s, i] > after) after = C[s, i]; if (xc && j > xj && back < 0 && C[s, i] >= pa) back = j - xj }
    print $1, s, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, how, (half && ej < half) ? 1 : 0, log(pc / cb) / $8, mae, (xc && after) ? log(after / xc) : "", back, half ? half - b : "" }' "$work/first-bars.tsv" "$work/real-first.tsv" > "$work/real-first2.tsv" 2> "$work/real-first2.log"
cat "$work/real-first2.log"
awk -F'\t' '{ h[$13]++; t++; b += $14; if ($14) e[$2, $3] = 1; a[$2, $3] = 1 } END { for (x in e) ne++; for (x in a) na++; printf "purchase price matched the day range as: "; for (x in h) printf "%s %d  ", x, h[x]; printf "\nfirst purchases %d of %d distinct winners; before half-way %d of %d distinct winners\n", t, na, b, ne }' "$work/real-first2.tsv"
for only in 0 1; do awk -F'\t' -v only=$only '
  only && !$14 { next } { n++; k = $2 SUBSEP $3; if (!(k in cnt)) nk++; cnt[k]++; row[n] = $0 } END { for (r = 1; r <= n; r++) { split(row[r], a, "\t"); k = a[2] SUBSEP a[3]; w = 1 / cnt[k]; c = a[6]; m[c]++; wt[c] += w; d[c] += a[10]; g[c] += a[7]; adv[c] += a[8]; if (a[17] != "") { af[c] += a[17]; na[c]++; if (a[17] >= log(1.5)) up[c]++ } if (a[18] >= 0 && a[18] <= 91) bk[c]++; C[c] = 1; loss += (a[7] < 0); wl += w * (a[7] < 0); gone += a[15]; mae[r] = a[16]
      for (z = 1; z <= 6; z++) { lim = -substr("050810121520", 2 * z - 1, 2) / 100; ok[z] += (a[16] > lim); if (c ~ /^1/) { s1 += (z == 1); sv[z] += (a[16] > lim) } } }
    printf "\n%s: %d first purchases, %d distinct winners; at a loss %d (%.1f%%; each winner counted once %.1f%%); share of the advance gone before buying, mean %.0f%%\n", only ? "Bought before half-way" : "All first purchases before the peak", n, nk, loss, 100 * loss / n, 100 * wl / nk, 100 * gone / n
    for (i = 0; i <= 6; i++) for (c in C) if (c ~ "^" i) printf "   %-36s %4d %5.1f%% (each winner once %5.1f%%)  mean days %4.0f  mean log gain %+.3f  winner made %+.3f  best close after the sale %+.3f log, 50%%+ higher %d of %d; back at the purchase price within 91 days %d\n", c, m[c], 100 * m[c] / n, 100 * wt[c] / nk, d[c] / m[c], g[c] / m[c], adv[c] / m[c], na[c] ? af[c] / na[c] : 0, up[c], na[c], bk[c]
    printf "   never this far below the purchase price before the peak: 5%% %d, 8%% %d, 10%% %d, 12%% %d, 15%% %d, 20%% %d of %d; of the %d sold on the first stop: %d, %d, %d, %d, %d, %d\n", ok[1], ok[2], ok[3], ok[4], ok[5], ok[6], n, s1, sv[1], sv[2], sv[3], sv[4], sv[5], sv[6] }' "$work/real-first2.tsv"; done
