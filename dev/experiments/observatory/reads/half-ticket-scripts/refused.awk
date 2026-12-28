# Buys S had a ticket for and could not pay at the fill (runner logs), and what half-ticket made of the same buys.
# ARGV: splits.tsv (run symbol date factor), rej.tsv (run symbol quantity price), contrib.tsv (run symbol entry exit
# log-contribution ...), pos.tsv. A log line carries no date, so a refusal is matched to half-ticket's trade on symbol
# and fill price within 0.3 %. trades.csv gives the entry price on the basis after any split during the hold, so the
# split factors between entry and exit are multiplied back first.
BEGIN{ FS="\t" }
function abs(x){ return x<0?-x:x }
ARGIND==1{ ns[$1,$2]++; sd[$1,$2,ns[$1,$2]]=$3; sf[$1,$2,ns[$1,$2]]=$4+0; next }
ARGIND==2{ if($1~/^S/){ k=substr($1,length($1),1); n[k]++; rs[k,n[k]]=$2; rp[k,n[k]]=$4+0 } next }
ARGIND==3{ c[$1,$2,$3]=$5; next }
{ k=substr($1,length($1),1); if($1~/^S/){ inS[k,$2,$3]=1; next }
  f=1; for(i=1;i<=ns[$1,$2];i++) if(sd[$1,$2,i]>$3 && ($4=="OPEN"||sd[$1,$2,i]<=$4)) f*=sf[$1,$2,i]
  m[k,$2]++; e[k,$2,m[k,$2]]=$3; p[k,$2,m[k,$2]]=$6*f; H[k]++; h[k,H[k]]=$2 SUBSEP $3 }
END{ for(k=0;k<5;k++){ add=0; all=0; for(i=1;i<=H[k];i++){ split(h[k,i],q,SUBSEP); if(!((k,q[1],q[2]) in inS)){ add++; all+=c["half-ticket-k" k,q[1],q[2]] } }
   g=0; w=0; s=0; list=""; none="";
   for(i=1;i<=n[k];i++){ f=0; y=rs[k,i]; for(j=1;j<=m[k,y];j++) if(abs(rp[k,i]/p[k,y,j]-1)<0.003 && !((k,y,e[k,y,j]) in inS)){ f=1; v=c["half-ticket-k" k,y,e[k,y,j]]; g++; s+=v; if(v>0)w++; list=list " " y "@" e[k,y,j] sprintf(" %+.3f,",v); break } if(!f) none=none " " y }
   printf "k%d refused in S %d; half-ticket bought %d of them (%d made money), %.0f%% of its %d added entries, worth %+.3f; its other added entries %+.3f | not bought by half-ticket either:%s\n   bought:%s\n",k,n[k],g,w,100*g/add,add,s,all-s,none,list; G+=g; A+=add; N+=n[k] }
 printf "all seeds: %d refused in S, half-ticket bought %d of them, %.1f%% of its %d added entries\n",N,G,100*G/A,A }
