#!/bin/sh
# Follow-up of age_limit_lifted.sh. For each missed stock take the first Friday (start to half-way) on which it was in
# Stage 2 and refused at the stage gate, although volume and relative strength passed and the usual stop search gave a
# usable stop: refused for age alone. Place the order the strategy places (trigger E, limit 2 % above E, waits up to 52
# weeks). When does it fill, is that before half-way, and does the price then trade below the first stop before the
# window ends? Descriptive: no raised stops, no laggard rule, no cash limit, no top-20 cut, no profit claim.
# Usage: age_only_fill.sh <flat-dir>
# Writes <flat-dir>/age-only-fill.tsv: seed symbol group date close E stop fill_date fill_price half end stopped move
set -eu
F=$1
: > "$F/age-only-fill.part"
for seed in $(seq 100 119); do
  { awk -F'\t' '{ print "W\t" $2 "\t" $5 "\t" $6 "\t" $7 "\t" $10 }' "$F/recount-$seed.tsv"
    awk -F'\t' '$5 == "missed" && $9 == "S" && $23 == 2 && $10 == "ok" && $17 + 0 >= 1.5 && $24 !~ /Negative_declining/ && !seen[$2]++ {
      print "H\t" $2 "\t" $3 "\t" $4 "\t" $8 "\t" $21 "\t" $22 "\t" $14 "\t" $7 }' "$F/swj-$seed.tsv"
    gzip -dc "$F/bars-$seed.tsv.gz" | awk '{ print "B\t" $1 "\t" $2 "\t" $3 "\t" $4 "\t" $5 "\t" $6 }'; } |
  awk -F'\t' -v OFS='\t' -v s="$seed" '
    $1 == "W" { half[$2] = $4; end[$2] = $5; ec[$2] = $6; next }
    $1 == "H" { kind[$2] = ($3 == "placebo") ? ($4 ~ /^textbook/ ? "placebo-text" : "placebo-plain") : ($3 ~ /^textbook/ ? "textbook" : "plain"); d[$2] = $5; c[$2] = $6; e[$2] = $7; x = $8 + 0; if (x < 0) x = -x; st[$2] = $7 * (1 - x); wk[$2] = $9; next }
    !($2 in d) || $3 <= d[$2] { next }
    { if (!($2 in fd)) { n[$2]++; if (n[$2] > 260) next
        if (($5 + 0) >= e[$2] && ($6 + 0) <= 1.02 * e[$2]) { fd[$2] = $3; o = $4 + 0; fp[$2] = (o >= e[$2] && o <= 1.02 * e[$2]) ? o : (o < e[$2] ? e[$2] : 1.02 * e[$2]) } next }
      if ($3 <= end[$2] && ($6 + 0) <= st[$2] && !($2 in out)) out[$2] = $3 }
    END { for (k in d) print s, k, kind[k], d[k], c[k], e[k], st[k], (k in fd) ? fd[k] : "-", (k in fd) ? fp[k] : "-", half[k], end[k], (k in out) ? out[k] : "-", (k in fd) ? log(ec[k] / fp[k]) : "-", wk[k] }' >> "$F/age-only-fill.part"
done
mv "$F/age-only-fill.part" "$F/age-only-fill.tsv"
awk -F'\t' '{ g = $3; for (t = 0; t <= 1; t++) { if (t == 0 && $14 > 7) continue
      n[g,t]++; x = $5 / $6 - 1; ov[g,t] += (x > 0.02); W[g,t] += 1 - $7 / $6; f = ($8 != "-" && $8 < $10); fl[g,t] += f
      if (f) { sv[g,t] += ($12 == "-"); if (x > 0.02) fo[g,t]++ } } }
  END { split("textbook plain placebo-text placebo-plain", G, " "); split("731 776 4121 4073", N, " ")
    for (t = 0; t <= 1; t++) { print (t ? "== first such Friday anywhere from the start to half-way" : "== first such Friday in weeks 0-7")
      printf "%-14s %8s %16s %22s %16s %24s %26s %20s\n", "", "missed", "refused for age only", "close > 2 % above E", "mean stop width", "filled before half-way", "share of all missed stocks", "then never stopped"
      for (i = 1; i <= 4; i++) { g = G[i]; if (n[g,t]) printf "%-14s %8d %16d %14d %5.1f%% %15.1f%% %16d %5.1f%% %25.1f%% %14d of %d\n", g, N[i], n[g,t], ov[g,t], 100 * ov[g,t] / n[g,t], 100 * W[g,t] / n[g,t], fl[g,t], 100 * fl[g,t] / n[g,t], 100 * fl[g,t] / N[i], sv[g,t], fl[g,t] } } }' "$F/age-only-fill.tsv"
