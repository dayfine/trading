#!/bin/sh
# 14: per class of trade (shared, list-only, path-only, by side): count, win rate, mean and median return, log points, and what is
# left after dropping the 1, 3, 5 distinct trades with the largest five-seed contribution.
. "$(dirname "$0")/bon-env.sh"
for p in "$@"; do echo "== $p  class | trades a seed | distinct | win % | median ret % | mean ret % | mean w % | log points (mean of 5) | after dropping the top 1 / 3 / 5 distinct trades | top names"
 $G -F'\t' '
  FILENAME~/twins-/{tx[$1,$2]=1;ty[$3,$4]=1;next}
  FILENAME~/join\//{ if($2=="shared"||$2=="shifted"){ add("shared, old side",$3,$4,$8,$11,$13); add("shared, new side",$3,$5,$9,$12,$14)} next }
  {if($2=="X"&&(($3,$5) in tx))next;if($2=="Y"&&(($3,$5) in ty))next; c=(($2=="X")?"old only, ":"new only, ") (($13=="NOTLISTED")?"off the other list":"on both lists"); v=($2=="X")?-$7:$7; add(c,$3,$5,v,$8,$9)}
  function add(c,s,e,v,w,r){N[c]++;V[c]+=v;W[c]+=w;R[c]+=r;if(r>0)P[c]++;L[c]=L[c] " " r; k=s " " substr(e,1,4); if(!((c,k) in q)){D[c]++;key[c,D[c]]=k} q[c,k]+=v}
  END{for(c in N){n=split(L[c],a," ");asort(a,b,"@val_num_asc");med=(n%2)?b[(n+1)/2]:(b[n/2]+b[n/2+1])/2; delete z; for(i=1;i<=D[c];i++)z[key[c,i]]=q[c,key[c,i]]; m=asorti(z,o,"@val_num_desc"); t1=0;t3=0;t5=0;s="";for(i=1;i<=5&&i<=m;i++){t5+=z[o[i]];if(i<=3)t3+=z[o[i]];if(i==1)t1=z[o[i]];s=s sprintf(" %s %+.3f;",o[i],z[o[i]]/5)} printf "%-32s | %5.1f | %4d | %4.1f | %+5.1f | %+5.1f | %4.1f | %+.3f | %+.3f %+.3f %+.3f |%s\n",c,N[c]/5,D[c],100*P[c]/N[c],med,R[c]/N[c],100*W[c]/N[c],V[c]/5,(V[c]-t1)/5,(V[c]-t3)/5,(V[c]-t5)/5,s}}' $W/twins-$p.tsv $W/join/$p.tsv $W/why/$p.tsv | sort; done
