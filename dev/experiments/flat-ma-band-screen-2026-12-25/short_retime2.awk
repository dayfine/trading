# short_retime.awk with the listing date and the entry slope kept, so uncertainty can be clustered by listing week
BEGIN{FS=OFS="\t";split("1.0 1.5 2.0",BB," ")}
function fw(i,w, t,z){t=jd(D_[i])+7*w;z=i;while(z<N&&jd(D_[z+1])<=t)z++;if(t-jd(D_[z])>10||C[z]<=0)return "NA";return -(C[z]/C[i]-1)*100}
{ if($1!=cs){load($1);cs=$1} i=find($2); if(!i||$10=="NA")next
 for(q=1;q<=3;q++){b=BB[q]; if($10<=-b)continue; hit=0
  for(j=i+5;j<=N&&jd(D_[j])-jd(D_[i])<=91;j+=5){k=WI[j];m0=ma(k,j);m4=ma(k-4,j);ab=0;for(u=0;u<6;u++)if(wv(k-u,0,j)>ma(k-u,j))ab++;if((m0-m4)/m4*100<=-b&&ab<=2){hit=j;break}}
  print b,$2,(hit?"reached":"never"),fw(i,4),fw(i,12),(hit?fw(hit,4):"NA"),(hit?fw(hit,12):"NA"),(hit?-(C[hit]/C[i]-1)*100:"NA"),$1,$10,$6*100,$8*100,(hit?hit-i:"NA")}}
