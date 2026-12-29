#!/bin/sh
# read.sh -- applies the plan's rule to run.sh's table.
#
# usage: sh read.sh <table.csv>
#
# Per arm: mean gain (commission added back) with a 95 % percentile bootstrap over markets (10,000 resamples, fixed
# seed), then the markets that failed the self-check, the median trade count and the reading.
set -eu
[ $# -eq 1 ] || { echo "usage: read.sh <table.csv>" >&2; exit 2; }
boot() { # $1 arm, $2 selfcheck filter ("" = all) -> "n mean lo hi"
  awk -F, -v arm="$1" -v want="$2" '
    NR > 1 && $2 == arm && (want == "" || $4 == want) { x[n++] = $10; s += $10 }
    END { if (!n) { print "0 0 0 0"; exit }
      srand(20261228)
      for (b = 0; b < 10000; b++) { t = 0; for (i = 0; i < n; i++) t += x[int(rand() * n)]; printf "%.8f\n", t / n > "/dev/stderr" }
      printf "%d %.8f ", n, s / n }' "$TABLE" 2> "$TMP"
  LC_ALL=C sort -g "$TMP" | awk '{ v[NR] = $1 } END { if (NR) printf "%.8f %.8f\n", (v[250] + v[251]) / 2, (v[9750] + v[9751]) / 2 }'
}
TABLE=$1; TMP=$(mktemp); trap 'rm -f "$TMP"' EXIT
nt=$(boot nt ""); tr=$(boot tr ""); ntp=$(boot nt PASS)
med=$(awk -F, 'NR > 1 && $2 == "nt" { print $7 }' "$TABLE" | sort -n | awk '{ v[NR] = $1 } END { print NR % 2 ? v[(NR + 1) / 2] : (v[NR / 2] + v[NR / 2 + 1]) / 2 }')
failed=$(awk -F, 'NR > 1 && $2 == "nt" && $4 != "PASS" { printf "%s ", $1 }' "$TABLE")
bad=$(echo "$failed" | wc -w | tr -d ' ')
# The plan's seeds: no-trend 0-39, or 0-79 after the one extension; trend 0-9.
seeds=$(awk -F, 'NR > 1 { seen[$2, $3]++; n[$2]++; if (seen[$2, $3] > 1) r = r " " $1 "(twice)" }
  END { top["nt"] = n["nt"] > 40 ? 80 : 40; top["tr"] = 10
    for (a in top) { for (i = 0; i < top[a]; i++) if (!((a, i) in seen)) r = r " " a "-" i "(missing)"
      for (k in seen) { split(k, p, SUBSEP); if (p[1] == a && p[2] >= top[a]) r = r " " a "-" p[2] "(not a test seed)" } }
    print r }' "$TABLE")
trpass=$(awk -F, 'NR > 1 && $2 == "tr" && $4 == "PASS" { printf "%s ", $1 }' "$TABLE")
echo "no-trend  n mean lo hi: $nt"
echo "no-trend, self-check passed only: $ntp"
echo "trend     n mean lo hi: $tr"
# Reported, not decisive: one market cannot see a common drift of 2 % a year, the average over all of them can. (261 trading days a year.)
ART=$(dirname "$TABLE")/art
[ ! -d "$ART" ] || awk '/daily drift, index removed/ { for (i = 1; i < NF; i++) { if ($i == "value") v += $(i + 1); if ($i == "se") s += $(i + 1) ^ 2 } n++ }
  END { if (n) printf "no-trend generator drift, index removed, mean of %d markets: %+.3f %% a year, z %+.2f\n", n, 26100 * v / n, v / sqrt(s) }' \
  "$ART"/nt-*-selfcheck.txt
echo "no-trend markets failing the self-check: $bad ${failed:+(${failed% })}; median trades: $med; trend markets that passed it: ${trpass:-none}"
[ -z "$seeds" ] || { echo "READING: INCOMPLETE:$seeds"; exit 1; }
echo "$nt $tr $med $bad" | awk '{
  n = $1; m = $2; lo = $3; hi = $4; tm = $6; tlo = $7; med = $9; bad = $10; half = (hi - lo) / 2
  if (n != 40 && n != 80) r = "INCOMPLETE: " n " no-trend markets, the rule needs 40 or 80"
  else if ($5 != 10) r = "INCOMPLETE: " $5 " trend markets, the rule needs 10"
  else if (med < 40) r = "VOID: median trades below 40"
  else if (bad >= (n == 40 ? 4 : 6)) r = "VOID: too many self-check failures"
  else if (lo > 0) r = "FAIL: gains from nothing"
  else if (hi < 0) r = "BELOW ZERO: the simulator charges more than it should"
  else if (half <= 0.20) r = "PASS"
  else r = n == 40 ? "WIDE: run seeds 40-79 once" : "INCONCLUSIVE"
  printf "half-width %.4f\nREADING: %s\n", half, r
  if ($5 == 10) print "CONTROL: " (tm > m && tlo > 0 ? "ok" : "NOT MET, so a PASS says little") }'
