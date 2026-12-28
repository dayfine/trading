# What a point of max drawdown costs: CAGR given up per point removed, half-ticket and the two blends, each against S.
# Input: the table blend.awk prints (seed book w ln_end maxDD ...). A blend at weight .5 of S is also used to compare
# what half-ticket adds to half of S with what the extra slice of S adds.
BEGIN{FS="\t"; Y=26.482}
$1~/^k[0-4]$/{k=substr($1,2,1); L[$2,k]=$4; M[$2,k]=$5; C[$2,k]=100*(exp($4/Y)-1); W[$2,k]=$3}
function med(a, t,i){for(i=0;i<5;i++)t[i+1]=a[i]; asort(t); return t[3]}
function row(b, k,s1,s2,s3,x,y,z){for(k=0;k<5;k++){x[k]=C[b,k]-C["S",k]; y[k]=M[b,k]-M["S",k]; z[k]=x[k]/y[k]; s1=s1 sprintf(" %+.2f",x[k]); s2=s2 sprintf(" %+.1f",y[k]); s3=s3 sprintf(" %.2f",z[k])}
  printf "%-15s against S: CAGR pp%s median %+.2f | max DD pp%s median %+.1f | pp a year per point removed%s median %.2f\n",b,s1,med(x),s2,med(y),s3,med(z)}
END{row("half"); row("blend=exposure"); row("blend=maxDD")
  for(k=0;k<5;k++){a[k]=L["half",k]-L["blend=half",k]; b[k]=L["blend=exposure",k]-L["blend=half",k]; sa=sa sprintf(" %+.3f",a[k]); sb=sb sprintf(" %+.3f",b[k])}
  printf "ln end over S at half weight: half-ticket%s median %+.3f | S at the exposure-matched weight%s median %+.3f\n",sa,med(a),sb,med(b)
  for(k=0;k<5;k++){e[k]=W["blend=exposure",k]+0; d[k]=W["blend=maxDD",k]+0; se=se sprintf(" %.3f",e[k]); sd=sd sprintf(" %.3f",d[k])}
  printf "weight of S: exposure-matched%s median %.3f | drawdown-matched%s median %.3f\n",se,med(e),sd,med(d)}
