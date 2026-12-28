BEGIN{FS="\t"}
ARGIND==1{ if($1~/^S/) inS[substr($1,length($1),1),$2,$3]=1; next}
$1~/^half/ && $4!="OPEN"{ k=substr($1,length($1),1); g=((k,$2,$3) in inS)?"both":"added"; key=g SUBSEP k; n[key]++; s[key]+=$6; if($6>0)w[key]++; if($6>=100)d[key]++; if($6>=50)f[key]++; hd[key]+=0; v[key,n[key]]=$6; if($6>0)ws[key]+=$6; else ls[key]+=$6 }
END{ for(g=1;g<=2;g++){gn=g==1?"both":"added"; for(k=0;k<5;k++){key=gn SUBSEP k; delete q; for(i=1;i<=n[key];i++)q[i]=v[key,i]; m=asort(q); printf "%-5s k%d n %d mean%% %+.2f median%% %+.2f win %.1f%% >=50%%: %.1f%% >=100%%: %.1f%% top%% %.0f trimmed-mean(5%% each side) ",gn,k,n[key],s[key]/n[key],q[int((m+1)/2)],100*w[key]/n[key],100*f[key]/n[key],100*d[key]/n[key],q[m]; lo=int(m*.05); t=0; for(i=lo+1;i<=m-lo;i++)t+=q[i]; printf "%+.2f\n",t/(m-2*lo)}}}
