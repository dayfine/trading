# How alike are an arm's five seeds? Distinct trades (symbol + entry date), how many are in all five seeds, and the same
# for each seed's ten largest contributions. Input: contrib.tsv
BEGIN{FS="\t"}
{a=($1~/^S/)?"S":"half-ticket"; k=substr($1,length($1),1); id=$2 "@" $3; if(!((a,k,id) in v)){n[a,id]++; m[a,k]++} v[a,k,id]=$5+0; A[a,id]=1}
END{for(z=1;z<=2;z++){a=(z==1)?"S":"half-ticket"; d=0;five=0;one=0;tot=0; for(x in A){split(x,q,SUBSEP); if(q[1]!=a)continue; d++; if(n[a,q[2]]==5)five++; if(n[a,q[2]]==1)one++}
  for(k=0;k<5;k++)tot+=m[a,k]; delete T; delete seen; ns=0
  for(k=0;k<5;k++){delete u; for(x in v){split(x,q,SUBSEP); if(q[1]==a&&q[2]==k)u[q[3]]=v[x]} PROCINFO["sorted_in"]="@val_num_desc"; c=0; for(id in u){if(++c>10)break; T[id]++} PROCINFO["sorted_in"]="@unsorted"}
  t5=0;t1=0;td=0; h5=0; for(id in T){td++; if(n[a,id]==5)h5++}
  printf "%s: %d distinct trades over the five seeds, %d in all five, %d in one only; trades in all five make up %.0f%% of a seed's list. The ten largest winners of each seed are %d distinct trades, %d of them held in all five seeds\n",a,d,five,one,100*5*five/tot,td,h5}}
