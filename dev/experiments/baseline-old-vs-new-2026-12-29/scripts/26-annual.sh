#!/bin/sh
# 26: the same returns on scales a reader can use: % a year, dollars on 100k, and the A-C gap if VTIQ had been marked at NKLA's close
# (the +log per seed is live-rule-rerun-2026-12-28/reading-scripts/b31_defects.out; arithmetic only, no re-run).
. "$(dirname "$0")/bon-env.sh"
for a in $ARMS; do for k in 0 1 2 3 4; do p=$(stem $a $k); e=$p-equity_curve.csv
 $G -F, -v a=$a -v k=$k -v s=$(startcash $a) 'NR==2{f=$1}NR>1{l=$1;n=$2}END{split(f,x,"-");split(l,y,"-");t=(mktime(y[1]" "y[2]" "y[3]" 12 0 0")-mktime(x[1]" "x[2]" "x[3]" 12 0 0"))/86400/365.25;g=log(n/s);printf "%s\t%d\t%s\t%s\t%.3f\t%.4f\t%.2f\t%.0f\n",a,k,f,l,t,g,100*(exp(g/t)-1),100000*n/s}' $e; done; done > $W/annual.tsv
$G -F'\t' '{a=$1;if(!(a in s)){o[++m]=a;s[a]=1}r[a,$2]=$7;d[a,$2]=$8;g[a,$2]=$6;y=$5;F=$3;L=$4}
 function med(b,q,i,z){for(i=0;i<5;i++)z[i+1]=(q?d[b,i]:r[b,i]);asort(z);return z[3]}
 END{printf "window %s .. %s = %.2f years\narm | %% a year k0..k4 | median | $100k becomes, median seed\n",F,L,y;for(i=1;i<=m;i++){a=o[i];printf "%-6s %5.2f %5.2f %5.2f %5.2f %5.2f | %5.2f | %.0f\n",a,r[a,0],r[a,1],r[a,2],r[a,3],r[a,4],med(a,0),med(a,1)}
 split(".1785 .1751 .1749 .1812 .1769",v," ");split("",z);printf "A to C, log, as run      ";for(i=0;i<5;i++){q=g["C",i]-g["A",i];S+=q;printf " %+.3f",q}printf " | mean %+.3f = %.1f %% less final money\n",S/5,100*(1-exp(S/5));
 printf "A to C, VTIQ re-marked   ";S2=0;for(i=0;i<5;i++){q=g["C",i]+v[i+1]-g["A",i];S2+=q;printf " %+.3f",q}printf " | mean %+.3f\n",S2/5;
 mA=0;mC=0;for(i=0;i<5;i++){mA+=g["A",i]/5;mC+=g["C",i]/5}printf "mean log a year: A %.4f, C %.4f -> %.2f %% and %.2f %% a year, gap %.2f points\n",mA/y,mC/y,100*(exp(mA/y)-1),100*(exp(mC/y)-1),100*(exp(mA/y)-exp(mC/y))}' $W/annual.tsv
