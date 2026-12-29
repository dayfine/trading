# files: exclude, lastbar, judged, judged. Confirmed = committed table or whole-history scan twin or >=19/20 (short: 95 %) on some list.
function ev(){return ($11>=1||$12>=10||$4~/known/)}
FILENAME==ARGV[1]{if($0!~/^#/&&NF>=2){x[$1,$2]=x[$2,$1]=1};next}
FILENAME==ARGV[2]{L[$1]=$2;next}
FNR==1{pass++}
{k=$2 SUBSEP $3;if(k in x)next}
pass==1{if($4~/known|scan/||($8>=5&&$9>=.95*$8&&ev()))C[k]=1;next}
!(k in C)||$8<3||$9<.5*$8{next}
{d=$1;if(d!=cur){fl();cur=d}n++;a[n]=$2;b[n]=$3}
END{fl()}
function fd(q){while(P[q]!=q)q=P[q];return q}
function bt(p,q){return L[p]>L[q]||(L[p]==L[q]&&p<q)}
function fl(i,s,t,q){split("",P);for(i=1;i<=n;i++){if(!(a[i] in P))P[a[i]]=a[i];if(!(b[i] in P))P[b[i]]=b[i];s=fd(a[i]);t=fd(b[i]);if(s!=t){if(bt(s,t))P[t]=s;else P[s]=t}}
 for(q in P){s=fd(q);if(s!=q)print "live-" cur,q,s}n=0}
