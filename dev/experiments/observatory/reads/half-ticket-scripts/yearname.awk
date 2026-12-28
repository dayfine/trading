# one year's D by name: half-ticket less S, by seed, with the part from one named stock. -v Y=year -v NAME=ticker. ARGV: daily.tsv posday.tsv
# Holdings only: the rest line also carries interest and commission. Prints log contributions, never a price.
BEGIN{FS="\t"}
ARGIND==1{ ret=$3/$11-1; k=(ret!=0)?log(1+ret)/ret:1; L[$1,$2]=k/$11; if(substr($2,1,4)==Y) G[$1]+=log(1+ret); next }
substr($4,1,4)==Y{ C[$1,$2]+=($6+$7)*L[$1,$4]; nm[$2]=1 }
END{ for(i=0;i<5;i++){ h="half-ticket-k" i; s="S-k" i; delete v; for(x in nm) v[x]=C[h,x]-C[s,x]; t=G[h]-G[s]; q=v[NAME]
  PROCINFO["sorted_in"]="@val_num_asc"; a="";c=0; for(x in v) if(++c<=3) a=a sprintf(" %s %+.3f",x,v[x])
  PROCINFO["sorted_in"]="@val_num_desc"; b="";c=0; for(x in v) if(++c<=3) b=b sprintf(" %s %+.3f",x,v[x])
  printf "k%d D in %s %+.3f | %s %+.3f | everything else %+.3f | lowest:%s | highest:%s\n",i,Y,t,NAME,q,t-q,a,b } }
