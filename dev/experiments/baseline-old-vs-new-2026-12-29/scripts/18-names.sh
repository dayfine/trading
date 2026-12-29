#!/bin/sh
# 18: raw close and 60-calendar-day mean true dollar volume at the decision Friday of every position of A, B, C (local bar store; the
# same price and volume rule as lru-51: volume is restated for later splits in the store, so it is divided by the later split factors
# unless the file is unadjusted). Out: work/feat.tsv  sym decision first_bar last_bar close true_dollars bars days_listed
. "$(dirname "$0")/bon-env.sh"
bar() { echo "$DATA/$(printf '%s' "$1" | cut -c1)/$(printf '%s' "$1" | awk '{print substr($0,length($0),1)}')/$1/data.csv"; }
$G -F'\t' '$1=="A"||$1=="B"||$1=="C"||$1=="LRL"||$1=="LRR"||$1=="P100k"{print $4"\t"$12}' $W/dec.tsv | sort -u > $W/f-in.tsv
cut -f1 $W/f-in.tsv | sort -u > $W/f-sym.txt; wc -l $W/f-in.tsv $W/f-sym.txt
: > $W/feat.tsv
while read -r s; do f=$(bar "$s"); [ -f "$f" ] || { echo "nofile $s"; continue; }; sp="$(dirname "$f")/splits.csv"; [ -f "$sp" ] || sp=/dev/null
 ds=$($G -F'\t' -v s="$s" '$1==s{printf "%s ",$2}' $W/f-in.tsv)
 $G -F, -v s="$s" -v ds="$ds" -v SP="$sp" 'function jd(a, y,m,dd,t){split(a,t,"-");y=t[1];m=t[2];dd=t[3];if(m<3){y--;m+=12}return int(365.25*y)+int(30.6001*(m+1))+dd}
  BEGIN{while((getline l<SP)>0){n=split(l,q,",");if(q[1]~/^[12][0-9][0-9][0-9]-/){m=split(q[2],r,"/");if(m<2)m=split(q[2],r,":");x=(m==2&&r[2]>0)?r[1]/r[2]:q[2];if(x>0){ns++;sd[ns]=q[1];sr[ns]=x}}} nd=split(ds,D," ")}
  FNR>1{if(first=="")first=$1;b[++nb]=$1;v[nb]=$5*$7;cl[nb]=$5;ad[nb]=$6}
  END{for(z=1;z<=nd;z++){d=D[z];J=jd(d);hi=0;for(i=1;i<=nb;i++)if(b[i]<=d)hi=i;else break;if(hi==0){printf "%s\t%s\t%s\t-\t-\t-\t0\t0\n",s,d,first;continue} f=1;for(i=1;i<=ns;i++)if(sd[i]>d)f*=sr[i];if(cl[hi]>0&&ad[hi]/cl[hi]>.9999999&&ad[hi]/cl[hi]<1.0000001)f=1;t=0;k=0;for(i=hi;i>0&&J-jd(b[i])<=60;i--){t+=v[i];k++}
   printf "%s\t%s\t%s\t%s\t%.4f\t%.0f\t%d\t%d\n",s,d,first,b[hi],cl[hi],(k?t/k/f:0),k,J-jd(first)}}' "$f" >> $W/feat.tsv; done < $W/f-sym.txt
wc -l $W/feat.tsv
