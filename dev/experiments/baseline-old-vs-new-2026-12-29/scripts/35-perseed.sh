# For each pair and seed: the largest single one-sided trades in each direction, with cause code, and what is left after them.
. "$(dirname "$0")/bon-env.sh"
N=${1:-5}
for P in A-B B-C A-C; do
  echo "== $P"
  for k in 0 1 2 3 4; do
    $G -F'\t' -v k=$k '$2==k{printf "%.6f\t%+.6f\t%s\t%s\t%s\t%s\n",($7<0?-$7:$7),$7,$3,$4,$5,substr($14,1,1)}' $W/cause3-$P.tsv | sort -k1,1nr > $W/.ps
    $G -F'\t' -v N=$N -v k=$k '
      { t+=$2; if($2<0 && nl<N){nl++; L=L sprintf(" %s %+.3f [%s];",$4,$2,$6); sl+=$2} if($2>0 && ng<N){ng++; Gn=Gn sprintf(" %s %+.3f [%s];",$4,$2,$6); sg+=$2} }
      END { printf "k%d one-sided total %+.3f\n   lost:  %s sum %+.3f\n   gained:%s sum %+.3f\n   all other one-sided trades %+.3f (%d rows)\n",k,t,L,sl,Gn,sg,t-sl-sg,NR-2*N }' $W/.ps
  done
done
