# 09: one line per distinct one-sided trade with the per-seed reason.  In: work/why/X-Y.tsv.  MINA = smallest |mean of five| printed.
BEGIN{FS="\t"}
{ k=$1; q=""; base=$2 SUBSEP $3; for(i=1;i<=m[base];i++) if(absd(E[base,i],$5)<=10) q=i
  if(q==""){ q=++m[base]; E[base,q]=$5; order[++no]=base SUBSEP q }
  id=base SUBSEP q; S[id]+=$7; r=$13; sub(/SKIP:Insufficient_cash/,"CASH",r); sub(/SKIP:No_structural_stop/,"NOSTOP",r); sub(/SKIP:Adv_participation_cap/,"CAP",r); sub(/SKIP:/,"",r); sub(/NOTLISTED/,"UNLISTED",r)
  R[id,k]=r; D[id]=$4; X[id]=$6; ret[id]=$9; w[id]=sprintf("%.1f",100*$8); sc[id]=$11; rk[id]=$12; nr[id]=nr[id] " " k ":" $14; n[id]++; c[id,k]=$7 }
function dn(s,  y,m_,d){y=substr(s,1,4)+0;m_=substr(s,6,2)+0;d=substr(s,9,2)+0;if(m_<3){y--;m_+=12};return 365*y+int(y/4)-int(y/100)+int(y/400)+int((153*(m_-3)+2)/5)+d}
function absd(a,b, x){x=dn(a)-dn(b);return x<0?-x:x}
END{ for(i=1;i<=no;i++){ id=order[i]; a=S[id]/5; if((a<0?-a:a)<MINA)continue; split(id,z,SUBSEP); s=""; for(k=0;k<5;k++)s=s " " (((id,k) in R)?R[id,k]:"=")
  printf "%+.4f %s %-9s dec %s fill %s exit %s n%d ret %+.0f w %s sc %s rank %s |%s | near%s\n",a,z[1],z[2],D[id],E[z[1],z[2],z[3]],X[id],n[id],ret[id],w[id],sc[id],rk[id],s,(NEAR?nr[id]:"") } }
