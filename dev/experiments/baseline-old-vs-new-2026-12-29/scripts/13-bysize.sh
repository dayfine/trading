#!/bin/sh
# 13: log points by the trade's own return. (a) whole arm, (b) one-sided sets of each pair (renames out).
. "$(dirname "$0")/bon-env.sh"
bk='function bk(r){return r>=100?"1 +100% or more":r>=50?"2 +50 to +100":r>=20?"3 +20 to +50":r>=0?"4 0 to +20":r>=-10?"5 -10 to 0":"6 below -10"}'
echo "== whole arm: log points k0..k4 | mean | trades k0..k4 | mean w of the bucket (%)"
for a in A P100k U13 SA M40 B LRR LRL C; do $G -F'\t' -v a=$a "$bk"'{k=substr($1,length($1));b=bk($7);g[b,k]+=$5;n[b,k]++;w[b]+=$6;N[b]++;B[b]=1} END{for(i=1;i<=6;i++){for(b in B)if(substr(b,1,1)==i){s="";c="";t=0;for(k=0;k<5;k++){t+=g[b,k];s=s sprintf(" %+.3f",g[b,k]);c=c " " (n[b,k]+0)} printf "%-6s %-16s%s | %+.3f |%s | %.1f\n",a,b,s,t/5,c,100*w[b]/N[b]}}}' $W/$a/contrib.tsv; done
for p in A-C A-B B-C LRR-LRL P100k-U13; do echo "== $p one-sided trades by return: old side (sign = effect on the new side), new side, net"
 $G -F'\t' "$bk"'FILENAME~/twins-/{tx[$1,$2]=1;ty[$3,$4]=1;next} {if($2=="X"&&(($3,$5) in tx))next;if($2=="Y"&&(($3,$5) in ty))next; b=bk($9);g[b,$2,$1]+=$7;n[b,$2]++;B[b]=1} END{for(i=1;i<=6;i++)for(b in B)if(substr(b,1,1)==i){x=0;y=0;s="";for(k=0;k<5;k++){x+=g[b,"X",k];y+=g[b,"Y",k];s=s sprintf(" %+.3f",g[b,"X",k]+g[b,"Y",k])} printf "%-16s old %+.3f (n %.1f)  new %+.3f (n %.1f)  net%s | %+.3f\n",b,x/5,n[b,"X"]/5,y/5,n[b,"Y"]/5,s,(x+y)/5}}' $W/twins-$p.tsv $W/why/$p.tsv; done
