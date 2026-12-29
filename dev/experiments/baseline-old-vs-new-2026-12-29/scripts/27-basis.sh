#!/bin/sh
# 27: which dollar-volume basis do the yearly lists carry? compare each list's own avg_dollar_volume with the mean over the
# 60 calendar days to the list date computed here from today's bars, on stored volume and on volume divided by later splits.
. "$(dirname "$0")/bon-env.sh"
V=$W/unl
for v in v12 v13; do for y in 1999 2000 2001 2002 2003 2004 2005 2006 2007 2008 2009 2010 2011 2012 2013 2014 2015 2016 2017 2018 2019 2020 2021 2022 2023 2024 2025; do
 f=${REPO:-$(git rev-parse --show-toplevel)}/trading/test_data/backtest_scenarios/pit-$v/composition/top-3000-$y.sexp
 [ -f "$f" ] && tr '\n' ' ' < "$f" | $G -v RS='\\(symbol ' -v v=$v -v y=$y -v OFS='\t' 'NR>1{s=$1;gsub(/[)"]/,"",s);if(match($0,/avg_dollar_volume [0-9.eE+-]+/)){print v,y,s,NR-1,substr($0,RSTART+18,RLENGTH-18)}}'; done; done > $W/listadv.tsv
wc -l < $W/listadv.tsv
$G -F'\t' '{n[$1" "$2]++;m[$1" "$2]=$5} END{for(k in n)print k,n[k],m[k]}' $W/listadv.tsv | sort | head -4
echo "== names on both lists the same year: v13 dollar volume over v12's"
$G -F'\t' '{a[$2,$3,$1]=$5;y[$2,$3]=1} END{for(k in y){split(k,q,SUBSEP);if((q[1],q[2],"v12") in a&&(q[1],q[2],"v13") in a){r=a[q[1],q[2],"v13"]/a[q[1],q[2],"v12"];n++;if(r>.999&&r<1.001)e++;else if(r>.95&&r<1.0527)c++;else if(r>.5&&r<2)m++;else b++}}printf "pairs %d  equal within .1%% %d (%.2f%%)  within 5%% %d  within 2x %d  beyond 2x %d (%.2f%%)\n",n,e,100*e/n,c,m,b,100*b/n}' $W/listadv.tsv
echo "== list's figure against my own true and stored figures, names whose later splits make them differ by 1.5x or more (list-date rows in unl/f.tsv)"
$G -F'\t' 'FILENAME~/listadv/{L[$1,$3,$2]=$5;next} $6>0&&$7>0{q=$7/$6;if(q<1.5&&q>.667)next;yr=substr($2,1,4);if(substr($2,6)!="05-31")next;for(i=1;i<=2;i++){v=(i==1)?"v12":"v13";if((v,$1,yr) in L){x=L[v,$1,yr];t=x/$6;s=x/$7;n[v]++;if(t>.9&&t<1.11)T[v]++;else if(s>.9&&s<1.11){S[v]++;printf "   stored basis: %s %s %s list %.0f true %.0f stored %.0f\n",v,$1,yr,x,$6,$7}else O[v]++}}} END{for(v in n)printf "%s: names %d, list figure matches true %d, matches stored %d, neither %d\n",v,n[v],T[v],S[v],O[v]}' $W/listadv.tsv $W/unl/f.tsv
echo "== by list year: names on v12 | v13 | both | only v12, median rank | only v13, median rank | smallest dollar volume v13/v12"
$G -F'\t' '{a[$2,$3,$1]=$4;N[$1,$2]++;Y[$2]=1;m[$1,$2]=$5;nm[$2,$3]=1} END{for(k in nm){split(k,q,SUBSEP);y=q[1];s=q[2];i=((y,s,"v12") in a);j=((y,s,"v13") in a);if(i&&j)b[y]++;else if(i){o[y]++;R[y,o[y]]=a[y,s,"v12"]}else{p[y]++;P[y,p[y]]=a[y,s,"v13"]}}
 for(y in Y){delete t;for(i=1;i<=o[y];i++)t[i]=R[y,i];asort(t);x=t[int((o[y]+1)/2)];delete u;for(i=1;i<=p[y];i++)u[i]=P[y,i];asort(u);z=u[int((p[y]+1)/2)];printf "%s %d | %d | %d | %d, %d | %d, %d | %.2f\n",y,N["v12",y],N["v13",y],b[y],o[y],x,p[y],z,m["v13",y]/m["v12",y];so+=o[y];sp+=p[y];sb+=b[y]}printf "all years: both %d, only v12 %d, only v13 %d\n",sb,so,sp}' $W/listadv.tsv | sort
