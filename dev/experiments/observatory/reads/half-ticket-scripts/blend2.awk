# rebalancing + fixed weight + cross-seed + leave-one-year-out
BEGIN{FS="\t"}
ARGIND==1{rc[$1]=$2; next}
ARGIND==2{ r=$1; d=$2; if(!(d in ix)){ix[d]=++nd; dt[nd]=d} i=ix[d]; nav[r,i]=$3; inv[r,i]=$4; pn[r,i]=$11; next}
function med5(a,b,c,d,e, t){t[1]=a;t[2]=b;t[3]=c;t[4]=d;t[5]=e;asort(t);return t[3]}
function run(k,w,mode,  i,s,c,v,pk,dd,mx,yr,y0){ # returns end ln, sets MX ; mode d=daily y=yearly n=never
  s=w;c=1-w;pk=1;mx=0;y0="2000"
  for(i=1;i<=nd;i++){ yr=substr(dt[i],1,4); v=s+c; if(mode=="d"||(mode=="y"&&yr!=y0)){s=w*v;c=(1-w)*v;y0=yr}
    s*=nav["S-k" k,i]/pn["S-k" k,i]; c*=1+rc[dt[i]]; v=s+c; if(v>pk)pk=v; dd=1-v/pk; if(dd>mx)mx=dd }
  MX=100*mx; return log(s+c)}
END{
  for(k=0;k<5;k++){ es=0;eh=0; pk=0;m=0; for(i=1;i<=nd;i++){es+=inv["S-k" k,i]/nav["S-k" k,i]; eh+=inv["half-ticket-k" k,i]/nav["half-ticket-k" k,i]; n=nav["half-ticket-k" k,i]; if(n>pk)pk=n; if(1-n/pk>m)m=1-n/pk}
    W[k]=eh/es; HL[k]=log(nav["half-ticket-k" k,nd]/1e6); HD[k]=100*m; ES[k]=es/nd; EH[k]=eh/nd; printf "k%d avg exposure S %.3f half %.3f w %.3f\n",k,ES[k],EH[k],W[k]}
  n=split("d y n",M," ")
  for(q=1;q<=n;q++){a="";b=""; for(k=0;k<5;k++){x=HL[k]-run(k,W[k],M[q]); y=HD[k]-MX; X[k]=x;Y[k]=y; a=a sprintf(" %+.3f",x); b=b sprintf(" %+.1f",y)} printf "rebalance %s, w per seed: ln half-blend%s med %+.3f | dd%s med %+.1f\n",M[q],a,med5(X[0],X[1],X[2],X[3],X[4]),b,med5(Y[0],Y[1],Y[2],Y[3],Y[4])}
  nf=split("0.60 0.65 0.70 0.72 0.75 0.80",F," ")
  for(q=1;q<=nf;q++){a="";b="";c=""; ss=0;s2=0; for(k=0;k<5;k++){bl=run(k,F[q]+0,"d"); x=HL[k]-bl; y=HD[k]-MX; X[k]=x;Y[k]=y;Z[k]=bl; ss+=bl;s2+=bl*bl; a=a sprintf(" %+.3f",x); b=b sprintf(" %+.1f",y); c=c sprintf(" %.3f",bl)} sd=sqrt((s2-ss*ss/5)/4); printf "fixed w %s: ln half-blend%s med %+.3f | dd%s med %+.1f | blend ln%s sampleSD %.3f SD/med %.3f\n",F[q],a,med5(X[0],X[1],X[2],X[3],X[4]),b,med5(Y[0],Y[1],Y[2],Y[3],Y[4]),c,sd,sd/med5(Z[0],Z[1],Z[2],Z[3],Z[4])}
  # cross-seed pairs: half k vs blend of S j
  c=0; for(k=0;k<5;k++)for(j=0;j<5;j++){x=HL[k]-run(j,0.717,"d"); y=HD[k]-MX; c++; A[c]=x;B[c]=y; if(x>0)pos++; if(y<0)neg++} asort(A);asort(B); printf "all 25 pairs, w=0.717: ln half-blend min %+.3f med %+.3f max %+.3f positive %d/25 | dd min %+.1f med %+.1f max %+.1f lower-dd %d/25\n",A[1],A[13],A[25],pos,B[1],B[13],B[25],neg
}
