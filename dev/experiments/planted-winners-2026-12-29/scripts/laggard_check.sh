#!/bin/sh
# For every sale of a caught winner by laggard rotation: the stock's and the index's 13-week return on the last six
# Fridays before the sale, from the rebuilt bars, by the rule in laggard_rotation_runner.ml (close to close, 14 weekly bars).
# Output columns: seed symbol kind entry exit days log_gain friday stock13 index13 lagging held_on_friday
# Usage: laggard_check.sh <flat-dir>
set -eu
flat=$1
awk -F'\t' '$13 == "laggard_rotation" { print $1 }' "$flat/caught-trades.tsv" | sort -u > "$flat/laggard-seeds.txt"
while read -r s; do
  gzip -dc "$flat/bars-$s.tsv.gz" | awk -v OFS='\t' -v s="$s" -v tr="$flat/caught-trades.tsv" '
    function jd(d,  y, m, dd, a) { y = substr(d, 1, 4) + 0; m = substr(d, 6, 2) + 0; dd = substr(d, 9, 2) + 0; a = int((14 - m) / 12); y = y + 4800 - a; m = m + 12 * a - 3; return dd + int((153 * m + 2) / 5) + 365 * y + int(y / 4) - int(y / 100) + int(y / 400) - 32045 }
    BEGIN { FS = "\t"; while ((getline l < tr) > 0) { split(l, t, "\t"); if (t[1] == s && t[13] == "laggard_rotation") { k++; sy[k] = t[2]; kd[k] = t[3]; en[k] = t[8]; ex[k] = t[9]; dy[k] = t[10]; lg[k] = t[16]; no[k] = t[7]; want[t[2]] = 1 } } want["GSPC.INDX"] = 1 }
    { gsub(/ +/, "\t") } ($1 in want) { w = int(jd($2) / 7); c[$1, w] = $6; d[$1, w] = $2; if (w > mx) mx = w }
    END { for (i = 1; i <= k; i++) { we = int(jd(ex[i]) / 7); for (w = we - 6; w <= we; w++) if (((sy[i], w) in c) && ((sy[i], w - 13) in c) && d[sy[i], w] < ex[i]) { a = c[sy[i], w] / c[sy[i], w - 13] - 1; b = c["GSPC.INDX", w] / c["GSPC.INDX", w - 13] - 1
          print s, sy[i], kd[i], no[i], en[i], ex[i], dy[i], lg[i], d[sy[i], w], a, b, (a < b) ? "lag" : "ok", (d[sy[i], w] >= en[i]) ? "held" : "before", (d[sy[i], w - 13] < en[i]) ? "reaches-before-purchase" : "inside-holding" } } }'
done < "$flat/laggard-seeds.txt" > "$flat/laggard-check.tsv"
