#!/bin/sh
# Textbook winners that came out of Stage 1 against all others: catch rate for several definitions of "out of Stage 1",
# with a shuffle of the caught label inside each market (10,000 draws) for each definition. Post-hoc, explanatory only.
# Usage: stage1_perturb.sh <flat-dir> [rng-seed]
set -eu
flat=$1; rng=${2:-20261229}
for f in "$flat"/recount-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^recount-//')
  awk -F'\t' -v OFS='\t' -v s="$s" 'NR == FNR { if ($3 ~ /^textbook/ && $11 != "held") { a[$2] = $5; o[$2] = ($11 == "caught") } next }
    ($1 in a) && $2 < a[$1] { n[$1]++; st[$1, n[$1]] = $3 }
    END { for (x in a) { m = n[x]; w1 = st[x, m]; w2 = st[x, m - 1]; w4 = st[x, m - 3]; c1 = 0; for (i = m; i > m - 12 && i > 0; i--) if (st[x, i] == 1) c1++; c26 = 0; for (i = m; i > m - 26 && i > 0; i--) if (st[x, i] == 1) c26++
        print s, x, o[x], (w1 == 1), (w2 == 1), (w4 == 1), (c1 >= 1), (c1 >= 6), (c26 >= 13) } }' "$f" "$flat/stage-$s.tsv"
done > "$flat/stage1.tsv"
awk -F'\t' -v rng="$rng" 'BEGIN { srand(rng); split("Stage 1 in the last week before the start|Stage 1 two weeks before|Stage 1 four weeks before|Stage 1 in any of the last 12 weeks|Stage 1 in at least 6 of the last 12 weeks|Stage 1 in at least 13 of the last 26 weeks", d, "|") }
  { n++; sd[n] = $1; c[n] = $3; for (j = 1; j <= 6; j++) f[n, j] = $(j + 3); m[$1]++; idx[$1, m[$1]] = n }
  END { for (j = 1; j <= 6; j++) { a = b = ca = cb = 0; for (i = 1; i <= n; i++) if (f[i, j]) { a++; ca += c[i] } else { b++; cb += c[i] } A[j] = a; B[j] = b; gap[j] = ca / a - cb / b; printf "%-46s %3d of %4d = %5.1f %%   others %3d of %4d = %4.1f %%", d[j], ca, a, 100 * ca / a, cb, b, 100 * cb / b; printf "\n" }
    for (r = 1; r <= 10000; r++) { for (s in m) { k = m[s]; for (i = 1; i <= k; i++) p[i] = c[idx[s, i]]; for (i = k; i > 1; i--) { q = 1 + int(rand() * i); t = p[i]; p[i] = p[q]; p[q] = t } for (i = 1; i <= k; i++) z[idx[s, i]] = p[i] }
      for (j = 1; j <= 6; j++) { ca = cb = 0; for (i = 1; i <= n; i++) if (f[i, j]) ca += z[i]; else cb += z[i]; if (ca / A[j] - cb / B[j] >= gap[j]) hit[j]++ } }
    for (j = 1; j <= 6; j++) printf "%-46s gap %+.4f, reached in %d of 10000 shuffles\n", d[j], gap[j], hit[j] }' "$flat/stage1.tsv"
