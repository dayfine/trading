#!/bin/sh
# Textbook winners by the strategy's stage in the week before the start: caught, or the furthest step in weeks 0-7.
# Usage: by_prior_stage.sh <flat-dir>
set -eu
awk -F'\t' '
  function rank(r) { if (r == "market") return 1; if (r ~ /^stage[134]/) return 2; if (r == "weak-sector") return 3; if (r ~ /^stage2/) return 4; if (r == "rs" || r == "grade-or-top20" || r == "volume") return 5; if (r ~ /^stop:/) return 7; if (r == "cash" || r == "volume-share" || r == "not-reached") return 6; if (r == "order") return 8; if (r == "held-or-waiting") return 9; return 0 }
  FILENAME ~ /start-stage/ { if ($6 == -1 && $3 == "textbook") p[$1, $2] = ($7 == 2) ? ($8 <= 4 ? "Stage 2, up to 4 weeks" : $8 <= 13 ? "Stage 2, 5-13 weeks" : "Stage 2, over 13 weeks") : "Stage " $7; next }
  $3 == "textbook" { k = $1 SUBSEP $2; o[k] = $4; x = rank($7); if (x > m[k]) m[k] = x }
  END { printf "%-26s %5s %7s %7s | %8s %8s %8s %8s %8s %8s %8s\n", "stage in week -1", "n", "caught", "%", "market", "St1/3/4", "weaksec", "St2 gate", "other", "stopgeom", "order/held";
    for (k in o) { q = p[k]; n[q]++; if (o[k] == "caught") c[q]++; else f[q, m[k]]++ }
    for (q in n) printf "%-26s %5d %7d %6.1f%% | %8d %8d %8d %8d %8d %8d %8d\n", q, n[q], c[q], 100 * c[q] / n[q], f[q, 1], f[q, 2], f[q, 3], f[q, 4], f[q, 5] + f[q, 6], f[q, 7], f[q, 8] + f[q, 9] }' "$1/start-stage.tsv" "$1/early-weeks.tsv" | (read -r h; echo "$h"; sort)
