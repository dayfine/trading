#!/bin/sh
# Split every no-structural-stop refusal by its reason (re-derived from the rebuilt bars, stop_rederive.sh).
# Usage: stop_split.sh <flat-dir>
set -eu
flat=$1
echo "A. all refused long rows, whole markets, 20 seeds"
cat "$flat"/stops-*.tsv | awk -F'\t' '$4 == "No_structural_stop" { n[$15]++; t++; if ($15 == "high_today") hs++; else if ($9 <= 4) hw++ }
  END { for (v in n) printf "  %-18s %6d  %.1f %%\n", v, n[v], 100 * n[v] / t; printf "  total %d\n", t }' | sort
echo "B. refused rows of planted stocks inside start..half-way, by group"
cat "$flat"/sw-*.tsv | awk -F'\t' '{ g = ($3 == "placebo") ? "placebo-" ($4 ~ /^textbook/ ? "text" : "plain") : ($3 ~ /^textbook/ ? "textbook" : "plain") }
  $9 == "N" { n[g, $10]++; t[g]++ }
  END { split("high_today dip_under_8 low_too_far_below low_too_far_above", v, " "); printf "  %-14s %7s", "group", "rows"; for (i = 1; i <= 4; i++) printf " %18s", v[i]; print ""
    for (g in t) { printf "  %-14s %7d", g, t[g]; for (i = 1; i <= 4; i++) printf " %10d %5.1f %%", n[g, v[i]], 100 * n[g, v[i]] / t[g]; print "" } }'
echo "C. textbook stocks: refused rows by week from the start"
cat "$flat"/sw-*.tsv | awk -F'\t' '$3 ~ /^textbook/ && $9 == "N" { w = ($7 >= 12) ? "12+" : ($7 >= 8 ? "8-11" : $7); n[w, $10]++; t[w]++ }
  END { split("0 1 2 3 4 5 6 7 8-11 12+", o, " "); split("high_today dip_under_8 low_too_far_below low_too_far_above", v, " ")
    for (i = 1; i <= 10; i++) { w = o[i]; printf "  week %-5s %5d", w, t[w]; for (j = 1; j <= 4; j++) printf " %18s %5.1f %%", v[j], (t[w] ? 100 * n[w, v[j]] / t[w] : 0); print "" } }'
echo "D. one row per missed stock that ended at stop_check: reasons seen across its refused weeks"
cat "$flat"/sw-*.tsv | awk -F'\t' '$5 == "missed" && $6 == "stop_check" && $9 == "N" { k = $1 SUBSEP $2; g[k] = ($3 == "placebo") ? "placebo" : ($3 ~ /^textbook/ ? "textbook" : "plain"); if (!(k in c)) first[k] = $10; c[k]++; last[k] = $10
    a = ($10 == "low_too_far_above" || $10 == "low_too_far_below") ? "low_too_far" : $10; if (!((k, a) in s)) { s[k, a] = 1; m[k] = m[k] (m[k] ? "+" : "") a } r[k, a]++ }
  END { for (k in c) { x = g[k]; n[x]++; w[x] += c[k]; h = ((k, "high_today") in s) ? 1 : 0; d = ((k, "dip_under_8") in s) ? 1 : 0; f = ((k, "low_too_far") in s) ? 1 : 0
      z = (h + d + f > 1) ? "more than one reason" : h ? "only high_today" : d ? "only dip_under_8" : "only low_too_far"; q[x, z]++; any[x, "high_today"] += h; any[x, "dip_under_8"] += d; any[x, "low_too_far"] += f
      b = "high_today"; if (r[k, "dip_under_8"] > r[k, b]) b = "dip_under_8"; if (r[k, "low_too_far"] > r[k, b]) b = "low_too_far"; top[x, b]++ 
      if (r[k, "low_too_far"] == 0) never_far[x]++ }
    for (x in n) { printf "  %-9s stocks %4d, refused weeks per stock %.1f\n", x, n[x], w[x] / n[x]
      split("only high_today|only dip_under_8|only low_too_far|more than one reason", o, "|"); for (i = 1; i <= 4; i++) printf "      %-22s %4d %5.1f %%\n", o[i], q[x, o[i]], 100 * q[x, o[i]] / n[x]
      split("high_today dip_under_8 low_too_far", u, " "); for (i = 1; i <= 3; i++) printf "      ever %-14s %4d %5.1f %%   most frequent %4d %5.1f %%\n", u[i], any[x, u[i]], 100 * any[x, u[i]] / n[x], top[x, u[i]], 100 * top[x, u[i]] / n[x]
      printf "      never a low to use (only the first two reasons) %d %.1f %%\n", never_far[x], 100 * never_far[x] / n[x] } }'
