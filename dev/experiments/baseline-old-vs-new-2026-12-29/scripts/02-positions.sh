#!/bin/sh
# 02: flatten every arm's trades, open positions, splits and daily NAV into work/ (private).
. "$(dirname "$0")/bon-env.sh"
: > $W/pos.tsv; : > $W/splits.tsv; : > $W/nav.tsv
for a in $ARMS; do for k in 0 1 2 3 4; do p=$(stem $a $k); r=$a-k$k; s0=$(startcash $a)
  for e in trades.csv open_positions.csv splits.csv equity_curve.csv; do [ -s $p-$e ] || { echo "MISSING $p-$e"; exit 1; }; done
  # run sym entry exit qty entry_px exit_px pnl div trigger pnl% stop_pct score position_id vol_ratio
  awk -F, -v r="$r" 'BEGIN{OFS="\t"} NR==1{for(i=1;i<=NF;i++)h[$i]=i;next}{print r,$h["symbol"],$h["entry_date"],$h["exit_date"],$h["quantity"],$h["entry_price"],$h["exit_price"],$h["pnl_dollars"],$h["dividends_received"],$h["exit_trigger"],$h["pnl_percent"],$h["stop_initial_distance_pct"],$h["screener_score_at_entry"],$h["position_id"],$h["entry_volume_ratio"]}' $p-trades.csv >> $W/pos.tsv
  awk -F, -v r="$r" 'BEGIN{OFS="\t"} NR>1{print r,$1,$3,"OPEN",$5,$4,"",0,0,"open","","","","",""}' $p-open_positions.csv >> $W/pos.tsv
  awk -F, -v r="$r" 'BEGIN{OFS="\t"} NR>1{print r,$1,$2,$3}' $p-splits.csv >> $W/splits.tsv
  awk -F, -v r="$r" -v s=$s0 'NR==1{pn=s;next}{printf "%s\t%s\t%s\t%s\n",r,$1,$2,pn; pn=$2}' $p-equity_curve.csv >> $W/nav.tsv
done; done
cut -f2 $W/nav.tsv | sort -u > $W/cal.txt
cut -f2 $W/pos.tsv | sort -u | while read -r s; do f=$(printf %s "$s" | cut -c1); l=$(printf %s "$s" | tail -c1); echo "$s $DATA/$f/$l/$s/data.csv $DATA/$f/$l/$s/dividends.csv"; done > $W/syms.lst
wc -l $W/pos.tsv $W/splits.tsv $W/nav.tsv $W/cal.txt $W/syms.lst
awk '{if((getline l < $2)<0)print "NO BARS",$1; close($2)}' $W/syms.lst
for a in $ARMS; do printf '%-6s' $a; for k in 0 1 2 3 4; do p=$(stem $a $k); printf ' %s..%s(%s)' "$(sed -n 2p $p-equity_curve.csv | cut -c1-10)" "$(tail -n 1 $p-equity_curve.csv | cut -c1-10)" "$(wc -l < $p-equity_curve.csv | tr -d ' ')"; done; echo; done
