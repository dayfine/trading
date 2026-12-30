#!/bin/sh
# 38: of the trades one arm missed for lack of cash, how many would have fitted if the money it had in names off the other arm's list had been cash?
# (mechanical test, not a re-run: that money would have gone somewhere else). Same test with an equal-sized "any other one-sided name" bucket for scale.
. "$(dirname "$0")/bon-env.sh"
for side in X Y; do
  if [ $side = X ]; then a=C; own=Y; else a=A; own=X; fi
  $G -F'\t' -v side=$side -v own=$own -v a=$a '
    FILENAME~/cause3/ { if($3==own) lab[$2,$4,$6]=(substr($14,1,1)=="1")?"off":"both"
                        if($3==side && $14~/^[234]/){ nm++; mk[nm]=$2; ms[nm]=$4; md[nm]=(substr($14,1,1)=="2")?$6:$5; mv[nm]=$7; mw[nm]=$8; mc[nm]=substr($14,1,1) } next }
    FILENAME~/daily/  { split($1,q,"-k"); nav[q[2],$2]=$3; cash[q[2],$2]=$3-$4; nd[q[2]]++; D[q[2],nd[q[2]]]=$2; next }
    { split($1,q,"-k"); l=((q[2],$2,$3) in lab)?lab[q[2],$2,$3]:"shared"; v[q[2],$4,l]+=$5 }
    function day(k,d,strict,  lo,hi,m){ lo=1;hi=nd[k]; while(lo<hi){m=int((lo+hi+1)/2); if(D[k,m]<=d)lo=m; else hi=m-1} if(strict && D[k,lo]>=d) lo--; return D[k,lo] }
    END { for(j=1;j<=nm;j++){ k=mk[j]; d=day(k,md[j],mc[j]=="2"); c=cash[k,d]/nav[k,d]; o=v[k,d,"off"]/nav[k,d]; b=v[k,d,"both"]/nav[k,d]; t=mw[j]
            g=(c>=t)?"cash alone looked enough (other tickets went first)":(c+o>=t)?"fits if the money in off-list names were cash":"does not fit even then"
            n[g]++; s[g]+=mv[j]/5; if(o==0) z[g]++; if(c<t && c+b>=t){nb++; sb+=mv[j]/5} if(c<t && c+o>=t && c+b<t){only++; so+=mv[j]/5} }
          printf "== trades only %s had, missed by %s for cash: %d (%.1f a seed)\n",(side=="X")?"A":"C",a,nm,nm/5
          for(g in n) printf "   %-52s %5.1f a seed  log %+.3f\n",g,n[g]/5,s[g]
          printf "   for scale: fits if the money in the arm%ss own both-list picks were cash  %5.1f a seed  log %+.3f\n","\047",nb/5,sb
          printf "   fits ONLY through the off-list names (not through the both-list picks)     %5.1f a seed  log %+.3f\n",only/5,so }' $W/cause3-A-C.tsv $W/$a/daily.tsv $W/$a/posday.tsv
done
echo
echo "== one-sided A-C total with the N largest distinct trades of each sign out; SE by distinct trade of what is left; and win rates by distinct trade"
$G -F'\t' '
  { key=$3 SUBSEP $4 SUBSEP $5; v[key]+=$7/5; r[key]+=$9; c[key]++; sd[key]=$3; T+=$7/5 }
  END { PROCINFO["sorted_in"]="@val_num_asc"; for(k in v) x[++m]=v[k]
        split("0 1 3 5 10 20 40",N," "); for(j=1;j<=7;j++){ s=0;q=0;c1=0; for(i=1+N[j];i<=m-N[j];i++){s+=x[i];q+=x[i]*x[i];c1++} mu=s/c1; se=sqrt(c1/(c1-1)*(q-c1*mu*mu)); printf "   without %2d of each sign: %+.3f  SE %.3f  t %+.2f  (%d distinct trades left)\n",N[j],s,se,s/se,c1 }
        for(k in v){ w=(r[k]/c[k]>0); nn[sd[k]]++; ww[sd[k]]+=w }
        pa=ww["X"]/nn["X"]; pc=ww["Y"]/nn["Y"]; se=sqrt(pa*(1-pa)/nn["X"]+pc*(1-pc)/nn["Y"]); printf "   win rate by distinct trade: A-only %.1f %% of %d, C-only %.1f %% of %d, gap %.1f points, SE %.1f, t %+.2f\n",100*pa,nn["X"],100*pc,nn["Y"],100*(pc-pa),100*se,(pc-pa)/se }' $W/cause3-A-C.tsv
$G -F'\t' '{n[$3]++; if($9>0)w[$3]++} END{printf "   pooled over seeds: A-only %.1f %% of %d rows, C-only %.1f %% of %d rows\n",100*w["X"]/n["X"],n["X"],100*w["Y"]/n["Y"],n["Y"]}' $W/cause3-A-C.tsv
