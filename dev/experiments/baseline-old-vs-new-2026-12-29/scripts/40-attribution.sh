#!/bin/sh
# 40: the A -> C and A -> B gaps as a chain of single-change pairs, from the NAV files (log of end NAV over start cash), k0..k4 and mean.
. "$(dirname "$0")/bon-env.sh"
for a in $ARMS; do $G -F'\t' -v a=$a -v s=$(startcash $a) '{split($1,q,"-k"); if($2>=l[q[2]]){l[q[2]]=$2; e[q[2]]=$3}} END{for(k=0;k<5;k++) printf "%s\t%d\t%.6f\n",a,k,log(e[k]/s)}' $W/$a/nav.tsv; done > $W/logret.tsv
$G -F'\t' '
  { r[$1,$2]=$3 }
  function p(lab,o,n,  k,m,s){ s=""; m=0; for(k=0;k<5;k++){ d[lab,k]=r[n,k]-r[o,k]; s=s sprintf(" %+.3f",d[lab,k]); m+=d[lab,k]/5 } M[lab]=m; printf "%-78s%s | mean %+.3f\n",lab,s,m }
  END {
    print "== the pairs"
    p("A -> F1M    undo the two later code settings on the v12 lists","A","F1M")
    p("F1M -> P100k  account $1M to $100k, floors, 10 % cap (v12 lists, v12 bars)","F1M","P100k")
    p("P100k -> U13  v12 lists and bars to v13 lists and bars","P100k","U13")
    p("U13 -> SA   BASFY taken off the v13 lists","U13","SA")
    p("SA -> M40   Momentum Index 200 to 40 weeks on the v13 lists","SA","M40")
    p("M40 -> B    prior-stage-from-bars flag on, v13 lists","M40","B")
    p("M40 -> LRR  v13 bars to December bars, same lists","M40","LRR")
    p("LRR -> LRL  yearly v13 lists to month-end live-rule lists, December bars","LRR","LRL")
    p("LRL -> C    flag on, live-rule lists","LRL","C")
    print "== the totals"
    p("A -> B","A","B"); p("B -> C","B","C"); p("A -> C","A","C")
    print "== the sums"
    printf "A -> C: size %+.3f, v12 to v13 lists and bars %+.3f (BASFY %+.3f of it apart), December bars %+.3f, live-rule lists %+.3f, code settings on two list versions %+.3f\n",M["F1M -> P100k  account $1M to $100k, floors, 10 % cap (v12 lists, v12 bars)"],M["P100k -> U13  v12 lists and bars to v13 lists and bars"],M["U13 -> SA   BASFY taken off the v13 lists"],M["M40 -> LRR  v13 bars to December bars, same lists"],M["LRR -> LRL  yearly v13 lists to month-end live-rule lists, December bars"],M["A -> F1M    undo the two later code settings on the v12 lists"]+M["SA -> M40   Momentum Index 200 to 40 weeks on the v13 lists"]+M["LRL -> C    flag on, live-rule lists"]
    s=0; n=split("A -> F1M    undo the two later code settings on the v12 lists|F1M -> P100k  account $1M to $100k, floors, 10 % cap (v12 lists, v12 bars)|P100k -> U13  v12 lists and bars to v13 lists and bars|U13 -> SA   BASFY taken off the v13 lists|SA -> M40   Momentum Index 200 to 40 weeks on the v13 lists|M40 -> LRR  v13 bars to December bars, same lists|LRR -> LRL  yearly v13 lists to month-end live-rule lists, December bars|LRL -> C    flag on, live-rule lists",x,"|"); for(i=1;i<=n;i++) s+=M[x[i]]; printf "chain sum %+.4f against A -> C %+.4f\n",s,M["A -> C"]
  }' $W/logret.tsv
echo "== the old record without the trades the new lists forbid (subtraction, not a re-run), against C"
$G -F'\t' -v OFS='\t' 'FNR==NR{r[$1,$2]=$3;next} $3=="X"&&substr($14,1,1)=="1"{x[$2]+=$7} $3=="Y"&&substr($14,1,1)=="1"{y[$2]+=$7} END{
  printf "A as run               "; m=0; for(k=0;k<5;k++){printf " %.3f",r["A",k]; m+=r["A",k]/5} printf " | mean %.3f\n",m
  printf "A without those trades "; m=0; for(k=0;k<5;k++){printf " %.3f",r["A",k]+x[k]; m+=(r["A",k]+x[k])/5} printf " | mean %.3f\n",m
  printf "C as run               "; m=0; for(k=0;k<5;k++){printf " %.3f",r["C",k]; m+=r["C",k]/5} printf " | mean %.3f\n",m
  printf "C minus A-without      "; m=0; for(k=0;k<5;k++){d=r["C",k]-r["A",k]-x[k]; printf " %+.3f",d; m+=d/5} printf " | mean %+.3f\n",m
  printf "C without names off v12"; m=0; for(k=0;k<5;k++){printf " %.3f",r["C",k]-y[k]; m+=(r["C",k]-y[k])/5} printf " | mean %.3f\n",m }' $W/logret.tsv $W/cause3-A-C.tsv
