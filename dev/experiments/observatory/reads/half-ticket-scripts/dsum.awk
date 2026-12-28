# D split into parts that add to it exactly, per seed. ARGV: contrib.tsv (run sym entry exit contrib ..) contribchk.txt
# a trade is "the same" when symbol, entry date and exit date agree in both arms.
function pr(lab,arr, t,i,s){ s=""; for(i=0;i<5;i++){ t[i+1]=arr[i]+0; s=s sprintf(" %+.3f",arr[i]+0) } asort(t); printf "%-48s%s | med %+.3f\n",lab,s,t[3] }
ARGIND==1{ split($0,f,"\t"); k=substr(f[1],length(f[1]),1); a=(f[1]~/^S/)?"S":"H"; n[a,k]++; i=n[a,k]; sy[a,k,i]=f[2]; en[a,k,i]=f[3]; ex[a,k,i]=(f[4]=="OPEN"?"9999":f[4]); c[a,k,i]=f[5]; at[a,k,f[2] SUBSEP f[3]]=i; next }
{ k=substr($1,length($1),1); a=($1~/^S/)?"S":"H"; for(j=1;j<NF;j++) V[$j,a,k]=$(j+1) }
END{ for(k=0;k<5;k++){ delete used
   for(i=1;i<=n["S",k];i++){ id=sy["S",k,i] SUBSEP en["S",k,i]; if(("H",k,id) in at){ j=at["H",k,id]; used[j]=1; us[k,i]=1; d=c["H",k,j]-c["S",k,i]; if(ex["S",k,i]!=ex["H",k,j]) oth[k]+=d; else if(c["S",k,i]>0){ win[k]+=d; nw[k]++ } else { los[k]+=d; nl[k]++ } } }
   delete ov
   for(i=1;i<=n["S",k];i++) if(!us[k,i]){ hit=0; for(j=1;j<=n["H",k];j++) if(!used[j] && sy["H",k,j]==sy["S",k,i] && en["H",k,j]<ex["S",k,i] && en["S",k,i]<ex["H",k,j]){ ov[j]=1; hit=1 } if(hit) oth[k]-=c["S",k,i]; else { so[k]-=c["S",k,i]; ns[k]++ } }
   for(j=1;j<=n["H",k];j++) if(!used[j]){ if(j in ov) oth[k]+=c["H",k,j]; else { add[k]+=c["H",k,j]; na[k]++ } }
   itr[k]=V["interest","H",k]-V["interest","S",k]; com[k]=V["commission","H",k]-V["commission","S",k]
   same[k]=win[k]+los[k]; sum[k]=win[k]+los[k]+oth[k]+so[k]+add[k]+itr[k]+com[k]; D[k]=V["ln_end","H",k]-V["ln_end","S",k]; chk[k]=sum[k]-D[k]
   cnt=cnt sprintf(" k%d same winners %d losers %d, added %d, only S %d;",k,nw[k],nl[k],na[k],ns[k]) }
 pr("same trades, winners at half size",win); pr("same trades, losers at half size",los); pr("  same trades, net",same)
 pr("added trades (half-ticket only)",add); pr("trades only S took (sign reversed)",so); pr("same name, other entry or exit date",oth)
 pr("interest on the extra cash",itr); pr("commission",com); pr("sum = D",sum); pr("check, sum less D",chk); print "counts:" cnt }
