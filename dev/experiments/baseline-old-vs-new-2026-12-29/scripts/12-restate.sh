#!/bin/sh
# 12: the split again with same-company trades under two tickers (11) moved from one-sided to shared.
# list part = names the other side's list in force did not hold; path part = names both lists held; and by reason.
. "$(dirname "$0")/bon-env.sh"
for p in "$@"; do
 $G -F'\t' -v OFS='\t' -v p=$p '
  FILENAME~/twins-/{ tx[$1,$2]=$3 SUBSEP $4; ty[$3,$4]=1; next }
  FILENAME~/join\//{ if($2=="shared"||$2=="shifted"){g[$2,$1]+=$10;nn[$2,$1]++} next }
  { k=$1; e=$5; if($2=="X"&&(($3,e) in tx)){ has[k,tx[$3,e]]=1 } ; r[++n]=$0 }
  END{ for(i=1;i<=n;i++){ split(r[i],f,FS); k=f[1]; ren=0
         if(f[2]=="X"&&((f[3],f[5]) in tx)) ren=1; if(f[2]=="Y"&&((f[3],f[5]) in ty)) ren=1
         # both legs must be one-sided in this seed
         if(ren){ if(f[2]=="X"){ if(!((k,tx[f[3],f[5]]) in Yhas)) {} } }
         if(ren){ g["renamed",k]+=f[7]; nn["renamed",k]++; continue }
         c=(f[2]=="X")?"old":"new"; l=(f[13]=="NOTLISTED")?"list":"path"; g[c " " l,k]+=f[7]; nn[c " " l,k]++; if(f[9]>=100)db[c " " l,k]++; rr=f[13]; sub(/SKIP:/,"",rr); if(l=="path"){g[c " path " rr,k]+=f[7]; nn[c " path " rr,k]++; if(f[9]>=100)db[c " path " rr,k]++} }
    m=split("shared|shifted|renamed|old list|new list|old path|new path|old path NOROWS|old path Insufficient_cash|old path NOT20|old path PLACED|old path No_structural_stop|new path NOROWS|new path Insufficient_cash|new path NOT20|new path PLACED|new path No_structural_stop",o,"|")
    print "== " p "  log points k0..k4 | mean | trades k0..k4 | +100% trades k0..k4"
    for(i=1;i<=m;i++){ q=o[i]; t=0; s="";a="";b=""; for(k=0;k<5;k++){t+=g[q,k]; s=s sprintf(" %+.3f",g[q,k]); a=a " " (nn[q,k]+0); b=b " " (db[q,k]+0)} printf "%-30s%s | %+.3f |%s |%s\n",q,s,t/5,a,b }
    s="";t=0;for(k=0;k<5;k++){v=g["old list",k]+g["new list",k];t+=v;s=s sprintf(" %+.3f",v)} printf "%-30s%s | %+.3f\n","NET LIST",s,t/5
    s="";t=0;for(k=0;k<5;k++){v=g["old path",k]+g["new path",k];t+=v;s=s sprintf(" %+.3f",v)} printf "%-30s%s | %+.3f\n","NET PATH",s,t/5
    s="";t=0;for(k=0;k<5;k++){v=g["shared",k]+g["shifted",k]+g["renamed",k];t+=v;s=s sprintf(" %+.3f",v)} printf "%-30s%s | %+.3f\n","NET SHARED",s,t/5 }' $W/twins-$p.tsv $W/join/$p.tsv $W/why/$p.tsv; done
