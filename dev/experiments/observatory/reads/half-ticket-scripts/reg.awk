# monthly regression of half-ticket excess return on S excess return, and a stationary block bootstrap of (half - blend)
BEGIN{FS="\t"; srand(20261228)}
ARGIND==1{rc[$1]=$2; next}
ARGIND==2{ r=$1; d=$2; if(!(d in ix)){ix[d]=++nd; dt[nd]=d} i=ix[d]; x[r,i]=$3/$11-1; ex[r]+=$4/$3; next}
END{
  for(i=1;i<=nd;i++){ m=substr(dt[i],1,7); if(m!=pm){nm++;pm=m} mo[i]=nm; lc[nm]+=log(1+rc[dt[i]]) }
  for(k=0;k<5;k++){ S="S-k" k;H="half-ticket-k" k; w=ex[H]/ex[S]
    delete a; delete b; sx=sy=sxx=sxy=syy=0; for(i=1;i<=nd;i++){ dxs=x[S,i];dxh=x[H,i]; sx+=dxs;sy+=dxh;sxx+=dxs^2;syy+=dxh^2;sxy+=dxs*dxh; a[mo[i]]+=log(1+dxs); b[mo[i]]+=log(1+dxh)}
    cor=(sxy-sx*sy/nd)/sqrt((sxx-sx^2/nd)*(syy-sy^2/nd))
    mx=my=0; for(j=1;j<=nm;j++){X[j]=exp(a[j])-exp(lc[j]);Y[j]=exp(b[j])-exp(lc[j]);mx+=X[j]/nm;my+=Y[j]/nm}
    u=v=vv=0; for(j=1;j<=nm;j++){u+=(X[j]-mx)^2;v+=(X[j]-mx)*(Y[j]-my);vv+=(Y[j]-my)^2} beta=v/u; al=my-beta*mx; 
    s=0; for(j=1;j<=nm;j++){e[j]=Y[j]-al-beta*X[j]; s+=e[j]^2} 
    # Newey-West(6) variance of alpha via score e*(1 - mx (X-mx)/(u/nm))
    for(j=1;j<=nm;j++)sc[j]=e[j]*(1-mx*(X[j]-mx)/(u/nm)); g0=0;for(j=1;j<=nm;j++)g0+=sc[j]^2; V=g0; for(L=1;L<=6;L++){g=0;for(j=L+1;j<=nm;j++)g+=sc[j]*sc[j-L]; V+=2*(1-L/7)*g} se=sqrt(V)/nm
    printf "k%d daily corr %.3f | monthly beta %.3f alpha %+.2f%%/yr (NW se %.2f, t %.2f) R2 %.3f | exposure ratio %.3f\n",k,cor,beta,1200*al,1200*se,al/se,1-s/vv,w
    # daily series of half and blend
    for(i=1;i<=nd;i++){ lh[k,i]=log(1+x[H,i]); lb[k,i]=log(1+w*x[S,i]+(1-w)*rc[dt[i]]); ls[k,i]=log(1+x[S,i]) }
  }
  # joint stationary bootstrap (same dates for all seeds), mean block 126 days
  B=2000; for(q=1;q<=B;q++){ i=int(rand()*nd)+1; delete sh; delete sb; delete ph; delete pb; delete mh; delete mb; delete ss; delete ps; delete ms
    for(t=1;t<=nd;t++){ if(rand()<1/126) i=int(rand()*nd)+1; else {i++; if(i>nd)i=1}
      for(k=0;k<5;k++){ sh[k]+=lh[k,i]; sb[k]+=lb[k,i]; if(sh[k]>ph[k])ph[k]=sh[k]; if(sb[k]>pb[k])pb[k]=sb[k]; z=ph[k]-sh[k]; if(z>mh[k])mh[k]=z; z=pb[k]-sb[k]; if(z>mb[k])mb[k]=z; ss[k]+=ls[k,i]; if(ss[k]>ps[k])ps[k]=ss[k]; z=ps[k]-ss[k]; if(z>ms[k])ms[k]=z } }
    delete p; delete r2; for(k=0;k<5;k++){p[k+1]=sh[k]-sb[k]; r2[k+1]=100*((1-exp(-mh[k]))-(1-exp(-mb[k])))} asort(p);asort(r2); P[q]=p[3];Q[q]=r2[3]; if(r2[3]<0)nn++
    delete p; delete r2; for(k=0;k<5;k++){p[k+1]=sh[k]-ss[k]; r2[k+1]=100*(exp(-ms[k])-exp(-mh[k]))} asort(p);asort(r2); D[q]=p[3];M[q]=r2[3]; if(p[3]<=-0.2)n1++; if(r2[3]<=-3)n3++ }
  asort(P);asort(Q); printf "bootstrap median-of-seeds (half - exposure blend): ln end 5%% %+.3f 25%% %+.3f 50%% %+.3f 75%% %+.3f 95%% %+.3f | maxDD pp 5%% %+.1f 50%% %+.1f 95%% %+.1f, lower DD in %.0f%%\n",P[int(.05*B)],P[int(.25*B)],P[int(.5*B)],P[int(.75*B)],P[int(.95*B)],Q[int(.05*B)],Q[int(.5*B)],Q[int(.95*B)],100*nn/B
  asort(D);asort(M); printf "bootstrap median-of-seeds (half - S): D 5%% %+.3f 25%% %+.3f 50%% %+.3f 75%% %+.3f 95%% %+.3f, at or below -0.20 in %.0f%% | maxDD pp 5%% %+.1f 50%% %+.1f 95%% %+.1f, at or below -3 in %.0f%%\n",D[int(.05*B)],D[int(.25*B)],D[int(.5*B)],D[int(.75*B)],D[int(.95*B)],100*n1/B,M[int(.05*B)],M[int(.5*B)],M[int(.95*B)],100*n3/B
}
