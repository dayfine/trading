# one bad day up close: share invested on the evenings before it, the day's loss, and the part from names bought that day.
# -v D=day -v EVE="day day .." ARGV: daily.tsv posday.tsv. Percent of the account only, never a price.
BEGIN{FS="\t"; ne=split(EVE,ev," ")}
ARGIND==1{ if($2==D) P[$1]=$11; if($2==D) R[$1]=100*($3/$11-1); I[$1,$2]=100*$4/$3; next }
$4==D{ x=100*($6+$7)/P[$1]; if($3==D){ n[$1]=n[$1] " " $2; c[$1]++; e[$1]+=x; w[$1]+=100*$5/P[$1] } }
END{ printf "evenings:"; for(i=1;i<=ne;i++) printf " %s",ev[i]; print ""
  for(a=0;a<2;a++) for(k=0;k<5;k++){ r=(a?"half-ticket":"S") "-k" k; printf "%s invested",r; for(i=1;i<=ne;i++) printf " %.0f%%",I[r,ev[i]]
    printf " | %s: account %+.2f%%, of which %+.2f%% from %d names bought that day (%.0f%% of the account)%s\n",D,R[r],e[r],c[r]+0,w[r],n[r] } }
