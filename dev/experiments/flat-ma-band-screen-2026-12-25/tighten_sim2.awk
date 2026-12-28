# tighten_sim.awk with the columns the robustness tables need, plus a sixth trigger: "late" = the existing deceleration
# signal (stage2_late.ml, decel 0.5) or slope <= 0.5. Same stop: 0.99 x low since the running peak close.
# in:  trades.tsv (sym k pid entry exit pnl% entry_px exit_px trigger), sorted by sym. -v INCL=1 keeps the "price basis
#      mismatch" rows and takes their entry basis from the pnl column.
# out: T k pid sym entry exit r% actual% slope_at_entry peak_gain%_to_arming open_gain%_at_arming bars_to_arming bars_freed trigger cut|same stop/entry exit/entry arming_date
BEGIN{FS=OFS="\t";NT=split("0.5 0.75 1.0 1.5 2.0 late",TT," ")}
{ if($1!=cs){load($1);cs=$1} a=find($4);z=find($5); if(!a||D_[a]!=$4||!z||WI[a]<40){bad++;next}
 fa=log($7/RC[a]);fz=log($8/RC[z]);if(fa<0)fa=-fa;if(fz<0)fz=-fz; mm=(fa>0.1||fz>0.1)
 if(mm&&!INCL){basis++;next}
 if(!mm){E=C[a]*($7/RC[a]);X=C[z]*($8/RC[z]);act=X/E-1}
 else {X=($8<=RH[z]*1.001&&$8>=RL[z]*0.999)?C[z]*($8/RC[z]):C[z];act=$6/100;E=X/(1+act)}
 k0=WI[a];se=(ma(k0,a)-ma(k0-4,a))/ma(k0-4,a)*100
 for(q=1;q<=NT;q++){st[q]=0;S[q]=0;TI[q]=0;R[q]=act;XD[q]=z;PK[q]=0;OP[q]=0}
 for(i=a;i<=z;i++){lo=RL[i]*C[i]/RC[i];if(i==a){ex=lo;pk=C[i]}else{if(C[i]>pk){pk=C[i];ex=1e18}if(lo<ex)ex=lo}if(ex>1e17)ex=lo
  sl="";late=0
  if(i>a&&i<z){k=WI[i];m0=ma(k,i);m4=ma(k-4,i);sl=(m0-m4)/m4*100;m3=ma(k-3,i);m7=ma(k-7,i);if(m3>0&&m7>0){os=(m3-m7)/m7;ns=(m0-m3)/m3;late=(os>0&&ns<os*0.5)}}
  for(q=1;q<=NT;q++){ if(st[q]==2)continue
   if(st[q]==1){if(lo<=S[q]){op=RO[i]*C[i]/RC[i];px=(op<S[q]?op:S[q]);R[q]=px/E-1;XD[q]=i;st[q]=2}}
   else if(sl!=""&&(TT[q]=="late"?(late||sl<=0.5):(sl<=TT[q]+0))){st[q]=1;S[q]=ex*0.99;TI[q]=i;PK[q]=pk/E-1;OP[q]=C[i]/E-1}}}
 for(q=1;q<=NT;q++)if(st[q]>0)print TT[q],$2,$3,$1,$4,$5,R[q]*100,act*100,se,PK[q]*100,OP[q]*100,TI[q]-a,z-XD[q],$9,(st[q]==2?"cut":"same"),S[q]/E,X/E,D_[TI[q]]
 n++}
END{print "sim n",n,"no bars",bad+0,"price basis mismatch",basis+0 > "/dev/stderr"}
