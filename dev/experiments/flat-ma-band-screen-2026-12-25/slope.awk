# queries on stdin: sym \t date \t rest ; sorted by sym. Appends slope(4w,30-WMA) , closes above MA in last 6w, adj close; NA if no bars
function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}
function load(sym, f,l,a,n1,n2,j,w){delete D_;delete W;delete LW;N=0;NW=0;n1=substr(sym,1,1);n2=substr(sym,length(sym),1);f=ROOT"/"n1"/"n2"/"sym"/data.csv"
 while((getline l < f)>0){split(l,a,",");if(a[1]!~/^[12]/)continue;N++;D_[N]=a[1];C[N]=a[6];j=jd(a[1]);w=int(j/7);if(NW==0||w!=lastw){NW++;lastw=w}WI[N]=NW;W[NW]=a[6]}close(f)}
function find(dt, lo,hi,m){lo=0;hi=N;while(lo<hi){m=int((lo+hi+1)/2);if(D_[m]<=dt)lo=m;else hi=m-1}return lo}
function wv(k,cur,i){return k==WI[i]?C[i]:W[k]}
function ma(k,i, s,j){if(k<30)return 0;s=0;for(j=0;j<30;j++)s+=(30-j)*wv(k-j,0,i);return s/465}
BEGIN{FS=OFS="\t"}
{ if($1!=cs){load($1);cs=$1} i=find($2); if(i==0||jd($2)-jd(D_[i])>10||WI[i]<40){print $0,"NA","NA","NA";next}
 k=WI[i];m0=ma(k,i);m4=ma(k-4,i);ab=0;for(j=0;j<6;j++)if(wv(k-j,0,i)>ma(k-j,i))ab++;print $0,(m0-m4)/m4*100,ab,C[i]}
