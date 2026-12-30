#!/bin/sh
# 10: (a) renamed tickers: one-sided trades of a pair with the same seed, fill date, exit date and return on both sides;
#     (b) shared trades whose exit date or return differs (price, split or path change on the same trade).
. "$(dirname "$0")/bon-env.sh"
for p in "$@"; do echo "== $p renamed (same fill, exit and return under another ticker)"
 $G -F'\t' '$2=="Xonly"{x[$1,$4,$6,sprintf("%.1f",$13)]=$3 " " $8;next} $2=="Yonly"{k=$1 SUBSEP $5 SUBSEP $7 SUBSEP sprintf("%.1f",$14); if(k in x){split(x[k],a," ");q=a[1]" = "$3" fill "$5" exit "$7" ret "$14; n[q]++; dx[q]+=$9-a[2]}} END{for(q in n)printf "  %s seeds %d net per seed %+.4f\n",q,n[q],dx[q]/n[q]}' $W/join/$p.tsv | sort
 echo "== $p shared trades with another exit or return"
 $G -F'\t' '$2=="shared"&&($6!=$7||($13-$14>0.3||$14-$13>0.3)){q=$3" fill "$4"/"$5" exit "$6"/"$7" ret "$13"/"$14" trig "$15"/"$16; b=$3 FS $4; n[b]++; s[b]+=$10; t[b]=q} END{for(b in n)printf "%+.4f seeds %d %s\n",s[b]/5,n[b],t[b]}' $W/join/$p.tsv | sort -g; done
