# shorts.slope.tsv (sorted by sym) + the 4/8/12-week short return on adjusted closes and on raw closes, same dates as the lifecycle columns.
# out: the 12 input columns, then adj_4w raw_4w adj_8w raw_8w adj_12w raw_12w (fractions, positive = the short gained; NA = no bar)
BEGIN{FS=OFS="\t"}
function at(i,w, t,z){t=jd(D_[i])+7*w;z=i;while(z<N&&jd(D_[z+1])<=t)z++;return t-jd(D_[z])>10?0:z}
{ if($1!=cs){load($1);cs=$1} i=find($2); if(!i||jd($2)-jd(D_[i])>10||C[i]<=0||RC[i]<=0)next
 o=$0;for(h=6;h<=8;h++){z=at(i,(h-5)*4);if(!z||C[z]<=0||RC[z]<=0)o=o OFS "NA" OFS "NA";else o=o OFS sprintf("%.5f",1-C[z]/C[i]) OFS sprintf("%.5f",1-RC[z]/RC[i])}print o}
