# 05: one line per distinct one-sided (or shifted / unequal shared) trade of a pair, over the five seeds.
# In: join tsv. Vars: N (how many per side), MINA (smallest mean-of-five to print)
BEGIN{FS="\t"}
function key(){ return $2 "\t" $3 "\t" (($4!="-")?$4:$5) }
{ k=$1; e=($4!="-")?$4:$5; q=""
  # merge the same trade seen a day or so apart in different seeds
  base=$2 SUBSEP $3; for(i=1;i<=m[base];i++) if(absd(E[base,i],e)<=10) q=i
  if(q==""){ q=++m[base]; E[base,q]=e; order[++no]=base SUBSEP q }
  id=base SUBSEP q; D[id,k]+=$10; S[id]+=$10; has[id,k]=1; if($2=="Xonly"){r[id]=r[id] " " $13; w[id]=w[id] " " sprintf("%.1f",100*$11); t[id]=$15; xd[id]=$6} else if($2=="Yonly"){r[id]=r[id] " " $14; w[id]=w[id] " " sprintf("%.1f",100*$12); t[id]=$16; xd[id]=$7} else {r[id]=r[id] " " $13 "/" $14; w[id]=w[id] " " sprintf("%.1f/%.1f",100*$11,100*$12); t[id]=$15 "/" $16; xd[id]=$6 "/" $7} }
function dn(s,  y,m_,d){y=substr(s,1,4)+0;m_=substr(s,6,2)+0;d=substr(s,9,2)+0;if(m_<3){y--;m_+=12};return 365*y+int(y/4)-int(y/100)+int(y/400)+int((153*(m_-3)+2)/5)+d}
function absd(a,b, x){x=dn(a)-dn(b);return x<0?-x:x}
END{ for(i=1;i<=no;i++){ id=order[i]; split(id,z,SUBSEP); nk=0; s=""; for(k=0;k<5;k++){ if((id,k) in has){nk++; s=s sprintf(" %+.3f",D[id,k])} else s=s "      ." } a=S[id]/5; if((a<0?-a:a)<MINA)continue
   split(r[id],rr," "); split(w[id],ww," "); printf "%+.4f\t%s\t%s\t%s\t%s\t%s\tret %s\tw%% %s\t%s\texit %s\n",a,z[1],z[2],E[z[1],z[2],z[3]],nk,s,rr[1],ww[1],t[id],xd[id] } }
