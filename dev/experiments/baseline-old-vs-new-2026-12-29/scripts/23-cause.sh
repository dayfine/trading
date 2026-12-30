#!/bin/sh
# 23: one cause per one-sided position (renames out). Direct evidence first; the last two classes are inferred.
#  list            the other arm's governing list did not hold the name (reason from 20)
#  cash at fill    the other arm had the ticket and its run log says "portfolio rejected fill for SYM ... Insufficient cash"
#  ticket, no fill the other arm had the ticket, no fill and no such line (cancelled, other fill date, or already held)
#  cash on Friday  the name was in the other arm's 20 and was skipped for cash (entries.tsv)
#  no stop / size  in the 20, skipped for another reason
#  not in 20       the other arm wrote its 20 that Friday and the name was not there
#  empty Friday    the other arm placed nothing, so its 20 were not written: "cash, inferred" if its cash share that Friday was below the trade's own
#                  weight, else "not in 20, inferred" (it had the money and the name had a valid stop, so it cannot have been in the 20)
. "$(dirname "$0")/bon-env.sh"
: > $W/rej.tsv
for a in A F1M B C LRR LRL M40 P100k U13; do for k in 0 1 2 3 4; do f=$(stem $a $k).log; [ -f "$f" ] || { echo "nolog $a k$k"; continue; }
 $G -v a=$a -v k=$k '/portfolio rejected fill for /{match($0,/rejected fill for ([^ ]+) \(side=[^ ]*Buy/,q);s=q[1];next} /Insufficient cash for trade/{if(s!="")print a"\t"k"\t"s;s=""}' "$f" >> $W/rej.tsv; done; done
cut -f1,2 $W/rej.tsv | sort | uniq -c | awk '{printf "%s-k%s:%s ",$2,$3,$1} END{print ""}'
for p in ${*:-A-C A-B B-C}; do x=${p%-*}; y=${p#*-}
 $G -F'\t' -v OFS='\t' -v x=$x -v y=$y -v p=$p '
  FILENAME~/twins-/{tx[$1,$2]=1;ty[$3,$4]=1;next} FILENAME~/rej/{R[$1,$2,$3]++;next}
  FILENAME~/unl\/reason/{if($1==p)U[$2,$3,$4,$5]=$12;next}
  FILENAME~/daily/{split($1,q,"-k");nd[$1]++;D[$1,nd[$1]]=$2;C[$1,nd[$1]]=$6/$3;next}
  {if($2=="X"&&(($3,$5) in tx))next;if($2=="Y"&&(($3,$5) in ty))next;
   o=($2=="X")?y:x;r=o"-k"$1;lo=1;hi=nd[r];while(lo<hi){m=int((lo+hi+1)/2);if(D[r,m]<=$4)lo=m;else hi=m-1}c=C[r,lo];rs=$13;
   if(rs=="NOTLISTED"||rs=="UNLISTED")g="1 list: " U[$1,$2,$3,$4];
   else if(rs=="PLACED")g=((o,$1,$3) in R)?"2 cash at the fill":"5 ticket, no fill (other)";
   else if(rs=="CASH"||rs=="SKIP:Insufficient_cash")g="3 cash on the Friday";
   else if(rs=="NOT20"||rs=="NOT-IN-20")g="6 not in the 20";
   else if(rs=="NOROWS")g=(c<$8)?"4 cash, inferred (empty Friday)":"7 not in the 20, inferred (empty Friday)";
   else g="8 other: " rs;
   print p,$1,$2,$3,$4,$5,$7,$8,$9,$11,g,sprintf("%.3f",c)}' $W/twins-$p.tsv $W/rej.tsv $W/unl/reason.tsv $W/$x/daily.tsv $W/$y/daily.tsv $W/why/$p.tsv > $W/cause-$p.tsv
 echo "== $p (log points of NAV; X = the older arm had it, Y = the newer arm had it)"
 $G -F'\t' '{r=$3 " " $11;n[r]++;s[r,$2]+=$7;S[r]+=$7;R[r]=1;if($9>=100)d[r]++;t=$3 " " ((($11+0)==1)?"off the list":((($11+0)>=2&&($11+0)<=4)?"CASH":((($11+0)==6||($11+0)==7)?"NOT IN 20":"other")));TT[t]=1;tn[t]++;ts[t,$2]+=$7;tS[t]+=$7;if($9>=100)td[t]++}
  END{m=asorti(R,o);for(i=1;i<=m;i++){r=o[i];printf "%-74s a seed %5.1f doublers %.1f  %+.3f %+.3f %+.3f %+.3f %+.3f | mean %+.3f\n",r,n[r]/5,d[r]/5,s[r,0],s[r,1],s[r,2],s[r,3],s[r,4],S[r]/5}
   print "   --";m=asorti(TT,o);for(i=1;i<=m;i++){r=o[i];printf "%-74s a seed %5.1f doublers %.1f  %+.3f %+.3f %+.3f %+.3f %+.3f | mean %+.3f\n",r,tn[r]/5,td[r]/5,ts[r,0],ts[r,1],ts[r,2],ts[r,3],ts[r,4],tS[r]/5}}' $W/cause-$p.tsv
done
