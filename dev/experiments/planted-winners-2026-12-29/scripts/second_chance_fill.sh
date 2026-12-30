#!/bin/sh
# Follow-up of second_chance.sh. For each missed stock take the first Friday on which the second-chance buy would have
# passed every gate with the pullback-week stop. Place the order the strategy places (trigger = buy level E, limit 2 %
# above E, waits up to 52 weeks). When does it fill, is that before half-way, and does the price then ever trade below
# the first stop (4 % under the pullback-week low) before the window ends? Descriptive: no raised stops, no laggard
# rule, no cash limit, no profit claim. Usage: second_chance_fill.sh <flat-dir>   (needs second-chance-hits.tsv)
# Writes <flat-dir>/second-chance-fill.tsv: seed symbol kind date close E stop fill_date fill_price half end stopped
set -eu
F=$1
: > "$F/second-chance-fill.part"
for seed in $(seq 100 119); do
  { awk -F'\t' '{ print "W\t" $2 "\t" $5 "\t" $6 "\t" $7 }' "$F/recount-$seed.tsv"
    awk -F'\t' -v s="$seed" '$1 == s && $5 == "missed" && $31 && $33 && !seen[$2]++ { print "H\t" $2 "\t" $3 "\t" $4 "\t" $8 "\t" $21 "\t" $28 "\t" $29 }' "$F/second-chance-hits.tsv"
    gzip -dc "$F/bars-$seed.tsv.gz" | awk '{ print "B\t" $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 }'; } |
  awk -F'\t' -v OFS='\t' -v s="$seed" '
    $1 == "W" { half[$2] = $4; end[$2] = $5; next }
    $1 == "H" { kind[$2] = ($3 == "placebo") ? ($4 ~ /^textbook/ ? "placebo-text" : "placebo-plain") : ($3 ~ /^textbook/ ? "textbook" : "plain"); d[$2] = $5; c[$2] = $6; e[$2] = $7; st[$2] = 0.96 * $8; next }
    !($2 in d) { next }
    $3 <= d[$2] { next }
    { if (!($2 in fd)) { n[$2]++; if (n[$2] > 260) next
        if (($5 + 0) >= e[$2] && ($6 + 0) <= 1.02 * e[$2]) { fd[$2] = $3; o = $4 + 0; fp[$2] = (o >= e[$2] && o <= 1.02 * e[$2]) ? o : (o < e[$2] ? e[$2] : 1.02 * e[$2]) } next }
      if ($3 <= end[$2] && ($6 + 0) <= st[$2] && !($2 in out)) out[$2] = $3 }
    END { for (k in d) print s, k, kind[k], d[k], c[k], e[k], st[k], (k in fd) ? fd[k] : "-", (k in fd) ? fp[k] : "-", half[k], end[k], (k in out) ? out[k] : "-" }' >> "$F/second-chance-fill.part"
done
mv "$F/second-chance-fill.part" "$F/second-chance-fill.tsv"
awk -F'\t' '{ g = $3; n[g]++; x = $5 / $6 - 1; ov[g] += (x > 0.02); w = 1 - $7 / $6; W[g] += w
    f = ($8 != "-" && $8 < $10); fl[g] += f; if (f) { sv[g] += ($12 == "-"); so[g] += ($12 != "-") } if (x > 0.02 && f) fo[g]++ }
  END { split("textbook plain placebo-text placebo-plain", G, " ")
    printf "%-14s %6s %22s %18s %24s %22s %20s\n", "missed stocks", "orders", "close > 2 % above E", "mean stop width", "filled before half-way", "of these from above", "then never stopped"
    for (i = 1; i <= 4; i++) { g = G[i]; if (n[g]) printf "%-14s %6d %14d %5.1f%% %16.1f%% %16d %5.1f%% %22d %12d of %d\n", g, n[g], ov[g], 100 * ov[g] / n[g], 100 * W[g] / n[g], fl[g], 100 * fl[g] / n[g], fo[g], sv[g], fl[g] } }' "$F/second-chance-fill.tsv"
