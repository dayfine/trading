function dn(s,  y,m,d){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;if(m<3){y--;m+=12};return 365*y+int(y/4)-int(y/100)+int(y/400)+int((153*(m-3)+2)/5)+d-719469}
ARGIND==1{split($0,b,","); if(b[1]~/^[0-9]/ && b[2]!="" && b[2]!=".") {n++; t[n]=dn(b[1]); r[n]=b[2]+0}; next}
ARGIND==2{ d=dn($1); if(FNR==1){ prev=d-1 } 
  s=0; g=0; for(x=prev+1;x<=d;x++){ while(j<n && t[j+1]<=x) j++; q=r[j]-FEE/100; if(q<0)q=0; s+=q/100/360; g+=1 } printf "%s\t%.10f\t%d\n",$1,s,g; prev=d }
