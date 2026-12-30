#!/bin/sh
# The same questions asked of REAL data, from artifacts already on disk: the current baseline (live-rule rerun, five
# seeds k0-k4, 2000-2026) and the reference list of 6,144 real big winners (a breakout week on at least twice the usual
# volume, followed by at least a double within 52 weeks). Read only; no backtest is run. The trades, entry records and
# reference list are private (trading-results); only counts are printed.
# Part A: what happened to every name that reached the stop check. Part B: how all closed trades ended, by first-stop
# width. Part C: how far the real big winners got in their first eight weeks. Part D: how the first purchase of a caught
# one ended. The planted test's ordinary stocks and textbook winners are printed beside them on the same definitions.
# Usage: real_baseline.sh <trading-results> <lists-dir> <flat-dir> <work-dir> <data-dir>
set -eu
tr=$1; lists=$2; flat=$3; work=$4; data=$5
R=$tr/dev/experiments/live-rule-rerun-2026-12-28/results
mon=$tr/dev/experiments/scoring-axes-2026-12-07/profile-card/capture/breakouts-v13pit-12710.csv.gz
mkdir -p "$work"; export LC_ALL=C

echo "== A. Every name that reached the stop check"
for k in 0 1 2 3 4; do awk -F'\t' -v k=$k 'NR > 1 { n++; r[$4 == "placed" ? "order" : $6]++ }
  END { printf "real baseline seed k%s: %d rows; no usable stop %.1f%%, stop at or above entry %.1f%%, order %.1f%%, cash %.1f%%, other %.1f%%\n", k, n, 100 * r["No_structural_stop"] / n, 100 * r["Sized_to_zero"] / n, 100 * r["order"] / n, 100 * r["Insufficient_cash"] / n, 100 * (n - r["No_structural_stop"] - r["Sized_to_zero"] - r["order"] - r["Insufficient_cash"]) / n }' "$R/k$k/lrr-LR-k$k-s0-entries.tsv"; done
cat "$flat"/rows-*.tsv | awk -F'\t' '$3 == "Admitted" && $13 != "Not_reached" { n++; r[$13]++ }
  END { printf "planted markets, all stocks: %d rows; no usable stop %.1f%%, stop at or above entry %.1f%%, order %.1f%%, cash %.1f%%\n", n, 100 * r["No_structural_stop"] / n, 100 * r["Sized_to_zero"] / n, 100 * r["Funded"] / n, 100 * r["Insufficient_cash"] / n }'

echo; echo "== B. All closed trades: how they ended, and by width of the first stop"
for k in 0 1 2 3 4; do awk -F, -v k=$k -v OFS='\t' 'NR > 1 && $2 == "LONG" { print k, $1, "real", $3, $4, $5, $13, $16, $23, log(1 + $10 / 100) }' "$R/k$k/lrr-LR-k$k-s0-trades.csv"; done > "$work/real-trades.tsv"
{ cat "$work/real-trades.tsv"; awk -F'\t' -v OFS='\t' '$3 == "other" { $3 = "planted-ordinary"; print }' "$flat/all-trades.tsv"; } | awk -F'\t' '
  { g = $3; n[g]++; c = ($7 == "stop_loss") ? ($9 == 0 ? "1 first stop, never raised" : ($10 < 0 ? "2 raised stop, at a loss" : "3 raised stop, at a gain")) : ($7 == "laggard_rotation") ? ($10 < 0 ? "4 laggard sale, at a loss" : "5 laggard sale, at a gain") : "6 other"
    m[g, c]++; d[g, c] += $6; s[g, c] += $10; C[c] = 1; G[g] = 1; tot[g] += $10; D[g] += ($10 >= log(2)); W1 = ($8 < 0.02) ? "a 0-2%" : ($8 < 0.05) ? "b 2-5%" : ($8 < 0.08) ? "c 5-8%" : ($8 < 0.11) ? "d 8-11%" : "e 11-15%"; N[g, W1]++; F[g, W1] += (c ~ /^1/); L[g, W1] += $10; ww[W1] = 1 }
  END { for (g in G) { printf "%s: %d closed trades, doubled %d (%.1f%%), mean log gain %+.4f\n", g, n[g], D[g], 100 * D[g] / n[g], tot[g] / n[g]
      for (i = 1; i <= 6; i++) for (c in C) if (c ~ "^" i) printf "   %-28s %5d %5.1f%%  mean days %4.0f  mean log gain %+.3f\n", c, m[g, c], 100 * m[g, c] / n[g], m[g, c] ? d[g, c] / m[g, c] : 0, m[g, c] ? s[g, c] / m[g, c] : 0
      k5 = split("a 0-2%|b 2-5%|c 5-8%|d 8-11%|e 11-15%", z, "|"); for (i = 1; i <= k5; i++) printf "   first stop %-9s %5d trades (%4.1f%%), sold on it %5.1f%%, mean log gain %+.4f\n", z[i], N[g, z[i]], 100 * N[g, z[i]] / n[g], N[g, z[i]] ? 100 * F[g, z[i]] / N[g, z[i]] : 0, N[g, z[i]] ? L[g, z[i]] / N[g, z[i]] : 0 } }'

