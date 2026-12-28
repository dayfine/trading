# ln growth of S, half-ticket and the exposure-matched S/T-bill blend by calendar block; then a yearly regression of dD on S's excess log return
BEGIN{FS="\t"; nb=split("2000-2002 2003-2017 2018-2026 2019-2024 2003-2007 2008-2009 2010-2013 2014-2017 2018-2019 2020-2021 2022-2023 2024-2026 2000-2026",B," ")}
ARGIND==1{rc[$1]=$2; next}
{ r=$1; d=$2; if(!(d in ix)){ix[d]=++nd; dt[nd]=d} i=ix[d]; nav[r,i]=$3; inv[r,i]=$4; pn[r,i]=$11 }
function med5(a, t,i){for(i=0;i<5;i++)t[i+1]=a[i]+0; asort(t); return t[3]}
function row(lab,p, i,s,a){s=""; for(i=0;i<5;i++){a[i]=G[p,b,i]; s=s sprintf(" %+.3f",a[i])} printf "  %-12s%s | med %+.3f\n",lab,s,med5(a)}
END{ for(k=0;k<5;k++){ es=eh=0; for(i=1;i<=nd;i++){es+=inv["S-k" k,i]/nav["S-k" k,i]; eh+=inv["half-ticket-k" k,i]/nav["half-ticket-k" k,i]} w=eh/es; W[k]=w
   for(i=1;i<=nd;i++){ y=substr(dt[i],1,4)+0; rs=nav["S-k" k,i]/pn["S-k" k,i]-1; rh=nav["half-ticket-k" k,i]/pn["half-ticket-k" k,i]-1; rb=w*rs+(1-w)*rc[dt[i]]; ls=log(1+rs);lh=log(1+rh);lb=log(1+rb);lc=log(1+rc[dt[i]]); ys[k,y]+=ls; yh[k,y]+=lh; yb[k,y]+=lb; yc[k,y]+=lc; es1[k,y]+=inv["S-k" k,i]/nav["S-k" k,i]; eh1[k,y]+=inv["half-ticket-k" k,i]/nav["half-ticket-k" k,i]; dn[y]+=(k==0)
     for(b=1;b<=nb;b++){split(B[b],q,"-"); if(y>=q[1]+0&&y<=q[2]+0){G["S",b,k]+=ls;G["H",b,k]+=lh;G["B",b,k]+=lb}} } }
  for(b=1;b<=nb;b++){ for(k=0;k<5;k++){G["D",b,k]=G["H",b,k]-G["S",b,k]; G["E",b,k]=G["H",b,k]-G["B",b,k]; G["F",b,k]=G["B",b,k]-G["S",b,k]} print B[b]; row("S ln growth","S"); row("half ln","H"); row("half - S","D"); row("blend - S","F"); row("half - blend","E") }
  print "yearly regression, dD_y on (S ln return - T-bill), 27 years per seed"
  for(k=0;k<5;k++){ n=0;sx=sy=sxx=sxy=syy=0; up=dn2=upn=dnn=0; for(y=2000;y<=2026;y++){ x=ys[k,y]-yc[k,y]; z=yh[k,y]-ys[k,y]; n++; sx+=x;sy+=z;sxx+=x*x;sxy+=x*z;syy+=z*z; if(ys[k,y]>0){up+=z;upn++}else{dn2+=z;dnn++} } bb=(n*sxy-sx*sy)/(n*sxx-sx*sx); aa=(sy-bb*sx)/n; r2=(n*sxy-sx*sy)^2/((n*sxx-sx*sx)*(n*syy-sy*sy)); printf "k%d slope %+.3f intercept %+.4f R2 %.2f | D in S's %d up years %+.3f, in S's %d down years %+.3f\n",k,bb,aa,r2,upn,up,dnn,dn2 } }
