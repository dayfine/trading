BEGIN{FS=","; OFS="\t"}
ARGIND==1{split($0,b,"\t"); rc[b[1]]=b[2]; next}
ARGIND==2{cal[++n]=$1; next}
ARGIND==3&&FNR>1{a[$1]=$6+0; if($1<="1999-12-31")last=$6+0}
END{ p=last; v=1;pk=1; for(i=1;i<=n;i++){d=cal[i]; if((d in a)&&!first){first=a[d];fd=d} if(!(d in a)){miss++; r=0} else {r=a[d]/p-1;p=a[d]} print d,r > "spyret.tsv"; v*=1+r; if(v>pk){pk=v;pd=d} z=1-v/pk; if(z>mx){mx=z;md=pd"->"d} s+=r;e=r-rc[d];sx+=e;sxx+=e*e;ss+=r*r}
 printf "SPY TR on run calendar: ln %.4f ret %.1f%% maxDD %.2f (%s) vol %.2f sharpe %.3f missing days %d\n",log(v),100*(v-1),100*mx,md,100*sqrt((ss-s*s/n)/(n-1)*252),(sx/n)/sqrt((sxx-sx*sx/n)/(n-1))*sqrt(252),miss
 printf "SPY TR counted from the close of %s: ret %.1f%%\n",fd,100*(p/first-1)}
