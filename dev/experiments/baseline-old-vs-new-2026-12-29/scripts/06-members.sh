#!/bin/sh
# 06: flat membership tables for every symbol any arm held.  work/mem.tsv: list(v12|v13|live) date sym rank sector adv
# plus work/cut.tsv: list date n min_adv (smallest average dollar volume on the list).
. "$(dirname "$0")/bon-env.sh"
parse() { tr '\n' ' ' < "$1" | sed 's/((symbol /\
((symbol /g' | $G -v l="$2" -v d="$3" -v OFS='\t' '/^\(\(symbol /{s=$0; sub(/^\(\(symbol /,"",s); sub(/\).*/,"",s); gsub(/"/,"",s)
   q=""; if (match($0,/\(sector +"?[^")]*"?\)/)) {q=substr($0,RSTART,RLENGTH); sub(/^\(sector +/,"",q); sub(/\)$/,"",q); gsub(/"/,"",q)}
   v=""; if (match($0,/\(avg_dollar_volume +[^)]*\)/)) {v=substr($0,RSTART,RLENGTH); sub(/^\(avg_dollar_volume +/,"",v); sub(/\)$/,"",v)}
   n++; print l,d,s,n,q,v}'; }
: > $W/memall.tsv
for f in $PIT12/top-3000-*.sexp; do y=${f##*top-3000-}; y=${y%.sexp}; parse $f v12 $y-05-31; done >> $W/memall.tsv
for f in $PIT13/top-3000-*.sexp; do y=${f##*top-3000-}; y=${y%.sexp}; parse $f v13 $y-05-31; done | $G -F'\t' '$3!="BASFY"' >> $W/memall.tsv
for f in $LISTS/live-*.sexp; do d=${f##*live-}; d=${d%.sexp}; parse $f live $d; done >> $W/memall.tsv
$G -F'\t' -v OFS='\t' '{k=$1 FS $2; n[k]++; if($6+0>0&&(!(k in m)||$6+0<m[k]))m[k]=$6+0} END{for(k in n)print k,n[k],m[k]}' $W/memall.tsv | sort > $W/cut.tsv
cut -f3 $W/pos.tsv 2>/dev/null | sort -u > /dev/null
$G -F'\t' 'FNR==NR{split($0,a," ");s[a[1]]=1;next} ($3 in s)' $W/syms.lst $W/memall.tsv > $W/mem.tsv
echo "lists: $(cut -f1,2 $W/memall.tsv | sort -u | cut -f1 | uniq -c | tr '\n' ' ')"; wc -l $W/memall.tsv $W/mem.tsv; head -2 $W/syms.lst; head -3 $W/mem.tsv; $G -F'\t' '$1!="live"{printf "%s %s n=%d min=%.2fM; ",$1,substr($2,1,4),$3,$4/1e6} END{print ""}' $W/cut.tsv
