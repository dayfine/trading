#!/bin/sh
# 43: which v12 yearly-list names (1999 to 2025; no run used the 1998 list) does v13's top-4000 union (the pool the November warehouse was built from) lack, and did A ever trade them?
. "$(dirname "$0")/bon-env.sh"
u() { for f in "$@"; do grep -oE '\(symbol [^)]*\)' "$f"; done | sed 's/(symbol //;s/)//;s/"//g' | sort -u; }
u $PIT12/top-3000-1999.sexp $PIT12/top-3000-2*.sexp > $W/u12.txt
u $PIT13/top-3000-*.sexp > $W/u13-3000.txt
u $PIT13/top-4000-*.sexp > $W/u13-4000.txt
sort -u ${MAIN_CHECKOUT:-$HOME/Projects/trading-1}/.sweep-output/live-rule-universe/wh/syms.txt > $W/wh13158.txt
echo "names: v12 top-3000 union $(wc -l < $W/u12.txt), v13 top-3000 union $(wc -l < $W/u13-3000.txt), v13 top-4000 union $(wc -l < $W/u13-4000.txt), December warehouse $(wc -l < $W/wh13158.txt)"
comm -23 $W/u12.txt $W/u13-4000.txt > $W/m1.txt; comm -23 $W/u12.txt $W/wh13158.txt > $W/m2.txt
echo "v12 names missing from v13's top-4000 union: $(wc -l < $W/m1.txt); from the December warehouse: $(wc -l < $W/m2.txt)"
cut -f2 $W/A/contrib.tsv | sort -u > $W/asym.txt
echo "of them traded by A: v13 union -> $(comm -12 $W/m1.txt $W/asym.txt | tr '\n' ' ')"; echo "   December warehouse -> $(comm -12 $W/m2.txt $W/asym.txt | tr '\n' ' ')"
