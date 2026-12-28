# yearly D per seed, side by side, from five years-kK.tsv (year regime dD ...)
BEGIN{ FS="\t" } FNR==1{ fi++; next }
{ d[fi,$1]=$3; g[$1]=$2; if(fi==1) y[++n]=$1 }
END{ for(i=1;i<=n;i++){ s=""; for(k=1;k<=5;k++){ t[k]=d[k,y[i]]+0; s=s sprintf(" %+.3f",t[k]) } asort(t); printf "%s %s%s | med %+.3f\n",y[i],g[y[i]],s,t[3] } }
