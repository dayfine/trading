#!/bin/sh
# usage: screen.sh <inputs dir> <bars dir> <work dir>   (inputs: k0..k4 -trades.csv and -trade_audit.sexp). Set OUT to write tables elsewhere.
# Read-only. The audit parser, bar loader and within-group regression are taken from ../volume-rule-screen-2026-12-26/why.sh.
set -eu
IN=$1; BARS=$2; W=$3; H=$(cd "$(dirname "$0")" && pwd); OUT=${OUT:-$H/summary}; Y=$H/../volume-rule-screen-2026-12-26/why.sh; END_=2026-06-26
T=$(printf '\t'); export LC_ALL=C; mkdir -p "$OUT" "$W"
part() { sed -n "/^cat >\"\$W\/$1\"/,/^EOF\$/p" "$Y" | sed '1d;$d'; }
part parse.pl >"$W/parse.pl"; part fe.pl >"$W/fe.pl"
cat >"$W/dist.pl" <<'EOF'
# appended to the bar loader of why.sh. stdin: friday symbol sample [pnl fill_date], sorted by symbol
# out: 1 friday 2 symbol 3 sample 4 pnl(trades) 5 distance 6 sd52 7 ride 8 return after 182 days 9 doubler 10 rise of the average over 26 weeks 11 fill date(trades)
sub doubler{ my ($i)=@_; return "NA" if $J[$i]+364>$ej; for my $q($WI[$i]+1..$WI[$i]+52){ last if $q>$#Wj||$We[$q]>=$NB[$i]; return 1 if $Wa[$q]>=2*$A[$i] } return 0 }
my $ps=""; while(<STDIN>){ chomp; my ($d,$s,$g,$p,$e)=split /\t/; $p//="NA"; $e//="NA"; if($s ne $ps){load($s);$ps=$s} my $i=find(jd($d),\@J); if($i<0){ out($d,$s,$g,$p,("NA")x6,$e); next }
  my $w=$WI[$i]; my $f=$WI[$PB[$i]]; if($w-$f<30){ out($d,$s,$g,$p,("NA")x6,$e); next }
  my $r="NA"; if($w-$f>=55){ my $m=wma($w-26); $r=100*(wma($w)/$m-1) if $m>0 }
  out($d,$s,$g,$p,ext($w),sd52($w),ride($i),fwd($i,182),doubler($i),$r,$e) }
EOF
{ part scan.pl | sed '/^if(\$mode eq "list")/,$d'; cat "$W/dist.pl"; } >"$W/dist_scan.pl"
JD='function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}'
perl "$W/parse.pl" <"$IN/k0-trade_audit.sexp" | sort -t"$T" -k2,2 -k1,1 >"$W/rows.tsv"
# first row of each episode, buyable (1) and refused (0) names apart
for b in 1 0; do awk -F"$T" -v OFS="$T" -v b=$b "$JD"'{g=$12!~/No_structural_stop/}g==b{j=jd($1);if($2!=p||j-y>56)print $1,$2,b;p=$2;y=j}' "$W/rows.tsv"; done >"$W/list_rows.tsv"
sort -t"$T" -k2,2 -k1,1 "$W/list_rows.tsv" | perl "$W/dist_scan.pl" base "$BARS" $END_ >"$W/list.tsv"
# trades: measured at the Friday the order was placed, joined by position_id; a missing placement stops the script
for k in 0 1 2 3 4; do tr -s " \n" "  " <"$IN/k$k-trade_audit.sexp" | grep -oE "\((position_id|placement_date) [^)]*\)" | tr -d "()" | awk '$1=="position_id"{p=$2}$1=="placement_date"&&p!=""{print p","$2;p=""}' >"$W/placed$k.csv"
  awk -F, -v OFS="$T" -v k=$k 'NR==FNR{d[$1]=$2;next}FNR>1&&tolower($2)=="long"{if(!($20 in d)){print "no placement: " $20 >"/dev/stderr";exit 1}print d[$20],$1,"T" k,$10,$3}' "$W/placed$k.csv" "$IN/k$k-trades.csv"; done >"$W/trade_rows.tsv"
sort -t"$T" -k2,2 -k1,1 "$W/trade_rows.tsv" | perl "$W/dist_scan.pl" base "$BARS" $END_ >"$W/trades.tsv"
dist() { sort -n | awk '{v[NR]=$1;s+=$1;p+=$1>0;t[NR]=s}END{if(NR)printf "%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.0f\t%s\n",NR,s/NR,v[int(NR*.5)+1],v[int(NR*.1)+1],v[int(NR*.25)+1],v[int(NR*.75)+1],v[int(NR*.9)+1],100*p/NR,(NR>5?sprintf("%.2f",t[NR-5]/(NR-5)):"NA");else print "0"}'; }
G='function g(x){return x<15?1:x<20?2:3} function b(x){return x<10?1:x<15?2:x<20?3:x<30?4:x<50?5:6} function h(){return substr($1,1,4)<2013?1:2} function q(){return substr($1,1,4)"-"sprintf("%02d",3*int((substr($1,6,2)-1)/3)+1)"-01"}'
# listings. group: 1 near, 2 between, 3 far; band: under 10, 10-15, 15-20, 20-30, 30-50, 50 and more. half 0 = both
{ printf 'sample\toutcome\tsplit\thalf\tgroup\tn\tmean\tmedian\tp10\tp25\tp75\tp90\tpct_up\tmean_without_top5\n'
  for s in 1 0; do for y in 7:ride 8:26_weeks; do for z in g:group b:band; do for hf in 0 1 2; do for x in 1 2 3 4 5 6; do [ $z = g:group ] && [ $x -gt 3 ] && continue
    printf '%s\t%s\t%s\t%s\t%s\t' $s "${y#*:}" "${z#*:}" $hf $x; awk -F"$T" -v s=$s -v y=${y%:*} -v hf=$hf -v x=$x "$G"'$3==s&&$5!="NA"&&$7!="NA"&&$y!="NA"&&(!hf||h()==hf)&&'${z%:*}'($5)==x{print $y}' "$W/list.tsv" | dist; done; done; done; done; done; } >"$OUT/groups.tsv"
{ printf 'sample\tsplit\thalf\tgroup\tn\tdoublers\tdoubler_pct\n'; for s in 1 0; do for z in g:group b:band; do for hf in 0 1 2; do for x in 1 2 3 4 5 6; do [ $z = g:group ] && [ $x -gt 3 ] && continue
  printf '%s\t%s\t%s\t%s\t' $s "${z#*:}" $hf $x; awk -F"$T" -v s=$s -v hf=$hf -v x=$x "$G"'$3==s&&$5!="NA"&&$7!="NA"&&$9!="NA"&&(!hf||h()==hf)&&'${z%:*}'($5)==x{n++;d+=$9}END{printf "%d\t%d\t%.2f\n",n,d,n?100*d/n:0}' "$W/list.tsv"; done; done; done; done; } >"$OUT/doublers.tsv"
# gap near minus far, same quarter. controls 1 = log prior-year weekly volatility. ma: all, slow (average up under 5 % in 26 weeks), fast
{ printf 'sample\toutcome\tma\thalf\tcontrols\tclip\trows\tquarters\tdiff_pp\tse_quarter\tloyo_min\tloyo_max\tvol_coef\tvol_se\n'
  for s in 1 0; do for y in 7:ride 8:26_weeks 9:doubler; do for m in all slow fast; do for hf in 0 1 2; do for k in 0 1; do for c in 0 60; do [ $y = 9:doubler ] && [ $c = 60 ] && continue
    printf '%s\t%s\t%s\t%s\t%s\t%s\t' $s "${y#*:}" $m $hf $k $c
    awk -F"$T" -v OFS="$T" -v s=$s -v y=${y%:*} -v m=$m -v hf=$hf -v k=$k "$G"'$3==s&&$5!="NA"&&$7!="NA"&&$y!="NA"&&$6!="NA"&&$6>.2&&(!hf||h()==hf)&&g($5)!=2&&(m=="all"||($10!="NA"&&(m=="slow")==($10<5))){x=g($5)==1;v=y==9?100*$9:$y;if(k)print q(),v,x,log($6);else print q(),v,x}' "$W/list.tsv" | perl "$W/fe.pl" $c; done; done; done; done; done; done; } >"$OUT/gap.tsv"
{ printf 'seed\tn_near\tmean_near\tn_between\tmean_between\tn_far\tmean_far\tdiff_near_far\n'; awk -F"$T" "$G"'$5!="NA"{x=g($5);n[$3,x]++;s[$3,x]+=$4}END{for(k=0;k<5;k++){t="T" k;printf "%d",k;for(x=1;x<=3;x++)printf "\t%d\t%.2f",n[t,x],s[t,x]/n[t,x];printf "\t%.2f\n",s[t,1]/n[t,1]-s[t,3]/n[t,3]}}' "$W/trades.tsv"; } >"$OUT/trades_by_seed.tsv"
{ printf 'split\tgroup\tn\tmean\tmedian\tp10\tp25\tp75\tp90\tpct_up\tmean_without_top5\n'; for z in g:group b:band; do for x in 1 2 3 4 5 6; do [ $z = g:group ] && [ $x -gt 3 ] && continue
  printf '%s\t%s\t' "${z#*:}" $x; awk -F"$T" -v x=$x "$G"'$5!="NA"&&'${z%:*}'($5)==x&&!s[$11,$2]++{print $4}' "$W/trades.tsv" | dist; done; done; } >"$OUT/trades_unique.tsv"
awk -F"$T" '{k=$3~/^T/?"trades":$3?"buyable":"refused";n[k]++;if($5=="NA")b[k]++;else{if($6=="NA")v[k]++;if($7=="NA")r[k]++;if($7!="NA"&&$8=="NA")f[k]++}}END{print "sample\trows\tno_distance\tno_volatility\tno_ride_yet\tride_but_no_26_weeks";for(k in n)printf "%s\t%d\t%d\t%d\t%d\t%d\n",k,n[k],b[k],v[k],r[k],f[k]}' "$W/list.tsv" "$W/trades.tsv" | { IFS= read -r l; printf '%s\n' "$l"; sort; } >"$OUT/coverage.tsv"
# exploratory, added after the outcomes above were seen: how much rests on single trades, and how often a listed doubler becomes a doubled trade
{ printf 'seed\tdiff\tdiff_without_best_far\tdiff_without_best_of_each\tdiff_capped_60\n'; for k in 0 1 2 3 4; do awk -F"$T" -v k=$k "$G"'$3=="T" k&&$5!="NA"&&g($5)!=2{x=g($5);c=$4>60?60:$4;n[x]++;s[x]+=$4;t[x]+=c;if(!(x in m)||$4>m[x])m[x]=$4}END{a=s[1]/n[1];f=(s[3]-m[3])/(n[3]-1);printf "%d\t%.2f\t%.2f\t%.2f\t%.2f\n",k,a-s[3]/n[3],a-f,(s[1]-m[1])/(n[1]-1)-f,t[1]/n[1]-t[3]/n[3]}' "$W/trades.tsv"; done; } >"$OUT/trades_robust.tsv"
{ printf 'clip\tcontrols\trows\tquarters\tdiff_pp\tse_quarter\tloyo_min\tloyo_max\tvol_coef\tvol_se\n'; for c in 0 60; do for k in 0 1; do printf '%s\t%s\t' $c $k; awk -F"$T" -v OFS="$T" -v k=$k "$G"'$5!="NA"&&$6!="NA"&&$6>.2&&g($5)!=2&&!s[$11,$2]++{x=g($5)==1;if(k)print q(),$4,x,log($6);else print q(),$4,x}' "$W/trades.tsv" | perl "$W/fe.pl" $c; done; done; } >"$OUT/trades_gap.tsv"
{ printf 'sample\tgroup\tn\tup_50\tup_50_pct\tup_100\tup_100_pct\tmedian_vol\n'; for x in 1 2 3; do
  awk -F"$T" -v x=$x "$G"'$3==1&&$5!="NA"&&$7!="NA"&&g($5)==x{print $6,$7}' "$W/list.tsv" | sort -n | awk -v x=$x '{v[NR]=$1;a+=$2>=50;b+=$2>=100}END{printf "buyable_ride\t%d\t%d\t%d\t%.1f\t%d\t%.1f\t%.1f\n",x,NR,a,100*a/NR,b,100*b/NR,v[int(NR/2)+1]}'
  awk -F"$T" -v x=$x "$G"'$5!="NA"&&g($5)==x&&!s[$11,$2]++{print $6,$4}' "$W/trades.tsv" | sort -n | awk -v x=$x '{v[NR]=$1;a+=$2>=50;b+=$2>=100}END{printf "trades_unique\t%d\t%d\t%d\t%.1f\t%d\t%.1f\t%.1f\n",x,NR,a,100*a/NR,b,100*b/NR,v[int(NR/2)+1]}'; done; } | { IFS= read -r l; printf '%s\n' "$l"; sort; } >"$OUT/tail.tsv"
# asked for in review: on the unique trades with a year of outcome, did the stock double, and what did the simple exit and our exit keep of it
{ printf 'group\ttrades\tstock_doubled\tdoubled_pct\tride_up_100\tours_up_100\tdoubled_but_we_lost\tmean_ride\tmean_ours\n'; awk -F"$T" "$G"'$5!="NA"&&$7!="NA"&&$9!="NA"&&!s[$11,$2]++{x=g($5);n[x]++;d[x]+=$9;r[x]+=$7>=100;o[x]+=$4>=100;l[x]+=$9&&$4<0;mr[x]+=$7;mo[x]+=$4}END{for(x=1;x<=3;x++)printf "%d\t%d\t%d\t%.1f\t%d\t%d\t%d\t%.1f\t%.1f\n",x,n[x],d[x],100*d[x]/n[x],r[x],o[x],l[x],mr[x]/n[x],mo[x]/n[x]}' "$W/trades.tsv"; } >"$OUT/trade_doublers.tsv"
