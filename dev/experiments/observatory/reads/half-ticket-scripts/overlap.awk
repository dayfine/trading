# Is it the same book? Average share of NAV in names the other arm (same seed) also held that day, and in names it did not.
# Inputs: daily.tsv, posday.tsv, posday.tsv
BEGIN{FS="\t"}
ARGIND==1{nv[$1,$2]=$3; nd[$1]++; next}
$5<=0{next}
ARGIND==2{h[$1,$2,$4]=1; next}
{r=$1; k=substr(r,length(r),1); o=(r~/^S/?"half-ticket-k":"S-k") k; x=$5/nv[r,$4]; if((o,$2,$4) in h)s[r]+=x; else u[r]+=x}
END{for(z=1;z<=2;z++){A=(z==1?"half-ticket":"S"); O=(z==1?"S":"half-ticket"); p="";q="";t=""; for(k=0;k<5;k++){r=A "-k" k; p=p sprintf(" %.3f",s[r]/nd[r]); q=q sprintf(" %.3f",u[r]/nd[r]); t=t sprintf(" %.3f",s[r]/(s[r]+u[r]))}
  printf "%s, average share of NAV in names %s also held that day:%s | in names it did not:%s | shared part of the invested capital:%s\n",A,O,p,q,t}}
