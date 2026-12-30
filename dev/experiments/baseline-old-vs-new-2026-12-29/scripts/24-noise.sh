#!/bin/sh
# 24: is a gap larger than noise? Five seeds trade one market, so the unit is the calendar year or the distinct trade, not the seed.
. "$(dirname "$0")/bon-env.sh"
PAIRS="A-C A-B B-C F1M-A F1M-P100k P100k-U13 U13-SA SA-M40 M40-B M40-LRR LRR-LRL LRL-C"
echo "== 1. by calendar year: sum of the 27 seed-average yearly gaps, their sd, SE of the sum = sd*sqrt(27), t; year bootstrap (20,000 draws); seed sd"
cat $(for a in $ARMS; do echo $W/$a/nav.tsv; done) | $G -F'\t' -v pairs="$PAIRS" '
 {split($1,z,"-k");y=substr($2,1,4)+0;l=log($3/$4);Y[z[1],z[2],y]+=l}
 END{srand(7);n=split(pairs,Q," ");for(i=1;i<=n;i++){split(Q[i],q,"-");m=0;for(y=2000;y<=2026;y++){g=0;for(k=0;k<5;k++)g+=Y[q[2],k,y]-Y[q[1],k,y];G[y]=g/5;m+=G[y]}
   mu=m/27;v=0;neg=0;for(y=2000;y<=2026;y++){v+=(G[y]-mu)^2;if(G[y]<0)neg++}sd=sqrt(v/26);se=sd*sqrt(27)
   sm=0;for(k=0;k<5;k++){s[k]=0;for(y=2000;y<=2026;y++)s[k]+=Y[q[2],k,y]-Y[q[1],k,y];sm+=s[k]}sm/=5;sv=0;sn=0;for(k=0;k<5;k++){sv+=(s[k]-sm)^2;if(s[k]<0)sn++}
   delete b;below=0;NB=20000;for(r=1;r<=NB;r++){t=0;for(j=0;j<27;j++)t+=G[2000+int(27*rand())];b[r]=t;if(t<0)below++}asort(b)
   printf "%-10s sum %+.3f  yearly sd %.3f  SE %.3f  t %+.2f  years negative %2d/27 | bootstrap 5..95%% %+.2f..%+.2f, share below zero %.2f | seed sd %.3f, seeds negative %d/5\n",Q[i],m,sd,se,(se>0)?m/se:0,neg,b[int(.05*NB)],b[int(.95*NB)],below/NB,sqrt(sv/4),sn}}'
echo "== 2. by distinct trade: each one-sided trade counted once with its five-seed mean effect on the gap; SE of the sum = sqrt(sum of squares)"
for p in A-C A-B B-C; do $G -F'\t' -v p=$p '
  {c=$3 (($11 ~ /^1 /)?" list":" both");k=c SUBSEP $4 SUBSEP $5;if(!(k in x))N[c]++;x[k]+=$7/5;K[k]=c;w[k]+=($9>0);cnt[k]++;r[k]+=$9}
  END{for(k in x){c=K[k];S[c]+=x[k];Q[c]+=x[k]^2;P[c]+=w[k]/cnt[k];T+=x[k];TQ+=x[k]^2;M++}
   for(c in S)printf "%s %-7s distinct %4d  sum %+.3f  SE %.3f  t %+.2f  winners %.1f%% (SE %.1f)\n",p,c,N[c],S[c],sqrt(Q[c]),S[c]/sqrt(Q[c]),100*P[c]/N[c],100*sqrt(P[c]/N[c]*(1-P[c]/N[c])/N[c])
   printf "%s all one-sided distinct %d  sum %+.3f  SE %.3f  t %+.2f\n",p,M,T,sqrt(TQ),T/sqrt(TQ)
   m=asorti(x,o);n=0;for(k in x){n++;a[n]=sprintf("%.6f %s",(x[k]<0?-x[k]:x[k]),k)}m=asort(a,b,"@val_num_desc");t=T;s="";for(i=1;i<=10;i++){kk=substr(b[i],index(b[i]," ")+1);split(kk,u,SUBSEP);t-=x[kk];s=s sprintf(" -%s %+.3f;",u[2],t)}print p " one-sided sum after taking out the largest trades one by one:" s}' $W/cause-$p.tsv; done
echo "== 3. join tolerance: split with entry dates at most 5, 10 (used), 20 days apart (renames left in): shared | shifted | only old | only new, mean of five seeds; n a seed"
for p in A-C A-B B-C; do x=${p%-*};y=${p#*-}; for t in 5 10 20; do $G -v TOL=$t -f $S/04-join.awk $W/$x/contrib.tsv $W/$y/contrib.tsv | $G -F'\t' -v p=$p -v t=$t '{d[$2]+=$10/5;n[$2]+=.2}END{printf "%s tol %2d  shared %+.3f (%.1f)  shifted %+.3f (%.1f)  only old %+.3f (%.1f)  only new %+.3f (%.1f)\n",p,t,d["shared"],n["shared"],d["shifted"],n["shifted"],d["Xonly"],n["Xonly"],d["Yonly"],n["Yonly"]}';done;done
echo "== 4. seed-to-seed spread inside one arm: sd of ln(end/start) over the five seeds, range"
cat $(for a in $ARMS; do echo $W/$a/nav.tsv; done) | $G -F'\t' '{split($1,z,"-k");t[z[1],z[2]]+=log($3/$4);A[z[1]]=1}END{for(a in A){m=0;lo=9;hi=0;for(k=0;k<5;k++){v=t[a,k];m+=v/5;if(v<lo)lo=v;if(v>hi)hi=v}s=0;for(k=0;k<5;k++)s+=(t[a,k]-m)^2;printf "%-6s mean %.3f sd %.3f range %.3f..%.3f\n",a,m,sqrt(s/4),lo,hi}}' | sort
