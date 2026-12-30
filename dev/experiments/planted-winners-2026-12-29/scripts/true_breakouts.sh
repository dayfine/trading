#!/bin/sh
# Textbook winners split by whether the start week closed above its own 40-week high (a breakout in fact), with the
# catch rate, a bootstrap over markets, and the furthest step in weeks 0-7. Usage: true_breakouts.sh <flat-dir>
set -eu
awk -F'\t' '
  function rank(r) { if (r == "market") return 1; if (r ~ /^stage[134]/) return 2; if (r == "weak-sector") return 3; if (r ~ /^stage2/) return 4; if (r == "rs" || r == "grade-or-top20" || r == "volume") return 5; if (r ~ /^stop:/) return 7; if (r == "cash" || r == "volume-share" || r == "not-reached") return 6; if (r == "order") return 8; if (r == "held-or-waiting") return 9; return 0 }
  function pct(v, n, p,  i, j, t) { for (i = 2; i <= n; i++) { t = v[i]; for (j = i - 1; j > 0 && v[j] > t; j--) v[j + 1] = v[j]; v[j + 1] = t } return v[int(p * n) + 1] }
  FILENAME ~ /base-1/ { if ($3 == "textbook" && $5 != "NA") { t = ($7 >= 1) ? "above" : "below"; q[$1, $2] = t; t2[$1, $2] = ($8 >= 1) ? "above" : "below" } next }
  $3 == "textbook" { k = $1 SUBSEP $2; o[k] = $4; sd[k] = $1; x = rank($7); if (x > m[k]) m[k] = x }
  END { srand(20261229)
    for (pass = 1; pass <= 2; pass++) { delete n; delete c; delete f; delete mn; delete mc
      for (k in o) { b = (pass == 1) ? q[k] : t2[k]; if (o[k] == "held") continue; n[b]++; mn[b, sd[k]]++; if (o[k] == "caught") { c[b]++; mc[b, sd[k]]++ } else f[b, m[k]]++ }
      print (pass == 1) ? "start week closes above its own 40-week high" : "start week closes above the entry level E (highest high 8-51 weeks back + 0.5 %)"
      printf "  %-6s %5s %7s %7s %18s | %7s %8s %8s %8s %6s %9s %10s\n", "", "n", "caught", "mean", "95% interval", "market", "St1/3/4", "weaksec", "St2gate", "other", "stopgeom", "order/held"
      split("above below", G, " "); for (i = 1; i <= 2; i++) { b = G[i]; mk = 0; for (s = 100; s <= 119; s++) if (mn[b, s]) r[++mk] = mc[b, s] / mn[b, s]
        tot = 0; for (j = 1; j <= mk; j++) tot += r[j]; B = 2000; for (z = 1; z <= B; z++) { u = 0; for (j = 1; j <= mk; j++) u += r[int(rand() * mk) + 1]; v[z] = u / mk }
        lo = pct(v, B, 0.025); hi = v[int(0.975 * B) + 1]
        printf "  %-6s %5d %7d %6.1f%%   (%5.1f - %5.1f) | %7d %8d %8d %8d %6d %9d %10d\n", b, n[b], c[b], 100 * tot / mk, 100 * lo, 100 * hi, f[b, 1], f[b, 2], f[b, 3], f[b, 4], f[b, 5] + f[b, 6], f[b, 7], f[b, 8] + f[b, 9] } } }' "$1"/base-1*.tsv "$1/early-weeks.tsv"
