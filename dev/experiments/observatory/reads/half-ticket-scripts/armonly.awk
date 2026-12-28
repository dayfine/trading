BEGIN{FS="\t"}
{ r=$1; k=substr(r,length(r),1); a=(r~/^S/)?"S":"H"; id=$2 "@" $3; c[a,k,id]=$5; p[a,k,id]=$6; ids[a,k]=ids[a,k] " " id; xd[a,k,id]=$4 }
END{ for(k=0;k<5;k++){ m=split(ids["H",k],z," "); n=0; delete v; delete nm; tot=0
   for(i=1;i<=m;i++) if(!(("S",k,z[i]) in c)){ n++; v[n]=c["H",k,z[i]]; nm[n]=z[i]; tot+=v[n] }
   # sort desc
   for(i=1;i<=n;i++)for(j=i+1;j<=n;j++)if(v[j]>v[i]){t=v[i];v[i]=v[j];v[j]=t;t=nm[i];nm[i]=nm[j];nm[j]=t}
   printf "k%d half-only n %d total %+.3f minus top1 %+.3f top3 %+.3f top5 %+.3f top10 %+.3f bottom10 back %+.3f | top: ",k,n,tot,tot-v[1],tot-v[1]-v[2]-v[3],tot-v[1]-v[2]-v[3]-v[4]-v[5], (function_sum(v,10,tot)), 0
   for(i=1;i<=6;i++) printf "%s %+.3f, ",nm[i],v[i]; print ""
   m=split(ids["S",k],z," "); n=0; delete v; delete nm; tot=0
   for(i=1;i<=m;i++){ n++; v[n]=c["S",k,z[i]]; nm[n]=z[i]; tot+=v[n] }
   for(i=1;i<=n;i++)for(j=i+1;j<=n;j++)if(v[j]>v[i]){t=v[i];v[i]=v[j];v[j]=t;t=nm[i];nm[i]=nm[j];nm[j]=t}
   printf "   S all n %d total %+.3f minus top1 %+.3f top3 %+.3f top5 %+.3f top10 %+.3f | top: ",n,tot,tot-v[1],tot-v[1]-v[2]-v[3],tot-v[1]-v[2]-v[3]-v[4]-v[5],function_sum(v,10,tot)
   for(i=1;i<=8;i++) printf "%s %+.3f(H %s), ",nm[i],v[i],(("H",k,nm[i]) in c)?sprintf("%+.3f",c["H",k,nm[i]]):"none"; print ""
 } }
function function_sum(v,q,tot, i,s){s=tot;for(i=1;i<=q;i++)s-=v[i];return s}
