# queries on stdin: sym \t date \t rest ; sorted by sym. Appends slope(4w,30-WMA) , closes above MA in last 6w, adj close; NA if no bars
function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}
function load(sym, f,l,a,n1,n2,j,w){delete D_;delete W;delete LW;N=0;NW=0;n1=substr(sym,1,1);n2=substr(sym,length(sym),1);f=ROOT"/"n1"/"n2"/"sym"/data.csv"
 while((getline l < f)>0){split(l,a,",");if(a[1]!~/^[12]/)continue;N++;D_[N]=a[1];C[N]=a[6];RC[N]=a[5];RL[N]=a[4];RO[N]=a[2];j=jd(a[1]);w=int(j/7);if(NW==0||w!=lastw){NW++;lastw=w}WI[N]=NW;W[NW]=a[6]}close(f)}
function find(dt, lo,hi,m){lo=0;hi=N;while(lo<hi){m=int((lo+hi+1)/2);if(D_[m]<=dt)lo=m;else hi=m-1}return lo}
function wv(k,cur,i){return k==WI[i]?C[i]:W[k]}
function ma(k,i, s,j){if(k<30)return 0;s=0;for(j=0;j<30;j++)s+=(30-j)*wv(k-j,0,i);return s/465}
BEGIN{FS=OFS="\t";NT=split("0.5 0.75 1.0 1.5 2.0",TT," ")}
# trades: sym k pid entry exit pnl entry_px exit_px trig ; for each T first close-day in hold with slope<=T -> tightened stop at (low since running peak close)*.99, exit on low<=stop
{ if($1!=cs){load($1);cs=$1} a=find($4);z=find($5); if(!a||D_[a]!=$4||!z||WI[a]<40){bad++;next}
fa=log($7/RC[a]);fz=log($8/RC[z]);if(fa<0)fa=-fa;if(fz<0)fz=-fz;if(fa>0.1||fz>0.1){basis++;next}
 pk=0;for(t in hit)delete hit[t];act=C[z]*($8/RC[z])/ (C[a]*($7/RC[a]))-1
 for(i=a;i<=z;i++){lo=RL[i]*C[i]/RC[i];if(i==a){ex=lo;pk=C[i]} else {if(C[i]>pk){pk=C[i];ex=1e18} if(lo<ex)ex=lo}
  if(ex>1e17)ex=lo
  for(q=1;q<=NT;q++){T=TT[q]; if(q in done_&&done_[q]==NR)continue
   if((q,NR) in S_){if(lo<=S_[q,NR]){op=RO[i]*C[i]/RC[i];px=(op<S_[q,NR]?op:S_[q,NR]);r=px/(C[a]*($7/RC[a]))-1;print T,$2,$3,$1,$4,$5,D_[i],r*100,act*100,HD[q,NR],HS[q,NR],$9,"cut";done_[q]=NR}}
   else if(i>a&&i<z){k=WI[i];m0=ma(k,i);m4=ma(k-4,i);sl=(m0-m4)/m4*100;if(sl<=T){S_[q,NR]=ex*0.99;HD[q,NR]=D_[i];HS[q,NR]=sl}}}}
 for(q=1;q<=NT;q++)if(((q,NR) in S_)&&done_[q]!=NR)print TT[q],$2,$3,$1,$4,$5,$5,act*100,act*100,HD[q,NR],HS[q,NR],$9,"same"
 n++}
END{print "sim n",n,"no bars",bad,"price basis mismatch",basis+0 > "/dev/stderr"}
