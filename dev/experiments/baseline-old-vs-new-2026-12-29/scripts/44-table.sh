#!/bin/sh
# 44: the write-up's main table, per seed: net by cause group, trades both arms made (renamed companies included), interest and costs, total;
#     and what the trades both arms made earned on each side.
. "$(dirname "$0")/bon-env.sh"
for pr in "A B" "B C" "A C"; do set -- $pr
$G -F'\t' -v o="$1" -v n="$2" '
 FILENAME~/contribchk/{next}
 FILENAME~/cause3/{g=substr($14,1,1);q=(g=="1")?"list":(g=="2"||g=="3"||g=="4")?"cash":(g=="6"||g=="7")?"pick":"other";N[q,$2]+=$7;C[q,$3]++;T[$2]+=$7;if($3=="X")ox[$2]-=$7;else nx[$2]+=$7;next}
 {split($1,z,"-k");P[z[1],z[2]]+=$5;next}
 END{for(k=0;k<5;k++)print k,N["list",k],N["cash",k],N["pick",k],N["other",k],T[k],P[o,k],ox[k],P[n,k],nx[k] > "/dev/stderr";
 split("list cash pick other",L," ");print "== " o " to " n;
 for(i=1;i<=4;i++){q=L[i];s=0;r="";for(k=0;k<5;k++){s+=N[q,k];r=r sprintf(" %+.3f",N[q,k])}printf "%-22s old-only %6.1f new-only %6.1f | %+.3f |%s\n",q,C[q,"X"]/5,C[q,"Y"]/5,s/5,r}
 s=0;r="";for(k=0;k<5;k++){v=(P[n,k]-nx[k])-(P[o,k]-ox[k]);s+=v;r=r sprintf(" %+.3f",v)}printf "%-55s | %+.3f |%s\n","both made it",s/5,r;
 a=b=0;for(k=0;k<5;k++){a+=P[o,k]-ox[k];b+=P[n,k]-nx[k]}printf "   trades both made earned: old side %+.3f, new side %+.3f; own trades: ",a/5,b/5;a=b=0;for(k=0;k<5;k++){a+=ox[k];b+=nx[k]}printf "old %+.3f, new %+.3f\n",a/5,b/5}' $W/cause3-$1-$2.tsv $W/$1/contrib.tsv $W/$2/contrib.tsv
done 2>/dev/null
echo "== interest and costs, total log change: from logret.tsv and contribchk"
for a in A B C; do cat $W/$a/contribchk.txt; done | cut -c1-200 | head -20
