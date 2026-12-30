#!/bin/sh
# 11: same company under two tickers. For each pair, every one-sided X trade against every one-sided Y trade of the same seed whose
# holding periods overlap by >= 10 days: share of daily close-to-close moves (local bar store) that agree within 0.02 % over the X hold.
# Out: work/twins-X-Y.tsv  symX entryX symY entryY days share_equal
. "$(dirname "$0")/bon-env.sh"
bar() { echo "$DATA/$(printf '%s' "$1" | cut -c1)/$(printf '%s' "$1" | awk '{print substr($0,length($0),1)}')/$1/data.csv"; }
for p in "$@"; do
 $G -F'\t' '$2=="Xonly"{x[++nx]=$1 FS $3 FS $4 FS $6} $2=="Yonly"{y[++ny]=$1 FS $3 FS $5 FS $7} END{for(i=1;i<=nx;i++){split(x[i],a,FS);for(j=1;j<=ny;j++){split(y[j],b,FS);if(a[1]!=b[1]||a[2]==b[2])continue;ea=(a[4]=="OPEN")?"2026-06-25":a[4];eb=(b[4]=="OPEN")?"2026-06-25":b[4];lo=(a[3]>b[3])?a[3]:b[3];hi=(ea<eb)?ea:eb;if(lo<hi){k=a[2] FS a[3] FS ea FS b[2] FS b[3] FS eb; if(!(k in s)){s[k]=1;print k}}}}}' $W/join/$p.tsv > $W/ov.tsv
 cut -f1 $W/ov.tsv > $W/ovs.txt; cut -f4 $W/ov.tsv >> $W/ovs.txt; sort -u $W/ovs.txt -o $W/ovs.txt
 : > $W/ovbars.tsv
 while read -r s; do f=$(bar "$s"); [ -f "$f" ] && $G -F, -v s="$s" 'FNR>1&&$5>0{if(p>0)printf "%s\t%s\t%.5f\n",s,$1,$5/p-1;p=$5}' "$f" >> $W/ovbars.tsv; done < $W/ovs.txt
 $G -F'\t' -v OFS='\t' 'FNR==NR{r[$1,$2]=$3; d[$1,++n[$1]]=$2; next} {lo=($2>$5)?$2:$5;hi=($3<$6)?$3:$6; t=0;e=0; for(i=1;i<=n[$1];i++){q=d[$1,i]; if(q>lo&&q<=hi&&(($4,q) in r)){ if(r[$1,q]==0&&r[$4,q]==0)continue; t++; u=r[$1,q]-r[$4,q]; if(u<0)u=-u; if(u<0.0002)e++}} if(t>=8&&e/t>0.4)print $1,$2,$4,$5,t,e/t}' $W/ovbars.tsv $W/ov.tsv | sort -u > $W/twins-$p.tsv
 echo "== $p: $(wc -l < $W/ov.tsv) overlapping pairs"; cat $W/twins-$p.tsv; done
rm -f $W/ov.tsv $W/ovs.txt $W/ovbars.tsv
