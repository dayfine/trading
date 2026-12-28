# entry weight of the same trade in both arms (same symbol, entry date and exit date). ARGV: nav.tsv pos.tsv
BEGIN{FS="\t"}
ARGIND==1{ v[$1,$2]=$3; next }
{ w=$5*$6/v[$1,$3]; key=$2 "@" $3 "@" $4; split($1,p,"-k"); arm=p[1]; k=p[2]; W[arm,k,key]=w; if(arm=="S")K[k,key]=1 }
END{ for(k=0;k<5;k++){ n=0; delete t; for(x in K){ split(x,q,SUBSEP); if(q[1]!=k)continue; if(("half-ticket",k,q[2]) in W){ t[++n]=W["half-ticket",k,q[2]]/W["S",k,q[2]] } } asort(t); printf "k%d same trades %d | half-ticket weight / S weight at entry: p10 %.3f median %.3f p90 %.3f\n",k,n,t[int(n*.1)+1],t[int((n+1)/2)],t[int(n*.9)] } }
