# Average number of names held per day, and buys the portfolio refused for lack of cash (runner logs).
# Inputs: daily.tsv, refused.txt (arm seed count)
BEGIN{FS="\t"}
ARGIND==1{h[$1]+=$5; n[$1]++; next}
{split($0,q," "); ref[q[1] "-k" q[2]]=q[3]}
END{
  for(a=1;a<=2;a++){A=(a==1?"S":"half-ticket"); s="";t=""; for(k=0;k<5;k++){v[a,k]=h[A "-k" k]/n[A "-k" k]; s=s sprintf(" %.2f",v[a,k]); t=t sprintf(" %d",ref[A "-k" k])} printf "%-12s names held%s | buys refused for cash%s\n",A,s,t}
  s=""; for(k=0;k<5;k++)s=s sprintf(" %.2f",v[2,k]/v[1,k]); print "ratio half-ticket / S names held" s
}
