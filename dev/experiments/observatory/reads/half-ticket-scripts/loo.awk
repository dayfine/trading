# leave-one-year-out and leave-one-seed-out on D and on half minus exposure-matched blend
BEGIN{FS="\t"}
ARGIND==1{rc[$1]=$2; next}
ARGIND==2{ r=$1; d=$2; if(!(d in ix)){ix[d]=++nd; dt[nd]=d} x[r,ix[d]]=$3/$11-1; ex[r]+=$4/$3; next}
function med5(a, t,i){for(i=0;i<5;i++)t[i+1]=a[i];asort(t);return t[3]}
function medskip(a,s, t,i,c){for(i=0;i<5;i++)if(i!=s)t[++c]=a[i];asort(t);return (t[2]+t[3])/2}
END{ for(k=0;k<5;k++){w[k]=ex["half-ticket-k" k]/ex["S-k" k]}
 for(i=1;i<=nd;i++){y=substr(dt[i],1,4); if(!(y in seen)){seen[y]=1;yl[++ny]=y}
  for(k=0;k<5;k++){s=log(1+x["S-k" k,i]);h=log(1+x["half-ticket-k" k,i]);b=log(1+w[k]*x["S-k" k,i]+(1-w[k])*rc[dt[i]]); D[k]+=h-s;Dy[y,k]+=h-s;G[k]+=h-b;Gy[y,k]+=h-b} }
 printf "D full"; for(k=0;k<5;k++)printf " %+.4f",D[k]; printf " med %+.4f\n",med5(D)
 printf "G full (half - blend)"; for(k=0;k<5;k++)printf " %+.4f",G[k]; printf " med %+.4f\n",med5(G)
 print "drop year | med D | med G | n G>0"
 for(j=1;j<=ny;j++){y=yl[j]; for(k=0;k<5;k++){a[k]=D[k]-Dy[y,k]; g[k]=G[k]-Gy[y,k]} c=0; for(k=0;k<5;k++)if(g[k]>0)c++; printf "%s | %+.3f | %+.3f | %d  (year G:",y,med5(a),med5(g),c; for(k=0;k<5;k++)printf " %+.3f",Gy[y,k]; print ")"; if(med5(a)>mxD){mxD=med5(a)}; LD[y]=med5(a); LG[y]=med5(g)}
 print "drop seed | med D | med G"; for(s=0;s<5;s++)printf "k%d | %+.3f | %+.3f\n",s,medskip(D,s),medskip(G,s)
}
