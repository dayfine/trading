#!/bin/sh
# 32: does "Friday close cash less that Friday's stop sales" describe the cash the screen saw? Test on tickets that WERE placed and later filled:
# a placed long must not cost more than that cash (stop-limit: cost at fill can differ a little from the ticket, so 0.5 pt of slack).
. "$(dirname "$0")/bon-env.sh"
for a in A B C; do
 $G -F'\t' -v a=$a '
  FILENAME~/pos.tsv$/{split($1,q,"-k");if(q[1]==a&&$10=="stop_loss")PX[$1,$4]+=$5*$7;next}
  FILENAME~/daily/{nd[$1]++;DD[$1,nd[$1]]=$2;CC[$1,nd[$1]]=$6;NV[$1,nd[$1]]=$3;next}
  $1!=a||$12==""{next}
  {r=$1"-k"$2;d=$12;lw=1;h=nd[r];while(lw<h){m=int((lw+h+1)/2);if(DD[r,m]<=d)lw=m;else h=m-1}
   k=r SUBSEP d;W1[k]+=$8;if($8>M1[k])M1[k]=$8;C1[k]=CC[r,lw]/NV[r,lw];C2[k]=(CC[r,lw]-PX[r,DD[r,lw]])/NV[r,lw];S[k]=(PX[r,DD[r,lw]]>0)}
  END{for(k in W1){n++;if(S[k])ns++;if(M1[k]>C1[k]+.005)v1++;if(M1[k]>C2[k]+.005)v2++;if(W1[k]>C1[k]+.005)w1++;if(W1[k]>C2[k]+.005)w2++;if(S[k]&&M1[k]>C2[k]+.005)v3++}
   printf "%s Fridays with a filled ticket %d (with a stop sale that Friday %d) | largest ticket over Friday close cash %d, over screen cash %d (of the stop-sale Fridays %d) | all tickets together over close cash %d, over screen cash %d\n",a,n,ns,v1,v2,v3,w1,w2}' $W/pos.tsv $W/$a/daily.tsv $W/dec.tsv
done
echo "-- the rows the logic still cannot explain (class 7, in): did the arm trade or hold the name shortly before?"
$G -F'\t' '$14=="7 had cash, placed nothing | in"{print FILENAME": "$1,$2,$3,$4,$5,"w "$8,"ret "$9,"log "$7,"screen cash "$13}' $W/cause3-A-C.tsv $W/cause3-A-B.tsv $W/cause3-B-C.tsv | sed 's#.*/cause3-##'
