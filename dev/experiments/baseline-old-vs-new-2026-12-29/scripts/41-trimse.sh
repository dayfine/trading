#!/bin/sh
# 41: trimmed totals of the one-sided A-C trades with the standard error a trimmed mean should carry (winsorised variance), by distinct trade.
. "$(dirname "$0")/bon-env.sh"
for P in A-C A-B B-C; do $G -F'\t' -v P=$P '
  { key=$3 SUBSEP $4 SUBSEP $5; v[key]+=$7/5 }
  END { n=asort(v,x); printf "== %s, %d distinct one-sided trades, total %+.3f\n",P,n,(function_sum())
        split("0 1 3 5 10 20 40",N," ")
        for(j=1;j<=7;j++){ g=N[j]; s=0; for(i=1+g;i<=n-g;i++) s+=x[i]; mt=s/(n-2*g)
          mw=0; for(i=1;i<=n;i++){ y[i]=x[i]; if(i<=g)y[i]=x[g+1]; if(i>n-g)y[i]=x[n-g]; mw+=y[i]/n } q=0; for(i=1;i<=n;i++) q+=(y[i]-mw)^2; sw=sqrt(q/(n-1)); h=n-2*g; se=sw/((h/n)*sqrt(n))
          printf "   %2d of each sign out: sum %+.3f  t %+.2f (winsorised)\n",g,s,mt/se } }
  function function_sum(  i,s){ s=0; for(i=1;i<=n;i++) s+=x[i]; return s }' $W/cause3-$P.tsv; done
