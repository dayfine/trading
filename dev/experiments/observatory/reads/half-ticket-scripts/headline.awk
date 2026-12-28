# headline numbers from the ten actual.sexp files. Input: arm seed total_return_pct max_drawdown_pct total_trades sharpe calmar
BEGIN{ Y=26.482 }
{ r[$1,$2]=$3; m[$1,$2]=$4; n[$1,$2]=$5; f[$1,$2]=$6; q[$1,$2]=$7 }
function med(a, t,i){ for(i=0;i<5;i++)t[i+1]=a[i]; asort(t); return t[3] }
function sd(a, i,s,q){ for(i=0;i<5;i++)s+=a[i]/5; for(i=0;i<5;i++)q+=(a[i]-s)^2; return sqrt(q/4) }
function cor(a,b, i,ma,mb,x,y,z){ for(i=0;i<5;i++){ ma+=a[i]/5; mb+=b[i]/5 } for(i=0;i<5;i++){ x+=(a[i]-ma)*(b[i]-mb); y+=(a[i]-ma)^2; z+=(b[i]-mb)^2 } return x/sqrt(y*z) }
END{ for(k=0;k<5;k++){ s[k]=log(1+r["S",k]/100); h[k]=log(1+r["half-ticket",k]/100); d[k]=h[k]-s[k]; c[k]=100*(1-exp(d[k])); cs[k]=100*(exp(s[k]/Y)-1); ch[k]=100*(exp(h[k]/Y)-1); g[k]=ch[k]-cs[k]; p[k]=m["half-ticket",k]-m["S",k]; ms[k]=m["S",k]; mh[k]=m["half-ticket",k]
   printf "k%d ln(1+R) S %.4f half %.4f D %+.4f end wealth lower by %.1f%% | CAGR S %.2f half %.2f diff %+.2f | max DD S %.2f half %.2f paired %+.2f | trades S %d half %d (%+.0f%%)\n",k,s[k],h[k],d[k],c[k],cs[k],ch[k],g[k],ms[k],mh[k],p[k],n["S",k],n["half-ticket",k],100*(n["half-ticket",k]/n["S",k]-1) }
 printf "median D %+.4f | wealth cost %.1f%% | CAGR diff %+.2f | paired DD %+.2f | arm-median DD S %.2f half %.2f diff %+.2f\n",med(d),med(c),med(g),med(p),med(ms),med(mh),med(mh)-med(ms)
 for(k=0;k<5;k++){ a1[k]=f["S",k]; a2[k]=f["half-ticket",k]; a3[k]=a2[k]-a1[k]; b1[k]=q["S",k]; b2[k]=q["half-ticket",k]; b3[k]=b2[k]-b1[k]; fs=fs sprintf(" %+.3f",a3[k]); qs=qs sprintf(" %+.3f",b3[k]) }
 printf "Sharpe (over the cash rate) median S %.3f half %.3f, paired%s median %+.3f | Calmar median S %.3f half %.3f, paired%s median %+.3f\n",med(a1),med(a2),fs,med(a3),med(b1),med(b2),qs,med(b3)
 printf "across the five seeds: correlation of the two arms' ln(1+R) %+.2f, correlation of D with S's ln(1+R) %+.2f\n",cor(s,h),cor(s,d)
 printf "seed spread: S sample SD %.4f, median ln %.4f, SD/median %.4f | half sample SD %.4f, median ln %.4f, SD/median %.4f | SD ratio %.2f\n",sd(s),med(s),sd(s)/med(s),sd(h),med(h),sd(h)/med(h),sd(h)/sd(s) }
