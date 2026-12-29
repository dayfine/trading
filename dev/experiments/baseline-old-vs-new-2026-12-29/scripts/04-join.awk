# 04: join two arms seed by seed. X = ARGV[1] contrib.tsv (old side), Y = ARGV[2] contrib.tsv (new side).
# shared  = same symbol, entry dates at most TOL days apart (nearest first)
# shifted = same symbol, entries further apart but the holding periods overlap
# only    = the other arm held nothing of that name at that time
# Out: k class sym entryX entryY exitX exitY cX cY d wX wY retX retY trigX trigY scoreX scoreY pidX pidY
function dn(s,  y,m,d){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;if(m<3){y--;m+=12};return 365*y+int(y/4)-int(y/100)+int(y/400)+int((153*(m-3)+2)/5)+d}
function abs(x){return x<0?-x:x}
BEGIN{FS=OFS="\t"; if(TOL=="")TOL=10}
{ k=substr($1,length($1)); s=(ARGIND==1)?"X":"Y"; id=s SUBSEP k SUBSEP $2; n[id]++; i=n[id]
  en[id,i]=$3; ex[id,i]=$4; c[id,i]=$5; w[id,i]=$6; rt[id,i]=$7; tr[id,i]=$8; sc[id,i]=$14; pi[id,i]=$15; KS[k,$2]=1 }
END{ for(q in KS){ split(q,z,SUBSEP); k=z[1]; y=z[2]; a="X" SUBSEP k SUBSEP y; b="Y" SUBSEP k SUBSEP y; na=n[a]+0; nb=n[b]+0
   delete ua; delete ub
   do { best=1e9; for(i=1;i<=na;i++)if(!(i in ua))for(j=1;j<=nb;j++)if(!(j in ub)){ d=abs(dn(en[a,i])-dn(en[b,j])); if(d<best){best=d;bi=i;bj=j} }
        if(best<=TOL){ ua[bi]=1; ub[bj]=1; out("shared",a,bi,b,bj) } } while(best<=TOL)
   do { best=1e9; for(i=1;i<=na;i++)if(!(i in ua))for(j=1;j<=nb;j++)if(!(j in ub)){ xa=(ex[a,i]=="OPEN")?"2099-01-01":ex[a,i]; xb=(ex[b,j]=="OPEN")?"2099-01-01":ex[b,j]
          if(en[a,i]<=xb&&en[b,j]<=xa){ d=abs(dn(en[a,i])-dn(en[b,j])); if(d<best){best=d;bi=i;bj=j} } }
        if(best<1e9){ ua[bi]=1; ub[bj]=1; out("shifted",a,bi,b,bj) } } while(best<1e9)
   for(i=1;i<=na;i++)if(!(i in ua)) print k,"Xonly",y,en[a,i],"-",ex[a,i],"-",c[a,i],0,-c[a,i],w[a,i],"-",rt[a,i],"-",tr[a,i],"-",sc[a,i],"-",pi[a,i],"-"
   for(j=1;j<=nb;j++)if(!(j in ub)) print k,"Yonly",y,"-",en[b,j],"-",ex[b,j],0,c[b,j],c[b,j],"-",w[b,j],"-",rt[b,j],"-",tr[b,j],"-",sc[b,j],"-",pi[b,j] } }
function out(cl,a,i,b,j){ print k,cl,y,en[a,i],en[b,j],ex[a,i],ex[b,j],c[a,i],c[b,j],c[b,j]-c[a,i],w[a,i],w[b,j],rt[a,i],rt[b,j],tr[a,i],tr[b,j],sc[a,i],sc[b,j],pi[a,i],pi[b,j] }
