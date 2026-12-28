# one-bar price errors inside the days a run held a name. ARGV: syms.lst splits.tsv pos.tsv
# A bar is suspect when the close moves by more than 40 % in log terms after recorded splits, and the next bar takes back
# at least three quarters of it. Prints ratios only, never a price. An open position is checked to the end of the run.
function ln(x){ return x>0?log(x):0 }
function abs(x){ return x<0?-x:x }
function step(s,i){ return ln(c[i]/c[i-1]*(((s,d[i]) in sp)?sp[s,d[i]]:1)) }
ARGIND==1{ split($0,a," "); path[a[1]]=a[2]; next }
ARGIND==2{ split($0,a,"\t"); sp[a[2],a[3]]=a[4]+0; next }
ARGIND==3{ split($0,a,"\t"); id=a[2] "\t" a[3] "\t" a[4]; if(!(id in seen)){ seen[id]=1; m[a[2]]++; T[a[2],m[a[2]]]=id } run[id]=run[id] " " a[1]; ret[id]=a[11]; tr[id]=a[10]; next }
END{ for(s in m){ n=0; delete d; delete c; f=path[s]; while((getline l < f)>0){ split(l,b,","); if(b[1]~/^[0-9]/&&b[5]>0){ n++; d[n]=b[1]; c[n]=b[5] } } close(f)
   for(j=1;j<=m[s];j++){ id=T[s,j]; split(id,t,"\t"); e=t[2]; x=(t[3]=="OPEN")?"2026-06-26":t[3]; nt++; got=0
     for(i=2;i<=n;i++) if(d[i]>=e && d[i]<=x){ got=1; q=step(s,i); z=(i<n)?step(s,i+1):0
       if(abs(q)>0.4) printf "%s\t%s\t%s to %s\tbar %s x%.3f then x%.3f\ttrade %+.1f%% %s\truns:%s\n",(q*z<0&&abs(z)>=0.75*abs(q))?"SUSPECT":"jump",s,e,t[3],d[i],exp(q),exp(z),ret[id],tr[id],run[id] }
     if(!got){ nb++; miss=miss " " s "@" e } } }
   printf "checked\t%d distinct trades, %d with no bar in the store on the days held%s\n",nt,nb,miss }
