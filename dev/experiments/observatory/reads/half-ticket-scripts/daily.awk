BEGIN{FS=OFS="\t"}
ARGIND==1{rate[$1]=$2; next}
ARGIND==2{inv[$1,$4]+=$5; g[$1,$4]+=$6; dv[$1,$4]+=$7; if($5>0) h[$1,$4]++; next}
ARGIND==3{ r=$1; d=$2; n=$3+0; cash=n-inv[r,d]
  if(r!=pr){pn=1000000; pc=1000000; pr=r; pi=0}
  int_=pc>0?pc*rate[d]:0; res=n-pn-g[r,d]-dv[r,d]-int_
  print r,d,n,inv[r,d]+0,h[r,d]+0,cash,g[r,d]+0,dv[r,d]+0,int_,res,pn
  I[r]+=int_; G[r]+=g[r,d]; V[r]+=dv[r,d]; X[r]+=res; AX[r]+=(res<0?-res:res); if((res<0?-res:res)/pn>mx[r]){mx[r]=(res<0?-res:res)/pn; md[r]=d}
  E[r]+=inv[r,d]/n; N[r]++; H[r]+=h[r,d]
  pn=n; pc=cash }
END{for(r in I) printf "%s interest %.0f pnl %.0f div %.0f residual %.0f absres/n %.1f maxres %.4f%% on %s avgE %.4f held %.2f\n",r,I[r],G[r],V[r],X[r],AX[r]/N[r],100*mx[r],md[r],E[r]/N[r],H[r]/N[r] > "/dev/stderr"}
