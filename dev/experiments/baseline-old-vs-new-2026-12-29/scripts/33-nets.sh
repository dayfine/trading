# Net of each cause group per seed, old-only plus new-only, in log points on the gap.
# Groups: list = off the other arm's list; cash = codes 2,3,4; pick = codes 6,7 (had cash, not chosen); other = 5,8.
# Input: work/cause3-*.tsv (from 31-cause3.sh). Exactly the class sums, only added up.
. "$(dirname "$0")/bon-env.sh"
for P in A-C A-B B-C; do
  echo "== $P"
  $G -F'\t' -v OFS='\t' '
    { c=substr($14,1,1); g=(c=="1")?"list":((c=="2"||c=="3"||c=="4")?"cash":((c=="6"||c=="7")?"pick":"other"));
      s=$3; k=$2; v[g,s,k]+=$7; n[g,s]++; t[k]+=$7; tot[s]+=$7; nn[s]++ }
    END {
      split("list cash pick other",gg," ");
      printf "%-6s %-9s %7s %8s | %8s %8s %8s %8s %8s\n","group","side","trades","mean","k0","k1","k2","k3","k4";
      for(i=1;i<=4;i++){ g=gg[i];
        for(j=1;j<=2;j++){ s=(j==1)?"X":"Y"; m=0; for(k=0;k<5;k++) m+=v[g,s,k];
          printf "%-6s %-9s %7.1f %+8.3f |",g,(s=="X")?"old-only":"new-only",n[g,s]/5,m/5; for(k=0;k<5;k++) printf " %+8.3f",v[g,s,k]; print "" }
        m=0; for(k=0;k<5;k++) m+=v[g,"X",k]+v[g,"Y",k];
        printf "%-6s %-9s %7s %+8.3f |",g,"NET","",m/5; for(k=0;k<5;k++) printf " %+8.3f",v[g,"X",k]+v[g,"Y",k]; print "" }
      m=0; for(k=0;k<5;k++) m+=t[k];
      printf "%-6s %-9s %7.1f %+8.3f |","all","NET",(nn["X"]+nn["Y"])/5,m/5; for(k=0;k<5;k++) printf " %+8.3f",t[k]; print "" }' $W/cause3-$P.tsv
done
