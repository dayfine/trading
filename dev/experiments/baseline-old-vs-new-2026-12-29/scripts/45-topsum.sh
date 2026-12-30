#!/bin/sh
# 45: how concentrated the one-sided gains are: the N largest distinct trades of each side (mean over five seeds) and what all the others add up to.
. "$(dirname "$0")/bon-env.sh"
for P in A-C A-B B-C; do
$G -F'\t' -v P=$P '{v=($3=="X")?-$7:$7;K[$3,$4,$5]+=v/5;T[$3]+=v/5;n[$3]++}
 END{printf "== %s\n",P;for(j=1;j<=2;j++){s=(j==1)?"X":"Y";m=0;delete Z;for(q in K){split(q,a,SUBSEP);if(a[1]==s)Z[++m]=K[q]}asort(Z,ZZ,"@val_num_desc");
  printf "%s side: %.1f trades a seed, %d distinct, own gain %+.3f |",(s=="X")?"old":"new",n[s]/5,m,T[s];c=0;for(i=1;i<=20;i++){c+=ZZ[i];if(i==5||i==10||i==12||i==20)printf " top %d %+.3f, rest %+.3f;",i,c,T[s]-c}print ""}}' $W/cause3-$P.tsv
done
