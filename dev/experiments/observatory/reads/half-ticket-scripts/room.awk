BEGIN{FS="\t"}
ARGIND==1{ r=$1; nd[r]++; dt[r,nd[r]]=$2; ix[r,$2]=nd[r]; iv[r,nd[r]]=$4/$3; next }
ARGIND==2{ if($1~/^S/) inS[substr($1,length($1),1),$2,$3]=1; else H[++n]=$0; next }
END{ for(i=1;i<=n;i++){ split(H[i],q,"\t"); k=substr(q[1],length(q[1]),1); r="S-k" k; j=ix[r,q[3]]-1; if(j<1)continue; g=((k,q[2],q[3]) in inS)?"shared":"added"; m[g]++; v[g,m[g]]=iv[r,j]; if(iv[r,j]>=0.70)a[g]++; if(iv[r,j]>=0.60)b[g]++; if(iv[r,j]<0.40)c[g]++; y=substr(q[3],1,4); if(g=="added"){Y[y]++} }
 for(g in m){ delete z; for(i=1;i<=m[g];i++)z[i]=v[g,i]; asort(z); printf "%s n %d (5 seeds): S invested the day before: p10 %.0f%% p25 %.0f%% med %.0f%% p75 %.0f%% | S >=70%% invested %.0f%%, >=60%% %.0f%%, <40%% %.0f%%\n",g,m[g],100*z[int(m[g]*.1)],100*z[int(m[g]*.25)],100*z[int(m[g]*.5)],100*z[int(m[g]*.75)],100*a[g]/m[g],100*b[g]/m[g],100*c[g]/m[g] }
 printf "added entries by year (5 seeds):"; for(y=2000;y<=2026;y++)printf " %d:%d",y,Y[y ""]; print "" }
