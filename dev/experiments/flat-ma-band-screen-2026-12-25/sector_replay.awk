# Weekly sector-ETF rating (sector.ml: stage 0.40, RS 0.35, constituents fixed at 0.5 x 0.25), prior stage threaded as in the run, with the lower band at -0.5 / -1.0 / -1.5.
# files in order: GSPC, then XLK XLF XLE XLV XLI XLP XLY XLU XLB XLRE XLC (CSV bars). Output: date, sector number, stage at each band, RS score, rating at each band
function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}
function st1(p,sl,ab,lo,hi, be,dir){be=6-ab;dir=sl>hi?"R":(sl<lo?"D":"F");if(dir=="R"&&ab>be)return 2;if(dir=="D"&&be>ab)return 4
 if(p==0){if(dir=="R")return be<=1?2:1;if(dir=="D")return ab<=1?4:3;return 1}
 if(dir=="F")return (p==1||p==4)?1:3;return p}
function rate(c){return c>=0.6?"Strong":(c<=0.4?"Weak":"Neutral")}
BEGIN{FS=",";NL=split("-0.5 -1.0 -1.5",LO," ")}
FNR==1{F++}
$1~/^[12]/{j=int(jd($1)/7);if(NW[F]==0||j!=lw[F]){NW[F]++;lw[F]=j}W[F,NW[F]]=$6;DT[F,NW[F]]=$1;WK[F,j]=NW[F]}
END{for(f=2;f<=F;f++){for(k=1;k<=NW[f];k++){j=int(jd(DT[f,k])/7);R[k]=((1,j) in WK)?W[f,k]/W[1,WK[1,j]]:R[k-1];if(k>=30){s=0;for(u=0;u<30;u++)s+=(30-u)*W[f,k-u];M[k]=s/465}if(k>=52){s=0;for(u=0;u<52;u++)s+=R[k-u];Z[k]=R[k]/(s/52)}}
  for(b=1;b<=NL;b++)p[b]=0
  for(k=34;k<=NW[f];k++){sl=(M[k]-M[k-4])/M[k-4]*100;os=(k>=37)?(M[k-3]-M[k-7])/M[k-7]:0;ns=(M[k]-M[k-3])/M[k-3];late=(k>=37&&os>0&&ns<os*0.5);ab=0;for(u=0;u<6;u++)if(k-u>=30&&W[f,k-u]>M[k-u])ab++
   if(k<52)rs=0.5;else if(k<56)rs=0.7;else{c=Z[k];q=Z[k-4];rs=(c>1&&q<=1)?1:((c<=1&&q>1)?0:((c>1)?(c>q?1:0.7):(c>q?0.4:0)))}
   out=DT[f,k]"\t"(f-1)
   for(b=1;b<=NL;b++){p[b]=st1(p[b],sl,ab,LO[b],0.5);x=p[b]==2?(late?0.65:1):(p[b]==1?0.4:(p[b]==3?0.3:0));rt[b]=rate(x*0.40+rs*0.35+0.125);out=out"\t"p[b]}
   out=out"\t"rs;for(b=1;b<=NL;b++)out=out"\t"rt[b];print out}
  delete M;delete Z;delete R}}
