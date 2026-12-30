#!/bin/sh
# 03: daily marks, then exact log contributions, one arm at a time (its own trading calendar).
. "$(dirname "$0")/bon-env.sh"
for a in ${1:-$ARMS}; do D=$W/$a; mkdir -p "$D"
  tail -n +2 $(stem $a 0)-equity_curve.csv | cut -d, -f1 > $D/cal.txt
  grep "^$a-k" $W/pos.tsv > $D/pos.tsv; grep "^$a-k" $W/splits.tsv > $D/splits.tsv; grep "^$a-k" $W/nav.tsv > $D/nav.tsv
  cut -f2 $D/pos.tsv | sort -u > $D/sy; awk 'NR==FNR{s[$1]=1;next} $1 in s' $D/sy $W/syms.lst > $D/syms.lst
  $G -v FEE=10 -f $S/ht/rate.awk $R/trading/test_data/macro/tbill_3m_dtb3.csv $D/cal.txt > $D/rate.tsv
  # marks.awk writes posday.tsv and poschk.tsv (fresh on each run) in its working directory
  ( cd "$D" && $G -f $S/ht/marks.awk cal.txt splits.tsv pos.tsv syms.lst )
  $G -v ARM="^$a-" -f $S/03-daily.awk $D/rate.tsv $D/posday.tsv $D/nav.tsv > $D/daily.tsv 2> $D/dailychk.txt
  $G -v ARM="^$a-" -f $S/03-contrib.awk $D/daily.tsv $D/posday.tsv $D/pos.tsv > $D/contrib.tsv 2> $D/contribchk.txt
  sort $D/contribchk.txt; sort $D/dailychk.txt | sed 's/^/   /'
  cut -f10 $D/poschk.tsv | sed 's/:.*//' | sort | uniq -c | tr '\n' ' '; echo
done
