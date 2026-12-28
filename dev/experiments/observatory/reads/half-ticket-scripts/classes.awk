BEGIN{FS="\t"}
{ r=$1; k=substr(r,length(r),1); a=(r~/^S/)?"S":"H"; id=$2 SUBSEP $3; n[a,k]++; s[a,k,n[a,k]]=$2; e[a,k,n[a,k]]=$3; x[a,k,n[a,k]]=($4=="OPEN"?"9999":$4); c[a,k,n[a,k]]=$5; at[a,k,id]=n[a,k]; bys[a,k,$2]=bys[a,k,$2] " " n[a,k] }
function pr(lab,arr, t,i,s0){s0="";for(i=0;i<5;i++){t[i+1]=arr[i];s0=s0 sprintf(" %+.3f",arr[i])}asort(t);printf "%-52s%s | med %+.3f\n",lab,s0,t[3]}
function prn(lab,arr, i,s0){s0="";for(i=0;i<5;i++)s0=s0 sprintf(" %5d",arr[i]);printf "%-52s%s\n",lab,s0}
END{ 
 for(k=0;k<5;k++){ 
  for(i=1;i<=n["S",k];i++){ id=s["S",k,i] SUBSEP e["S",k,i]; 
    if(("H",k,id) in at){ j=at["H",k,id]; if(x["S",k,i]==x["H",k,j]){cs[1,k]+=c["S",k,i];ch[1,k]+=c["H",k,j];N[1,k]++; mark["S",k,i]=1;mark["H",k,j]=1; if(c["S",k,i]>0){wS[k]+=c["S",k,i];wH[k]+=c["H",k,j]}else{lS[k]+=c["S",k,i];lH[k]+=c["H",k,j]}}
      else {cs[2,k]+=c["S",k,i];ch[2,k]+=c["H",k,j];N[2,k]++;mark["S",k,i]=1;mark["H",k,j]=1} } }
  # overlapping hold, different entry
  for(i=1;i<=n["S",k];i++) if(!mark["S",k,i]){ m=split(bys["H",k,s["S",k,i]],z," "); for(q=1;q<=m;q++){j=z[q]; if(e["H",k,j]<x["S",k,i] && e["S",k,i]<x["H",k,j]){ov["S",k,i]=1; ov["H",k,j]=1}} }
  for(i=1;i<=n["S",k];i++) if(!mark["S",k,i]){ if(ov["S",k,i]){cs[3,k]+=c["S",k,i];N3s[k]++} else {cs[4,k]+=c["S",k,i];N4s[k]++; if(c["S",k,i]>0)n4sw[k]++} }
  for(j=1;j<=n["H",k];j++) if(!mark["H",k,j]){ if(ov["H",k,j]){ch[3,k]+=c["H",k,j];N3h[k]++} else {ch[4,k]+=c["H",k,j];N4h[k]++; if(c["H",k,j]>0)n4hw[k]++} }
 }
 for(q=1;q<=4;q++)for(k=0;k<5;k++){SS[q,k]=cs[q,k];HH[q,k]=ch[q,k]}
 print "log contribution to ln(end/start)                      k0 k1 k2 k3 k4"
 split("same entry & exit|same entry, other exit|same name, overlapping hold, other entry|not in the other arm",lab,"|")
 for(q=1;q<=4;q++){ for(k=0;k<5;k++)t1[k]=cs[q,k]+0; pr("S    " lab[q],t1); for(k=0;k<5;k++)t2[k]=ch[q,k]+0; pr("half " lab[q],t2); for(k=0;k<5;k++)t3[k]=t2[k]-t1[k]; pr("  half - S",t3)}
 for(k=0;k<5;k++)u[k]=N[1,k]; prn("n same entry & exit",u); for(k=0;k<5;k++)u[k]=N[2,k]; prn("n same entry, other exit",u); prn("n overlap S",N3s); prn("n overlap half",N3h); prn("n S-only",N4s); prn("n half-only",N4h); prn("  S-only winners",n4sw); prn("  half-only winners",n4hw)
 pr("same trades: S gains",wS);pr("same trades: half gains",wH);pr("same trades: S losses",lS);pr("same trades: half losses",lH)
 for(k=0;k<5;k++)rt[k]=ch[1,k]/cs[1,k]; pr("ratio half/S on identical trades",rt)
}
