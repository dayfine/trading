# worst-period stats for S, half-ticket and the exposure-matched S/T-bill blend (daily rebalanced), plus CAGR and Calmar
BEGIN{FS="\t"; Y=26.482}
ARGIND==1{rc[$1]=$2; next}
{ r=$1; d=$2; if(!(d in ix)){ix[d]=++nd; dt[nd]=d} i=ix[d]; nav[r,i]=$3; inv[r,i]=$4; pn[r,i]=$11 }
function go(lab,k,  i,l,y,m,z,q,x,w,wy,neg,wm,wq,t,c,pk,v,dd,mx){ delete y; delete m; delete z; v=1;pk=1;mx=0; for(i=1;i<=nd;i++){ l=log(1+R[i]); y[substr(dt[i],1,4)]+=l; m[substr(dt[i],1,7)]+=l; z[i]=R[i]; v*=1+R[i]; if(v>pk)pk=v; dd=1-v/pk; if(dd>mx)mx=dd } w=9;neg=0; for(x in y){if(y[x]<0)neg++; if(y[x]<w){w=y[x];wy=x}} wm=9; for(x in m)if(m[x]<wm){wm=m[x];wq=x} asort(z); c=int(nd*.05); t=0; for(i=1;i<=c;i++)t+=z[i]; cg=100*(exp(log(v)/Y)-1); printf "k%d %-6s CAGR %.2f maxDD %.2f Calmar %.3f | worst year %s %.1f%% losing years %d | worst month %s %.1f%% | worst day %.2f%% | mean of worst 5%% days %.2f%%\n",k,lab,cg,100*mx,cg/(100*mx),wy,100*(exp(w)-1),neg,wq,100*(exp(wm)-1),100*z[1],100*t/c }
END{ for(k=0;k<5;k++){ es=eh=0; for(i=1;i<=nd;i++){es+=inv["S-k" k,i]/nav["S-k" k,i]; eh+=inv["half-ticket-k" k,i]/nav["half-ticket-k" k,i]} w=eh/es
 for(i=1;i<=nd;i++)R[i]=nav["S-k" k,i]/pn["S-k" k,i]-1; go("S",k)
 for(i=1;i<=nd;i++)R[i]=nav["half-ticket-k" k,i]/pn["half-ticket-k" k,i]-1; go("half",k)
 for(i=1;i<=nd;i++)R[i]=w*(nav["S-k" k,i]/pn["S-k" k,i]-1)+(1-w)*rc[dt[i]]; go("blend",k) } }
