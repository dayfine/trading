#!/bin/sh
# 46: small sums quoted in the write-up. Percent and log points only, no prices.
#  (a) A's trades in lines that do not belong on a US stock list; (b) A's trades in v12 names the December data does not hold;
#  (c) TGOPY's own return in B and C; (d) trades under $5 other than ADMA and BGO are in 20-unlisted.out.
. "$(dirname "$0")/bon-env.sh"
$G -F'\t' 'BEGIN{n=split("SK STEC_old1 GC LACO NKRSF DPM KSL",a," ");for(i=1;i<=n;i++)O[a[i]]=1;n=split("DBD_old FIHL IAC LC PSLV SBGL TCBI UN",b," ");for(i=1;i<=n;i++)M[b[i]]=1}
 {k=substr($1,length($1))} O[$2]{o[k]+=$5;on[$2]+=$5/5;oc[$2]++} M[$2]{m[k]+=$5;mn[$2]+=$5/5;mc[$2]++}
 END{printf "(a) odd lines in A, log points by seed:";s=0;for(k=0;k<5;k++){printf " %+.3f",o[k];s+=o[k]}printf " | mean %+.3f\n   ",s/5;for(q in on)printf " %s %+.3f (%d)",q,on[q],oc[q];print "";
 printf "(b) names missing from the December data in A, by seed:";s=0;for(k=0;k<5;k++){printf " %+.3f",m[k];s+=m[k]}printf " | mean %+.3f\n   ",s/5;for(q in mn)printf " %s %+.3f (%d)",q,mn[q],mc[q];print ""}' $W/A/contrib.tsv
for a in B C; do $G -F'\t' -v a=$a '$2=="TGOPY"{printf "(c) %s %s entry %s exit %s return %+.1f %% log %+.4f %s\n",a,$1,$3,$4,$7,$5,$8}' $W/$a/contrib.tsv; done
