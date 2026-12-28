# gawk -v MODE=... rate daily.tsv ; compares half-ticket kK with constant S/cash blends
BEGIN{FS=OFS="\t"; Y=26.48}
function abs(x){return x<0?-x:x}
ARGIND==1{rc[$1]=$2; next}
ARGIND==2{ r=$1; d=$2; if(!(d in ix)){ix[d]=++nd; dt[nd]=d} i=ix[d]; nav[r,i]=$3; inv[r,i]=$4; pn[r,i]=$11; next}
function stats(  i,v,pk,s,s2,dd,mx,ul,ex,sx,sx2){ # uses R[1..nd]
  v=1;pk=1;mx=0;ul=0;s=0;s2=0;sx=0;sx2=0
  for(i=1;i<=nd;i++){v*=1+R[i]; if(v>pk)pk=v; dd=1-v/pk; if(dd>mx){mx=dd;mxd=dt[i]} ul+=dd*dd; s+=R[i]; s2+=R[i]^2; ex=R[i]-rc[dt[i]]; sx+=ex; sx2+=ex*ex}
  ST["ln"]=log(v); ST["dd"]=100*mx; ST["ul"]=100*sqrt(ul/nd); ST["vol"]=100*sqrt((s2-s*s/nd)/(nd-1))*sqrt(252); ST["sh"]=(sx/nd)/sqrt((sx2-sx*sx/nd)/(nd-1))*sqrt(252); ST["ddd"]=mxd }
function blend(k,w,  i){for(i=1;i<=nd;i++) R[i]=w*(nav["S-k" k,i]/pn["S-k" k,i]-1)+(1-w)*rc[dt[i]]; stats()}
function solve(k,what,target,  lo,hi,m,it){lo=0.01;hi=1.5; for(it=0;it<50;it++){m=(lo+hi)/2; blend(k,m); if(ST[what]<target) lo=m; else hi=m} return (lo+hi)/2}
function show(k,lab,w){printf "k%d\t%s\t%s\t%.3f\t%.2f\t%.2f\t%.2f\t%.3f\t%s\n",k,lab,w,ST["ln"],ST["dd"],ST["ul"],ST["vol"],ST["sh"],ST["ddd"]}
END{ print "seed\tbook\tw\tln_end\tmaxDD\tulcer\tvol\tsharpe\ttrough"
  for(k=0;k<5;k++){ 
    for(i=1;i<=nd;i++) R[i]=nav["S-k" k,i]/pn["S-k" k,i]-1; stats(); show(k,"S","-")
    for(i=1;i<=nd;i++) R[i]=nav["half-ticket-k" k,i]/pn["half-ticket-k" k,i]-1; stats(); show(k,"half","-"); hd=ST["dd"];hu=ST["ul"];hv=ST["vol"];hl=ST["ln"]
    es=0;eh=0; for(i=1;i<=nd;i++){es+=inv["S-k" k,i]/nav["S-k" k,i]; eh+=inv["half-ticket-k" k,i]/nav["half-ticket-k" k,i]}
    w=eh/es; blend(k,w); show(k,"blend=exposure",sprintf("%.3f",w)); L[1,k]=hl-ST["ln"]; DD[1,k]=hd-ST["dd"]; UU[1,k]=hu-ST["ul"]
    w=solve(k,"dd",hd); blend(k,w); show(k,"blend=maxDD",sprintf("%.3f",w)); L[2,k]=hl-ST["ln"]; DD[2,k]=hd-ST["dd"]; UU[2,k]=hu-ST["ul"]
    w=solve(k,"ul",hu); blend(k,w); show(k,"blend=ulcer",sprintf("%.3f",w)); L[3,k]=hl-ST["ln"]; DD[3,k]=hd-ST["dd"]; UU[3,k]=hu-ST["ul"]
    w=solve(k,"vol",hv); blend(k,w); show(k,"blend=vol",sprintf("%.3f",w)); L[4,k]=hl-ST["ln"]; DD[4,k]=hd-ST["dd"]; UU[4,k]=hu-ST["ul"]
    w=solve(k,"ln",hl); blend(k,w); show(k,"blend=endvalue",sprintf("%.3f",w)); L[5,k]=hl-ST["ln"]; DD[5,k]=hd-ST["dd"]; UU[5,k]=hu-ST["ul"]
    w=0.5; blend(k,w); show(k,"blend=half",sprintf("%.3f",w)); L[6,k]=hl-ST["ln"]; DD[6,k]=hd-ST["dd"]; UU[6,k]=hu-ST["ul"]
  }
  n=split("exposure maxDD ulcer vol endvalue w0.5",nm," ")
  print "\nhalf-ticket minus blend:"; for(m=1;m<=n;m++){a="";b="";c=""; for(k=0;k<5;k++){a=a sprintf(" %+.3f",L[m,k]); b=b sprintf(" %+.1f",DD[m,k]); c=c sprintf(" %+.2f",UU[m,k]); } 
   for(q=1;q<=3;q++){delete t; for(k=0;k<5;k++)t[k+1]=(q==1?L[m,k]:(q==2?DD[m,k]:UU[m,k])); asort(t); md[q]=t[3]}
   printf "%s | ln end:%s med %+.3f | maxDD pp:%s med %+.1f | ulcer:%s med %+.2f\n",nm[m],a,md[1],b,md[2],c,md[3]}
}
