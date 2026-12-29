#!/bin/sh
# 37: does the A-C split (list part, path part) survive taking trades out? Values averaged over the five seeds, log points on the gap.
# (a) leave one distinct trade out, (b) take the N largest out of BOTH sides, (c) split the path part into "fewer trades" and "worse trades".
. "$(dirname "$0")/bon-env.sh"
for P in A-C B-C A-B; do
$G -F'\t' -v P=$P '
  { part=(substr($14,1,1)=="1")?"list":"path"; if(substr($14,1,1)~/[58]/ ) part="path"
    key=part SUBSEP $3 SUBSEP $4 SUBSEP $5; v[key]+=$7/5; tot[part]+=$7/5; sd[part,$3]+=$7/5; n[part,$3]++; ps[part,$3,$2]+=$7; pn[part,$3,$2]++ }
  END {
    PROCINFO["sorted_in"]="@val_num_asc"
    for(part in tot){
      printf "== %s %s part: net %+.3f (older only %+.3f, newer only %+.3f)\n",P,part,tot[part],sd[part,"X"],sd[part,"Y"]
      i=0; for(k in v){split(k,q,SUBSEP); if(q[1]!=part)continue; i++; if(i<=5) printf "   without %s %s: %+.3f\n",q[3],q[4],tot[part]-v[k]; val[i]=v[k]; nm[i]=q[3]}
      m=i; for(i=m;i>m-5;i--) printf "   without %s: %+.3f\n",nm[i],tot[part]-val[i]
      # balanced trims
      for(N=1;N<=10;N++){ s=tot[part]; for(i=1;i<=N;i++) s-=val[i]+val[m+1-i]; if(N==1||N==3||N==5||N==10) printf "   without the %d largest of each sign: %+.3f\n",N,s }
      # one-sided: how many of the largest losses carry the net?
      s=tot[part]; for(i=1;i<=10;i++){ s-=val[i]; if(i==5||i==10) printf "   without only the %d largest losses: %+.3f\n",i,s }
      delete val; delete nm
    }
    nx=n["path","X"]/5; ny=n["path","Y"]/5; qx=-sd["path","X"]/nx; qy=sd["path","Y"]/ny; pool=(qx*nx+qy*ny)/(nx+ny)
    printf "   path trades a seed: older %.1f at %+.5f each, newer %.1f at %+.5f each, pooled %+.5f\n",nx,qx,ny,qy,pool
    printf "   net path %+.3f = fewer trades %+.3f + quality %+.3f\n",ny*qy-nx*qx,(ny-nx)*pool,ny*(qy-pool)-nx*(qx-pool)
    printf "   per seed (older each / newer each):"; for(k=0;k<5;k++) printf " %+.4f/%+.4f",-ps["path","X",k]/pn["path","X",k],ps["path","Y",k]/pn["path","Y",k]; print ""
    lx=n["list","X"]/5; ly=n["list","Y"]/5; printf "   list trades a seed: older %.1f at %+.5f each, newer %.1f at %+.5f each\n",lx,-sd["list","X"]/lx,ly,sd["list","Y"]/ly
  }' $W/cause3-$P.tsv
done
