#!/bin/sh
# 31: final cause table (replaces the empty-Friday guesses of 23 and 30).
# What changed: (1) the Friday screen runs before that day's stop sales settle (simulator.ml _process_step_day: fills, strategy, then the trigger-bar
# stop pass), so the cash it saw = Friday's closing cash less the proceeds of stop_loss exits dated that Friday; (2) a ticket the other arm had already
# placed in the same name and not filled yet blocks a second one (held set includes resting tickets: weinstein_strategy_screening.ml:211);
# (3) score against the lowest score kept that Friday on the same list in every cell that recorded it: above all of them = in the 20 whatever the draw,
# below all = not in the 20, else the draw decides. For arm A no lowest score exists (its list-mates kept no audits): in/out counts only, marked "v12".
. "$(dirname "$0")/bon-env.sh"
for p in ${*:-A-C A-B B-C}; do x=${p%-*}; y=${p#*-}
 $G -F'\t' -v OFS='\t' -v x=$x -v y=$y '
  BEGIN{GR["A"]="v12";GR["B"]="v13";GR["C"]="live"}
  function add(s2,n2){return strftime("%Y-%m-%d",mktime(substr(s2,1,4)" "substr(s2,6,2)" "substr(s2,9,2)" 12 0 0")+n2*86400)}
  FILENAME~/pos.tsv$/{split($1,q,"-k");if((q[1]==x||q[1]==y)&&$10=="stop_loss")PX[$1,$4]+=$5*$7;next}
  FILENAME~/daily/{nd[$1]++;DD[$1,nd[$1]]=$2;CC[$1,nd[$1]]=$6;NV[$1,nd[$1]]=$3;next}
  FILENAME~/rej/{R[$1,$2,$3]++;next}
  FILENAME~/ent.tsv$/{a=($1=="F1M")?"A":$1;if((a==x||a==y)&&$5!=""&&$6=="placed"){c=a SUBSEP $2 SUBSEP $4;nt[c]++;TD[c,nt[c]]=$5;TP[c,nt[c]]=$3};next}
  FILENAME~/dec.tsv/{if($1!=x&&$1!=y)next;c=$1 SUBSEP $2 SUBSEP $4;n[c]++;D[c,n[c]]=$12;E[c,n[c]]=$5;Z[c,n[c]]=$6;next}
  FILENAME~/grpcut/{if($7>=15){k=$1 SUBSEP $4;if(!(k in lo)||$5<lo[k])lo[k]=$5;if(!(k in hi)||$5>hi[k])hi[k]=$5}next}
  FILENAME~/grp.tsv/{if(!(($1,$2,$3,$4) in zz)){zz[$1,$2,$3,$4]=1;NR2[$1,$4]++}if(!(($1,$2,$3,$4,$5) in yy)){yy[$1,$2,$3,$4,$5]=1;NI[$1,$4,$5]++}next}
  {o=($3=="X")?y:x;s=$4;k=$2;c0=$11+0;cl="";c=o SUBSEP k SUBSEP s;r=o"-k"k;mydec=$5;
   lw=1;h=nd[r];while(lw<h){m=int((lw+h+1)/2);if(DD[r,m]<=mydec)lw=m;else h=m-1} seen=(CC[r,lw]-PX[r,DD[r,lw]])/NV[r,lw]; tick=($8<0.14)?$8:0.14;
   for(i=1;i<=n[c];i++)if(D[c,i]<=mydec&&Z[c,i]>mydec){cl="5a held or resting: same name, other entry date";break}
   if(cl==""&&c0!=1&&c0!=2&&c0!=5)for(i=1;i<=nt[c];i++)if(TD[c,i]<mydec&&TD[c,i]>=add(mydec,-182)){used=0;for(j=1;j<=n[c];j++)if(D[c,j]==TD[c,i]||(E[c,j]>TD[c,i]&&E[c,j]<=mydec))used=1;if(!used){cl="5b older ticket in the name, never filled";old=TD[c,i];break}}
   if(c0==1)f="1 off the list";
   else if(cl!="")f=cl;
   else if(c0==2)f="2 cash at the fill (log line)";
   else if(c0==3)f="3 cash on the Friday (recorded)";
   else if(c0==5)f="5c had the ticket, no fill, no cash line";
   else if(c0==6)f="6 not in the 20 (recorded)";
   else if(c0==8)f="8 no stop, size or share class";
   else{ g=GR[o]; key=g SUBSEP mydec; nr=(key in NR2)?NR2[key]:0; ni=((g,mydec,s) in NI)?NI[g,mydec,s]:0; sc=$10+0;
     if(key in lo)pos=(sc>hi[key])?"in":(sc<lo[key])?"out":"draw"; else if(nr>0)pos=(ni==nr)?"in on every v12 cell that recorded it":(ni>0)?"draw":"in on no v12 cell that recorded it"; else pos="no record";
     if(seen<tick)f="4 no cash on the Friday (screen cash below the ticket) | " pos; else f="7 had cash, placed nothing | " pos}
   print $0,sprintf("%.3f",seen),f}
  ' $W/pos.tsv $W/$x/daily.tsv $W/$y/daily.tsv $W/rej.tsv $W/ent.tsv $W/dec.tsv $W/grpcut.tsv $W/grp.tsv $W/cause-$p.tsv > $W/cause3-$p.tsv
 echo "== $p (log points; X = the older arm had it, Y = the newer arm had it)"
 $G -F'\t' '{r=$3 " " $14;n[r]++;s[r,$2]+=$7;S[r]+=$7;R[r]=1;if($9>=100)d[r]++;split($14,z," ");t=$3 " " z[1]+0;T[t]=1;tn[t]++;tS[t]+=$7;ts[t,$2]+=$7;if($9>=100)td[t]++}
   END{m=asorti(R,o);for(i=1;i<=m;i++){r=o[i];printf "%-104s a seed %5.1f doublers %.1f  %+.3f %+.3f %+.3f %+.3f %+.3f | mean %+.3f\n",r,n[r]/5,d[r]/5,s[r,0],s[r,1],s[r,2],s[r,3],s[r,4],S[r]/5}
    print "   --";m=asorti(T,o);for(i=1;i<=m;i++){r=o[i];printf "%-104s a seed %5.1f doublers %.1f  %+.3f %+.3f %+.3f %+.3f %+.3f | mean %+.3f\n",r,tn[r]/5,td[r]/5,ts[r,0],ts[r,1],ts[r,2],ts[r,3],ts[r,4],tS[r]/5}}' $W/cause3-$p.tsv
done
