#!/bin/sh
# Join every order placed for a textbook winner from the start to before half-way with the counter's outcome for that stock.
# Also list caught winners whose order was placed before the start week.
# Usage: orders_reconcile.sh <flat-dir>
set -eu
flat=$1
for f in "$flat"/recount-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^recount-//')
  awk -F'\t' -v OFS='\t' 'NR == FNR { if ($3 ~ /^textbook/) { k[$2] = $3; a[$2] = $5; b[$2] = $6; o[$2] = $11; en[$2] = $12; st[$2] = $13 } next }
    ($1 in k) { inwin = ($2 >= a[$1] && $2 < b[$1]); if (inwin || (o[$1] == "caught" && $2 < a[$1])) {
        r = ($24 != "" || $18 != "") ? "filled" : ($17 != "") ? $17 : "open/none"
        print s, $1, k[$1], a[$1], b[$1], $2, inwin ? "in-window" : "before-start", r, o[$1], en[$1], st[$1], $15, $16 } }' s="$s" "$f" "$flat/orders-$s.tsv"
done > "$flat/orders-textbook.tsv"
awk -F'\t' '$7 == "in-window" { c[$8, $9, $11]++ } END { for (x in c) { split(x, y, SUBSEP); printf "%5d  order %-32s stock %-7s step %s\n", c[x], y[1], y[2], y[3] } }' "$flat/orders-textbook.tsv" | sort -rn
echo "caught winners by where the filled order was placed:"
for f in "$flat"/recount-*.tsv; do s=$(basename "$f" .tsv | sed 's/^recount-//')
  awk -F'\t' -v s="$s" 'NR == FNR { if ($3 ~ /^textbook/ && $11 == "caught") { a[$2] = $5; en[$2] = $12 } next }
    ($1 in en) && ($24 != "" || $18 != "") && $2 < en[$1] { if (!($1 in d) || $2 > d[$1]) d[$1] = $2 }
    END { for (x in en) printf "%s %s order %s entry %s start %s %s\n", s, x, d[x], en[x], a[x], (d[x] < a[x]) ? "BEFORE-START" : "in-window" }' "$f" "$flat/orders-$s.tsv"; done | awk '{ n[$NF]++; if ($NF == "BEFORE-START") print } END { for (x in n) print x, n[x] }'
