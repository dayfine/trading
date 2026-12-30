#!/bin/sh
# 39: how much of the A-C gap in a period is one name? Log points a name earned inside a window = sum over days of
# (day's gain / NAV before) x ln(1+R)/R, R = the arm's return that day (the same exact split as contrib.tsv, cut at the window's dates).
. "$(dirname "$0")/bon-env.sh"
w() { # arm sym from to
  $G -F'\t' -v a=$1 -v s=$2 -v f=$3 -v t=$4 '
    FILENAME~/nav.tsv/ { split($1,q,"-k"); nav[q[2],$2]=$3; prev[q[2],$2]=$4; next }
    $2==s && $4>=f && $4<=t { split($1,q,"-k"); k=q[2]; p=prev[k,$4]; if(p<=0)next; R=nav[k,$4]/p-1; g=(R==0)?1:log(1+R)/R; c[k]+=($6+$7)/p*g }
    END { printf "%-4s %-6s %s..%s",a,s,f,t; m=0; for(k=0;k<5;k++){printf " %+.3f",c[k]; m+=c[k]/5} printf " | mean %+.3f\n",m }' $W/$1/nav.tsv $W/$1/posday.tsv; }
w A ADMA 2023-01-01 2026-12-31; w A ADMA 2024-01-01 2026-12-31; w A ADMA 2023-01-01 2023-12-31
w C VTIQ 2020-01-01 2021-12-31; w C LQDT 2020-01-01 2021-12-31; w A APPS 2020-01-01 2021-12-31; w A MSTR 2020-01-01 2021-12-31
w C TRGT 2009-01-01 2009-12-31; w C TRGT 2010-01-01 2010-12-31; w A FOSL 2010-01-01 2010-12-31; w C FOSL 2010-01-01 2010-12-31; w A SK 2010-01-01 2010-12-31; w A CPE 2010-01-01 2010-12-31
w A LAD 2012-01-01 2013-12-31; w C LAD 2012-01-01 2013-12-31
echo "period log return, mean of five seeds (A, C) from the NAV files"
for a in A C; do $G -F'\t' -v a=$a '{split($1,q,"-k"); k=q[2]; y=substr($2,1,4); p=(y<=2002)?"2000-02":(y<=2007)?"2003-07":(y<=2009)?"2008-09":(y<=2013)?"2010-13":(y<=2017)?"2014-17":(y<=2019)?"2018-19":(y<=2021)?"2020-21":(y<=2023)?"2022-23":"2024-26"; if($4>0) s[p,k]+=log($3/$4); P[p]=1} END{n=asorti(P,o); for(i=1;i<=n;i++){printf "%s %s",a,o[i]; m=0; for(k=0;k<5;k++){printf " %+.3f",s[o[i],k]; m+=s[o[i],k]/5} printf " | mean %+.3f\n",m}}' $W/$a/nav.tsv; done
