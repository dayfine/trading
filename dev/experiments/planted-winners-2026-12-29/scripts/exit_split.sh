#!/bin/sh
# How the caught winners were sold, and where the planted advance went: before we bought, held, after we sold.
# Reads caught-trades.tsv and recount-*.tsv. Usage: exit_split.sh <flat-dir>
set -eu
flat=$1
cat "$flat"/recount-*.tsv "$flat/caught-trades.tsv" | awk -F'\t' '
  NF == 20 { if ($11 == "caught" && $3 != "placebo") { k = $1 "," $2; kind[k] = $3; eve[k] = $8; endc[k] = $10; mv[k] = $16; kept[k] = $15 } next }
  { k = $1 "," $2; i = ++n[k]; e[k, i] = $11; x[k, i] = $12; g[k, i] = $16; ex[k, i] = $9; w[k] = $6; tr[k, i] = $13; r[k, i] = $15; dh[k, i] = $10; fs[k, i] = $14; fi[k, i] = $18; fo[k, i] = $19; left[k, i] = $20; ma[k, i] = $21 }
  END {
    ng = split("textbook-3x textbook-8x textbook plain-3x plain-8x plain all", G, " ")
    for (k in kind) { # class of the first trade
      c = (ex[k, 1] == "open" || ex[k, 1] > w[k]) ? "1 held to the end of the window" : (tr[k, 1] == "stop_loss") ? ((r[k, 1] == 0) ? "2 first stop, never raised" : (g[k, 1] < 0) ? "3 raised stop, at a loss" : "4 raised stop, at a gain") : ((g[k, 1] < 0) ? "5 laggard sale, at a loss" : "6 laggard sale, at a gain")
      split(kind[k], q, "-"); m = split(kind[k] " " q[1] " all", H, " ")
      b = log(e[k, 1] / eve[k]); h = 0; for (i = 1; i <= n[k]; i++) h += g[k, i]; bet = 0; for (i = 2; i <= n[k]; i++) bet += log(e[k, i] / x[k, i - 1]); a = left[k, n[k]]; t = mv[k]
      for (j = 1; j <= m; j++) { z = H[j]; N[z]++; B[z] += b; HH[z] += h; BT[z] += bet; A[z] += a; T[z] += t; y = z SUBSEP c; C[c] = 1; nc[y]++; cb[y] += b; ch[y] += h; ca[y] += a + bet; ct[y] += t; cd[y] += dh[k, 1]; if (ma[k, 1] != "" && ma[k, 1] >= 1.5) up[y]++; if (n[k] > 1) again[y]++ } }
    print "Where the planted log advance went, pooled over caught winners (sums of logs; % of the advance)"
    printf "%-12s %4s %8s | %17s %17s %17s %17s\n", "group", "n", "advance", "gone before buying", "earned while held", "between trades", "after the last sale"
    for (j = 1; j <= ng; j++) { z = G[j]; printf "%-12s %4d %8.2f | %8.2f %6.1f%% %9.2f %6.1f%% %9.2f %6.1f%% %9.2f %6.1f%%\n", z, N[z], T[z], B[z], 100 * B[z] / T[z], HH[z], 100 * HH[z] / T[z], BT[z], 100 * BT[z] / T[z], A[z], 100 * A[z] / T[z] }
    print ""; print "By how the FIRST purchase ended"
    nn = asorti_(C, D)
    for (j = 1; j <= ng; j++) { z = G[j]; if (z !~ /^(textbook|plain|all)$/) continue; print z; printf "  %-34s %4s %6s %9s | %10s %10s %10s | %8s %8s %8s\n", "first purchase ended by", "n", "%", "mean days", "advance", "held", "after", "held %", "rose 50%", "rebought"
      for (i = 1; i <= nn; i++) { y = z SUBSEP D[i]; if (nc[y]) printf "  %-34s %4d %5.1f%% %9.0f | %10.2f %10.2f %10.2f | %7.1f%% %8d %8d\n", D[i], nc[y], 100 * nc[y] / N[z], cd[y] / nc[y], ct[y], ch[y], ca[y], 100 * ch[y] / ct[y], up[y], again[y] } } }
  function asorti_(a, b,  i, j, m, t) { m = 0; for (i in a) b[++m] = i; for (i = 2; i <= m; i++) { t = b[i]; for (j = i - 1; j > 0 && b[j] > t; j--) b[j + 1] = b[j]; b[j + 1] = t } return m }'
