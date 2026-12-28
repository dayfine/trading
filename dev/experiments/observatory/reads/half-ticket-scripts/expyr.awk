BEGIN{FS="\t"}
{ r=$1; y=substr($2,1,4); k=substr(r,length(r),1); a=(r~/^S/)?"S":"H"; e[a,y,k]+=$4/$3; h[a,y,k]+=$5; if(a=="S"&&k==0)n[y]++; if(a=="S"&&k==0&&!(y in o)){o[y]=++m;yy[m]=y}
  if($4/$3>0.9)hi[a,y,k]++ ; if($5==0) z[a,y,k]++ }
function med(a,y,q, t,k){for(k=0;k<5;k++)t[k+1]=(q=="e"?e[a,y,k]:q=="h"?h[a,y,k]:q=="hi"?hi[a,y,k]:z[a,y,k])/n[y];asort(t);return t[3]}
END{print "year | E_S med | E_H med | ratio | names S | names H | share days E>90% S,H | share days flat S,H"
 for(i=1;i<=m;i++){y=yy[i]; printf "%s | %.2f | %.2f | %.2f | %.1f | %.1f | %.2f %.2f | %.2f %.2f\n",y,med("S",y,"e"),med("H",y,"e"),(med("S",y,"e")>0?med("H",y,"e")/med("S",y,"e"):0),med("S",y,"h"),med("H",y,"h"),med("S",y,"hi"),med("H",y,"hi"),med("S",y,"z"),med("H",y,"z")}}
