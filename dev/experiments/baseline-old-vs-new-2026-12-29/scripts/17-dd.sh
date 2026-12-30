#!/bin/sh
# 17: maximum drawdown and its dates per seed for A, B, C (daily equity), plus summary statistics from actual.sexp.
. "$(dirname "$0")/bon-env.sh"
for a in A B C; do for k in 0 1 2 3 4; do $G -F'\t' -v r=$a-k$k 'BEGIN{print "date,nav"} $1==r{print $2","$3}' $W/$a/nav.tsv > $W/eq.csv; $G -v TAG=$a-k$k -v MIN=0.20 -f $S/ht/dd.awk $W/eq.csv; done; done
rm -f $W/eq.csv
for a in A B C; do for k in 0 1 2 3 4; do f=$(stem $a $k)-actual.sexp; printf '%s-k%s ' $a $k; tr '\n' ' ' < $f | tr -s ' ' | sed 's/[()]/ /g' | tr -s ' ' | cut -c1-900; echo; done; done
