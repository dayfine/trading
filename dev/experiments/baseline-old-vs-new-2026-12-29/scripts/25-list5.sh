#!/bin/sh
# 25: for trades whose name was off the live list for its price, was the name under $5 on the yearly list's own date too, and since when had the live list dropped it?
. "$(dirname "$0")/bon-env.sh"
q() { s=$1; d=$2; f=$DATA/$(echo $s | cut -c1)/$(echo $s | rev | cut -c1 | rev)/$s/data.csv; y=$(echo $d | cut -c1-4); m=$(echo $d | cut -c6-7); [ "$m" -lt 6 ] && y=$((y-1)); ly=$y-05-31
  c() { $G -F, -v d=$1 '$1<=d&&$1~/^[12]/{v=$5}END{print (v<5)?"under $5":"$5 or more"}' "$f"; }
  v12=$(grep -c "(symbol \"*$s\"*)" $PIT12/top-3000-$y.sexp); last=""; for l in $(ls $LISTS | sed 's/live-//;s/.sexp//' | awk -v d=$d '$1<=d' | tail -36); do grep -q "(symbol \"*$s\"*)" $LISTS/live-$l.sexp && last=$l; done
  echo "$s decided $d: on the decision day $(c $d); on the yearly list date $ly $(c $ly); in v12's $y file: $v12 line(s); last live list holding it in the 36 months before: ${last:-none}"; }
q ADMA 2023-08-18; q BGO 2003-07-11; q CPE 2010-02-19; q SIRI 2023-07-21; q KSL 2007-07-27; q KSL 2011-08-12; q TRGT 2009-07-31; q LQDT 2020-08-28; q VTIQ 2020-03-13; q OGZPY 2004-09-17; q HOV 2019-09-27
