#!/bin/sh
# 30: second pass over 23's causes. (1) Did the other arm hold, or have a ticket resting in, the same name over an overlapping time, only with
# another entry date? (2) For empty Fridays, use the lowest score kept that Friday on the same list by any other seed or arm that did place something
# (29's grpcut): own score above it = the name was in the 20 whatever the draw; at it = the draw among equal scores decides; below it = not in the 20.
# A Friday is recorded only when something was placed, so "it was in the recorded 20s" proves nothing for a name that sits at the lowest score.
. "$(dirname "$0")/bon-env.sh"
for p in ${*:-A-C A-B B-C}; do x=${p%-*}; y=${p#*-}
 $G -F'\t' -v OFS='\t' -v x=$x -v y=$y '
  BEGIN{GR["A"]="v12";GR["B"]="v13";GR["C"]="live"}
  FILENAME~/dec.tsv/{if($1!=x&&$1!=y)next;c=$1 SUBSEP $2 SUBSEP $4;n[c]++;D[c,n[c]]=$12;E[c,n[c]]=$5;Z[c,n[c]]=$6;next}
  FILENAME~/grpcut/{if($7>=15){k=$1 SUBSEP $4;if(!(k in lo)||$5<lo[k])lo[k]=$5}next}
  FILENAME~/grp.tsv/{if(!(($1,$2,$3,$4) in zz)){zz[$1,$2,$3,$4]=1;NR2[$1,$4]++}if(!(($1,$2,$3,$4,$5) in yy)){yy[$1,$2,$3,$4,$5]=1;NI[$1,$4,$5]++}next}
  FILENAME~/exits/{X[$1,$2,$3,$4]=$5;next}
  {o=($3=="X")?y:x;s=$4;k=$2;c0=$11+0;cl="";c=o SUBSEP k SUBSEP s;ex=X[p1=$1,k,$3,s SUBSEP $5];
   myent=$6;mydec=$5;
   for(i=1;i<=n[c];i++){ex2=Z[c,i];if(D[c,i]<=mydec&&ex2>mydec){cl="H same name already held or resting, other entry date";break}}
   if(cl==""&&c0!=1)for(i=1;i<=n[c];i++){if(D[c,i]>mydec&&D[c,i]<=add(mydec,56)){cl="L same name bought within the next 8 weeks";break}}
   if(c0==1)f="1 off the list";
   else if(cl!="")f=cl;
   else if(c0==2)f="2 cash at the fill (log line)"; else if(c0==3)f="3 cash on the Friday (recorded)"; else if(c0==5)f="5 had the ticket, no fill"; else if(c0==6)f="6 not in the 20 (recorded)"; else if(c0==8)f="8 no stop, share class";
   else{ g=GR[o]; key=g SUBSEP $5; L=(key in lo)?lo[key]:""; nr=(key in NR2)?NR2[key]:0; ni=((g,$5,s) in NI)?NI[g,$5,s]:0; sc=$10+0; poor=(c0==4);
     if(L!=""){pos=(sc>L)?"above":(sc<L)?"below":"at"} else if(nr>0){pos=(ni==nr)?"above?":(ni>0)?"at":"below?"} else pos="none";
     if(poor)f=(pos=="above"||pos=="above?")?"4a empty Friday: no cash for it, and it was in the 20":(pos=="at")?"4b empty Friday: no cash for it, tie draw unknown":(pos=="below"||pos=="below?")?"4c empty Friday: no cash for it and not in the 20":"4d empty Friday: no cash for it, no record of the 20";
     else f=(pos=="at")?"7b empty Friday: had cash, lost the tie draw (by logic)":(pos=="below"||pos=="below?")?"7c empty Friday: had cash, not in the 20":(pos=="none")?"7d empty Friday: had cash, no record of the 20":"7a empty Friday: had cash and it was in the 20: UNEXPLAINED"}
   print $0,f}
  function add(s2,n2){return strftime("%Y-%m-%d",mktime(substr(s2,1,4)" "substr(s2,6,2)" "substr(s2,9,2)" 12 0 0")+n2*86400)}
  ' $W/dec.tsv $W/grpcut.tsv $W/grp.tsv $W/cause-$p.tsv > $W/cause2-$p.tsv
 echo "== $p"
 $G -F'\t' '{r=$3 " " $13;n[r]++;s[r,$2]+=$7;S[r]+=$7;R[r]=1;if($9>=100)d[r]++} END{m=asorti(R,o);for(i=1;i<=m;i++){r=o[i];printf "%-74s a seed %5.1f doublers %.1f  %+.3f %+.3f %+.3f %+.3f %+.3f | mean %+.3f\n",r,n[r]/5,d[r]/5,s[r,0],s[r,1],s[r,2],s[r,3],s[r,4],S[r]/5}}' $W/cause2-$p.tsv
done
