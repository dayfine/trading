BEGIN{FS="\t"} ARGIND==1{rc[$1]=$2;next} {n++;d[n]=$1;r[n]=$2}
function run(w, i,v,pk,z){v=1;pk=1;MX=0;for(i=1;i<=n;i++){v*=1+w*r[i]+(1-w)*rc[d[i]];if(v>pk)pk=v;z=1-v/pk;if(z>MX)MX=z} return log(v)}
END{ for(w=0.3;w<=1.001;w+=0.1){l=run(w);printf "SPY weight %.1f: ln %.3f ret %.0f%% maxDD %.1f\n",w,l,100*(exp(l)-1),100*MX}}
