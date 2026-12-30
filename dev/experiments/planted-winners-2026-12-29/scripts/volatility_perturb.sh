#!/bin/sh
# Does the volatility split survive other cuts, and chance? Textbook winners only. Halves, thirds, quarters, fifths; both
# rise speeds apart; then a shuffle test: volatility reassigned at random among winners of the same kind, 10,000 times.
# Usage: volatility_perturb.sh <flat-dir> [rng-seed]
set -eu
flat=$1; seed=${2:-20261229}
awk -F'\t' -v seed="$seed" '
  FILENAME ~ /caught-trades/ { if ($7 == 1) h[$1 "," $2] = ($9 == "open" || $9 > $6); next }
  $3 ~ /^textbook/ && $4 != "held" { n++; v[n] = $5; b[n] = $6; kd[n] = $3; k = $1 "," $2; c[n] = ($4 == "caught"); s[n] = c[n] ? h[k] : 0 }
  function sortv(x, idx, m,  i, j, t, g) { for (g = int(m / 2); g > 0; g = int(g / 2)) for (i = g + 1; i <= m; i++) { t = idx[i]; for (j = i; j > g && x[idx[j - g]] > x[t]; j -= g) idx[j] = idx[j - g]; idx[j] = t } }
  function show(name, x, kindre, q,  i, m, t, id, N, C, H, line) { m = 0; for (i = 1; i <= n; i++) if (kd[i] ~ kindre) id[++m] = i; sortv(x, id, m); for (i = 1; i <= m; i++) { t = int((i - 1) * q / m) + 1; N[t]++; C[t] += c[id[i]]; H[t] += s[id[i]] } line = ""; for (t = 1; t <= q; t++) line = line sprintf("  %d/%d=%.1f%% held %d", C[t], N[t], 100 * C[t] / N[t], H[t]); printf "%-34s%s\n", name, line }
  END { show("window volatility, halves", v, "^textbook", 2); show("thirds", v, "^textbook", 3); show("quarters", v, "^textbook", 4); show("fifths", v, "^textbook", 5); show("textbook-3x, thirds", v, "3x", 3); show("textbook-8x, thirds", v, "8x", 3); show("base volatility, thirds", b, "^textbook", 3)
    # statistic 1: catch rate top third minus bottom third; statistic 2: share held to the end among caught, bottom third minus top third
    for (i = 1; i <= n; i++) id[i] = i; sortv(v, id, n); for (i = 1; i <= n; i++) th[id[i]] = int((i - 1) * 3 / n) + 1
    for (i = 1; i <= n; i++) { CC[th[i]] += c[i]; HH[th[i]] += s[i]; NN[th[i]]++ } d1 = CC[3] / NN[3] - CC[1] / NN[1]; d2 = HH[1] / CC[1] - HH[3] / CC[3]
    srand(seed); B = 10000; for (i = 1; i <= n; i++) if (c[i]) { cn++; cs[cn] = s[i]; ct[cn] = th[i] }
    for (r = 1; r <= B; r++) { split("", a); split("", z); for (i = 1; i <= n; i++) p[i] = th[i]; for (i = n; i > 1; i--) { j = int(rand() * i) + 1; t = p[i]; p[i] = p[j]; p[j] = t } for (i = 1; i <= n; i++) a[p[i]] += c[i]; if (a[3] / NN[3] - a[1] / NN[1] >= d1) g1++
      for (i = 1; i <= cn; i++) q[i] = ct[i]; for (i = cn; i > 1; i--) { j = int(rand() * i) + 1; t = q[i]; q[i] = q[j]; q[j] = t } for (i = 1; i <= cn; i++) z[q[i]] += cs[i]; if (z[1] / CC[1] - z[3] / CC[3] >= d2) g2++ }
    printf "catch, top third minus bottom third %.4f, shuffles at least as large %d of %d\nheld to the end among caught, bottom minus top third %.4f, shuffles at least as large %d of %d\n", d1, g1, B, d2, g2, B }' "$flat/caught-trades.tsv" "$flat/vol.tsv"
