#!/bin/sh
# Every order placed: was the price already past the order's 2 % limit when it was placed, and did it ever fill?
# Group: planted winners with the order placed from the start to before half-way, or everything else.
# Usage: order_fills.sh <flat-dir>
set -eu
flat=$1
for f in "$flat"/recount-*.tsv; do
  s=$(basename "$f" .tsv | sed 's/^recount-//')
  awk -F'\t' -v OFS='\t' -v s="$s" 'NR == FNR { k[$2] = $3; a[$2] = $5; b[$2] = $6; e[$2] = $7; next }
    { g = "other"; if (k[$1] ~ /^(textbook|plain)/ && $2 >= a[$1] && $2 < b[$1]) g = (k[$1] ~ /^textbook/) ? "textbook" : "plain"
      x = $10 / $9 - 1; c = (x <= 0) ? "1 price below E" : (x <= 0.02) ? "2 0-2% above E" : (x <= 0.05) ? "3 2-5% above" : (x <= 0.10) ? "4 5-10% above" : "5 over 10% above"
      r = ($24 != "" || $18 != "") ? "filled" : ($17 != "") ? $17 : "open/none"
      print s, $1, g, $2, x, c, r, $15 }' "$f" "$flat/orders-$s.tsv"
done > "$flat/order-fills.tsv"
awk -F'\t' '{ n[$3, $6]++; f[$3, $6] += ($7 == "filled"); t[$3, $6] += ($7 == "entry_ticket_ttl_expired"); j[$3, $6] += ($7 == "entry_fill_rejected_by_portfolio"); if ($7 == "filled" && $8 != "") { ag[$3, $6] += $8; an[$3, $6]++ } g[$3] = 1; c[$6] = 1 }
  END { printf "%-10s %-20s %7s %8s %8s %8s %8s %12s\n", "group", "price at placement", "orders", "filled", "%", "expired", "rejected", "weeks to fill"; for (x in g) for (y in c) if (n[x, y]) printf "%-10s %-20s %7d %8d %7.1f%% %8d %8d %12.1f\n", x, y, n[x, y], f[x, y], 100 * f[x, y] / n[x, y], t[x, y], j[x, y], an[x, y] ? ag[x, y] / an[x, y] : -1 }' "$flat/order-fills.tsv" | (read -r h; echo "$h"; sort)
cut -f7 "$flat/order-fills.tsv" | sort | uniq -c
