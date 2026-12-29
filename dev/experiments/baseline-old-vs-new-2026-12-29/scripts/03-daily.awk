# 03: daily book of one arm. In: rate.tsv (day, T-bill accrual), posday.tsv, nav.tsv (run day nav prevnav).
# Out: run day nav invested names cash gain dividend interest residual prevnav
BEGIN{FS=OFS="\t"}
ARGIND==1{rate[$1]=$2; next}
ARGIND==2{inv[$1,$4]+=$5; g[$1,$4]+=$6; dv[$1,$4]+=$7; if($5>0) h[$1,$4]++; next}
{ r=$1; if(r!~ARM)next; d=$2; n=$3+0; pn=$4+0; cash=n-inv[r,d]
  if(r!=pr){pc=pn; pr=r}
  int_=pc>0?pc*rate[d]:0; res=n-pn-g[r,d]-dv[r,d]-int_
  print r,d,n,inv[r,d]+0,h[r,d]+0,cash,g[r,d]+0,dv[r,d]+0,int_,res,pn
  I[r]+=int_; V[r]+=dv[r,d]; X[r]+=res; q=(res<0?-res:res)/pn; if(q>mx[r]){mx[r]=q; md[r]=d}
  pc=cash }
END{for(r in I) printf "%s interest %.0f div %.0f residual %.0f maxres %.4f%% on %s\n",r,I[r],V[r],X[r],100*mx[r],md[r] > "/dev/stderr"}
