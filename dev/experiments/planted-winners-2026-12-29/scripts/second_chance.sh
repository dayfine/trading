#!/bin/sh
# Access count for the default-off "second-chance" buy (enable_continuation_buys, detector
# trading/analysis/weinstein/continuation/lib/continuation.ml with its default settings): in Stage 2, 30-week average
# up at least 1 % over four weeks, a close within 5 % of that average on one of the eight weeks before, a tight range
# (at most 10 % wide) over the four weeks before, and this week's close above that range. A hit passes the stage gate
# at any age. The buy level is the top of the range x 1.005. Two stops are tried: the usual search (low after the
# 90-day high, dip of 8 %) and the option continuation_stop_at_pullback_low (4 % under the low of the pullback week);
# both must sit within 15 % under the buy level. Fridays from the start to half-way. Says nothing about profit; the
# half-dollar nudge is ignored. Usage: second_chance.sh <flat-dir> [seeds...]
# Writes <flat-dir>/second-chance-hits.tsv: the 27 columns of swj-<seed>.tsv, 28 buy level, 29 low of the pullback week,
# 30 usual stop usable, 31 pullback stop usable, 32 in the log, 33 volume and relative strength pass.
set -eu
F=$1; shift
[ $# -gt 0 ] || set -- $(seq 100 119)
: > "$F/second-chance-hits.part"; : > "$F/second-chance-pop.part"
for seed in "$@"; do
  cut -f1-6 "$F/swj-$seed.tsv" | sort -u >> "$F/second-chance-pop.part"
  { awk -F'\t' '{ print "S\t" $1 "\t" $2 "\t" $3 "\t" $6 "\t" $7 }' "$F/stage-$seed.tsv"; sed 's/^/W	/' "$F/swj-$seed.tsv"; gzip -dc "$F/bars-$seed.tsv.gz" | awk '{ print "B\t" $1 "\t" $2 "\t" $4 "\t" $5 "\t" $6 }'; } |
  awk -F'\t' '
    $1 == "S" { st[$2 "," $3] = $4; ma[$2 "," $3] = $5; sl[$2 "," $3] = $6; fri[$3] = 1; next }
    $1 == "W" { n++; row[n] = substr($0, 3); key[n] = $3 "," $9; need[$3 "," $9] = 1; next }
    { if ($2 != sym) { sym = $2; w = 0; h = 0; l = 1e18 }
      if ($4 > h) h = $4; if ($5 < l) l = $5
      if (!($3 in fri)) next
      k = $2 "," $3; w++; H[w] = h; L[w] = l; C[w] = $6; R[w] = ((k in ma) && ma[k] > 0) ? $6 / ma[k] : -1; h = 0; l = 1e18
      if (!(k in need) || w < 9) next
      if (st[k] != 2 || sl[k] < 0.01) next
      p = 0; for (o = 1; o <= 8 && !p; o++) if (R[w-o] >= 0.95 && R[w-o] <= 1.05) p = o
      if (!p) next
      hi = 0; lo = 1e18; s = 0; for (o = 1; o <= 4; o++) { if (H[w-o] > hi) hi = H[w-o]; if (L[w-o] < lo) lo = L[w-o]; s += C[w-o] }
      if ((hi - lo) / (s / 4) > 0.10 || C[w] <= hi) next
      hit[k] = sprintf("%.6f\t%.6f", hi * 1.005, L[w-p]) }
    END { for (i = 1; i <= n; i++) if (key[i] in hit) print row[i] "\t" hit[key[i]] }' |
  awk -F'\t' -v OFS='\t' '{ e = $28; low = $19 * $22 * (1 - $13)
    a = ($12 > 0 && $13 >= 0.08 && 0.96 * low < e && 1 - 0.96 * low / e <= 0.15); b = (0.96 * $29 < e && 1 - 0.96 * $29 / e <= 0.15)
    see = ($9 ~ /^[SVRONZMAX]$/); v = see && ($17 + 0 >= 1.5) && ($24 !~ /Negative_declining/)
    print $0, a + 0, b + 0, see + 0, v + 0 }' >> "$F/second-chance-hits.part"
done
mv "$F/second-chance-hits.part" "$F/second-chance-hits.tsv"
awk -F'\t' '
  function mark(k, i) { all[i, k] = 1; if (early) first[i, k] = 1 }
  { g = ($3 == "placebo") ? ($4 ~ /^textbook/ ? "placebo-text" : "placebo-plain") : ($3 ~ /^textbook/) ? "textbook" : "plain"; k = $1 "," $2 }
  $5 != "missed" { next }
  FNR == NR { grp[k] = g; next }
  { early = ($7 <= 7); a = $30; b = $31; see = $32; v = $33
    mark(k, 1); if (see) mark(k, 2); if (v) mark(k, 3); if (v && a) mark(k, 4)
    if (v && b) { mark(k, 5); if ($9 == "S") mark(k, 6); if ($9 ~ /[NZ]/) mark(k, 7) } }
  END { for (k in grp) { g = grp[k]; n[g]++; for (i = 1; i <= 7; i++) { A[g, i] += ((i, k) in all); E[g, i] += ((i, k) in first) } }
    split("textbook plain placebo-text placebo-plain", G, " ")
    for (t = 0; t <= 1; t++) { print (t ? "== start to half-way" : "== first eight Fridays") " (missed stocks with at least one such Friday)"
      printf "%-14s %6s %14s %14s %14s %14s %16s %16s %16s\n", "", "n", "pattern hit", "+ in the log", "+ volume, RS", "+ usual stop", "+ pullback stop", "that wk: too old", "that wk: no stop"
      for (j = 1; j <= 4; j++) { g = G[j]; printf "%-14s %6d", g, n[g]; for (i = 1; i <= 7; i++) { x = t ? A[g, i] : E[g, i]; printf "  %5d %5.1f%%", x, n[g] ? 100 * x / n[g] : 0 } printf "\n" } } }' "$F/second-chance-pop.part" "$F/second-chance-hits.tsv"
rm -f "$F/second-chance-pop.part"
