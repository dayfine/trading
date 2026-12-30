#!/bin/sh
# 21: what each arm did on the decision Friday (and until the fill) of a traced trade. usage: 21-trace.sh SYM DECISION
# Per arm and seed: the ticket row for SYM that Friday (kind/reason), the screener's counts from cascade.tsv, tickets placed that Friday, names held,
# invested share and cash share at that Friday's close, and any position in SYM within +-120 days. A has no entries.tsv: F1M's rows stand in.
. "$(dirname "$0")/bon-env.sh"
s=$1; d=$2
for a in A F1M B LRR LRL C; do for k in 0 1 2 3 4; do st=$(stem $a $k); ea=$a; [ $a = A ] && ea=F1M
 row=$($G -F'\t' -v a=$ea -v k=$k -v s="$s" -v d="$d" '$1==a&&$2==k&&$5==d{n++;if($6=="Placed"||$6=="placed"||$6=="ENTERED"||$6=="entered")p++;c[$6 ($8==""||$8=="-"?"":":" $8)]++;if($4==s)r=$6 ($8==""||$8=="-"?"":":" $8)} END{x="";for(i in c)x=x i "=" c[i] " ";printf "%s | rows %d: %s",(r==""?"no row":r),n,x}' $W/ent.tsv)
 cas=$($G -F'\t' -v d="$d" '$1==d{print "gate " $2 " breakout " $3 " graded " $4 " top " $5 " entered " $6}' "$st-cascade.tsv" 2>/dev/null)
 day=$($G -F'\t' -v r=$a-k$k -v d="$d" '$1==r&&$2<=d{x=sprintf("names %d invested %.0f%% cash %.0f%%",$5,100*$4/$3,100*$6/$3);z=$2} END{print x " (" z ")"}' $W/$a/daily.tsv)
 pos=$($G -F'\t' -v r=$a-k$k -v s="$s" -v d="$d" 'function jd(a, y,m,dd,t){split(a,t,"-");y=t[1];m=t[2];dd=t[3];if(m<3){y--;m+=12}return int(365.25*y)+int(30.6001*(m+1))+dd} $1==r&&$2==s&&jd($3)-jd(d)<=250&&jd($3)-jd(d)>=-250{printf "%s->%s w%.1f%% %+.0f%% c%+.3f %s; ",$3,$4,100*$6,$7,$5,$8}' $W/$a/contrib.tsv)
 printf '%-4s k%s | %s | %s | %s | pos: %s\n' $a $k "$row" "$cas" "$day" "${pos:-none}"; done; done
