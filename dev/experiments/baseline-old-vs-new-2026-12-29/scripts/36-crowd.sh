#!/bin/sh
# 36: what filled C's book on the days it missed A's trades for lack of cash (and A's book on the days it missed C's)?
# Book split on a day: names off the other arm's list | names on both lists that only this arm bought | shared trades | cash, % of NAV.
# Compared with the arm's own average over all decision Fridays. Class 2 is read on the fill day before, 3 and 4 on the decision Friday.
. "$(dirname "$0")/bon-env.sh"
P=A-C
for side in X Y; do
  # side X = trades only A had: read C's book. side Y = trades only C had: read A's book.
  if [ $side = X ]; then a=C; own=Y; else a=A; own=X; fi
  $G -F'\t' -v OFS='\t' -v side=$side -v own=$own -v a=$a '
    FILENAME~/cause3/ { if($3==own) lab[$2,$4,$6]=(substr($14,1,1)=="1")?"off":"both"
                        if($3==side && $14~/^[234]/){ nm++; mk[nm]=$2; ms[nm]=$4; md[nm]=(substr($14,1,1)=="2")?$6:$5; mv[nm]=$7; mw[nm]=$8; mc[nm]=substr($14,1,1); need[$2]=1 } next }
    FILENAME~/daily/  { split($1,q,"-k"); nav[q[2],$2]=$3; cash[q[2],$2]=$3-$4; nd[q[2]]++; D[q[2],nd[q[2]]]=$2; next }
    FILENAME~/exp|cascade/ { if(FNR>1) fri[$1]=1; next }
    { split($1,q,"-k"); l=((q[2],$2,$3) in lab)?lab[q[2],$2,$3]:"shared"; v[q[2],$4,l]+=$5 }
    function day(k,d,strict,  lo,hi,m){ lo=1;hi=nd[k]; while(lo<hi){m=int((lo+hi+1)/2); if(D[k,m]<=d)lo=m; else hi=m-1} if(strict && D[k,lo]>=d) lo--; return D[k,lo] }
    END {
      nl=split("off both shared",L," ")
      # average over all decision Fridays
      for(k=0;k<5;k++) for(f in fri){ d=day(k,f,0); if(d=="")continue; nf[k]++; for(i=1;i<=nl;i++) A1[k,L[i]]+=v[k,d,L[i]]/nav[k,d]; C1[k]+=cash[k,d]/nav[k,d] }
      printf "arm %s book, average over all decision Fridays:",a; for(i=1;i<=nl;i++){s=0;for(k=0;k<5;k++)s+=A1[k,L[i]]/nf[k]; printf " %s %.1f",L[i],100*s/5}; s=0;for(k=0;k<5;k++)s+=C1[k]/nf[k]; printf " cash %.1f\n",100*s/5
      # over fairly full Fridays (cash < 14%)
      for(k=0;k<5;k++) for(f in fri){ d=day(k,f,0); if(d=="")continue; if(cash[k,d]/nav[k,d]>=0.14)continue; n2++; for(i=1;i<=nl;i++) A2[L[i]]+=v[k,d,L[i]]/nav[k,d]; C2+=cash[k,d]/nav[k,d] }
      printf "   ... over Fridays with cash under 14 %% (%d seed-Fridays):",n2; for(i=1;i<=nl;i++) printf " %s %.1f",L[i],100*A2[L[i]]/n2; printf " cash %.1f\n",100*C2/n2
      for(j=1;j<=nm;j++){ k=mk[j]; d=day(k,md[j],mc[j]=="2"); w=mv[j]<0?-mv[j]:mv[j]; big=(w>=0.03)
        for(i=1;i<=nl;i++){ x=v[k,d,L[i]]/nav[k,d]; S[L[i]]+=x; SW[L[i]]+=x*w; if(big)SB[L[i]]+=x } y=cash[k,d]/nav[k,d]; SC+=y; SWC+=y*w; W0+=w; if(big){SBC+=y;nb++; printf "BIG\t%s\tk%d\t%s\t%s\tclass %s\t%+.3f\tticket %.1f\toff %.1f\tboth %.1f\tshared %.1f\tcash %.1f\n",side,k,ms[j],md[j],mc[j],mv[j],100*mw[j],100*v[k,d,"off"]/nav[k,d],100*v[k,d,"both"]/nav[k,d],100*v[k,d,"shared"]/nav[k,d],100*y > "/dev/stderr"} }
      printf "   on the %d cash misses, each counted once:",nm; for(i=1;i<=nl;i++) printf " %s %.1f",L[i],100*S[L[i]]/nm; printf " cash %.1f\n",100*SC/nm
      printf "   weighted by the size of the missed trade:"; for(i=1;i<=nl;i++) printf " %s %.1f",L[i],100*SW[L[i]]/W0; printf " cash %.1f\n",100*SWC/W0
      printf "   on the %d misses worth 0.03 log or more:",nb; for(i=1;i<=nl;i++) printf " %s %.1f",L[i],100*SB[L[i]]/nb; printf " cash %.1f\n",100*SBC/nb
    }' $W/cause3-$P.tsv $W/$a/daily.tsv "$(stem B 0)-cascade.tsv" $W/$a/posday.tsv
done
