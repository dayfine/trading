# shared trades only: gains forgone and losses avoided, exact log contributions (contrib.tsv: run sym entry exit contrib)
BEGIN{FS="\t"}
{ k=substr($1,length($1),1); a=($1~/^S/)?"S":"H"; id=$2 SUBSEP $3; C[a,k,id]=$5; X[a,k,id]=$4; if(a=="S")L[++n]=k SUBSEP id }
END{ for(i=1;i<=n;i++){ split(L[i],q,SUBSEP); k=q[1]; id=q[2] SUBSEP q[3]; if(!(("H",k,id) in C))continue; if(X["S",k,id]!=X["H",k,id])continue; d=C["H",k,id]-C["S",k,id]; if(C["S",k,id]>0){g[k]+=d;ng[k]++}else{l[k]+=d;nl[k]++} }
 printf "gains forgone:"; for(k=0;k<5;k++){printf " %+.3f(%d)",g[k],ng[k];t[k+1]=g[k]} asort(t); printf " med %+.3f\nlosses avoided:",t[3]; for(k=0;k<5;k++){printf " %+.3f(%d)",l[k],nl[k];t[k+1]=l[k]} asort(t); printf " med %+.3f\nnet:",t[3]; for(k=0;k<5;k++){printf " %+.3f",g[k]+l[k];t[k+1]=g[k]+l[k]} asort(t); printf " med %+.3f\n",t[3] }
