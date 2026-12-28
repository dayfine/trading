# trades.tsv -> kept or excluded by the 10 % price-basis filter of tighten_sim.awk, and whether both fills lie inside that day's raw high-low range
BEGIN{FS=OFS="\t"}
{ if($1!=cs){load($1);cs=$1} a=find($4);z=find($5)
 if(!a||D_[a]!=$4||!z||WI[a]<40){print "nobars",$0;next}
 fa=log($7/RC[a]);fz=log($8/RC[z]); 
 af=fa<0?-fa:fa; zf=fz<0?-fz:fz
 ine=($7<=RH[a]*1.001&&$7>=RL[a]*0.999); inx=($8<=RH[z]*1.001&&$8>=RL[z]*0.999)
 st=(af>0.1||zf>0.1)?"excluded":"kept"
 print st,$0,sprintf("%.3f",exp(fa)),sprintf("%.3f",exp(fz)),ine,inx,D_[z]}
