# drift between the two builds by period, and which seeds hold four named trades. ARGV: five years-kK.tsv, then drift_tr.txt drift_op.txt
function med5(a, t,i){ for(i=0;i<5;i++)t[i+1]=a[i]+0; asort(t); return t[3] }
FNR==1{ fi++ }
fi<=5{ split($0,f,"\t"); if(f[1]=="year")next; k=fi-1; y=f[1]+0; b=(y>=2001&&y<=2002)?1:(y>=2023&&y<=2025)?2:3; p[b,k]+=f[3]; next }
{ h[$1,$3 "@" $4,$2]=1; if($6!="") rt[$3 "@" $4]=$6 }
END{ split("2001-02|2023-25|all other years",L,"|"); for(b=1;b<=3;b++){ s=""; for(k=0;k<5;k++){ t[k]=p[b,k]; s=s sprintf(" %+.3f",p[b,k]) } printf "%-16s%s | med %+.3f\n",L[b],s,med5(t) }
 m=split("MMYT@2023-10-26 NEM@2002-03-06 CHRS1@2002-02-27 BKUNA@2002-05-14",N," "); for(i=1;i<=m;i++){ o=w=0; for(k=0;k<5;k++){ o+=(("d7697dec5",N[i],k) in h); w+=(("e2778c7cf",N[i],k) in h) } printf "%s (%+.1f%%) held in %d of 5 seeds at d7697dec5, %d of 5 at e2778c7cf\n",N[i],rt[N[i]],o,w } }
