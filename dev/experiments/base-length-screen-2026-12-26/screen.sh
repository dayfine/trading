#!/bin/sh
# usage: screen.sh <inputs dir> <bars dir> <work dir>   (inputs: k0..k4 -trades.csv and -trade_audit.sexp). Set OUT to write tables elsewhere.
# Read-only. The audit parser, bar loader and within-group regression are taken from ../volume-rule-screen-2026-12-26/why.sh.
set -eu
IN=$1; BARS=$2; W=$3; H=$(cd "$(dirname "$0")" && pwd); OUT=${OUT:-$H/summary}; Y=$H/../volume-rule-screen-2026-12-26/why.sh; END_=2026-06-26
T=$(printf '\t'); export LC_ALL=C; mkdir -p "$OUT" "$W"
part() { sed -n "/^cat >\"\$W\/$1\"/,/^EOF\$/p" "$Y" | sed '1d;$d'; }
part parse.pl >"$W/parse.pl"; part fe.pl >"$W/fe.pl"
cat >"$W/base.pl" <<'EOF'
# appended to the bar loader of why.sh. stdin: friday symbol sample [pnl fill_date], sorted by symbol
# out: friday symbol sample pnl flat ceiling last_high sd52 above_ma ride doubler full_history
sub flat{ my ($w,$f)=@_; my $m=wma($w); return "NA" if $m<=0; my $k=0; for my $o(1..156){ my $q=$w-$o; last if $q-29<$f; my $x=wma($q)/$m; last if $x<0.9||$x>1.1; $k=$o } return $k }
sub ceiling{ my ($w,$f)=@_; my $top=0; for my $o(1..8){ return "NA" if $w-$o<$f; $top=$Wh[$w-$o] if $Wh[$w-$o]>$top } my $k=8; for my $o(9..156){ my $q=$w-$o; last if $q<$f||$Wh[$q]>$top; $k=$o } return $k }
sub lasthigh{ my ($w,$f)=@_; for my $o(9..156){ my $q=$w-$o; return $o-1 if $q-52<$f; my $m=0; for($q-52..$q-1){ $m=$Wh[$_] if $Wh[$_]>$m } return $o if $Wh[$q]>$m } return 156 }
sub doubler{ my ($i)=@_; return "NA" if $J[$i]+364>$ej; for my $q($WI[$i]+1..$WI[$i]+52){ last if $q>$#Wj||$We[$q]>=$NB[$i]; return 1 if $Wa[$q]>=2*$A[$i] } return 0 }
my $ps=""; while(<STDIN>){ chomp; my ($d,$s,$g,$p,$e)=split /\t/; $p//="NA"; if($s ne $ps){load($s);$ps=$s} my $i=find(jd($d),\@J); if($i<0){ out($d,$s,$g,$p,("NA")x7,0); next }
  my $w=$WI[$i]; my $f=$WI[$PB[$i]]; if($w-$f<30){ out($d,$s,$g,$p,("NA")x7,0); next }
  my $mx=0; for my $o(0..26){ my $q=$w-$o; last if $q-$f<30; my $k=flat($q,$f); $mx=$k if $k ne "NA"&&$k>$mx }
  out($d,$s,$g,$p,flat($w,$f),ceiling($w,$f),lasthigh($w,$f),sd52($w),ext($w),ride($i),doubler($i),$w-$f>=186?1:0,(map{ $w-$_-$f>=30?flat($w-$_,$f):"NA" }(4,26)),$mx,$e//"NA") }
EOF
{ part scan.pl | sed '/^if(\$mode eq "list")/,$d'; cat "$W/base.pl"; } >"$W/base_scan.pl"
JD='function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}'
perl "$W/parse.pl" <"$IN/k0-trade_audit.sexp" | sort -t"$T" -k2,2 -k1,1 >"$W/rows.tsv"
# first row of each episode, buyable (1) and refused (0) names apart
for b in 1 0; do awk -F"$T" -v OFS="$T" -v b=$b "$JD"'{g=$12!~/No_structural_stop/}g==b{j=jd($1);if($2!=p||j-y>56)print $1,$2,b;p=$2;y=j}' "$W/rows.tsv"; done | sort -t"$T" -k2,2 -k1,1 | perl "$W/base_scan.pl" base "$BARS" $END_ >"$W/list.tsv"
# trades: measured at the Friday the order was placed (plan: "known at the listing Friday"), joined by position_id
for k in 0 1 2 3 4; do tr -s " \n" "  " <"$IN/k$k-trade_audit.sexp" | grep -oE "\((position_id|placement_date) [^)]*\)" | tr -d "()" | awk '$1=="position_id"{p=$2}$1=="placement_date"&&p!=""{print p","$2;p=""}' >"$W/placed$k.csv"
  awk -F, -v OFS="$T" -v k=$k 'NR==FNR{d[$1]=$2;next}FNR>1&&tolower($2)=="long"{if(!($20 in d)){print "no placement: " $20 >"/dev/stderr";exit 1}print d[$20],$1,"T" k,$10,$3}' "$W/placed$k.csv" "$IN/k$k-trades.csv"; done >"$W/trade_rows.tsv"   # not piped, so a missing placement stops the script
sort -t"$T" -k2,2 -k1,1 "$W/trade_rows.tsv" | perl "$W/base_scan.pl" base "$BARS" $END_ >"$W/trades.tsv"
# columns: 1 friday 2 symbol 3 sample 4 pnl(trades) 5 flat 6 ceiling 7 last_high 8 sd52 9 above_ma 10 ride 11 doubler 12 full_history 13 flat 4 weeks earlier 14 flat 26 weeks earlier 15 longest flat run of the last 26 weeks 16 fill date(trades)
dist() { sort -n | awk '{v[NR]=$1;s+=$1;p+=$1>0;g+=$1>=50}END{if(NR)printf "%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.2f\t%.0f\t%.1f\n",NR,s/NR,v[int(NR*.5)+1],v[int(NR*.1)+1],v[int(NR*.25)+1],v[int(NR*.75)+1],v[int(NR*.9)+1],100*p/NR,100*g/NR;else print "0" }'; }
G='function g(x){return x<20?1:x<52?2:3} function h(){return substr($1,1,4)<2013?1:2} function q(){return substr($1,1,4)"-"sprintf("%02d",3*int((substr($1,6,2)-1)/3)+1)"-01"}'
{ printf 'sample\tmeasure\thalf\tgroup\tn\tmean\tmedian\tp10\tp25\tp75\tp90\tpct_up\tpct_50plus\tdoublers\tdoubler_pct\n'
  for s in 1 0; do for m in 5:flat 6:ceiling 7:last_high; do for h in 1 2; do for x in 1 2 3; do F="$G"'$3==s&&$c!="NA"&&$10!="NA"&&h()==hf&&g($c)==x'
    printf '%s\t%s\t%s\t%s\t' "$s" "${m#*:}" $h $x; awk -F"$T" -v s=$s -v c=${m%:*} -v hf=$h -v x=$x "$F"'{print $10}' "$W/list.tsv" | dist | tr '\n' '\t'
    awk -F"$T" -v s=$s -v c=${m%:*} -v hf=$h -v x=$x "$F"'{n++;d+=$11}END{printf "%d\t%.2f\n",d,n?100*d/n:0}' "$W/list.tsv"; done; done; done; done; } >"$OUT/groups.tsv"
# gap long minus short: controls 0 none, 1 volatility and distance; rows: all or full history; clip 0 or 60
{ printf 'sample\tmeasure\thalf\tcontrols\tfull_history_only\tclip\trows\tquarters\tdiff_pp\tse_quarter\tloyo_min\tloyo_max\tvol_coef\tvol_se\n'
  for s in 1 0; do for m in 5:flat 6:ceiling 7:last_high; do for h in 0 1 2; do for k in 0 1; do for f in 0 1; do for c in 0 60; do printf '%s\t%s\t%s\t%s\t%s\t%s\t' $s "${m#*:}" $h $k $f $c
    awk -F"$T" -v OFS="$T" -v s=$s -v c=${m%:*} -v hf=$h -v k=$k -v f=$f "$G"'$3==s&&$c!="NA"&&$10!="NA"&&$8!="NA"&&$8>.2&&$9!="NA"&&(!hf||h()==hf)&&(!f||$12)&&g($c)!=2{x=g($c)==3;if(k)print q(),$10,x,log($8),$9;else print q(),$10,x}' "$W/list.tsv" | perl "$W/fe.pl" $c; done; done; done; done; done; done; } >"$OUT/gap.tsv"
{ printf 'measure\tseed\tn_short\tmean_short\tn_mid\tmean_mid\tn_long\tmean_long\tdiff_long_short\n'; for m in 5:flat 6:ceiling 7:last_high; do awk -F"$T" -v c=${m%:*} -v m=${m#*:} "$G"'$3~/^T/&&$c!="NA"{x=g($c);n[$3,x]++;s[$3,x]+=$4}END{for(k=0;k<5;k++){t="T" k;printf "%s\t%d",m,k;for(x=1;x<=3;x++)printf "\t%d\t%.2f",n[t,x],n[t,x]?s[t,x]/n[t,x]:0;printf "\t%.2f\n",s[t,3]/n[t,3]-s[t,1]/n[t,1]}}' "$W/trades.tsv"; done; } >"$OUT/trades_by_seed.tsv"
{ printf 'measure\tgroup\tn\tmean\tmedian\tp10\tp25\tp75\tp90\tpct_up\tpct_50plus\n'; for m in 5:flat 6:ceiling 7:last_high; do for x in 1 2 3; do printf '%s\t%s\t' "${m#*:}" $x; awk -F"$T" -v c=${m%:*} -v x=$x "$G"'$3~/^T/&&$c!="NA"&&g($c)==x&&!s[$16,$2]++{print $4}' "$W/trades.tsv" | dist; done; done; } >"$OUT/trades_unique.tsv"
awk -F"$T" '{k=$3~/^T/?"trades":$3?"buyable":"refused";n[k]++;if($5=="NA")b[k]++;else if(!$12)c[k]++;if($5!="NA"&&$10=="NA")r[k]++}END{print "sample\trows\tno_base\tshort_history\tno_ride_yet";for(k in n)printf "%s\t%d\t%d\t%d\t%d\n",k,n[k],b[k],c[k],r[k]}' "$W/list.tsv" "$W/trades.tsv" >"$OUT/coverage.tsv"
# exploratory, added after the outcomes above were seen: doublers and ride by base group inside thirds of prior-year weekly volatility (cuts per sample)
{ printf 'sample\tmeasure\tvol_third\tgroup\tn\tmedian_vol\tmean_ride\tdoublers\tdoubler_pct\n'; for s in 1 0; do
  set -- $(awk -F"$T" -v s=$s '$3==s&&$8!="NA"&&$10!="NA"{print $8}' "$W/list.tsv" | sort -n | awk '{v[NR]=$1}END{print v[int(NR/3)],v[int(2*NR/3)]}')
  for m in 5:flat 6:ceiling; do for v in all 1 2 3; do for x in 1 2 3; do printf '%s\t%s\t%s\t%s\t' $s "${m#*:}" $v $x
    awk -F"$T" -v s=$s -v c=${m%:*} -v v=$v -v x=$x -v a=$1 -v b=$2 "$G"'$3==s&&$8!="NA"&&$c!="NA"&&$10!="NA"&&g($c)==x&&(v=="all"||v==($8<=a?1:$8<=b?2:3)){print $8,$10,$11}' "$W/list.tsv" | sort -n | awk '{z[NR]=$1;r+=$2;d+=$3}END{if(NR)printf "%d\t%.1f\t%.2f\t%d\t%.1f\n",NR,z[int(NR/2)+1],r/NR,d,100*d/NR;else print 0}'; done; done; done; done; } >"$OUT/by_volatility.tsv"
# exploratory, asked for in review: the gap by outcome and by where the flat run is measured, long minus short, same quarter
{ printf 'sample\toutcome\tmeasured_at\tcontrols\trows\tquarters\tdiff_pp\tse_quarter\tloyo_min\tloyo_max\tvol_coef\tvol_se\n'
  for s in 1 0; do for y in 10:ride 11:doubler; do for m in 5:listing 13:4_weeks_before 14:26_weeks_before 15:longest_in_26_weeks; do for k in 0 1; do printf '%s\t%s\t%s\t%s\t' $s "${y#*:}" "${m#*:}" $k
    awk -F"$T" -v OFS="$T" -v s=$s -v c=${m%:*} -v y=${y%:*} -v k=$k "$G"'$3==s&&$c!="NA"&&$10!="NA"&&$8!="NA"&&$8>.2&&$9!="NA"&&g($c)!=2{x=g($c)==3;v=y==11?100*$11:$10;if(k)print q(),v,x,log($8),$9;else print q(),v,x}' "$W/list.tsv" | perl "$W/fe.pl" 0; done; done; done; done; } >"$OUT/measure_point.tsv"
# short rows whose flat run was 52 weeks or more at some point in the last 26 weeks; unique-trade means without the five largest
{ printf 'what\tn\tmean\n'; awk -F"$T" '$3==1&&$5!="NA"&&$10!="NA"&&$5<20{n++;s+=$10;if($15>=52){a++;b+=$10}}END{printf "buyable_short_rows\t%d\t%.2f\nof_which_recent_long_base\t%d\t%.2f\n",n,s/n,a,b/a}' "$W/list.tsv"
  for x in 1 3; do awk -F"$T" -v x=$x "$G"'$3~/^T/&&$5!="NA"&&g($5)==x&&!s[$16,$2]++{print $4}' "$W/trades.tsv" | sort -rn | awk -v x=$x 'NR>5{n++;s+=$1}END{printf "unique_trades_flat_group_%d_without_top5\t%d\t%.2f\n",x,n,s/n}'; done; } >"$OUT/misfiled.tsv"