# reference winners: one per symbol per up-leg, as profile_capture.ml does it
gzip -dc "$mon" | awk -F, 'NR > 1 && $9 !~ /nan|inf/ && $9 + 0 >= 100 { print $1 "\t" $2 "\t" $10 "\t" $9 "\t" $3 "\t" $8 }' | sort -t"$(printf '\t')" -k1,1 -k2,2 | awk -F'\t' -v OFS='\t' '
  function jd(s,   y, m, d, a) { y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3
    return d + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
  { b = jd($2); if ($1 == ls && b <= lp) next; ls = $1; lp = b + 7 * $3; print $1, $2, b, lp, $4, $5, $6 }' > "$work/episodes.tsv"
printf '\nreference winners after one-per-up-leg: %d\n' "$(wc -l < "$work/episodes.tsv")"
# on the list in force at the breakout week?
for f in "$lists"/live-*.sexp; do d=$(basename "$f" .sexp | sed 's/^live-//'); tr '()' '\n\n' < "$f" | awk -v d="$d" '$1 == "symbol" { print d "\t" $2 }'; done > "$work/lists.tsv"
awk -F'\t' -v OFS='\t' 'FNR == NR { if ($1 != p) { D[++n] = $1; p = $1 } on[$1, $2] = 1; next }
  { b = $2; lo = 0; for (i = 1; i <= n; i++) if (D[i] <= b) lo = i; else break; print $0, (lo && ((D[lo], $1) in on)) ? 1 : 0 }' "$work/lists.tsv" "$work/episodes.tsv" > "$work/episodes-listed.tsv"
awk -F'\t' '{ n[$8]++ } END { printf "on the list in force at the breakout week: %d; not on it: %d\n", n[1], n[0] }' "$work/episodes-listed.tsv"

echo; echo "== C. How far real big winners got in the eight weeks from the breakout week"
for k in 0 1 2 3 4; do
  tr '()' '\n\n' < "$R/k$k/lrr-LR-k$k-s0-macro_trend.sexp" | awk '$1 == "date" { d = $2 } $1 == "trend" { print d "\t" $2 }' > "$work/macro-k$k.tsv"
  awk -F'\t' -v k=$k '
    function jd(s,   y, m, d, a) { y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3
      return d + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
    FILENAME ~ /macro-/ { j = jd($1); bear[j] = ($2 == "Bearish"); seen[j] = 1; next }
    FILENAME ~ /entries/ { if (FNR == 1 || $5 != "Long") next; r = ($4 == "placed") ? "O" : ($6 == "No_structural_stop") ? "N" : ($6 == "Sized_to_zero") ? "Z" : "C"; w[$2] = w[$2] " " jd($3) ":" r; next }
    { if ($8 != 1) next; tot++; b = $3; nb = 0; nf = 0; for (i = 0; i < 8; i++) for (q = -4; q <= 0; q++) if ((b + 7 * i + q) in seen) { nf++; nb += bear[b + 7 * i + q] }
      m = split(w[$1], a, " "); o = z = c = 0; o2 = z2 = c2 = 0; for (i = 1; i <= m; i++) { split(a[i], t, ":"); if (t[1] >= b && t[1] <= b + 49) { rows++; if (t[2] == "O") { o++; ro++ } else if (t[2] == "C") { c++; rc++ } else { z++; rz++ } } if (t[1] >= b && t[1] <= $4) { if (t[2] == "O") o2++; else if (t[2] == "C") c2++; else z2++ } }
      if (o) x["ordered"]++; else if (z) x["refused for the stop"]++; else if (c) x["cash or other limit"]++; else if (nf && nb == nf) x["market bearish all eight weeks"]++; else x["never reached the stop check, market open at least once"]++
      if (o2) y["ordered"]++; else if (z2) y["refused for the stop"]++; else if (c2) y["cash or other limit"]++; else y["never reached the stop check"]++ }
    END { printf "seed k%s, %d listed winners. First eight weeks:", k, tot; for (g in x) printf "  %s %d (%.1f%%);", g, x[g], 100 * x[g] / tot; printf "\n     rows at the stop check %d, refused for the stop %.1f%%, ordered %.1f%%, cash or other %.1f%%\n", rows, 100 * rz / rows, 100 * ro / rows, 100 * rc / rows
      printf "     breakout week to the peak:"; for (g in y) printf "  %s %d (%.1f%%);", g, y[g], 100 * y[g] / tot; print "" }' "$work/macro-k$k.tsv" "$R/k$k/lrr-LR-k$k-s0-entries.tsv" "$work/episodes-listed.tsv"
done

echo; echo "== D. How the first purchase of a caught real big winner ended (bought from the breakout week on, before the peak)"
for k in 0 1 2 3 4; do
  awk -v k=$k -v OFS='\t' '
    function jd(s,   y, m, d, a) { y = substr(s, 1, 4) + 0; m = substr(s, 6, 2) + 0; d = substr(s, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3
      return d + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
    FILENAME ~ /trades.csv$/ { if (FNR == 1) next; split($0, a, ","); if (a[2] != "LONG") next; s = a[1]; n[s]++; e[s, n[s]] = jd(a[3]); x[s, n[s]] = jd(a[4]); g[s, n[s]] = log(1 + a[10] / 100); t[s, n[s]] = a[13]; r[s, n[s]] = a[23]; wd[s, n[s]] = a[16]; ed[s, n[s]] = a[3]; xd[s, n[s]] = a[4]; pr[s, n[s]] = a[6]; next }
    FILENAME ~ /open_positions/ { if (FNR == 1) next; split($0, a, ","); s = a[1]; n[s]++; e[s, n[s]] = jd(a[3]); x[s, n[s]] = 9999999; g[s, n[s]] = 0; t[s, n[s]] = "open"; ed[s, n[s]] = a[3]; xd[s, n[s]] = "open"; pr[s, n[s]] = a[4]; next }
    { split($0, a, "\t"); s = a[1]; b = a[3]; p = a[4]; any = 0; best = 0; cnt = 0; kept = 0
      for (i = 1; i <= n[s]; i++) { if (e[s, i] <= p && x[s, i] >= b) { any = 1; kept += g[s, i] } if (e[s, i] >= b - 4 && e[s, i] < p) { cnt++; if (!best || e[s, i] < e[s, best]) best = i } }
      if (any) caught++; if (!best) next
      c = (t[s, best] == "open") ? "0 still open at the end of the run" : (x[s, best] >= p) ? "0 held to the peak or later" : (t[s, best] == "stop_loss") ? (r[s, best] == 0 ? "1 first stop, never raised" : (g[s, best] < 0 ? "2 raised stop, at a loss" : "3 raised stop, at a gain")) : (t[s, best] == "laggard_rotation") ? (g[s, best] < 0 ? "4 laggard sale, at a loss" : "5 laggard sale, at a gain") : "6 other"
      print k, s, a[2], ed[s, best], xd[s, best], c, g[s, best], log(1 + a[5] / 100), cnt, x[s, best] - e[s, best], wd[s, best], a[8], p - b, kept, pr[s, best], a[3], p }
    END { print "caught (any overlap) seed k" k ": " caught > "/dev/stderr" }' "$R/k$k/lrr-LR-k$k-s0-trades.csv" "$R/k$k/lrr-LR-k$k-s0-open_positions.csv" "$work/episodes-listed.tsv"
done > "$work/real-first.tsv" 2> "$work/real-first.log"; cat "$work/real-first.log"
awk -F'\t' '{ n++; m[$6]++; d[$6] += $10; g[$6] += $7; a[$6] += $8; rb[$6] += ($9 > 1); C[$6] = 1; loss += ($7 < 0); adv += $8; held += $7 }
  END { printf "first purchases, five seeds together: %d (%.1f a seed); ended at a loss %d (%.1f%%)\n", n, n / 5, loss, 100 * loss / n
    for (i = 0; i <= 6; i++) for (c in C) if (c ~ "^" i) printf "   %-36s %4d %5.1f%%  mean days %4.0f  mean log gain %+.3f  its winner made %+.3f  bought again %d\n", c, m[c], 100 * m[c] / n, d[c] / m[c], g[c] / m[c], a[c] / m[c], rb[c] }' "$work/real-first.tsv"
