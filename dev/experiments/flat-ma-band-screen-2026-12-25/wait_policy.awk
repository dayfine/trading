# short_retime.awk output -> take the shallow short at listing vs wait for slope<=-b (never reached = no trade, 0)
BEGIN{FS=OFS="\t"}
function cl(x){return x>60?60:(x<-60?-60:x)}
$1==b && $c!="NA"{r=0;if($3=="reached")r=$(c+2);if(r=="NA")next;n++;L+=cl($c);P+=cl(r);d=cl(r)-cl($c);y[$2]+=d;N[$2]++;S+=d}
END{lo=1e9;hi=-1e9;for(i in y){v=(S-y[i])/(n-N[i]);if(v<lo){lo=v;l=i};if(v>hi){hi=v;h=i};if(y[i]>0)p++;t++}
 printf "%s\t%s\t%d\t%.2f\t%.2f\t%.2f\t%.2f (drop %s)\t%.2f (drop %s)\t%d/%d\n",b,(c+0>4?"12w":"4w"),n,L/n,P/n,S/n,lo,l,hi,h,p,t}
