#!/bin/sh
# 19: kinds of names: raw price, true dollar volume (18), sector (one label per symbol: the most frequent non-blank label over all lists), by arm
# and for the one-sided sets. Pooled over the five seeds (each funded position once per seed).
. "$(dirname "$0")/bon-env.sh"
$G -F'\t' '$5!=""&&$5!="-"&&$5!="Unknown"{c[$3,$5]++;S[$3]=1} END{for(q in c){split(q,z,SUBSEP);if(c[q]>b[z[1]]){b[z[1]]=c[q];l[z[1]]=z[2]}}for(s in l)print s"\t"l[s]}' $W/mem.tsv > $W/label.tsv; wc -l < $W/label.tsv
prog='function med(L, n,a,b){n=split(L,a," ");if(n==0)return "NA";asort(a,b,"@val_num_asc");return (n%2)?b[(n+1)/2]:(b[n/2]+b[n/2+1])/2}
 function per(d){return (d<"2009")?"2000-08":(d<"2017")?"2009-16":"2017-26"}
 function add(g,s,d,w,c, p,v,z){N[g]++;split(F[s,d],z,FS);p=z[1];v=z[2];if(p=="-"||p==""){miss[g]++}else{P[g]=P[g] " " p;V[g]=V[g] " " v;if(p<5)p5[g]++;if(p<10)p10[g]++;if(p<20)p20[g]++;if(v<1e6)v1[g]++;if(v<2e6)v2[g]++;if(v<5e6)v5[g]++;if(v>=2e7)v20[g]++}
   q=(s in lab)?lab[s]:"(none)";sec[g,q]++;SQ[q]=1;GG[g]=1;gc[g,q]+=c}
 function show(g, q,s){printf "%-34s n %6.1f | price median %6.2f under5 %4.1f under10 %4.1f under20 %4.1f %% | $vol median %6.1fM under1M %4.1f under2M %4.1f under5M %4.1f over20M %4.1f %% | nobar %d\n",g,N[g]/5,med(P[g]),100*p5[g]/N[g],100*p10[g]/N[g],100*p20[g]/N[g],med(V[g])/1e6,100*v1[g]/N[g],100*v2[g]/N[g],100*v5[g]/N[g],100*v20[g]/N[g],miss[g]+0}'
echo "== by arm and period"
$G -F'\t' "$prog"' FILENAME~/label/{lab[$1]=$2;next} FILENAME~/feat/{F[$1,$2]=$5 FS $6;next} $1=="A"||$1=="B"||$1=="C"{add($1 " all",$4,$12,$8,$7);add($1 " " per($12),$4,$12,$8,$7)}
 END{n=asorti(GG,o);for(i=1;i<=n;i++)show(o[i]); print "== sector share of positions (%), A B C; log points a seed A B C"; for(q in SQ)printf "%-26s %5.1f %5.1f %5.1f | %+.3f %+.3f %+.3f\n",q,100*sec["A all",q]/N["A all"],100*sec["B all",q]/N["B all"],100*sec["C all",q]/N["C all"],gc["A all",q]/5,gc["B all",q]/5,gc["C all",q]/5 | "sort"}' $W/label.tsv $W/feat.tsv $W/dec.tsv
echo "== A-C one-sided sets"
$G -F'\t' "$prog"' FILENAME~/label/{lab[$1]=$2;next} FILENAME~/feat/{F[$1,$2]=$5 FS $6;next} FILENAME~/twins-/{tx[$1,$2]=1;ty[$3,$4]=1;next}
 {if($2=="X"&&(($3,$5) in tx))next;if($2=="Y"&&(($3,$5) in ty))next; add((($2=="X")?"A only, ":"C only, ") (($13=="NOTLISTED")?"off the other list":"on both lists"),$3,$4,$8,$7)}
 END{n=asorti(GG,o);for(i=1;i<=n;i++)show(o[i])}' $W/label.tsv $W/feat.tsv $W/twins-A-C.tsv $W/why/A-C.tsv
