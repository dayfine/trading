# shorts.slope.tsv, seed 0 listings: mean outcome of the shallow band minus the mean of all steeper listings of the SAME listing week.
# -v h=6|7|8 (4/8/12 weeks) -v HI=-1|-1.5|-2 (shallow = slope in (HI, -0.5]). Weeks weighted by their shallow count; quarter-clustered SE; leave-one-year-out range.
BEGIN{FS=OFS="\t"}
function cl(x){x*=100;return x>60?60:(x<-60?-60:x)}
$3==0&&$h!=""&&$10!="NA"&&$10<=-0.5{v=cl($h);w=$2;if($10>HI){a[w]+=v;na[w]++}else{b[w]+=v;nb[w]++}}
END{for(w in a)if(nb[w]>0){d=a[w]/na[w]-b[w]/nb[w];D[w]=d;n++;s+=d;W+=na[w];S+=na[w]*d;y=substr(w,1,4);q[w]=y"-"int((substr(w,6,2)-1)/3);YW[y]+=na[w];YS[y]+=na[w]*d}
 m=S/W;for(w in D){Q[q[w]]+=na[w]*(D[w]-m);e+=(D[w]-s/n)^2}for(i in Q)sq+=Q[i]^2
 lo=1e9;hi=-1e9;for(y in YW){v=(S-YS[y])/(W-YW[y]);if(v<lo)lo=v;if(v>hi)hi=v}
 printf "(%.1f,-0.5]\t%dw\t%d\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\n",HI,(h-5)*4,W,n,m,sqrt(sq)/W,lo,hi,s/n,sqrt(e)/n}
