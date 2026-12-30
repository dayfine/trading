#!/bin/sh
# 42: three small facts asked for by the write-up.
# (a) holding time and exit mix by class of trade in A-C (is the newly visible group stopped out sooner?)
# (b) of A's own trades in names both lists hold, how much was bought by at least one seed of C (so was reachable under the live rules)?
# (c) B-only trades whose name traded under $1M a day at the decision (A's floor), and their log points.
. "$(dirname "$0")/bon-env.sh"
echo "== (a) A-C: hold days and exits by class; own = off = off the other arm's list"
$G -F'\t' '
 function jd(d, a){split(d,a,"-");return int(mktime(a[1]" "a[2]" "a[3]" 12 0 0")/86400)}
 FILENAME~/cause3/{side[$2,$3,$4,$6]=($14 ~ /^1/)?"off":"both";next}
 {split($1,q,"-k");arm=q[1];k=q[2];s=(arm=="A")?"X":"Y";c=((k,s,$2,$3) in side)?side[k,s,$2,$3]:"shared";g=arm" "c;
  if($4==""||$4=="-"||$4=="OPEN"||$4=="open"){op[g]++;next}
  n[g]++;h[g]+=jd($4)-jd($3);e[g,$8]++;E[$8]=1;GG[g]=1; if($7>0)w[g]++}
 END{m=asorti(GG,o);for(i=1;i<=m;i++){g=o[i];printf "%-9s closed a seed %6.1f  open %4.1f | hold %5.1f days | win %4.1f %% |",g,n[g]/5,op[g]/5,h[g]/n[g],100*w[g]/n[g];for(x in E)if(e[g,x])printf " %s %.1f",x,100*e[g,x]/n[g];print ""}}' $W/cause3-A-C.tsv $W/A/contrib.tsv $W/C/contrib.tsv
echo "== (b) A-only trades in names both lists hold: bought by at least one other-arm seed within 10 days of the same decision date?"
for pr in "A-C C X" "A-C A Y"; do set -- $pr
$G -F'\t' -v S="$3" -v OA="$2" '
 function jd(d, a){split(d,a,"-");return int(mktime(a[1]" "a[2]" "a[3]" 12 0 0")/86400)}
 FILENAME~/dec.tsv/{next}
 FILENAME~/contrib/{L[$2]=L[$2] " " jd($3);next}
 $3==S&&$14!~/^1/{n++;v=$7;m=split(L[$4],z," ");f=0;for(i=1;i<=m;i++){d=z[i]-jd($6);if(d<0)d=-d;if(d<=10)f=1}
   if(f){nf++;vf+=v;if(v<0)a1+=v;else b1+=v}else{vn+=v} tot+=v}
 END{printf "side %s (against all five seeds of %s): %.1f trades a seed, effect on the gap %+.3f | reached by some seed %.1f, %+.3f | by none %.1f, %+.3f\n",S,OA,n/5,tot/5,nf/5,vf/5,(n-nf)/5,vn/5}' $W/$2/contrib.tsv $W/cause3-$1.tsv
done
echo "== (c) B-only trades by the true dollar volume before the decision (feat.tsv col 6)"
$G -F'\t' 'FILENAME~/feat/{V[$1,$2]=$6;next} $3=="Y"{v=V[$4,$5];b=(v==""||v=="-")?"no bar":(v<1e6)?"under $1M":"$1M or more";n[b]++;c[b]+=$7;if(b=="under $1M"){pk[$2]++;pc[$2]+=$7;if($9>=100)d++; cl[substr($14,1,1)]++}}
 END{for(b in n)printf "%-12s %5.1f a seed, %+.3f\n",b,n[b]/5,c[b]/5;printf "under $1M per seed:";for(k=0;k<5;k++)printf " %d (%+.3f)",pk[k],pc[k];printf " doublers %d; cause classes:",d+0;for(x in cl)printf " %s:%d",x,cl[x];print ""}' $W/feat.tsv $W/cause3-A-B.tsv
