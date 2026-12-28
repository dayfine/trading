BEGIN{ OFS="\t" }
function abs(x){return x<0?-x:x}
ARGIND==1 { cal[++nc]=$1; ix[$1]=nc; next }
ARGIND==2 { split($0,a,"\t"); sp[a[1],a[2]] = sp[a[1],a[2]] " " a[3] ":" a[4]; next }
ARGIND==3 { split($0,a,"\t"); np[a[2]]++; P[a[2],np[a[2]]]=$0; next }
ARGIND==4 { sym=$1; path=$2; dpath=$3
  delete c; delete lo; delete hi
  while ((getline line < path) > 0) { split(line,b,","); if (b[1] ~ /^[0-9]/) { c[b[1]]=b[5]+0; hi[b[1]]=b[3]+0; lo[b[1]]=b[4]+0 } } close(path)
  nd=0
  while ((getline line < dpath) > 0) { split(line,b,","); if (b[1] ~ /^[0-9]/) { nd++; dd[nd]=b[1]; da[nd]=b[2]+0 } } close(dpath)
  for (j=1;j<=np[sym];j++) {
    split(P[sym,j],p,"\t"); run=p[1]; ed=p[3]; xd=p[4]; q=p[5]+0; ep=p[6]+0; xp=p[7]+0; pnl=p[8]+0; divtot=p[9]+0
    ns=split(sp[run,sym],z," "); st=1; m=0
    for(i=1;i<=ns;i++){ split(z[i],y,":"); if (y[1]>ed && (xd=="OPEN" || y[1]<=xd)) { m++; sd_[m]=y[1]; sf[m]=y[2]+0; st*=y[2] } }
    i0=0; if (ed in ix) i0=ix[ed]; else { for(i=1;i<=nc;i++) if(cal[i]>=ed){i0=i;break} }
    i1=(xd=="OPEN") ? nc+1 : ((xd in ix) ? ix[xd] : 0)
    if (i1==0) { for(i=1;i<=nc;i++) if(cal[i]>=xd){i1=i;break}; if(i1==0) i1=nc+1; note="xshift" } else note="-"
    # basis check at the two fills
    K=1; badentry=0
    ke=(ed in c && c[ed]>0)? ep*st/c[ed] : 1
    ein = (ed in c) ? (ep*st>=lo[ed]*0.99 && ep*st<=hi[ed]*1.01) : 1
    if (xd!="OPEN" && xp>0) { xin=(xd in c)?(xp>=lo[xd]*0.99 && xp<=hi[xd]*1.01):1; kx=(xd in c && c[xd]>0)? xp/c[xd]:1 } else { xin=1; kx=1 }
    if (!ein && !xin && abs(ke/kx-1)<0.12) { K=sqrt(ke*kx); note="rescaled:" sprintf("%.4f",K) }
    else if (!ein && xin) { badentry=1; note="entrybar" }
    else if (!ein && !xin) note="BOTHOFF:" sprintf("%.3f/%.3f",ke,kx)
    else if (ein && !xin) note="exitoff:" sprintf("%.3f",kx)
    lastc=0; prevv=q*ep; cum=0; miss=0
    dn=0; dsum=0
    for(i=1;i<=nd;i++) if (dd[i]>ed && (xd=="OPEN" || dd[i]<=xd) ) { S=1; for(h=1;h<=m;h++) if (sd_[h]<=dd[i]) S*=sf[h]; dn++; ddv[dn]=da[i]*q*S/st; ddt[dn]=dd[i]; dsum+=ddv[dn] }
    for(i=i0;i<i1;i++) { d=cal[i]; if (d in c) lastc=c[d]*K; else miss++
      S=1; for(h=1;h<=m;h++) if (sd_[h]<=d) S*=sf[h]
      v = (lastc>0) ? q*lastc*S/st : q*ep
      if (badentry && d==ed) v=q*ep
      g=v-prevv; cum+=g
      print run,sym,ed,d,v,g,0 > "posday.tsv"
      prevv=v }
    if (xd!="OPEN") { d=(i1<=nc)?cal[i1]:cal[nc]; print run,sym,ed,d,0,pnl-cum,0 > "posday.tsv" }
    if (xd!="OPEN") { if (divtot!=0) { if (dsum>0) { for(i=1;i<=dn;i++) print run,sym,ed,ddt[i],0,0,ddv[i]*divtot/dsum > "posday.tsv" } else print run,sym,ed,(i1<=nc?cal[i1]:cal[nc]),0,0,divtot > "posday.tsv" }
      print run,sym,ed,xd,q*ep,pnl,divtot,dsum,miss,note,st > "poschk.tsv" }
    else { for(i=1;i<=dn;i++) if (ddt[i]<=cal[nc]) print run,sym,ed,ddt[i],0,0,ddv[i] > "posday.tsv"
      print run,sym,ed,xd,q*ep,prevv-q*ep,"NA",dsum,miss,note,st,prevv > "poschk.tsv" }
  } }
