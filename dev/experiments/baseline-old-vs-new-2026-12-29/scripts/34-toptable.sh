# Largest one-sided trades of each pair with the cause code per seed.
# Same symbol with decision dates within 10 days across seeds is one trade. Values are log points on the gap.
# Codes: 1 list, 2 cash at the fill (own log), 3 cash recorded that Friday, 4 cash on an empty Friday (measured),
#        5 held or resting, 6 recorded not in the 20, 7 had cash, placed nothing (not in the 20 or lost the draw), 8 no stop or share class.
. "$(dirname "$0")/bon-env.sh"
for P in A-C A-B B-C; do
  sort -t"$(printf '\t')" -k3,3 -k4,4 -k5,5 $W/cause3-$P.tsv | $G -F'\t' -v P=$P '
    function dn(d){ return mktime(substr(d,1,4)" "substr(d,6,2)" "substr(d,9,2)" 12 0 0")/86400 }
    { key=$3 SUBSEP $4; d=dn($5);
      if (key!=lk || d-ld>10) { id++; sd[id]=$3; sy[id]=$4; dd[id]=$5 }
      lk=key; ld=d; v[id,$2]+=$7; c[id,$2]=substr($14,1,1); m[id]+=$7/5; r[id]=$9; w[id]+=$8; n[id]++; ent[id]=$6 }
    END {
      for (i=1;i<=id;i++) { a=m[i]<0?-m[i]:m[i];
        printf "%s\t%.6f\t%s\t%s\t%s\t%+.1f\t%.1f\t%d\t%+.4f",P,a,sd[i],sy[i],dd[i],r[i],100*w[i]/n[i],n[i],m[i];
        for(k=0;k<5;k++) printf "\t%s",((i,k) in v)?sprintf("%+.3f:%s",v[i,k],c[i,k]):"-"; print "" } }' > $W/top-$P.tsv
  echo "== $P: largest lost (only the older arm made money, or the newer arm lost it)"
  echo "side sym decision ret% w% n mean | k0 k1 k2 k3 k4 (log points : cause code)"
  $G -F'\t' '$9<0' $W/top-$P.tsv | sort -t"$(printf '\t')" -k2,2nr | head -${1:-26} | $G -F'\t' '{printf "%s %-10s %s %+7.1f %5.1f %d %+.3f | %-10s %-10s %-10s %-10s %-10s\n",$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14}'
  echo "== $P: largest gained"
  $G -F'\t' '$9>0' $W/top-$P.tsv | sort -t"$(printf '\t')" -k2,2nr | head -${1:-26} | $G -F'\t' '{printf "%s %-10s %s %+7.1f %5.1f %d %+.3f | %-10s %-10s %-10s %-10s %-10s\n",$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14}'
done
