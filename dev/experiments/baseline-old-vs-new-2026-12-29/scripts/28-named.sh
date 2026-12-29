#!/bin/sh
# 28: named examples against the governing yearly list of each version, and against v13's deeper top-4000 list.
. "$(dirname "$0")/bon-env.sh"
T=${REPO:-$(git rev-parse --show-toplevel)}/trading/test_data/backtest_scenarios/pit-v13/composition
while read -r s y; do
 $G -F'\t' -v s="$s" -v y="$y" '$2==y{l[$1]=$5;n[$1]=$4} $3==s&&$2==y{o=o sprintf(" %s rank %d",$1,$4);v[$1]=$5} END{printf "%s %s:%s\n",s,y,(o==""?" on neither list":o);for(k in v)printf "     %s: name %.2fM, smallest on list %.2fM\n",k,v[k]/1e6,l[k]/1e6; printf "     smallest v12 %.2fM of %d, v13 %.2fM of %d\n",l["v12"]/1e6,n["v12"],l["v13"]/1e6,n["v13"]}' $W/listadv.tsv
 $G -F'\t' -v s="$s" -v y="$y" '$1==s&&$2==y "-05-31"{printf "     computed here: true %.2fM stored %.2fM a day\n",$6/1e6,$7/1e6}' $W/unl/f.tsv
 f=$T/top-4000-$y.sexp; [ -f "$f" ] && tr '\n' ' ' < "$f" | $G -v RS='\\(symbol ' -v s="$s" 'NR>1{x=$1;gsub(/[)"]/,"",x);if(x==s){match($0,/avg_dollar_volume [0-9.eE+-]+/);printf "     v13 top-4000 rank %d, %.2fM\n",NR-1,substr($0,RSTART+18,RLENGTH-18)/1e6}}'
done <<'Q'
HURN 2005
IPHI 2014
MOV 2011
ENB 2003
HCI 2012
NJDCY 2016
HMSY 2007
TRGT 2009
VTIQ 2019
LQDT 2020
OGZPY 2004
HOV 2019
ADMA 2023
CLS 2023
CLS 2022
Q
