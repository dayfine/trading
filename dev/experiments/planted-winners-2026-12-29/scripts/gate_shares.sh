#!/bin/sh
# Share of logged long stock-weeks each gate dropped, of those that reached it, over all markets,
# next to the same shares in the real-data gate funnel.
# Usage: gate_shares.sh <flat-dir> <real-funnel.txt>
set -eu
flat=$1; real=$2
cat "$flat"/rows-*.tsv | awk -F'\t' '
  { n++; g = ($3 == "Dropped_at_breakout") ? $4 : ($3 == "Admitted") ? "admitted" : $3; c[g]++ ; if (g == "admitted") w[$13]++ }
  END {
    left = n; printf "planted markets: %d logged long stock-weeks\n", n
    split("Stage_setup Breakout_volume Rs_declining", o, " ")
    for (i = 1; i <= 3; i++) { printf "  %-18s dropped %9d of %9d reaching it = %5.2f %%\n", o[i], c[o[i]], left, 100 * c[o[i]] / left; left -= c[o[i]] }
    for (g in c) if (g != "admitted" && g != "Stage_setup" && g != "Breakout_volume" && g != "Rs_declining") printf "  %-18s dropped %9d\n", g, c[g]
    printf "  admitted %d\n", c["admitted"]
    for (x in w) printf "    walk %-24s %8d = %5.2f %%\n", x, w[x], 100 * w[x] / c["admitted"] }'
echo "real data ($real):"; cat "$real" | head -40
