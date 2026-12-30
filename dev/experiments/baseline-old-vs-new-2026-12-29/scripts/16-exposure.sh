#!/bin/sh
# 16: invested share of NAV and number of names on decision Fridays, by the market gate's reading (the same in A, B and C) and period.
# Gate readings from B's cascade.tsv (macro_trend.sexp is md5-identical in all fifteen cells of A, B, C). Median seed of the per-seed means.
# Also the RV2 split by SPY's own trend (ht/rv2.awk) with X as "S" and Y as "half".
. "$(dirname "$0")/bon-env.sh"
for a in A B C; do for k in 0 1 2 3 4; do $G -F'\t' -v OFS='\t' -v a=$a -v k=$k '
  FILENAME~/daily/{ if($1!=a"-k"k)next; n++; D[n]=$2; E[n]=$4/$3; H[n]=$5; next } FNR==1{next}
  { d=$1; lo=1;hi=n; while(lo<hi){m=int((lo+hi+1)/2); if(D[m]<=d)lo=m; else hi=m-1} if(D[lo]>d)next; t=$2; p=(d<="2008-12-31")?"2000-08":(d<="2016-12-31")?"2009-16":"2017-26"; q=(d>="2024-01-01")?"2024-26":""; split("all " p " " q,P," "); for(i in P){for(j=1;j<=2;j++){u=(j==1)?t:"All"; s[P[i],u]+=E[lo];h[P[i],u]+=H[lo];c[P[i],u]++}} }
  END{for(x in c){split(x,y,SUBSEP);print a,k,y[1],y[2],c[x],s[x]/c[x],h[x]/c[x]}}' $W/$a/daily.tsv "$(stem B $k)-cascade.tsv"; done; done > $W/exp.tsv
$G -F'\t' '{x=$3 FS $4;v[x,$1,$2]=$6;h[x,$1,$2]=$7;n[x]=$5} function md(z,a,x, k,t){for(k=0;k<5;k++)t[k+1]=(z=="v")?v[x,a,k]:h[x,a,k];asort(t);return t[3]}
 END{np=split("all 2000-08 2009-16 2017-26 2024-26",P," ");nt=split("All Bullish Neutral Bearish",T," ");print "period  gate     Fridays |  A inv%  names |  B inv%  names |  C inv%  names | C-A per seed (pp)";for(i=1;i<=np;i++)for(j=1;j<=nt;j++){x=P[i] FS T[j];if(!(x in n))continue;s="";for(k=0;k<5;k++)s=s sprintf(" %+.1f",100*(v[x,"C",k]-v[x,"A",k]));printf "%-8s%-9s%6d | %6.1f %6.2f | %6.1f %6.2f | %6.1f %6.2f |%s\n",P[i],T[j],n[x],100*md("v","A",x),md("h","A",x),100*md("v","B",x),md("h","B",x),100*md("v","C",x),md("h","C",x),s}}' $W/exp.tsv
