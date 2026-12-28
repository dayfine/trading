# Single-name risk: the largest share of NAV any one name reached, and the hits one name dealt in one day (% of the prior NAV).
# Blend = S's figure times the exposure-matched weight (average invested, half-ticket over S).
# Inputs: daily.tsv, posday.tsv
BEGIN{FS="\t"}
ARGIND==1{nv[$1,$2]=$3; pv[$1,$2]=$11; E[$1]+=$4/$3; next}
!ready{for(k=0;k<5;k++)w["S-k" k]=E["half-ticket-k" k]/E["S-k" k]; ready=1}
{r=$1; if($5>0){z=$5/nv[r,$4]; if(z>mw[r]){mw[r]=z; mwn[r]=$2 "@" $4}}
 x=($6+$7)/pv[r,$4]; if(x<-0.02)n2[r]++; if((r in w)&&x*w[r]<-0.02)b2[r]++; if(x<lo[r]){lo[r]=x; lon[r]=$2 "@" $4}}
END{for(k=0;k<5;k++){s="S-k" k; h="half-ticket-k" k
  printf "k%d largest share of NAV in one name: S %.1f%% (%s) half %.1f%% (%s) blend %.1f%% | worst day from one name: S %.2f%% (%s) half %.2f%% (%s) blend %.2f%% | name-days costing over 2%% of NAV: S %d half %d blend %d\n",k,100*mw[s],mwn[s],100*mw[h],mwn[h],100*mw[s]*w[s],100*lo[s],lon[s],100*lo[h],lon[h],100*lo[s]*w[s],n2[s],n2[h],b2[s]}}
