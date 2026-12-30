#!/bin/sh
# For every catchable planted stock, what happened on each Friday from the start (week 0 = first Friday on/after the
# start) to half-way. Usage: weekly_profile.sh <flat-dir> <kind-regex> [max-week]
# States: B bearish week (no log), . not in the log on a non-bearish week, S stage-setup, V volume, R rs, O other cascade
#         drop, N no structural stop, C cash/size/adv/not-reached, P order placed, H holding or order waiting
set -eu
flat=$1; re=$2; mx=${3:-24}
for f in "$flat"/recount-*.tsv; do seed=$(basename "$f" | tr -dc 0-9)
  awk -F'\t' -v OFS='\t' -v re="$re" -v seed="$seed" '
    FILENAME ~ /macro-/ { nm++; md[nm] = $1; mt[nm] = $2; next }
    FILENAME ~ /recount-/ { if ($3 ~ re && $11 != "held") { s = $2; k[s] = $3; st[s] = $5; ha[s] = $6; oc[s] = $11; sp[s] = $13; ed[s] = $12; ord[++n] = s } next }
    FILENAME ~ /orders-/ { if ($1 in st) { m = ++no[$1]; op[$1, m] = $2; ff[$1, m] = $15; ca[$1, m] = $16; ex[$1, m] = $18 } next }
    { if ($2 in st) { c = "?"; if ($3 == "Dropped_at_breakout") c = ($4 == "Stage_setup") ? "S" : ($4 == "Breakout_volume") ? "V" : ($4 == "Rs_declining") ? "R" : "O"
        else if ($3 != "Admitted") c = "O"; else if ($13 == "No_structural_stop") c = "N"; else if ($13 == "Funded") c = "P"; else c = "C"
        r[$2, $1] = c } }
    END { for (i = 1; i <= n; i++) { s = ord[i]; line = ""; w = 0
        for (j = 1; j <= nm; j++) if (md[j] >= st[s] && md[j] < ha[s]) {
          c = ((s, md[j]) in r) ? r[s, md[j]] : ((mt[j] == "Bearish") ? "B" : ".")
          line = line c }
        print seed, s, k[s], oc[s], sp[s], line } }' "$flat/macro-$seed.tsv" "$f" "$flat/orders-$seed.tsv" "$flat/rows-$seed.tsv"
done
