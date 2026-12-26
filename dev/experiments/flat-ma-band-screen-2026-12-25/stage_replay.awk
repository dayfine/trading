# for each unique (sym, decision date): replay stage.ml MaSlope on weekly closes with lower band -0.5 / -1.0 / -1.5; print stage, weeks since Stage 2 flip, prior stage at the flip
BEGIN{FS=OFS="\t";NB=split("-0.5 -1.0 -1.5",LO," ")}
{ if($1!=cs){load($1);cs=$1;for(k=30;k<=NW;k++)M[k]=0;KM=0} if(($1" "$2) in seen)next;seen[$1" "$2]=1; i=find($2); if(!i)next; kd=WI[i]
 for(k=KM+1;k<=kd;k++)if(k>=30){s=0;for(j=0;j<30;j++)s+=(30-j)*W[k-j];M[k]=s/465} if(kd>KM)KM=kd
 out=$1"\t"$2
 for(b=1;b<=NB;b++){st=0;fl=0;pr=0;for(k=38;k<=kd;k++){sl=(M[k]-M[k-4])/M[k-4]*100;dir=sl>0.5?"R":(sl<LO[b]?"D":"F");ab=0;for(u=0;u<6;u++)if(W[k-u]>M[k-u])ab++;be=6-ab;os_=st
   if(st==0){st=dir=="R"?(be<=1?2:1):(dir=="D"?(ab<=1?4:3):1)}
   else if(dir=="R"&&ab>be)st=2; else if(dir=="D"&&be>ab)st=4; else if(dir=="F")st=(st==1||st==4)?1:3
   if(st==2&&os_!=2){fl=k;pr=os_}}
  out=out"\t"st"\t"(st==2?kd-fl+1:0)"\t"pr}
 print out}
