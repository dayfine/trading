# 03: each position's contribution to ln(end NAV / start cash), exactly additive.
# In: daily.tsv, posday.tsv, pos.tsv. Out: run sym entry exit c w ret trigger qty cost pnl div stop score pid volr
BEGIN{FS=OFS="\t"}
ARGIND==1{ r=$1;d=$2; ret=$3/$11-1; k=(ret!=0)?log(1+ret)/ret:1; L[r,d]=k/$11; P[r,d]=$11; tot[r]+=log(1+ret); int_[r]+=$9*k/$11; res[r]+=$10*k/$11; next}
ARGIND==2{ id=$1 SUBSEP $2 SUBSEP $3; C[id]+=($6+$7)*L[$1,$4]; T[id]+=$6+$7; if($4==$3||!(id in F))F[id]=$4; next}
$1!~ARM{next}
{ id=$1 SUBSEP $2 SUBSEP $3; r=$1; pv=P[r,F[id]]; cost=$5*$6; print r,$2,$3,$4,sprintf("%.6f",C[id]),sprintf("%.5f",pv>0?cost/pv:0),($4=="OPEN")?sprintf("%.2f",100*T[id]/cost):$11,$10,$5,cost,$8,$9,$12,$13,$14,$15; sum[r]+=C[id]; n[r]++ }
END{for(r in tot) printf "%s n %d ln_end %.4f positions %.4f interest %.4f other %.4f check %.6f\n",r,n[r],tot[r],sum[r],int_[r],res[r],tot[r]-sum[r]-int_[r]-res[r] > "/dev/stderr"}
