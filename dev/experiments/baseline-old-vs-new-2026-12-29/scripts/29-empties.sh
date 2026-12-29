#!/bin/sh
# 29: evidence for the "empty Friday" trades (the other arm placed nothing, so its own 20 were not written). Every seed of every arm on
# the same list grades the same names with the same scores; only the draw among equal scores differs. So another arm or seed on that list that
# did place something that Friday shows the lowest score kept, and (same seed) who was in the 20.
. "$(dirname "$0")/bon-env.sh"
: > $W/grp.tsv     # group arm k date sym status  (recorded 20s)
: > $W/grpcut.tsv  # group arm k date lowest-kept highest n names-at-lowest
for g in v12 v13 live; do
 case $g in v12) L="F1M P100k F100k P1M" ;; v13) L="B M40 SA U13" ;; live) L="C LRL" ;; esac
 for a in $L; do for k in 0 1 2 3 4; do s=$(stem $a $k)
  $G -F'\t' -v OFS='\t' -v g=$g -v a=$a -v k=$k 'FNR>1&&$5=="Long"{print g,a,k,$3,$2,$4,($6==""?"-":$6)}' "$s-entries.tsv" >> $W/grp.tsv
  f=$s-trade_audit.sexp.gz; [ -f "$f" ] || { echo "no audit $a k$k"; continue; }
  gzip -dc "$f" | $G -v g=$g -v a=$a -v k=$k -v OFS='\t' '
   function flush( m,i,c,mx){if(pd=="")return;if(own!=""){s[++na]=own} m=1e9;mx=-1;for(i=1;i<=na;i++){if(s[i]<m)m=s[i];if(s[i]>mx)mx=s[i]}c=0;for(i=1;i<=na;i++)if(s[i]==m)c++;print g,a,k,pd,m,mx,na,c;pd=""}
   /^ *\(\(symbol [^)]*\) \(entry_date/{flush();na=0;own="";next}
   /cascade_score [0-9]/{match($0,/cascade_score ([0-9.]+)\)/,q);own=q[1]}
   /placement_date/{match($0,/placement_date ([0-9-]+)\)/,q);pd=q[1]}
   /\(\(symbol [^)]*\) \(side/{if(match($0,/\(score ([0-9.]+)\)/,q))s[++na]=q[1]}
   END{flush()}' | sort -u >> $W/grpcut.tsv; done; done; done
wc -l < $W/grp.tsv; wc -l < $W/grpcut.tsv
echo "do seeds and arms on one list agree on the lowest score kept that Friday?"
$G -F'\t' '$7>=15{k=$1" "$4;if(!(k in lo)||$5<lo[k])lo[k]=$5;if(!(k in hi)||$5>hi[k])hi[k]=$5;n[k]++} END{for(k in n)if(n[k]>1){split(k,q," ");t[q[1]]++;if(lo[k]==hi[k])e[q[1]]++;else if(hi[k]-lo[k]<=5)f[q[1]]++}for(g in t)printf "  %s: Fridays with 2+ records %d, same lowest score %d (%.0f%%), within 5 points %d\n",g,t[g],e[g],100*e[g]/t[g],f[g]}' $W/grpcut.tsv
for p in A-C A-B B-C; do x=${p%-*}; y=${p#*-}
 $G -F'\t' -v OFS='\t' -v x=$x -v y=$y '
  BEGIN{G["A"]="v12";G["B"]="v13";G["C"]="live"}
  FILENAME~/grp.tsv/{RF[$1,$3,$4]=1;IN[$1,$3,$4,$5]=1;if(!(($1,$2,$3,$4) in zz)){zz[$1,$2,$3,$4]=1;NR2[$1,$4]++}if(!(($1,$2,$3,$4,$5) in yy)){yy[$1,$2,$3,$4,$5]=1;NI[$1,$4,$5]++}next}
  FILENAME~/grpcut/{if($7>=15){k=$1 SUBSEP $4;if(!(k in lo)||$5<lo[k])lo[k]=$5;if(!(k in hi)||$5>hi[k])hi[k]=$5}next}
  {c=$11+0;if(c!=4&&c!=7)next;o=($3=="X")?y:x;g=G[o];d=$5;s=$4;k=$2;sc=$10+0;
   if((g,k,d) in RF)e=((g,k,d,s) in IN)?"a in the 20, same seed":"b not in the 20, same seed";
   else if(((g,d) in NR2)&&NR2[g,d]>0){q=((g,d,s) in NI)?NI[g,d,s]:0;L=((g,d) in lo)?lo[g,d]:"";H=((g,d) in hi)?hi[g,d]:"";
     if(q==NR2[g,d])e="c in the 20 on every recorded seed";else if(q>0)e="d in the 20 on some recorded seeds (tie draw)";
     else if(L!=""&&sc<L)e="e not in the 20 on any recorded seed, score below the lowest kept";else if(H!=""&&sc>H)e="g not in the 20 on any recorded seed though its score was above the lowest kept";
     else e="f not in the 20 on any recorded seed, score at the lowest kept (tie draw)"}
   else e="h no seed recorded that Friday";
   print $1,k,$3,s,d,$7,$8,$9,sc,$12,(c==4?"cash":"not20"),e,(((g,d) in NR2)?NR2[g,d]:0),(((g,d,s) in NI)?NI[g,d,s]:0),(((g,d) in lo)?lo[g,d]:"-"),(((g,d) in hi)?hi[g,d]:"-")}' $W/grp.tsv $W/grpcut.tsv $W/cause-$p.tsv > $W/empt-$p.tsv
 echo "== $p: inferred class (rows) against recorded evidence: trades a seed, log points a seed"
 $G -F'\t' '{r=$3 " guessed " $11 " | " $12;n[r]++;s[r]+=$6} END{m=asorti(n,o);for(i=1;i<=m;i++)printf "%-96s %5.1f  %+.3f\n",o[i],n[o[i]]/5,s[o[i]]/5}' $W/empt-$p.tsv
done
