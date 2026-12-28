# Every entry each run made between two dates: name, weight at entry (% of that evening's NAV), trade return.
# WIN="label:from:to ..."; inputs: nav.tsv, contrib.tsv, pos.tsv. Runs with the same list are printed on one line.
BEGIN{FS="\t"; nw=split(WIN,w," "); for(i=1;i<=nw;i++){split(w[i],q,":"); lab[i]=q[1]; a[i]=q[2]; b[i]=q[3]}}
ARGIND==1{v[$1,$2]=$3; next}
ARGIND==2{ret[$1,$2,$3]=$6; next}
{for(i=1;i<=nw;i++) if($3>=a[i]&&$3<=b[i]){c[i,$1]++; e[i,$1,c[i,$1]]=sprintf("%s %s %s %.0f%% of NAV, %+.1f%%;",$3,$2,"",100*$5*$6/v[$1,$3],ret[$1,$2,$3])}}
END{for(i=1;i<=nw;i++){ printf "%s, entries %s to %s\n",lab[i],a[i],b[i]
  for(z=1;z<=2;z++){A=(z==1?"S":"half-ticket"); delete g; delete o; no=0
    for(k=0;k<5;k++){r=A "-k" k; m=c[i,r]; delete t; for(j=1;j<=m;j++)t[j]=e[i,r,j]; if(m)asort(t); s=""; for(j=1;j<=m;j++)s=s " " t[j]; gsub(/  +/," ",s); if(!(s in g)){o[++no]=s} g[s]=g[s] " k" k}
    for(j=1;j<=no;j++)printf "  %s%s:%s\n",A,g[o[j]],o[j]}}}
