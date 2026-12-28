# per-position log contribution, exactly additive to ln(NAV_end/NAV_0)
BEGIN{FS=OFS="\t"}
ARGIND==1{ r=$1;d=$2; ret=$3/$11-1; k=(ret!=0)?log(1+ret)/ret:1; L[r,d]=k/$11; tot[r]+=log(1+ret); int_[r]+=$9*k/$11; res[r]+=$10*k/$11; next}
ARGIND==2{ id=$1 SUBSEP $2 SUBSEP $3; x=($6+$7)*L[$1,$4]; C[id]+=x; ys=id SUBSEP substr($4,1,4); next}
ARGIND==3{ id=$1 SUBSEP $2 SUBSEP $3; print $1,$2,$3,$4,sprintf("%.6f",C[id]),$11,$10,$9,$6 > "contrib.tsv"; sum[$1]+=C[id]; next}
END{for(r in tot) printf "%s ln_end %.4f positions %.4f interest %.4f commission %.4f check %.5f\n",r,tot[r],sum[r],int_[r],res[r],tot[r]-sum[r]-int_[r]-res[r] > "/dev/stderr"}
