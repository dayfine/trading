# in: "SYM<TAB>path"; for each list date the name is on: last bar <= date, its close, bars in prior ~3 months, median close*vol over last 50 bars, biggest close ratio in window
BEGIN{while((getline ln < MEM)>0){split(ln,q," ");L[q[2]]=L[q[2]] " " substr(q[1],6)}}
{s=$1;f=$2;n=0;while((getline b < f)>0){split(b,c,",");if(c[1]!~/^[0-9]/)continue;n++;dt[n]=c[1];cl[n]=c[5]+0;v[n]=c[7]+0;ac[n]=c[6]+0}close(f)
 k=split(L[s],D," ");j=0
 for(i=1;i<=k;i++){while(j<n&&dt[j+1]<=D[i])j++;
  if(!j){print D[i],s,"-",0,0,0,1;continue}
  split(D[i],z,"-");m=z[2]-3;y=z[1];if(m<1){m+=12;y--}lo=sprintf("%04d-%02d-%02d",y,m,z[3]);w=0;mx=1;for(t=j;t>0&&dt[t]>lo;t--){w++;if(t>1&&ac[t]>0&&ac[t-1]>0){r=ac[t]/ac[t-1];if(r<1)r=1/r;if(r>mx)mx=r}}
  print D[i],s,dt[j],cl[j],w,cl[j]*v[j],mx}}
