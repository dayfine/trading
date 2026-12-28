# two names held at once that are really one: share of common days on which their daily returns differ by 0.001 or less.
# ARGV: posday.tsv (run sym entry day value gain dividend), grouped by position, so rows are first collected by run and day
BEGIN{ FS="\t" }
$5+0>0 && $5-$6>0 { k=$1 SUBSEP $4; h[k]=h[k] " " $2 "@" $3 ":" sprintf("%.6f",$6/($5-$6)) }
END{ for(k in h){ split(k,q,SUBSEP); m=split(h[k],z," "); for(i=1;i<m;i++){ split(z[i],a,":"); for(j=i+1;j<=m;j++){ split(z[j],b,":"); s=(a[1]<b[1])?a[1] " " b[1]:b[1] " " a[1]; p=q[1] SUBSEP s; n[p]++; d=a[2]-b[2]; if(d<0)d=-d; if(d<=0.001) c[p]++ } } }
 for(p in n) if(n[p]>=15){ t++; split(p,q,SUBSEP); f=c[p]/n[p]; if(f>=0.5) printf "%s\t%s\tcommon days %d\tsame return on %.0f%%\n",q[1],q[2],n[p],100*f; if(f>mx){mx=f;mp=q[1] " " q[2]} }
 printf "checked %d pairs with 15 or more common days; highest share %.0f%% (%s)\n",t,100*mx,mp }
