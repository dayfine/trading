#!/bin/sh
# 15: log return per calendar year and period for each arm (daily NAV), the A-B, B-C, A-C gaps by year, and the gap with one year left out.
. "$(dirname "$0")/bon-env.sh"
cat $(for a in $ARMS; do echo $W/$a/nav.tsv; done) | $G -F'\t' '
 {split($1,z,"-k");y=substr($2,1,4)+0;l=log($3/$4);Y[z[1],z[2],y]+=l;T[z[1],z[2]]+=l}
 function gap(a,b,y, k,s,m,c){m=0;c=0;s="";for(k=0;k<5;k++){d=Y[b,k,y]-Y[a,k,y];m+=d;if(d<0)c++;s=s sprintf(" %+.3f",d)}return s sprintf(" | %+.3f neg %d",m/5,c)}
 function per(a,b,lo,hi, k,y,s,m,d){m=0;s="";for(k=0;k<5;k++){d=0;for(y=lo;y<=hi;y++)d+=Y[b,k,y]-Y[a,k,y];m+=d;s=s sprintf(" %+.3f",d)}return s sprintf(" | %+.3f",m/5)}
 END{ np=split("2000-2002 2003-2007 2008-2009 2010-2013 2014-2017 2018-2019 2020-2021 2022-2023 2024-2026 2000-2008 2009-2016 2017-2026",P," ");
  n=split("A-B B-C A-C P100k-U13 M40-LRR LRR-LRL",Q," ");
  for(i=1;i<=n;i++){split(Q[i],q,"-");print "== gap " Q[i] " by year k0..k4 | mean, seeds negative"; for(y=2000;y<=2026;y++)print y gap(q[1],q[2],y)
    print "-- by period"; for(p=1;p<=np;p++){split(P[p],r,"-");print P[p] per(q[1],q[2],r[1]+0,r[2]+0)}
    lo=9;hi=-9;for(y=2000;y<=2026;y++){m=0;for(k=0;k<5;k++)m+=(T[q[2],k]-T[q[1],k])-(Y[q[2],k,y]-Y[q[1],k,y]);m/=5;if(m<lo){lo=m;yl=y}if(m>hi){hi=m;yh=y}} printf "-- mean gap leaving one year out: from %+.3f (without %d) to %+.3f (without %d)\n",lo,yl,hi,yh}
  print "== percent return by period, k0..k4 then median"; for(p=1;p<=np;p++){split(P[p],r,"-");n2=split("A B C P100k LRR LRL",V," ");for(v=1;v<=n2;v++){s="";for(k=0;k<5;k++){d=0;for(y=r[1]+0;y<=r[2]+0;y++)d+=Y[V[v],k,y];t[k+1]=d;s=s sprintf(" %+.0f",100*(exp(d)-1))}asort(t);printf "%s %-6s%s | median %+.0f\n",P[p],V[v],s,100*(exp(t[3])-1)}} }' 
