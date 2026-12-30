#!/bin/sh
# All closed trades in the 20 markets: how they ended, by group and by the width of the first stop. A trade belongs to a
# winner when it was bought inside that winner's window; every other trade is "other". Writes all-trades.tsv:
# 1 seed 2 symbol 3 group 4 entry 5 exit 6 days 7 trigger 8 first_stop 9 raises 10 log_gain 11 position_id
# Usage: all_trades.sh <art-dir> <flat-dir>
set -eu
art=$1; flat=$2
for f in "$flat"/recount-*.tsv; do s=$(basename "$f" .tsv | sed 's/^recount-//')
  awk -v s="$s" -v OFS='\t' 'FNR == NR { split($0, a, "\t"); if (a[3] != "placebo") { K[a[2]] = a[3]; S[a[2]] = a[5]; E[a[2]] = a[7] } next }
    FNR > 1 { split($0, t, ","); k = t[1]; g = "other"; if ((k in K) && t[3] >= S[k] && t[3] <= E[k]) g = (K[k] ~ /^textbook/) ? "textbook" : "plain"; print s, k, g, t[3], t[4], t[5], t[13], t[16], t[23], log(t[7] / t[6]), t[20] }' "$f" "$art/pw-$s-trades.csv"
done > "$flat/all-trades.tsv"
awk -F'\t' '
  { g = $3; c = ($7 == "stop_loss") ? ($9 == 0 ? "first stop" : ($10 < 0 ? "raised stop, loss" : "raised stop, gain")) : ($7 == "laggard_rotation") ? ($10 < 0 ? "laggard, loss" : "laggard, gain") : $7; n[g]++; m[g, c]++; d[g, c] += $6; s[g, c] += $10; C[c] = 1; G[g] = 1; w = ($8 < 0.02) ? "a 0-2%" : ($8 < 0.05) ? "b 2-5%" : ($8 < 0.08) ? "c 5-8%" : ($8 < 0.11) ? "d 8-11%" : "e 11-15%"; W[w] = 1; for (z = 1; z <= 2; z++) { h = (z == 1) ? "all" : g; N[h, w]++; if (c == "first stop") F[h, w]++; if ($6 <= 7) Q[h, w]++; R[h, w] += $10; if (exp($10) >= 2) D[h, w]++ } if ($10 >= log(2)) dbl[g]++; tot[g] += $10 }
  END { for (g in G) { printf "%s: %d trades, mean log gain %+.4f, doubled or better %d\n", g, n[g], tot[g] / n[g], dbl[g]; for (c in C) if (m[g, c]) printf "%-9s %-20s %5d %5.1f%%  mean days %5.0f  mean log gain %+.3f\n", g, c, m[g, c], 100 * m[g, c] / n[g], d[g, c] / m[g, c], s[g, c] / m[g, c] }
    print ""; print "By width of the first stop: trades, sold on the first stop, sold within 7 days, doubled, mean log gain"
    for (h in G) H[h] = 1; H["all"] = 1; for (h in H) for (w in W) if (N[h, w]) printf "%-9s %-9s %5d %5.1f%% %5.1f%% %4d %+.4f\n", h, w, N[h, w], 100 * F[h, w] / N[h, w], 100 * Q[h, w] / N[h, w], D[h, w], R[h, w] / N[h, w] }' "$flat/all-trades.tsv"
