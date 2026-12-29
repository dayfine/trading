#!/bin/sh
# 07: decision Friday of every position. work/dec.tsv: arm k pid sym entry exit c w ret trig score decision source
# source: own (the arm's own entries.tsv), f1m/p100k/... (arm A has no entries.tsv: same symbol and fill date in another arm of
# the same seed or any seed), guess (last Friday on or before the day before the fill).
. "$(dirname "$0")/bon-env.sh"
: > $W/ent.tsv
for a in $ARMS; do [ $a = A ] && continue; for k in 0 1 2 3 4; do $G -F'\t' -v OFS='\t' -v a=$a -v k=$k 'FNR>1{print a,k,$1,$2,$3,$4,$5,($6==""?"-":$6)}' "$(stem $a $k)-entries.tsv" >> $W/ent.tsv; done; done
cut -f1 $W/ent.tsv | sort | uniq -c | tr '\n' ' '; echo
for a in $ARMS; do sed "s/^$a-k\([0-4]\)/$a	\1/" $W/$a/contrib.tsv; done > $W/allc.tsv
$G -F'\t' -v OFS='\t' '
 function dow(s, y,m,d){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;return strftime("%u",mktime(y" "m" "d" 12 0 0"))}
 function add(s,n){return strftime("%Y-%m-%d",mktime(substr(s,1,4)" "substr(s,6,2)" "substr(s,9,2)" 12 0 0")+n*86400)}
 FNR==NR{ if($6=="placed")d[$1,$2,$3]=$5; next }
 { n++; r[n]=$0; key=$1 SUBSEP $2 SUBSEP $16; if(key in d){ dd[n]=d[key]; src[n]="own"; if(!(($3,$4) in any)||($1=="F1M"||$1=="P100k")) {any[$3,$4]=dd[n]; as[$3,$4]=tolower($1)} } }
 END{ for(i=1;i<=n;i++){ split(r[i],f,FS); if(!(i in dd)){ if((f[3],f[4]) in any){dd[i]=any[f[3],f[4]];src[i]=as[f[3],f[4]]} else { x=add(f[4],-1); while(dow(x)!=5)x=add(x,-1); dd[i]=x; src[i]="guess" } }
   print f[1],f[2],f[16],f[3],f[4],f[5],f[6],f[7],f[8],f[9],f[15],dd[i],src[i] } }' $W/ent.tsv $W/allc.tsv > $W/dec.tsv
echo "source by arm"; cut -f1,13 $W/dec.tsv | sort | uniq -c
