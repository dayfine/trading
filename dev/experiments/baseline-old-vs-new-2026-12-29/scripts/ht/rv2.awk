# RV2: exposure and return by SPY regime (review_pack/index.html spyRegimeByDay: weekly adjusted close vs its 30-week mean and that mean's 4-week slope, applied to the following week), by period.
# args: SPY csv, spyret.tsv (date, SPY total return on the run calendar), daily.tsv
function ep(d,a){split(d,a,"-"); return int(mktime(a[1]" "a[2]" "a[3]" 12 0 0")/86400+0.5)}
function ma(n, i,s){s=0; for(i=n-29;i<=n;i++)s+=C[i]; return s/30}
BEGIN{ np=split("2000-2002 2003-2007 2008-2009 2010-2013 2014-2017 2018-2019 2020-2021 2022-2023 2024-2026 2000-2026",P," "); nr=split("UP MIXED DOWN",RR," ") }
ARGIND==1{ split($0,f,","); if(FNR==1||f[6]+0<=0)next; d=f[1]; w=int((ep(d)+3)/7); if(w!=pw&&last!=""){ C[++nc]=last; if(nc>=34){m=ma(nc);m4=ma(nc-4);c=C[nc]; cur=(c>m&&m>m4)?"UP":((c<m&&m<m4)?"DOWN":"MIXED")} } pw=w; last=f[6]+0; reg[d]=cur; next }
ARGIND==2{ spy[$1]=$2; if($1 in reg)rg=reg[$1]; REG[$1]=rg; y=substr($1,1,4)+0; for(p=1;p<=np;p++){split(P[p],q,"-"); if(y>=q[1]+0&&y<=q[2]+0){DN[p,rg]++; SP[p,rg]+=log(1+$2)}} cy[y]+=log(1+$2); next }
ARGIND==3{ split($0,f,"\t"); k=substr(f[1],length(f[1]),1); a=(f[1]~/^S/)?"S":"H"; d=f[2]; rg=REG[d]; y=substr(d,1,4)+0; l=log(f[3]/f[11]); e=f[4]/f[3]; yy[a,k,y]+=l; for(p=1;p<=np;p++){split(P[p],q,"-"); if(y>=q[1]+0&&y<=q[2]+0){E[a,k,p,rg]+=e; L[a,k,p,rg]+=l; EA[a,k,p]+=e; }} }
function m5(A,a,p,rg, i,t){for(i=0;i<5;i++)t[i+1]=A[a,i,p,rg]+0; asort(t); return t[3]}
function mD(p,rg, i,t){for(i=0;i<5;i++)t[i+1]=L["H",i,p,rg]-L["S",i,p,rg]; asort(t); return t[3]}
END{ print "period | regime days | S inv% | half inv% | S ln | half ln | SPY ln | half-S (median of paired)";
 for(p=1;p<=np;p++)for(r=1;r<=nr;r++){rg=RR[r]; n=DN[p,rg]; if(n==0)continue; printf "%s | %-5s %4d | %3.0f | %3.0f | %+.3f | %+.3f | %+.3f | %+.3f\n",P[p],rg,n,100*m5(E,"S",p,rg)/n,100*m5(E,"H",p,rg)/n,m5(L,"S",p,rg),m5(L,"H",p,rg),SP[p,rg],mD(p,rg)}
 print "running ratio to SPY total return at year end (median seed): year S half"; for(k=0;k<5;k++){cs[k]=0;ch[k]=0} csp=0; for(y=2000;y<=2026;y++){csp+=cy[y]; for(k=0;k<5;k++){cs[k]+=yy["S",k,y];ch[k]+=yy["H",k,y];t[k+1]=cs[k]-csp;u[k+1]=ch[k]-csp} asort(t);asort(u); printf "%d %.2f %.2f\n",y,exp(t[3]),exp(u[3])} }
