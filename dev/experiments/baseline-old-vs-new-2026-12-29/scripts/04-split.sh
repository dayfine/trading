#!/bin/sh
# 04: per pair and seed, the log gap split into shared / shifted / only-one-side trades, interest and costs.
. "$(dirname "$0")/bon-env.sh"
mkdir -p $W/join
pair() { x=$1; y=$2; j=$W/join/$x-$y.tsv
  $G -f $S/04-join.awk $W/$x/contrib.tsv $W/$y/contrib.tsv | sort -t"$(printf '\t')" -k1,1 -k3,3 -k4,4 -k5,5 > $j
  echo "== $x -> $y"
  for k in 0 1 2 3 4; do
    gx=$(sed -n "s/^$x-k$k n \([0-9]*\) ln_end \([0-9.]*\) positions \([0-9.]*\) interest \([0-9.]*\) other \([-0-9.]*\).*/\2 \4 \5/p" $W/$x/contribchk.txt)
    gy=$(sed -n "s/^$y-k$k n \([0-9]*\) ln_end \([0-9.]*\) positions \([0-9.]*\) interest \([0-9.]*\) other \([-0-9.]*\).*/\2 \4 \5/p" $W/$y/contribchk.txt)
    $G -F'\t' -v k=$k -v gx="$gx" -v gy="$gy" '$1==k{n[$2]++; d[$2]+=$10; if($2=="shared"&&($11-$12<0?$12-$11:$11-$12)<0.01&&($13-$14<0?$14-$13:$13-$14)<1)same++; if($2=="Xonly"&&$13>=100)bx++; if($2=="Yonly"&&$14>=100)by++}
      END{split(gx,a," ");split(gy,b," "); D=b[1]-a[1]; printf "k%d gap %+.3f = shared %+.3f (n %d) shifted %+.3f (n %d) | only old %+.3f (n %d, doublers %d) only new %+.3f (n %d, doublers %d) | interest %+.3f costs %+.3f | check %+.4f\n",k,D,d["shared"],n["shared"],d["shifted"],n["shifted"],d["Xonly"],n["Xonly"],bx,d["Yonly"],n["Yonly"],by,b[2]-a[2],b[3]-a[3],D-d["shared"]-d["shifted"]-d["Xonly"]-d["Yonly"]-(b[2]-a[2])-(b[3]-a[3])}' $j
  done; }
pair A B; pair B C; pair A C
pair F1M P100k; pair P100k U13; pair U13 SA; pair F1M A; pair SA M40; pair M40 B; pair M40 LRR; pair LRR LRL; pair LRL C
