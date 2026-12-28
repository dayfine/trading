# exposure vs mix split; state = last macro record strictly before the day
BEGIN{FS="\t"}
ARGIND==1{rc[$1]=$2; next}
ARGIND==2{md[++nm]=$1; ms[nm]=$2; next}
ARGIND==3{ if($5>0||$6!=0||$7!=0){} ; next}
ARGIND==4{ r=$1; d=$2; if(!(d in ix)){ix[d]=++nd; dt[nd]=d} i=ix[d]; nav[r,i]=$3; inv[r,i]=$4; g[r,i]=$7+$8; it[r,i]=$9; rs[r,i]=$10; pn[r,i]=$11; next}
ARGIND==5{ buy[$1,$2]+=$3; next}
function med5(b,s,q, t,k){for(k=0;k<5;k++)t[k+1]=b[q,s,k];asort(t);return t[3]}
END{ 
  j=0; for(i=1;i<=nd;i++){ while(j<nm && md[j+1]<dt[i]) j++; st[i]=j>0?ms[j]:"Neutral" }
  for(k=0;k<5;k++){ S="S-k" k; H="half-ticket-k" k
    X=0;pkx=0;mdx=0
    for(i=1;i<=nd;i++){ d=dt[i]; 
      bs=((i>1?inv[S,i-1]:0)+buy[S,d]); bh=((i>1?inv[H,i-1]:0)+buy[H,d])
      es=bs/pn[S,i]; eh=bh/pn[H,i]
      rs_=nav[S,i]/pn[S,i]-1; rh_=nav[H,i]/pn[H,i]-1
      ps=bs>0?(g[S,i]+rs[S,i])/bs:0; ph=bh>0?(g[H,i]+rs[H,i])/bh:0
      ex=(eh-es)*(ps-rc[d]); mx=eh*(ph-ps); ex2=(eh-es)*(ph-rc[d]); mx2=es*(ph-ps)
      df=rh_-rs_; Dl=log(1+rh_)-log(1+rs_); c=(df!=0)?Dl/df:1/(1+rs_)
      s=st[i]; A["D",s,k]+=Dl; A["ex",s,k]+=c*ex; A["mix",s,k]+=c*mx; A["ex2",s,k]+=c*ex2; A["mix2",s,k]+=c*mx2; A["res",s,k]+=Dl-c*(ex+mx)
      A["ES",s,k]+=inv[S,i]/nav[S,i]; A["EH",s,k]+=inv[H,i]/nav[H,i]; A["n",s,k]++
      A["rS",s,k]+=log(1+rs_); A["rH",s,k]+=log(1+rh_)
      # X = S's book at half-ticket's exposure of the day
      rx=(es>0)? rc[d]+eh*(ps-rc[d]) : rc[d]; lx[k]+=log(1+rx); if(lx[k]>pkx)pkx=lx[k]; z=1-exp(lx[k]-pkx); if(z>mdx)mdx=z
    } MX[k]=100*mdx; LH[k]=log(nav[H,nd]/1e6); LS[k]=log(nav[S,nd]/1e6) }
  n=split("Bullish Neutral Bearish",ss," "); 
  m=split("D ex mix res ex2 mix2",qq," ")
  for(a=1;a<=m;a++){ q=qq[a]; tot=""; delete T; for(k=0;k<5;k++)T[k+1]=A[q,"Bullish",k]+A[q,"Neutral",k]+A[q,"Bearish",k]; tl=sprintf("%+.3f %+.3f %+.3f %+.3f %+.3f",T[1],T[2],T[3],T[4],T[5]); asort(T)
    printf "%-5s total [%s] med %+.3f",q,tl,T[3]; for(b=1;b<=3;b++) printf " | %s med %+.3f",ss[b],med5(A,ss[b],q); print "" }
  for(b=1;b<=3;b++){ s=ss[b]; printf "%s days %d:",s,A["n",s,0]; for(k=0;k<5;k++)printf " k%d E_S %.3f E_H %.3f ratio %.2f;",k,A["ES",s,k]/A["n",s,k],A["EH",s,k]/A["n",s,k],A["EH",s,k]/A["ES",s,k]; print ""}
  for(k=0;k<5;k++) printf "k%d X (S book at half exposure): ln %.3f maxDD %.2f | half ln %.3f | half-X %+.3f | X-S %+.3f\n",k,lx[k],MX[k],LH[k],LH[k]-lx[k],lx[k]-LS[k]
}
