#!/bin/sh
# Tests whether the logged Stage 2 age equals the true age in weeks plus one for every trading day the stock was held in that stretch
# (stop_ma_stage.ml:54 advances the shared stage table on every daily stop update), and counts what the inflated age did at the stage gate.
# Usage: stage_age.sh <art-dir> <flat-dir> [seeds...]
set -eu
art=$1; flat=$2; shift 2
[ $# -gt 0 ] || set -- $(cd "$flat" && ls rows-*.tsv | sed 's/[^0-9]//g')
for s in "$@"; do
  awk -F'\t' -v s="$s" '
    function jd(d,  y, m, dd, a) { y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3; return dd + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
    function wd(a, b,  n, k) { if (b < a) return 0; n = b - a + 1; k = int(n / 7) * 5; n = n % 7; for (; n > 0; n--) { if (b % 7 < 5) k++; b-- } return k }
    FILENAME ~ /trades/ { split($0, q, ","); if (q[1] == "symbol") next; nt[q[1]]++; e[q[1], nt[q[1]]] = jd(q[3]); x[q[1], nt[q[1]]] = jd(q[4]) - (q[13] ~ /laggard/ ? 1 : 0); next }
    FILENAME ~ /open_positions/ { split($0, q, ","); if (q[1] == "symbol") next; nt[q[1]]++; e[q[1], nt[q[1]]] = jd(q[3]); x[q[1], nt[q[1]]] = 9999999; next }
    FILENAME ~ /stage-/ { k = $2 SUBSEP $1; st[k] = $3; w[k] = $4; next }
    $5 == 2 { k = $1 SUBSEP $2; n++; d = $6 - w[k]; if (d == 0) { if (0) print } else diff++
      now = jd($1); run = now - 7 * (w[k] - 1) - 6; h = 0; for (i = 1; i <= nt[$2]; i++) h += wd((e[$2, i] > run ? e[$2, i] : run), (x[$2, i] < now ? x[$2, i] : now))
      if (d == h) ok++; else if (d == 0 && h > 0) { zero++ } else if (d != 0 && (d - h <= 1 && h - d <= 1)) near++; else bad[d - h]++
      if (d > 0 && w[k] <= 4 && $6 > 4) { young++; if ($4 == "Stage_setup") { cut++; if ($9 >= 1.5) cutv++; sym[$2] = 1 } } }
    END { m = 0; for (y in sym) m++; b = 0; for (y in bad) b += bad[y]
      printf "seed %s: Stage 2 rows %d, age inflated %d, inflation = trading days held %d of all (within one day %d more, other %d); truly <= 4 weeks but logged above 4: %d, dropped at the stage gate %d (with volume ratio >= 1.5: %d) in %d stocks\n", s, n, diff, ok, near, b + zero, young, cut, cutv, m }' \
    "$art/pw-$s-trades.csv" "$art/pw-$s-open_positions.csv" "$flat/stage-$s.tsv" "$flat/rows-$s.tsv"
done
