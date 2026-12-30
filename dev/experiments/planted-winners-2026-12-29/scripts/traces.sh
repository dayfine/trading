#!/bin/sh
# End-to-end traces of the stocks named in the reading: the planted window, the Fridays from the start to before
# half-way as the log and the re-derived stop search saw them, and the trades. Then the defect specimens.
# Usage: traces.sh <flat-dir> <art-dir>
set -eu
flat=$1; art=$2; export LC_ALL=C
planted() { awk -F, -v s="$2" -v seed="$1" '$1 == s { printf "== seed %s %s %s: start %s at %s (close the day before), half-way %s at %s, window end %s at %s\n", seed, $1, $2, $4, $7, $5, $8, $6, $9 }' "$art/pw-$1-planted.csv"; }
trades() { awk -F, -v s="$2" 'NR == 1 { next } $1 == s { printf "   trade %s to %s, %s days, bought %s sold %s, first stop %s, last stop %s, sold by %s, %s%%, stop raised %s times\n", $3, $4, $5, $6, $7, $11, $12, $13, $10, $23; n++ } END { if (!n) print "   no trade in the whole run" }' "$art/pw-$1-trades.csv"; }
weeks() { # seed symbol first-week last-week
  awk -F'\t' -v s="$2" -v a0="$3" -v m="$4" '
    BEGIN { split("B:market bearish|.:not on the log, or held, or an order waiting|S:refused at the stage gate|V:refused on volume|R:refused on relative strength|O:grade or top 20|N:refused, no usable stop|Z:refused, stop at or above the entry level|M:no cash|A:share-of-volume limit|X:not reached|P:order placed", a, "|"); for (i in a) { p = index(a[i], ":"); nm[substr(a[i], 1, p - 1)] = substr(a[i], p + 1) } }
    function where(v, d) { if (v == "high_today") return "no low since the 90-day high, set today"; if (v == "dip_under_8") return "dip since the 90-day high too small"; return sprintf("stop %.1f%% %s the entry level", 100 * (d < 0 ? -d : d), d < 0 ? "ABOVE" : "below") }
    $2 == s && $7 >= a0 && $7 <= m { printf "   week %2d %s close %.2f, entry level %.2f | %s | %s (high %s days ago, dip %.1f%%)", $7, $8, $21, $22, nm[$9], where($10, $14), $12, 100 * $13; if ($23 != "" && $23 != "-") printf " | stage %s week %s, volume ratio %.2f", $23, $15, $17; print "" }' "$flat/swj-$1.tsv"; }
sold() { awk -F'\t' -v a="$1" -v s="$2" '$1 == a && $2 == s { printf "   in its window: %s to %s, log gain %+.3f = %+.0f%% of the advance; from the sale to the window end %+.3f log (%.2f times the sale price)\n", $8, $9, $16, 100 * $17, $20, exp($20) }' "$flat/caught-trades.tsv"
  awk -F'\t' -v a="$1" -v s="$2" '$1 == a && $2 == s { printf "   laggard test %s: stock %+.1f%%, index %+.1f%% over 13 weeks, %s\n", $9, 100 * $10, 100 * $11, ($12 == "lag" ? "lagging" : "not lagging") }' "$flat/laggard-check.tsv"; }
sectorweeks() { awk -F'\t' -v s="$2" -v f="$3" -v t="$4" 'FILENAME ~ /sector-[0-9]/ { if ($1 == s) sec = $2; next } $3 == sec && $2 >= f && $2 <= t { printf "   sector %s on %s: %s Stage 2 stocks, %s of them on the log\n", $3, $2, $4, $5 }' "$flat/sector-$1.tsv" "$flat/sector-weeks-$1.tsv"; }
echo "REFUSED, OR AN ORDER THAT NEVER FILLED"
for x in "101 NT0335 0 30" "104 NT0182 0 14" "100 NT0251 0 8"; do set -- $x; planted $1 $2; weeks $1 $2 $3 $4; trades $1 $2; echo; done
echo "the sector of 101 NT0335 while it was missing from the log"; sectorweeks 101 NT0335 2017-02-10 2017-04-28; echo
echo "CAUGHT"
for x in "102 NT0160 0 3" "113 NT0496 0 7" "110 NT0054 0 1" "108 NT0384 0 1" "117 NT0355 0 8" "111 NT0273 0 5" "116 NT0300 0 7"; do set -- $x; planted $1 $2; weeks $1 $2 $3 $4; trades $1 $2; sold $1 $2; echo; done
echo "DEFECT SPECIMENS"
echo "stop at or above the entry level, logged as Sized_to_zero:"; awk -F'\t' '$2 == "NT0022" && $3 == "2014-08-01" { printf "   seed 100 %s %s: %s, entry level %.2f, close %.2f, 90-day high %.2f set %s days earlier, low after it %.2f, stop %.2f = %.1f%% above the entry level\n", $2, $3, $4, $6, $7, $8, $9, $10, $13, -100 * $14 }' "$flat/stops-100.tsv"
echo "stop far above the entry level, logged as No_structural_stop:"; awk -F'\t' '$2 == "NT0070" && $3 == "2013-06-28" { printf "   seed 100 %s %s: %s, entry level %.2f, close %.2f, 90-day high %.2f, low after it %.2f, stop %.2f = %.1f%% above the entry level\n", $2, $3, $4, $6, $7, $8, $10, $13, -100 * $14 }' "$flat/stops-100.tsv"
echo "stage age counted in trading days while held (seed 100 NT0355):"; trades 100 NT0355 | head -1
awk -F'\t' 'FILENAME ~ /stage/ { if ($1 == "NT0355") w[$2] = $4; next } $2 == "NT0355" && $1 >= "2013-01-04" && $1 <= "2013-02-15" { printf "   %s: logged stage %s week %s, recomputed week %s, volume ratio %.2f, %s %s%s\n", $1, $5, $6, w[$1], $9, $3, $4, $13 }' "$flat/stage-100.tsv" "$flat/rows-100.tsv"
echo "laggard count carried over from an earlier holding (seed 108 NT0132):"; trades 108 NT0132
echo "a stock frozen at the price floor (seed 100 NT0444, counted as a placebo):"; gzip -dc "$flat/bars-100.tsv.gz" | awk -F'\t' '$1 == "NT0444" { n++; if ($6 <= 0.0001) { f++; if (d == "") d = $2 }; if (n == 1) a = $6 } END { print "   first close " a ", at 0.0001 from " d ", " f " of " n " days" }'
