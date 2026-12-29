#!/bin/sh
# 08: for every one-sided trade of a pair, what the other arm did with that name on the decision Friday.
# Out work/why/X-Y.tsv: k side sym decision entry exit logpts w ret trig score listed_other reason nearest_placed_other pid
#  listed_other: rank on the other arm's list in force, or NO
#  reason: NOTLISTED | SKIP:<reason> | PLACED | NOT20 (other arm wrote rows that Friday, this name not among them)
#          | NOROWS (other arm wrote no rows that Friday: it placed nothing).   Arm A has no entries.tsv: F1M (same lists, same seed) stands in.
. "$(dirname "$0")/bon-env.sh"
mkdir -p $W/why
listof() { case $1 in A|F1M|P100k) echo v12 ;; LRL|C) echo live ;; *) echo v13 ;; esac; }
$G -F'\t' 'NR>0&&$1!=""{print $1"\t"$2}' $W/cut.tsv | sort -u > $W/listdates.tsv
why() { x=$1; y=$2; px=$x; py=$y; [ $x = A ] && px=F1M; [ $y = A ] && py=F1M
 $G -F'\t' -v OFS='\t' -v x=$x -v y=$y -v px=$px -v py=$py -v lx=$(listof $x) -v ly=$(listof $y) '
  function dn(s,  yy,m,d){yy=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;if(m<3){yy--;m+=12};return 365*yy+int(yy/4)-int(yy/100)+int(yy/400)+int((153*(m-3)+2)/5)+d}
  function gov(l,d,  i,g){g="";for(i=1;i<=nl[l];i++){if(ld[l,i]<=d)g=ld[l,i];else break}return g}
  FILENAME~/listdates/{ if($1=="v13"&&$2>"2025-12-31")next; ld[$1,++nl[$1]]=$2; next }
  FILENAME~/mem.tsv/{ m[$1,$2,$3]=$4; next }
  FILENAME~/ent.tsv/{ if($1!=px&&$1!=py)next; row[$1,$2,$4,$5]=($6=="placed")?"PLACED":"SKIP:" $8; rows[$1,$2,$5]++; if($6=="placed"){pl[$1,$2,$4]=pl[$1,$2,$4] " " $5; np[$1,$2,$5]++} next }
  FILENAME~/dec.tsv/{ dd[$1,$2,$4,$5]=$12; ds[$1,$2,$4,$5]=$13; next }
  $2=="Xonly"||$2=="Yonly"{ me=($2=="Xonly")?x:y; po=($2=="Xonly")?py:px; l=($2=="Xonly")?ly:lx; e=($2=="Xonly")?$4:$5; d=dd[me,$1,$3,e]; g=gov(l,d); r=m[l,g,$3]; if(r=="")r="NO"
    if(r=="NO")why="NOTLISTED"; else if((po,$1,$3,d) in row)why=row[po,$1,$3,d]; else if((po,$1,d) in rows)why="NOT20"; else why="NOROWS"
    near=""; bd=1e9; n=split(pl[po,$1,$3],q," "); for(i=1;i<=n;i++){t=dn(q[i])-dn(d);u=t<0?-t:t;if(u<bd){bd=u;near=q[i]}} if(near==""||bd>400)near="-"
    if($2=="Xonly")print $1,"X",$3,d,e,$6,$10,$11,$13,$15,$17,r,why,near,$19; else print $1,"Y",$3,d,e,$7,$10,$12,$14,$16,$18,r,why,near,$20 }' $W/listdates.tsv $W/mem.tsv $W/ent.tsv $W/dec.tsv $W/join/$x-$y.tsv > $W/why/$x-$y.tsv; }
for p in "A B" "B C" "A C" "F1M P100k" "P100k U13" "F1M A" "SA M40" "M40 B" "M40 LRR" "LRR LRL" "LRL C"; do why $p; done
for p in A-B B-C A-C P100k-U13 M40-LRR LRR-LRL; do echo "== $p : log points per seed by side and reason (X = only the old side had it, sign as effect on the new side)"
 $G -F'\t' '{split($13,z,":"); r=$13; key=$2 " " r; s[key,$1]+=$7; n[key,$1]++; K[key]=1; if($9>=100)db[key]++} END{for(q in K){t=0;c=0;for(k=0;k<5;k++){t+=s[q,k];c+=n[q,k]} printf "%-28s %+.3f %+.3f %+.3f %+.3f %+.3f | mean %+.4f | n %d %d %d %d %d | doublers %d\n",q,s[q,0],s[q,1],s[q,2],s[q,3],s[q,4],t/5,n[q,0],n[q,1],n[q,2],n[q,3],n[q,4],db[q]}}' $W/why/$p.tsv | sort; done
