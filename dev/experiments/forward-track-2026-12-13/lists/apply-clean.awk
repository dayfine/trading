# file 1: "LIST SYM" drops and "LIST OLD NEW" renames. Then lists: each entry is two lines (symbol line, volume line). Rewrites entries, size and equal weights.
FILENAME==ARGV[1]{if(NF>2)r[$1,$2]=$3;else d[$1,$2]=1;next}
FNR==1{if(have)flush();have=1;ne=0;l=FILENAME;sub(/.*\//,"",l);out=OUT "/" l;sub(/\.sexp/,"",l);head=$0;tail="";next}
FNR==2{next}
/\(symbol /{match($0,/\(symbol [^)]+\)/);s=substr($0,RSTART+8,RLENGTH-9);keep=!((l,s) in d);if(keep){ne++;x=$0;sub(/^ *\(+symbol/,"((symbol",x);if((l,s) in r)sub(/\(symbol [^)]+\)/,"(symbol " r[l,s] ")",x);A[ne]=x};inent=1;mid="";next}
/avg_dollar_volume/{x=$0;if(x~/\)\)\)\)$/)sub(/\)\)$/,"",x);if(keep)B[ne]=mid x;inent=0;next}
inent{mid=mid $0 "\n";next}
{tail=tail $0 "\n"}
function flush(  i,w){sub(/\(size [0-9]+\)/,"(size " ne ")",head);w=sprintf("%.17g",1/ne);print head > out;print " (entries" > out
 for(i=1;i<=ne;i++){sub(/\(weight [^)]+\)/,"(weight " w ")",A[i]);print (i==1?"  (":"   ") A[i] > out;print B[i] (i==ne?"))":"") > out}
 printf "%s",tail > out;close(out)}
END{flush()}
