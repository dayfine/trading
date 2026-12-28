# queries on stdin: sym \t date \t rest ; sorted by sym. Appends slope(4w,30-WMA) , closes above MA in last 6w, adj close; NA if no bars
function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}
function load(sym, f,l,a,n1,n2,j,w){delete D_;delete W;delete LW;N=0;NW=0;n1=substr(sym,1,1);n2=substr(sym,length(sym),1);f=ROOT"/"n1"/"n2"/"sym"/data.csv"
 while((getline l < f)>0){split(l,a,",");if(a[1]!~/^[12]/)continue;N++;D_[N]=a[1];C[N]=a[6];RC[N]=a[5];RL[N]=a[4];RO[N]=a[2];j=jd(a[1]);w=int(j/7);if(NW==0||w!=lastw){NW++;lastw=w}WI[N]=NW;W[NW]=a[6]}close(f)}
function find(dt, lo,hi,m){lo=0;hi=N;while(lo<hi){m=int((lo+hi+1)/2);if(D_[m]<=dt)lo=m;else hi=m-1}return lo}
function wv(k,cur,i){return k==WI[i]?C[i]:W[k]}
function ma(k,i, s,j){if(k<30)return 0;s=0;for(j=0;j<30;j++)s+=(30-j)*wv(k-j,0,i);return s/465}
BEGIN{FS=OFS="\t";split("1.0 1.5 2.0",BB," ");NT=split("0.5 0.75 1.0 1.5 2.0",TT," ")}
# listed short, slope in (-b,-0.5]: wait until slope<=-b with <=2 of last 6 weekly closes above MA, max 13 weeks
function fw(i,w, t,z){t=jd(D_[i])+7*w;z=i;while(z<N&&jd(D_[z+1])<=t)z++;if(t-jd(D_[z])>10||C[z]<=0)return "NA";return -(C[z]/C[i]-1)*100}
{ if($1!=cs){load($1);cs=$1} i=find($2); if(!i||$10=="NA")next
 for(q=1;q<=3;q++){b=BB[q]; if($10<=-b)continue; hit=0
  for(j=i+5;j<=N&&jd(D_[j])-jd(D_[i])<=91;j+=5){k=WI[j];m0=ma(k,j);m4=ma(k-4,j);ab=0;for(u=0;u<6;u++)if(wv(k-u,0,j)>ma(k-u,j))ab++;if((m0-m4)/m4*100<=-b&&ab<=2){hit=j;break}}
  print b,substr($2,1,4),(hit?"reached":"never"),fw(i,4),fw(i,12),(hit?fw(hit,4):"NA"),(hit?fw(hit,12):"NA"),(hit?-(C[hit]/C[i]-1)*100:"NA")}}
