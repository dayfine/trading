# Rebuild the weekly macro composite (index stage, A-D, momentum, NH-NL proxy, global) from local bars; validate, then change the index band.
# files in order: GSPC, GDAXI, N225, ISF (CSV bars), nyse_advn, nyse_decln, synthetic_advn, synthetic_decln
function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}
function iso(x){gsub(/ /,"",x);return substr(x,1,4)"-"substr(x,5,2)"-"substr(x,7,2)}
function st0(sl,ab,lo,hi, be,dir){be=6-ab;dir=sl>hi?"R":(sl<lo?"D":"F");if(dir=="R"&&ab>be)return 2;if(dir=="D"&&be>ab)return 4;if(dir=="R")return be<=1?2:1;if(dir=="D")return ab<=1?4:3;return 1}
function st1(p,sl,ab,lo,hi, be,dir){if(p==0)return st0(sl,ab,lo,hi);be=6-ab;dir=sl>hi?"R":(sl<lo?"D":"F");if(dir=="R"&&ab>be)return 2;if(dir=="D"&&be>ab)return 4;if(dir=="F")return (p==1||p==4)?1:3;return p}
BEGIN{FS=","}
FNR==1{F++}
F<=4&&$1~/^[12]/{j=int(jd($1)/7);if(NW[F]==0||j!=lw[F]){NW[F]++;lw[F]=j}W[F,NW[F]]=$6;DT[F,NW[F]]=$1;WK[F,j]=NW[F];next}
F==5{na[iso($1)]=$2+0} F==6{nd[iso($1)]=$2+0} F==7{sa[iso($1)]=$2+0} F==8{sd[iso($1)]=$2+0}
END{
 for(f=1;f<=4;f++)for(k=30;k<=NW[f];k++){s=0;for(j=0;j<30;j++)s+=(30-j)*W[f,k-j];M[f,k]=s/465}
 # A-D composition: NYSE non-zero rows; synthetic after the last one and inside gaps wider than 7 days
 for(d in na)if((d in nd)&&(na[d]!=0||nd[d]!=0)){net[d]=na[d]-nd[d];nj[++nn]=jd(d)}
 for(i=2;i<=nn;i++){x=nj[i];for(j=i-1;j>0&&nj[j]>x;j--)nj[j+1]=nj[j];nj[j+1]=x}
 last=nj[nn]
 for(d in sa)if(d in sd){q=jd(d);if(q>last)net[d]=sa[d]-sd[d];else{lo=1;hi=nn;while(lo<hi){m=int((lo+hi+1)/2);if(nj[m]<=q)lo=m;else hi=m-1}if(nj[lo]<q&&lo<nn&&nj[lo+1]-nj[lo]>7)net[d]=sa[d]-sd[d]}}
 for(d in net){q=int(jd(d)/7);wn[q]+=net[d];if(d>wd[q])wd[q]=d}
 for(q in wn){aw[++naw]=q+0} for(i=2;i<=naw;i++){x=aw[i];for(j=i-1;j>0&&aw[j]>x;j--)aw[j+1]=aw[j];aw[j+1]=x}
 for(i=1;i<=naw;i++){cum[i]=cum[i-1]+wn[aw[i]]}
 NV=split("base -1.0 -1.5 sym1.0 prior",VN," ")
 for(k=38;k<=NW[1];k++){d=DT[1,k];if(d<"1998-06-01")continue;q=int(jd(d)/7)
  while(ip<naw&&aw[ip+1]<=q&&wd[aw[ip+1]]<=d)ip++
  sl=(M[1,k]-M[1,k-4])/M[1,k-4]*100;ab=0;for(u=0;u<6;u++)if(W[1,k-u]>M[1,k-u])ab++
  os=(M[1,k-3]-M[1,k-7])/M[1,k-7];ns=(M[1,k]-M[1,k-3])/M[1,k-3];late=(os>0&&ns<os*0.5)
  prv=st1(prv,sl,ab,-0.5,0.5)
  S[1]=st0(sl,ab,-0.5,0.5);S[2]=st0(sl,ab,-1.0,0.5);S[3]=st0(sl,ab,-1.5,0.5);S[4]=st0(sl,ab,-1.0,1.0);S[5]=prv
  look=ip<26?ip:26;ad=(look<4)?0:((cum[ip]>cum[ip-look+1])?1:-1)
  per=ip<40?ip:40;mom=(ip==0)?0:((cum[ip]-cum[ip-per]>0)?1:-1);mv=(cum[ip]-cum[ip-per])/per
  r=W[1,k];p=W[1,k-13];nh=r>p*1.02?1:(r<p*0.98?-1:0)
  for(v=1;v<=NV;v++){bu=be2=0;for(f=2;f<=4;f++){g=0;for(z=q;z>q-2;z--)if((f,z) in WK){g=WK[f,z];break}if(g<38)continue;s2=(M[f,g]-M[f,g-4])/M[f,g-4]*100;a2=0;for(u=0;u<6;u++)if(W[f,g-u]>M[f,g-u])a2++;x=st0(s2,a2,(v==2||v==4)?-1.0:(v==3?-1.5:-0.5),v==4?1.0:0.5);if(x==2)bu++;if(x==4)be2++}
   gl[v]=bu/3>0.6?1:(be2/3>0.6?-1:0)
   iv=S[v]==2?(late?0:1):(S[v]==1?0:-1);IV[v]=iv
   B=(iv>0?3:0)+(ad>0?2:0)+(mom>0?2:0)+(nh>0?1.5:0)+(gl[v]>0?1.5:0);A=(iv?3:0)+(ad?2:0)+(mom?2:0)+(nh?1.5:0)+(gl[v]?1.5:0);c=A?B/A:0.5
   T[v]=c>0.65?"Bullish":(c<0.35?"Bearish":"Neutral");CF[v]=c
   # index band only (globals at base)
   B=(iv>0?3:0)+(ad>0?2:0)+(mom>0?2:0)+(nh>0?1.5:0)+(gl[1]>0?1.5:0);A=(iv?3:0)+(ad?2:0)+(mom?2:0)+(nh?1.5:0)+(gl[1]?1.5:0);c=A?B/A:0.5;TI[v]=c>0.65?"Bullish":(c<0.35?"Bearish":"Neutral")}
  printf "%s\t%d\t%d\t%d\t%d\t%d\t%.4f\t%s",d,IV[1],ad,mom,nh,gl[1],CF[1],T[1];for(v=2;v<=NV;v++)printf "\t%s\t%s",TI[v],T[v];printf "\t%.1f\n",mv}}
