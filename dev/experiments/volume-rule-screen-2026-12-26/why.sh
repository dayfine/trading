#!/bin/sh
# usage: why.sh <inputs dir> <bars dir> <work dir of screen.sh> <composition dir>   Set OUT to write the tables elsewhere.
# Follow-up tables for the volume-rule screen (#3883 D3): data-defect repair, and why the volume bands differ. Written after the outcomes
# were seen, so everything here is exploratory. Run after screen.sh. Read-only; the tables hold no ticker and no price.
#   inputs       as in screen.sh (k0..k4 -trades.csv, k0-trade_audit.sexp)
#   composition  trading/test_data/backtest_scenarios/pit-v13/composition (top-3000 members by year, 05-31 to 05-31)
set -eu
IN=$1; BARS=$2; W=$3; COMP=$4; H=$(cd "$(dirname "$0")" && pwd); OUT=${OUT:-$H/summary}; END_=2026-06-26; T=$(printf '\t'); export LC_ALL=C
mkdir -p "$OUT" "$W"; a() { awk -F"$T" -v OFS="$T" "$@"; }

cat >"$W/parse.pl" <<'EOF'
# audit -> every listed long name on every Friday: friday symbol scored ratio score stage volume rs supply sector weeks_in_stage2 outcome
# scored = 1 when the row carries score parts (Fridays that funded something, the ones listed.pl reads); otherwise those columns are NA
use strict; local $/; $_=<STDIN>; s/\s+/ /g; my $ci=index($_,"(cascade_summaries"); my ($body,$cas)=(substr($_,0,$ci),substr($_,$ci)); my %o;
sub parts { my %c=map{$_=>0}qw(st vo rs su se); while($_[0]=~/\("([^"]+)" (-?\d+)\)/g){ my ($n,$p)=($1,$2); my $k=$n=~/volume/i?"vo":$n=~/^RS/?"rs":$n=~/stage/i?"st":$n=~/supply|resist|virgin/i?"su":$n=~/sector/i?"se":die "part $n"; $c{$k}+=$p } return join("\t",map{$c{$_}}qw(st vo rs su se)) }
for my $p (split /(?=\(\(entry \(\(symbol )/,$body) { my ($s)=$p=~/^\(\(entry \(\(symbol ([^)]+)\)/ or next; $s=~s/[ ()"]//g; my ($d)=$p=~/\(placement_date ([\d-]+)\)/ or next; my ($h,$alt)=split /\(alternatives_considered /,$p,2;
  if($h=~/\(side Long\)/i&&$h=~/\(volume_ratio \(([\d.e+-]+)\)\)/){ my $r=$1; my ($sc)=$h=~/\(cascade_score (-?\d+)\)/; my ($co)=$h=~/\(cascade_score_components \((.*?)\)\) \(/; my ($wa)=$h=~/\(weeks_advancing (\d+)\)/; $o{"$d\t$s"}=join("\t",1,$r,$sc,parts(($co//"").")"),$wa//"NA") }
  while(defined $alt&&$alt=~/\(\(symbol ([^)]+)\) \(side Long\)(.*?)(?=\(\(symbol |$)/g){ my ($q,$r)=($1,$2); $q=~s/[ ()"]//g; $r=~/\(volume_ratio \(([\d.e+-]+)\)\)/ or next; my $v=$1; my ($sc)=$r=~/\(score (-?\d+)\)/; my ($co)=$r=~/\(score_components \((.*)$/; my ($wa)=$r=~/\(weeks_advancing \((\d+)\)\)/; $o{"$d\t$q"}//=join("\t",1,$v,$sc,parts($co//""),$wa//"NA") } }
for my $r (split /(?=\(\(date )/,$cas){ my ($d)=$r=~/^\(\(date ([\d-]+)\)/ or next; while($r=~/\(\(symbol ([^)]+)\) \(side (\w+)\) \(outcome \(?(\w+) ?(\w*)/g){ my ($q,$sd,$x,$y)=($1,$2,$3,$4); next if $sd ne "Long"; $q=~s/[ ()"]//g; print join("\t",$d,$q,$o{"$d\t$q"}//join("\t",0,("NA")x8),$x.$y),"\n" } }
EOF

cat >"$W/scan.pl" <<'EOF'
# usage: scan.pl MODE BARS END [rows.tsv] <stdin. MODE list|break|univ|fill, see each block. Weeks run Monday to Sunday; w-o is o weeks back.
use strict; my ($mode,$root,$end,$lf)=@ARGV; my @H=(28,56,84,182); my (@J,@Hi,@C,@A,@V,@RJ,@RA,@sp,@NB,@PB,@WI,@Wj,@We,@Wv,@Wh,@Wa); my $n=0;
sub jd{ my ($y,$m,$d)=split /-/,$_[0]; my $a=int((14-$m)/12); $y+=4800-$a; $m+=12*$a-3; return $d+int((153*$m+2)/5)+365*$y+int($y/4)-int($y/100)+int($y/400)-32045 }
sub cal{ my $a=$_[0]+32044; my $b=int((4*$a+3)/146097); my $c=$a-int(146097*$b/4); my $d=int((4*$c+3)/1461); my $e=$c-int(1461*$d/4); my $m=int((5*$e+2)/153); return sprintf("%04d-%02d-%02d",100*$b+$d-4800+int($m/10),$m+3-12*int($m/10),$e-int((153*$m+2)/5)+1) }
my $ej=jd($end);
# load one symbol. Rows with a zero price are padding after a listing ended and are dropped. A "break" is a bar that cannot belong to the same
# security: a gap over 30 days, or the adjusted close moving more than threefold on less than twice the prior 20 days' mean share volume.
sub load{ my $s=shift; @J=@Hi=@C=@A=@V=@RJ=@RA=@sp=@NB=@PB=@WI=@Wj=@We=@Wv=@Wh=@Wa=(); $n=0; my @F; open(my $f,"<","$root/".substr($s,0,1)."/".substr($s,-1)."/$s/data.csv") or return;
  while(<$f>){ next unless /^[12]/; my @a=split /,/; my $j=jd($a[0]); push @RJ,$j; push @RA,$a[5]; next if $a[4]<=0||$a[5]<=0; push @J,$j; push @Hi,$a[2]; push @C,$a[4]; push @A,$a[5]; push @V,$a[6]+0; push @F,$a[5]/$a[4] } close $f; $n=@J;
  @sp=(1)x$n; for(my $i=$n-2;$i>=0;$i--){ my $g=$F[$i]/$F[$i+1]; $sp[$i]=$sp[$i+1]*(($g>1.15||$g<0.87)?$g:1) } # split factor: jumps of adjusted/raw close over 15 %
  my ($vs,@b)=(0,(0)x$n); for my $i(0..$n-1){ if($i){ my $m=$vs/($i<20?$i:20); my $r=$A[$i]/$A[$i-1]; $b[$i]=1 if $J[$i]-$J[$i-1]>30||(($r>3||$r<1/3)&&$V[$i]<2*$m) } $vs+=$V[$i]; $vs-=$V[$i-20] if $i>=20 }
  my $p=0; for my $i(0..$n-1){ $p=$i if $b[$i]; $PB[$i]=$p } $p=$n; for(my $i=$n-1;$i>=0;$i--){ $NB[$i]=$p; $p=$i if $b[$i] }
  for my $i(0..$n-1){ my $w=int($J[$i]/7); if(!@Wj||$w!=$Wj[-1]){ push @Wj,$w; push @Wh,0; push @Wv,0; push @We,0; push @Wa,0 } my $x=$Hi[$i]*$sp[$i]; $Wh[-1]=$x if $x>$Wh[-1]; $Wv[-1]+=$V[$i]; $We[-1]=$i; $Wa[-1]=$A[$i]; $WI[$i]=$#Wj } }
sub find{ my ($t,$r)=@_; my ($lo,$hi)=(-1,$#$r); while($lo<$hi){ my $m=int(($lo+$hi+1)/2); if($r->[$m]<=$t){$lo=$m}else{$hi=$m-1} } return $lo }
sub mean4{ my ($w)=@_; return $w<3?0:($Wv[$w]+$Wv[$w-1]+$Wv[$w-2]+$Wv[$w-3])/4 }
sub spike{ my $m=mean4($_[0]-1); return $m>0?$Wv[$_[0]]/$m:"NA" }                                     # week's volume over the prior four-week mean
sub book{ my ($w)=@_; my $s=spike($w); my $b=mean4($w-4); return $s eq "NA"?"NA":($s>=2||($b>0&&mean4($w)/$b>=2&&$Wv[$w]>$Wv[$w-1]))?1:0 } # reference 4.2
sub peak{ my ($w)=@_; my $b=-1; for my $o(reverse 0..7){ next if $w-$o<0; $b=$o if $b<0||$Wv[$w-$o]>$Wv[$w-$b] } return ($b,$b<0?"NA":spike($w-$b)) }      # our measure: biggest of the last eight weeks
sub level{ my ($w)=@_; my $m=0; for my $q(($w<51?0:$w-51)..$w-8){ $m=$Wh[$q] if $Wh[$q]>$m } return $m }
sub others{ my ($w,$lv,$k)=@_; return ("NA","NA") if $lv<=0||$w<7; my ($c,$l)=(0,-1); for my $o(0..7){ next if $o==$k; $c++ if $Wh[$w-$o]>=1.005*$lv; $l=$o if $l<0||$Wv[$w-$o]<$Wv[$w-$l] } return ($c/7,$Wh[$w-$l]>=1.005*$lv?1:0) } # of the seven weeks besides the heaviest: share that reached the level, and did the lightest
sub wma{ my ($w)=@_; return 0 if $w<29; my $t=0; $t+=(30-$_)*$Wa[$w-$_] for 0..29; return $t/465 }
sub sd52{ my ($w)=@_; my @x; for my $z(12..63){ last if $w-$z-1<0; push @x,log($Wa[$w-$z]/$Wa[$w-$z-1]) } return "NA" if @x<20; my ($m,$s)=(0,0); $m+=$_/@x for @x; $s+=($_-$m)**2 for @x; return 100*sqrt($s/(@x-1)) }
sub back{ my ($w,$k)=@_; return $w>=$k?100*($Wa[$w]/$Wa[$w-$k]-1):"NA" }
sub ext{ my $m=wma($_[0]); return $m>0?100*($Wa[$_[0]]/$m-1):"NA" }
sub clean{ my ($w,$k)=@_; return $w>=$k&&$PB[$We[$w]]<=$We[$w-$k] }                                    # no break in the last k weeks
sub fwd{ my ($i,$h,$j)=@_; $j//=$J[$i]; return "NA" if $j+$h>$ej; my $q=find($j+$h,\@J); $q=$NB[$i]-1 if $q>=$NB[$i]; return 100*($A[$q]/$A[$i]-1) }
sub ride{ my ($i)=@_; return "NA" if $J[$i]+364>$ej; for my $q($WI[$i]+1..$WI[$i]+52){ return 100*($A[$NB[$i]-1]/$A[$i]-1) if $q>$#Wj||$We[$q]>=$NB[$i]; return 100*($Wa[$q]/$A[$i]-1) if $Wa[$q]<wma($q) } return 100*($Wa[$WI[$i]+52]/$A[$i]-1) } # sold at the first weekly close below the 30-week average, or after 52 weeks
sub out{ print join("\t",map{ !defined $_||$_ eq "NA"?"NA":/^-?\d+\.\d+(e.*)?$/?sprintf("%.4f",$_):$_ }@_),"\n" }

if($mode eq "list"){ # parse.pl rows sorted by symbol, date, plus two episode flags (13, 14) -> the same 14 columns plus
  # 15 peak_age 16 replayed_ratio 17 sd52 18 run4 19 run12 20 above_ma 21 to_level 22 peak_week_reached_level 23 peak_week_return 24 worst12 25 best12 26 ended12 27-30 h4 h8 h12 h26 31 ride 32 h12_as_committed 33 other_weeks_at_level 34 lightest_week_at_level
  my $ps=""; while(<STDIN>){ chomp; my @r=split /\t/; if($r[1] ne $ps){load($r[1]);$ps=$r[1]} my $j=jd($r[0]); my $i=find($j,\@J); if($i<0){ out(@r,("NA")x20); next } my $w=$WI[$i]; my ($b,$pr)=peak($w); my $ok=clean($w,63<$w?63:$w);
    my $lv=$ok?level($w):0; my ($lo,$hi,$dead)=("NA")x3; if($j+84<=$ej){ my $q=find($j+84,\@J); $dead=($q>=$NB[$i]||($q==$n-1&&$J[$q]<$j+77))?1:0; $q=$NB[$i]-1 if $q>=$NB[$i]; ($lo,$hi)=(0,0); for my $z($i+1..$q){ my $x=100*($A[$z]/$A[$i]-1); $lo=$x if $x<$lo; $hi=$x if $x>$hi } }
    my $ri=find($j,\@RJ); my $raw=($j+84<=$ej&&$RA[$ri]>0)?100*($RA[find($j+84,\@RJ)]/$RA[$ri]-1):"NA";
    out(@r,$b,$pr,$ok?(sd52($w),back($w,4),back($w,12),ext($w)):("NA")x4,$lv>0?100*($C[$i]*$sp[$i]/$lv-1):"NA",$lv>0?($Wh[$w-$b]>=1.005*$lv?1:0):"NA",($ok&&$w>$b)?100*($Wa[$w-$b]/$Wa[$w-$b-1]-1):"NA",$lo,$hi,$dead,map({fwd($i,$_,$j)}@H),ride($i),$raw,others($w,$lv,$b)) } }

if($mode eq "break"){ # list rows -> the first later week, within 26, that trades 0.5 % above the level (T, what the resting order buys) and the first that closes above it (C)
  # week symbol kind wait spike book peak_offset peak_ratio sd52 above_ma h4 h8 h12 h26 ride peak_week_reached_level past_stop_gate (at the latest listing before the breakout)
  my $ps=""; while(<STDIN>){ chomp; my @r=split /\t/; if($r[1] ne $ps){load($r[1]);$ps=$r[1]} my $i=find(jd($r[0]),\@J); next if $i<0; my $w=$WI[$i]; next unless clean($w,51); my $lv=level($w); next if $lv<=0||$C[$i]*$sp[$i]>=$lv; my %d;
    for my $q($w+1..$w+26){ last if $q>$#Wj||$We[$q]>=$NB[$i]; my $e=$We[$q]; for my $k("T","C"){ next if $d{$k}; next unless $k eq "T"?$Wh[$q]>=1.005*$lv:$C[$e]*$sp[$e]>=$lv; $d{$k}=1; my ($b,$pr)=peak($q); out(cal($Wj[$q]*7+4),$r[1],$k,$q-$w,spike($q),book($q),$b,$pr,sd52($q),ext($q),map({fwd($e,$_)}@H),ride($e),$Wh[$q-$b]>=1.005*$lv?1:0,$r[11]=~/No_structural_stop/?0:1) } } } }

if($mode eq "univ"){ # membership windows (symbol from to) -> B: fresh breaks; P: every fourth Friday, each member that passes the first screens, no score cut
  # week symbol B spike book peak_offset peak_ratio sd52 above_ma h4 h8 h12 h26 ride listed_in_last_26w
  # week symbol P peak_week_reached_level above_level peak_offset peak_ratio sd52 above_ma h4 h8 h12 h26 ride listed_in_last_8w run4 other_weeks_at_level lightest_week_at_level
  my (%L,%M); open(my $l,"<",$lf) or die; while(<$l>){ my ($d,$s)=split /\t/; push @{$L{$s}},int(jd($d)/7) } close $l; my $j0=jd("2000-01-01"); while(<STDIN>){ chomp; my ($s,$x,$y)=split /\t/; push @{$M{$s}},[jd($x),jd($y)] }
  for my $s(sort keys %M){ load($s); next if $n<260; my $last=-999; for my $w(70..$#Wj){ my $e=$We[$w]; my $lv=0; my $hit=0; if(clean($w,52)){ $lv=level($w); $hit=1 if $lv>0&&$Wh[$w]>=1.005*$lv } my $fresh=$hit&&$w-$last>26; $last=$w if $hit; next unless $fresh||$Wj[$w]%4==0; next unless clean($w,52);
      next if $J[$e]<$j0||$J[$e]>$ej||$C[$e]<5; my $in=0; for(@{$M{$s}}){ $in=1 if $J[$e]>=$_->[0]&&$J[$e]<$_->[1] } next unless $in; my $m0=wma($w); my $m4=wma($w-4); next if $m0<=0||$m4<=0||$A[$e]<$m0||$m0<$m4;
      my ($ad,$k)=(0,0); for(my $q=$e;$q>=0&&$q>$e-20;$q--){ $ad+=$C[$q]*$V[$q]; $k++ } next if $ad/$k<1e6; my ($b,$pr)=peak($w); next if $pr eq "NA"; my $seen=sub{ for my $z(@{$L{$s}||[]}){ return 1 if $z<=$Wj[$w]&&$Wj[$w]-$z<=$_[0] } return 0 };
      my @f=(sd52($w),ext($w),map({fwd($e,$_)}@H),ride($e)); my $sp=spike($w);
      out(cal($Wj[$w]*7+4),$s,"B",$sp,book($w),$b,$pr,@f,$seen->(26)) if $fresh&&$sp ne "NA"; out(cal($Wj[$w]*7+4),$s,"P",$lv>0?($Wh[$w-$b]>=1.005*$lv?1:0):"NA",$lv>0?($C[$e]*$sp[$e]>=$lv?1:0):"NA",$b,$pr,@f,$seen->(8),back($w,4),others($w,$lv,$b)) if $Wj[$w]%4==0&&$m0>=1.005*$m4&&$pr>=1.5 } } }

if($mode eq "fill"){ # symbol entry_date exit_date entry_price pnl_pct ratio seed -> entry_date symbol seed pnl ratio fill_week_book fill_week_spike rest_of_trade h12_from_fill_week_close
  my $ps=""; while(<STDIN>){ chomp; my ($s,$ed,$xd,$ep,$pnl,$vr,$k)=split /\t/; if($s ne $ps){load($s);$ps=$s} my $j=jd($ed); my $i=find($j,\@J); if($i<0||$J[$i]!=$j){ out($ed,$s,$k,$pnl,$vr,("NA")x4); next } my $w=$WI[$i]; my $e=$We[$w];
    my $to=$A[$e]/($ep*$A[$i]/$C[$i]); out($ed,$s,$k,$pnl,$vr,book($w),spike($w),jd($xd)>$J[$e]?100*((1+$pnl/100)/$to-1):"NA",fwd($e,84)) } }
EOF

cat >"$W/fe.pl" <<'EOF'
# usage: fe.pl CLIP <stdin: week y x1 .. xk. Within-week least squares: with one 0/1 column this is the nA*nB/(nA+nB) weighting of same_week.awk.
# prints: rows weeks b1 se1 loyo_min loyo_max b2 se2. SE clustered by quarter; loyo = b1 with each year left out.
use strict; my ($clip)=@ARGV; my (%g,$k); while(<STDIN>){ chomp; my @f=split /\t/; next if grep{$_ eq "NA"||$_ eq ""}@f; if($clip){ $f[1]=$clip if $f[1]>$clip; $f[1]=-$clip if $f[1]<-$clip } $k=@f-2; push @{$g{$f[0]}},[@f[1..$#f]] }
my (@X,@Y,%Xy,%Yy,@r); my $w=0; for my $d(sort keys %g){ my @q=@{$g{$d}}; next if @q<2; my @m=(0)x($k+1); for my $q(@q){ $m[$_]+=$q->[$_]/@q for 0..$k } my $v=0; for my $q(@q){ my @x=map{$q->[$_]-$m[$_]}0..$k; $v+=$x[1]**2; push @r,[$d,@x] } $w++ if $v>1e-12 }
for(@r){ my ($d,@x)=@$_; my $y=substr($d,0,4); for my $i(1..$k){ for my $j(1..$k){ $X[$i][$j]+=$x[$i]*$x[$j]; $Xy{$y}[$i][$j]+=$x[$i]*$x[$j] } $Y[$i]+=$x[$i]*$x[0]; $Yy{$y}[$i]+=$x[$i]*$x[0] } }
sub inv{ my ($a)=@_; my @m=map{ my $i=$_; [(map{$a->[$i][$_]}1..$k),(map{$_==$i?1:0}1..$k)] }1..$k; for my $c(0..$k-1){ my $p=$c; for($c..$k-1){ $p=$_ if abs($m[$_][$c])>abs($m[$p][$c]) } return undef if abs($m[$p][$c])<1e-9; @m[$c,$p]=@m[$p,$c]; my $z=$m[$c][$c]; $_/=$z for @{$m[$c]}; for my $r(0..$k-1){ next if $r==$c; my $f=$m[$r][$c]; $m[$r][$_]-=$f*$m[$c][$_] for 0..2*$k-1 } } return [map{[@{$m[$_]}[$k..2*$k-1]]}0..$k-1] }
sub sol{ my ($I,$y)=@_; return map{ my $i=$_; my $s=0; $s+=$I->[$i][$_]*$y->[$_+1] for 0..$k-1; $s }0..$k-1 }
my $I=inv(\@X) or die "singular"; my @b=sol($I,\@Y); my %q; for(@r){ my ($d,@x)=@$_; my $e=$x[0]; $e-=$b[$_-1]*$x[$_] for 1..$k; my $c=substr($d,0,4)."-".int((substr($d,5,2)-1)/3); $q{$c}[$_-1]+=$x[$_]*$e for 1..$k }
my @se; for my $i(0..$k-1){ my $s=0; for my $c(keys %q){ my $z=0; $z+=$I->[$i][$_]*$q{$c}[$_] for 0..$k-1; $s+=$z*$z } push @se,sqrt($s) }
my ($lo,$hi)=(1e9,-1e9); for my $y(keys %Xy){ my (@p,@c); for my $i(1..$k){ $p[$i][$_]=$X[$i][$_]-$Xy{$y}[$i][$_] for 1..$k; $c[$i]=$Y[$i]-$Yy{$y}[$i] } my $J=inv(\@p) or next; my ($v)=sol($J,\@c); $lo=$v if $v<$lo; $hi=$v if $v>$hi }
printf "%d\t%d\t%.2f\t%.2f\t%.2f\t%.2f\t%s\n",scalar @r,$w,$b[0],$se[0],$lo,$hi,$k>1?sprintf("%.2f\t%.2f",$b[1],$se[1]):"NA\tNA";
EOF

# --- scan
if [ -z "${SKIP_SCAN:-}" ]; then
perl "$W/parse.pl" <"$IN/k0-trade_audit.sexp" | sort -t"$T" -k2,2 -k1,1 >"$W/y_rows.tsv"
# episode flags as in forward.awk (a gap over 56 days starts a new episode): 13 = on the Fridays the screen read, 14 = on every Friday
a 'function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}
   {j=jd($1);if($2!=p){p=$2;x=y=-99999}f=j-y>56;y=j;e=0;if($3){e=j-x>56;x=j}print $0,e+0,f+0}' "$W/y_rows.tsv" >"$W/y_ep.tsv"
perl "$W/scan.pl" list "$BARS" $END_ <"$W/y_ep.tsv" >"$W/y_list.tsv"
perl "$W/scan.pl" break "$BARS" $END_ <"$W/y_ep.tsv" | sort -t"$T" -k1,1 -k2,2 -k3,3 -k4,4n | awk -F"$T" '!s[$1,$2,$3]++' >"$W/y_break.tsv"
for k in 0 1 2 3 4; do awk -F, -v OFS="$T" -v k=$k 'FNR>1&&tolower($2)=="long"&&$15!=""{print $1,$3,$4,$6,$10,$15,k}' "$IN/k$k-trades.csv"; done | sort -t"$T" -k1,1 -k2,2 | perl "$W/scan.pl" fill "$BARS" $END_ >"$W/y_fill.tsv"
perl -e 'my %m; for my $y(1999..2025){ local $/; open(my $f,"<","$ARGV[0]/top-3000-$y.sexp") or die $y; my $t=<$f>; my ($d)=$t=~/\(date ([\d-]+)\)/; while($t=~/\(symbol ([^)]+)\)/g){ my $s=$1; $s=~s/["\\]//g; push @{$m{$s}},[$d,($y+1)."-05-31"] } } for my $s(sort keys %m){ print "$s\t$_->[0]\t$_->[1]\n" for @{$m{$s}} }' "$COMP" >"$W/y_members.tsv"
for c in 0 1 2 3; do awk -F"$T" -v c=$c '$1!=p{p=$1;n++}n%4==c' "$W/y_members.tsv" | perl "$W/scan.pl" univ "$BARS" $END_ "$W/y_rows.tsv" >"$W/y_univ.$c" & done; wait
cat "$W"/y_univ.[0-3] | a '{print >("'"$W"'/y_"($3=="B"?"fresh":"pool")".tsv")}'
fi

# --- tables. gap FILE SAMPLE TEST WEEKS CLIP 'awk printing: week outcome x1 [controls]' -> one row; gap2 does it unclipped and at +-60
[ -f "$W/trades.tsv" ] || { echo "trades.tsv (from screen.sh) not found in $W" >&2; exit 1; }
F='function cl(x,p,q){return x<p?p:x>q?q:x} function r(){return $4=="NA"?$16:$4} function ok(){return r()!="NA"&&$17!="NA"&&$17>0.2&&$18!="NA"&&$20!="NA"} function era(y){y=substr($1,1,4)+0;return y<2009?1:y<2018?2:3} function ctl(){return log(cl($17,1,20)) OFS cl($18,-40,80) OFS cl($20,-30,80)} function pok(){return $8!="NA"&&$8>0.2&&$16!="NA"} function pctl(){return log(cl($8,1,20)) OFS cl($16,-40,80) OFS cl($9,-30,80)}'
gap() { printf '%s\t%s\t%s\t%s\t' "$2" "$3" "$4" "$5"; a "$F $6" "$W/$1" | perl "$W/fe.pl" "$5"; }
gap2() { gap "$1" "$2" "$3" "$4" 0 "$5"; gap "$1" "$2" "$3" "$4" 60 "$5"; }
dist() { sort -n | awk '{v[NR]=$1;s+=$1;g+=$1>=50;G+=$1>=100;p+=$1>0}END{printf "%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.0f\t%.1f\t%d\t%d\n",NR,s/NR,v[int(NR*.5)+1],v[int(NR*.1)+1],v[int(NR*.9)+1],100*p/NR,100*g/NR,g,G}'; }
qse() { awk -F"$T" '{g=$2;q=substr($1,1,4)int((substr($1,6,2)-1)/3);n[g]++;s[g]+=$3;Q[q]=1;k[q,g]++;z[q,g]+=$3}END{a=s[1]/n[1];b=s[0]/n[0];for(q in Q){x=(z[q,1]-a*k[q,1])/n[1]-(z[q,0]-b*k[q,0])/n[0];v+=x*x}printf "%d\t%d\t%.2f\t%.2f\n",n[1],n[0],a-b,sqrt(v)}'; } # difference of means, SE clustered by quarter
GH='sample\ttest\tweeks\tclip\trows\tlisting_weeks\tdiff_pp\tse_quarter\tloyo_min\tloyo_max\tsecond_coef\tsecond_se\n'; DH='n\tmean\tmedian\tp10\tp90\tpct_up\tpct_50plus\tn_50plus\tn_100plus\n'; HZ='27:4 28:8 29:12 30:26 31:exit'

a '$3{if(!($1 in m)||$5<m[$1])m[$1]=$5}END{for(d in m)print d,m[d]}' "$W/y_list.tsv" >"$W/y_cut.tsv"
a 'NR==FNR{c[$1]=$2;next}$13{print $0,c[$1]}' "$W/y_cut.tsv" "$W/y_list.tsv" >"$W/y_sc.tsv" # first listings of the screen; 35 = lowest score listed that Friday

# 1. what the price-file defects did to the committed 12-week returns
{ printf 'ratio_from\tratio_to\tlistings\tchanged_over_1pp\tmean_change_pp\tfalse_loss_80plus\tfalse_gain_100plus\n'; for b in 0:2 2:3 3:4 4:9999 2:9999; do a -v x=${b%:*} -v y=${b#*:} '$4>=x&&$4<y&&$29!="NA"&&$32!="NA"{n++;d=$29-$32;s+=d;if(d>1||d<-1)c++;if($32<=-80&&$29>-80)l++;if($32>=100&&$29<100)g++}END{printf "%s\t%s\t%d\t%d\t%.2f\t%d\t%d\n",x,y,n,c,s/n,l,g}' "$W/y_sc.tsv"; done; } >"$OUT/bar_defects.tsv"

# 2. the screen's read 2 and read 3 on repaired returns
{ printf "$GH"; for t in 2 2.5 3 4; do for h in $HZ; do gap2 y_sc.tsv screen "ratio>=$t" "${h#*:}" '{print $1,$'"${h%:*}"',($4>='$t')}'; done; done
  for h in $HZ; do gap2 y_sc.tsv screen "peak in last two weeks (ratio>=2)" "${h#*:}" '$4>=2&&$15!="NA"{print $1,$'"${h%:*}"',($15<=1)}'; done
  gap2 y_sc.tsv screen "ratio>=2, as committed" 12 '{print $1,$32,($4>=2)}'
  gap2 y_sc.tsv screen "ratio>=2, changed listings dropped" 12 '$29!="NA"&&$32!="NA"&&$29-$32<1&&$29-$32>-1{print $1,$29,($4>=2)}'
  for k in 32:"as committed" 29:repaired; do for c in 0 60; do printf 'screen\tratio>=2, %s, every week equal\t12\t%s\t' "${k#*:}" $c; a -v h=${k%:*} -v C=$c '$h!="NA"{v=$h;if(C){if(v>C)v=C;if(v<-C)v=-C}g=$4>=2;N++;n[$1,g]++;s[$1,g]+=v;w[$1]=1}END{for(d in w)if(n[d,0]&&n[d,1]){x=s[d,1]/n[d,1]-s[d,0]/n[d,0];m++;S+=x;y=substr(d,1,4);Y[y]+=x;M[y]++;q=y int((substr(d,6,2)-1)/3);Q[q]+=x;K[q]++}S/=m;for(q in Q)V+=(Q[q]-S*K[q])^2;lo=1e9;hi=-1e9;for(y in Y){v=(S*m-Y[y])/(m-M[y]);if(v<lo)lo=v;if(v>hi)hi=v}printf "%d\t%d\t%.2f\t%.2f\t%.2f\t%.2f\tNA\tNA\n",N,m,S,sqrt(V)/m,lo,hi}' "$W/y_sc.tsv"; done; done; } >"$OUT/clean_same_week.tsv"

# 3. what each volume band looks like at the first listing
perl -e 'my (@B,@R)=(); my @g=([0,2],[2,3],[3,4],[4,1e9],[2,1e9]); while(<STDIN>){ chomp; push @R,[split /\t/] } print join("\t",qw(trait stat below2 2to3 3to4 4plus 2plus)),"\n";
  sub row{ my ($t,$s,$f)=@_; my @o; for my $g(@g){ my @v=sort{$a<=>$b}grep{$_ ne "NA"}map{$f->($_)}grep{$_->[3]>=$g->[0]&&$_->[3]<$g->[1]}@R; my $m=0; $m+=$_/@v for @v; push @o,!@v?"NA":$s eq "n"?scalar(@v):$s eq "mean"?sprintf("%.2f",$m):$s eq "pct"?sprintf("%.1f",100*$m):sprintf("%.2f",$v[int(@v*($s eq "median"?.5:$s eq "p10"?.1:.9))]) } print join("\t",$t,$s,@o),"\n" }
  my $c=sub{ my $i=$_[0]-1; return sub{ $_[0][$i] } }; my $is=sub{ my ($i,$f)=@_; return sub{ my $x=$_[0][$i-1]; $x eq "NA"?"NA":$f->($x)?1:0 } };
  row("listings","n",$c->(1+3)); row("score","mean",$c->(5)); row("score without volume points","mean",sub{$_[0][4]-$_[0][6]}); row("fresh Stage 2 breakout credit","pct",$is->(6,sub{$_[0]==30})); row("relative-strength crossover","pct",$is->(8,sub{$_[0]==30})); row("strong sector","pct",$is->(10,sub{$_[0]>0})); row("weeks in Stage 2","mean",$c->(11));
  row("would miss the top 20 without the extra ten points","pct",sub{$_[0][3]<2?"NA":$_[0][4]-10<$_[0][34]?1:0}); row("buyable that Friday (has a structural stop)","pct",sub{$_[0][11]=~/No_structural_stop/?0:1});
  row("weekly volatility, prior year, %","median",$c->(17)); row("4-week run-up, %","median",$c->(18)); row("12-week run-up, %","median",$c->(19)); row("above the 30-week average, %","median",$c->(20)); row("distance to the breakout level, %","median",$c->(21)); row("already above the breakout level","pct",$is->(21,sub{$_[0]>=0})); row("peak week had reached the breakout level","pct",$is->(22,sub{$_[0]>0})); row("peak-week return, %","median",$c->(23));
  row("worst point in 12 weeks, %","median",$c->(24)); row("best point in 12 weeks, %","median",$c->(25)); row("stopped trading within 12 weeks","pct",$is->(26,sub{$_[0]>0}));
  for my $k([29,"12-week return, %"],[31,"return to the exit, %"]){ row($k->[1],$_,$c->($k->[0])) for qw(mean median p10 p90); row("$k->[1]: 50 or more","pct",$is->($k->[0],sub{$_[0]>=50})); row("$k->[1]: 100 or more","pct",$is->($k->[0],sub{$_[0]>=100})) }' <"$W/y_sc.tsv" >"$OUT/why_bands.tsv"

# 4. the gap at 12 weeks: other samples, cutoffs, periods, controls, scoring, and the pool without a score cut
{ printf "$GH"
  for c in 40 100 200; do gap y_sc.tsv screen "ratio>=2" 12 $c '{print $1,$29,($4>=2)}'; done
  for t in 1.75 2.25; do gap2 y_sc.tsv screen "ratio>=$t" 12 '{print $1,$29,($4>='$t')}'; done
  gap2 y_sc.tsv screen "2 to 3 against below 2" 12 '$4<3{print $1,$29,($4>=2)}'; gap2 y_sc.tsv screen "3 or more against below 2" 12 '$4<2||$4>=3{print $1,$29,($4>=2)}'; gap2 y_sc.tsv screen "ratio>=2, buyable only" 12 '$12!~/No_structural_stop/{print $1,$29,($4>=2)}'
  i=0; for e in 2000-08 2009-17 2018-26; do i=$((i+1)); gap2 y_sc.tsv screen "ratio>=2, $e" 12 'era()=='$i'{print $1,$29,($4>=2)}'; gap2 y_sc.tsv screen "ratio>=2 with volatility, run-up and distance, $e" 12 'ok()&&era()=='$i'{print $1,$29,($4>=2),ctl()}'; done
  for y in 2012 2015 2021; do gap2 y_sc.tsv screen "ratio>=2 with volatility, run-up and distance, before $y" 12 'ok()&&substr($1,1,4)<'$y'{print $1,$29,($4>=2),ctl()}'; gap2 y_sc.tsv screen "ratio>=2 with volatility, run-up and distance, from $y" 12 'ok()&&substr($1,1,4)>='$y'{print $1,$29,($4>=2),ctl()}'; done
  gap2 y_sc.tsv screen "ratio>=2, names that stopped trading within the 12 weeks dropped" 12 '$26!=1{print $1,$29,($4>=2)}'
  gap2 y_sc.tsv screen "ratio>=2 with volatility" 12 'ok(){print $1,$29,($4>=2),log(cl($17,1,20))}'; gap2 y_sc.tsv screen "ratio>=2 with volatility, run-up and distance" 12 'ok(){print $1,$29,($4>=2),ctl()}'
  gap2 y_sc.tsv screen "ratio>=2 with non-volume score (second = per point)" 12 '{print $1,$29,($4>=2),$5-$7}'; gap2 y_sc.tsv screen "ratio>=2 with each other score part" 12 '{print $1,$29,($4>=2),($6==30),($6==15),($8==30),($8==20),$9,($10>0)}'
  gap2 y_sc.tsv screen "ratio>=2, only names listed without the extra ten" 12 '$4<2||$5-10>=$35{print $1,$29,($4>=2)}'; gap2 y_sc.tsv screen "among ratio>=2: listed only by the extra ten against the rest" 12 '$4>=2{print $1,$29,($5-10<$35)}'
  gap2 y_list.tsv "Fridays that funded nothing" "ratio>=2" 12 '$14&&!$3&&r()!="NA"{print $1,$29,(r()>=2)}'
  for h in $HZ; do gap2 y_list.tsv "every Friday" "ratio>=2" "${h#*:}" '$14&&r()!="NA"{print $1,$'"${h%:*}"',(r()>=2)}'; done
  gap2 y_list.tsv "every Friday" "ratio>=2 with volatility" 12 '$14&&ok(){print $1,$29,(r()>=2),log(cl($17,1,20))}'; gap2 y_list.tsv "every Friday" "ratio>=2 with volatility, run-up and distance" 12 '$14&&ok(){print $1,$29,(r()>=2),ctl()}'
  gap2 y_list.tsv "every Friday" "10 points further above the average, with volatility" 12 '$14&&ok(){print $1,$29,cl($20,-30,80)/10,log(cl($17,1,20))}'
  for g in 0:unlisted 1:listed; do gap2 y_pool.tsv "pool, ${g#*:}" "ratio>=2" 12 '$15=='${g%:*}'{print $1,$12,($7>=2)}'; gap2 y_pool.tsv "pool, ${g#*:}" "ratio>=2 with volatility, run-up and distance" 12 '$15=='${g%:*}'&&pok(){print $1,$12,($7>=2),pctl()}'; done
  gap2 y_pool.tsv pool "extra gap when listed (second = gap when unlisted)" 12 '{x=$7>=2;print $1,$12,x*$15,x,$15}'; gap2 y_pool.tsv "pool, unlisted" "10 points further above the average, with volatility" 12 '!$15&&pok(){print $1,$12,cl($9,-30,80)/10,log(cl($8,1,20))}'; } >"$OUT/why_gap.tsv"
# where the heavy week sat. "at the level" = that week's high reached the breakout level. The lightest week is the placebo: same question, no volume
{ printf "$GH"; E='$14&&r()!="NA"&&$22!="NA"'; U='!$15&&$4!="NA"'
  for h in $HZ; do gap2 y_sc.tsv screen "ratio>=2: heaviest week at the level minus not" "${h#*:}" '$4>=2&&$22!="NA"{print $1,$'"${h%:*}"',$22}'; done
  for h in $HZ; do gap2 y_pool.tsv "pool, unlisted" "ratio>=2: heaviest week at the level minus not" "${h#*:}" "$U"'&&$7>=2{print $1,$'"$(echo "${h%:*}" | sed 's/27/10/;s/28/11/;s/29/12/;s/30/13/;s/31/14/')"',$4}'; done
  for g in '>=2:>=2' '<2:below 2'; do c=${g%%:*}; n=${g#*:}
    gap2 y_list.tsv "every Friday" "ratio $n: heaviest week at the level minus not" 12 "$E&&r()$c"'{print $1,$29,$22}'; gap2 y_list.tsv "every Friday" "ratio $n: lightest week at the level minus not" 12 "$E&&r()$c"'{print $1,$29,$34}'
    gap2 y_list.tsv "every Friday" "ratio $n: heaviest week at the level, other weeks held fixed" 12 "$E&&r()$c"'{print $1,$29,$22,$33}'; gap2 y_list.tsv "every Friday" "ratio $n: heaviest week at the level, other weeks and above the level now held fixed" 12 "$E&&r()$c"'{print $1,$29,$22,$33,($21>=0)}'
    gap2 y_pool.tsv "pool, unlisted" "ratio $n: heaviest week at the level minus not" 12 "$U&&\$7$c"'{print $1,$12,$4}'; gap2 y_pool.tsv "pool, unlisted" "ratio $n: lightest week at the level minus not" 12 "$U&&\$7$c"'{print $1,$12,$18}'
    gap2 y_pool.tsv "pool, unlisted" "ratio $n: heaviest week at the level, other weeks held fixed" 12 "$U&&\$7$c"'{print $1,$12,$4,$17}'; gap2 y_pool.tsv "pool, unlisted" "ratio $n: heaviest week at the level, other weeks and above the level now held fixed" 12 "$U&&\$7$c"'{print $1,$12,$4,$17,$5}'; done
  gap2 y_list.tsv "every Friday" "against below 2: ratio>=2 with the heaviest week below the level (second = at the level)" 12 "$E"'{x=r()>=2;print $1,$29,(x&&!$22),(x&&$22)}'
  gap2 y_pool.tsv "pool, unlisted" "heaviest week at the level: ratio>=2 minus below 2" 12 "$U"'&&$4==1{print $1,$12,($7>=2)}'; gap2 y_pool.tsv "pool, unlisted" "heaviest week below the level: ratio>=2 minus below 2" 12 "$U"'&&$4==0{print $1,$12,($7>=2)}'
  for h in $HZ; do gap2 y_list.tsv "every Friday" "peak in last two weeks (ratio>=2)" "${h#*:}" '$14&&r()!="NA"&&r()>=2&&$15!="NA"{print $1,$'"${h%:*}"',($15<=1)}'; done; } >"$OUT/why_level.tsv"
# the same gap when the labels are shuffled within each week, 500 draws
{ printf 'clip\tdiff_pp\tshuffled_mean\tshuffled_sd\tshare_at_least_as_large\n'; a '$29!="NA"{print $1,$29,($4>=2)}' "$W/y_sc.tsv" | perl -e 'srand(7); my %g; while(<STDIN>){ chomp; my ($d,$y,$x)=split /\t/; push @{$g{$d}},[$y,$x] } for my $c(0,60){ my @o; for my $it(0..500){ my ($S,$W)=(0,0); for my $d(sort keys %g){ my @q=@{$g{$d}}; my @x=map{$_->[1]}@q; if($it){ for(my $i=@x-1;$i>0;$i--){ my $j=int(rand($i+1)); @x[$i,$j]=@x[$j,$i] } } my (@s,@n); for my $i(0..$#q){ my $y=$q[$i][0]; if($c){ $y=$c if $y>$c; $y=-$c if $y<-$c } $s[$x[$i]]+=$y; $n[$x[$i]]++ } next unless $n[0]&&$n[1]; my $w=$n[0]*$n[1]/($n[0]+$n[1]); $W+=$w; $S+=$w*($s[1]/$n[1]-$s[0]/$n[0]) } push @o,$S/$W } my $ob=shift @o; my ($m,$v)=(0,0); $m+=$_/@o for @o; $v+=($_-$m)**2/@o for @o; printf "%d\t%.2f\t%.2f\t%.2f\t%.3f\n",$c,$ob,$m,sqrt($v),(grep{abs($_)>=abs($ob)}@o)/@o }'; } >"$OUT/why_shuffle.tsv"

# 5. volume in the breakout week itself: listed names that broke out later, and fresh breakouts of names we had not listed for 26 weeks
{ printf 'sample\tbreaks\tpct_book_test\tpct_2x\tpct_1_5x\tpct_our_measure_2x\tpct_our_2x_from_an_earlier_week\tpct_2x_before_and_book_test_fails\tof_those_heavy_week_below_level_pct\n'; a '$3=="T"&&$5!="NA"&&$8!="NA"{n++;b+=$6;x+=$5>=2;y+=$5>=1.5;m+=$8>=2;e+=$7>0&&$8>=2;if($8>=2&&!$6){o++;u+=!$16}}END{printf "listed\t%d\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\n",n,100*b/n,100*x/n,100*y/n,100*m/n,100*e/n,100*o/n,100*u/o}' "$W/y_break.tsv"; a '!$15{n++;b+=$5;x+=$4>=2;y+=$4>=1.5;m+=$7>=2;e+=$6>0&&$7>=2;o+=$7>=2&&!$5}END{printf "not listed\t%d\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\t%.1f\tNA\n",n,100*b/n,100*x/n,100*y/n,100*m/n,100*e/n,100*o/n}' "$W/y_fresh.tsv"; } >"$OUT/why_break_shares.tsv"
{ printf "sample\tratio_from\tratio_to\t$DH"; for b in 0:1 1:1.5 1.5:2 2:3 3:9999; do printf 'listed\t%s\t%s\t' ${b%:*} ${b#*:}; a -v x=${b%:*} -v y=${b#*:} '$3=="T"&&$5!="NA"&&$5>=x&&$5<y&&$13!="NA"{print $13}' "$W/y_break.tsv" | dist; printf 'not listed\t%s\t%s\t' ${b%:*} ${b#*:}; a -v x=${b%:*} -v y=${b#*:} '!$15&&$4>=x&&$4<y&&$12!="NA"{print $12}' "$W/y_fresh.tsv" | dist; done; } | sort -t"$T" -k1,1 -s | awk '/^sample/{print;next}{l[++n]=$0}END{for(i=1;i<=n;i++)print l[i]}' >"$OUT/why_break_bands.tsv"
# y_break1: the listed breakouts, one per name in 26 weeks. L/N pick the listed and the not listed; "earlier" = our measure is 2x or more but the book test fails, so the heavy week came before the breakout
a '$3=="T"' "$W/y_break.tsv" | sort -t"$T" -k2,2 -k1,1 | a 'function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}{j=jd($1);if($2!=p){p=$2;x=-99999}if(j-x>182){x=j;print}}' >"$W/y_break1.tsv"
L='$3=="T"&&$8!="NA"'; N='!$15'; P="ratio>=2: book test, pass minus fail"; O="book test fails: ratio>=2 from an earlier week minus below 2"
{ printf "$GH"; for h in 11:4 12:8 13:12 14:26 15:exit; do c=${h%:*}; w=${h#*:}; d=$((c-1))
    gap2 y_break.tsv listed "$P" $w "$L"'&&$8>=2{print $1,$'$c',$6}'; gap2 y_break.tsv listed "$O" $w "$L"'&&!$6{print $1,$'$c',($8>=2)}'; gap2 y_fresh.tsv "not listed" "$P" $w "$N"'&&$7>=2{print $1,$'$d',$5}'; gap2 y_fresh.tsv "not listed" "$O" $w "$N"'&&!$5{print $1,$'$d',($7>=2)}'
    gap2 y_break.tsv listed "book test" $w '$3=="T"{print $1,$'$c',$6}'; gap2 y_break.tsv listed "1.5x or more" $w '$3=="T"{print $1,$'$c',($5=="NA"?"NA":$5>=1.5)}'; gap2 y_break.tsv listed "book test (second = 2x or more only in an earlier week)" $w '$3=="T"&&$8!="NA"{print $1,$'$c',$6,($7>0&&$8>=2)}'
    gap2 y_fresh.tsv "not listed" "book test" $w '!$15{print $1,$'$d',$5}'; gap2 y_fresh.tsv "not listed" "1.5x or more" $w '!$15{print $1,$'$d',($4>=1.5)}'; gap2 y_fresh.tsv "not listed" "book test (second = 2x or more only in an earlier week)" $w '!$15{print $1,$'$d',$5,($6>0&&$7>=2)}'; done
  i=0; for e in 2000-08 2009-17 2018-26; do i=$((i+1)); gap2 y_break.tsv listed "$P, $e" 12 "$L"'&&$8>=2&&era()=='$i'{print $1,$13,$6}'; gap2 y_break.tsv listed "$O, $e" 12 "$L"'&&!$6&&era()=='$i'{print $1,$13,($8>=2)}'; gap2 y_fresh.tsv "not listed" "$P, $e" 12 "$N"'&&$7>=2&&era()=='$i'{print $1,$12,$5}'; gap2 y_fresh.tsv "not listed" "$O, $e" 12 "$N"'&&!$5&&era()=='$i'{print $1,$12,($7>=2)}'; done
  C='log(cl($9,1,20)),cl($10,-30,80)'; gap2 y_break.tsv listed "$P, with volatility and distance" 12 "$L"'&&$8>=2&&$9!="NA"&&$9>0.2&&$10!="NA"{print $1,$13,$6,'"$C}"; gap2 y_break.tsv listed "$O, with volatility and distance" 12 "$L"'&&!$6&&$9!="NA"&&$9>0.2&&$10!="NA"{print $1,$13,($8>=2),'"$C}"
  gap2 y_break1.tsv "listed, one per name in 26 weeks" "$P" 12 "$L"'&&$8>=2{print $1,$13,$6}'; gap2 y_break1.tsv "listed, one per name in 26 weeks" "$O" 12 "$L"'&&!$6{print $1,$13,($8>=2)}'
  gap2 y_break.tsv listed "$O, 2 to 3 only" 12 "$L"'&&!$6&&$8<3{print $1,$13,($8>=2)}'; gap2 y_break.tsv listed "$O, 3 or more only" 12 "$L"'&&!$6&&($8<2||$8>=3){print $1,$13,($8>=2)}'; gap2 y_break.tsv listed "$O, heavy week below the level (second = at the level)" 12 "$L"'&&!$6{x=$8>=2;print $1,$13,(x&&!$16),(x&&$16)}'
  gap2 y_break.tsv listed "book test fails, heavy week below the level: ratio>=2 minus below 2" 12 "$L"'&&!$6&&!$16{print $1,$13,($8>=2)}'; } >"$OUT/why_break.tsv"

# 5b. the same questions, names past the stop gate (first coefficient) against names it refuses for want of a structural stop (second). Weeks fixed over both groups
B='{b=$12!~/No_structural_stop/;x='; Y=',x*b,x*(1-b),b}'; S="past the stop gate (second = refused)"; E='$14&&r()!="NA"'
{ printf "$GH"
  for h in $HZ; do c=${h%:*}; w=${h#*:}; gap2 y_sc.tsv screen "ratio>=2, $S" $w "$B"'$4>=2;print $1,$'"$c$Y"; gap2 y_list.tsv "every Friday" "ratio>=2, $S" $w "$E$B"'r()>=2;print $1,$'"$c$Y"; done
  for t in 1.75 2.5 3 4; do gap2 y_list.tsv "every Friday" "ratio>=$t, $S" 12 "$E$B"'r()>='$t';print $1,$29'"$Y"; done
  i=0; for e in 2000-08 2009-17 2018-26; do i=$((i+1)); gap2 y_list.tsv "every Friday" "ratio>=2, $S, $e" 12 "$E"'&&era()=='$i"$B"'r()>=2;print $1,$29'"$Y"; done
  gap2 y_list.tsv "every Friday" "ratio>=2 with volatility, run-up and distance, $S" 12 "$E"'&&ok()'"$B"'r()>=2;print $1,$29,x*b,x*(1-b),b,ctl()}'
  gap2 y_list.tsv "every Friday" "ratio>=2: peak week in the last two weeks minus older, $S" 12 "$E"'&&r()>=2&&$15!="NA"'"$B"'$15<=1;print $1,$29'"$Y"; gap2 y_list.tsv "every Friday" "ratio>=2: heavy week at the level minus below it, $S" 12 "$E"'&&r()>=2&&$22!="NA"'"$B"'$22;print $1,$29'"$Y"
  for h in 11:4 12:8 13:12 14:26 15:exit; do c=${h%:*}; w=${h#*:}; gap2 y_break.tsv "later breakouts" "$P, $S" $w "$L"'&&$8>=2{print $1,$'$c',$6*$17,$6*(1-$17),$17}'; gap2 y_break.tsv "later breakouts" "$O, $S" $w "$L"'&&!$6{x=$8>=2;print $1,$'$c',x*$17,x*(1-$17),$17}'; gap2 y_break.tsv "later breakouts" "book test, pass minus all others, $S" $w "$L"'{print $1,$'$c',$6*$17,$6*(1-$17),$17}'
    gap2 y_break.tsv "later breakouts" "breakout week 1.5x or more minus less, $S" $w '$3=="T"&&$5!="NA"{x=$5>=1.5;print $1,$'$c',x*$17,x*(1-$17),$17}'; done; } >"$OUT/why_stop_gate.tsv"
{ printf "sample\tstop_gate\tgroup\t$DH"
  for g in past:1 refused:0; do for r in 'below 2x:0' '2x or more:1'; do printf 'every Friday\t%s\t%s\t' ${g%:*} "${r%:*}"; a "$F $E"'&&$29!="NA"&&($12!~/No_structural_stop/)=='${g#*:}'&&(r()>=2)=='${r#*:}'{print $29}' "$W/y_list.tsv" | dist; done
    for r in 'passes book test:$6' 'fails, 2x or more in an earlier week:!$6&&$8>=2' 'fails, no 2x week:!$6&&$8<2'; do printf 'later breakouts\t%s\t%s\t' ${g%:*} "${r%%:*}"; a "$L"'&&$13!="NA"&&$17=='${g#*:}'&&('"${r#*:}"'){print $13}' "$W/y_break.tsv" | dist; done; done; } >"$OUT/why_stop_gate_bands.tsv"

# 6. the record's own fills, by volume in the fill week (unique trades). rest = from the close of the fill week to the exit
sort -t"$T" -k1,1 -k2,2 -k3,3n "$W/y_fill.tsv" | a '!s[$1,$2]++&&$6!="NA"' >"$W/y_fu.tsv"
# y_fj: the same fills with the order behind them (latest placed listing with the same ratio): 10 weeks from the heavy week to the fill, 11 heavy week at the level
a 'function jd(s, y,m,d,a){y=substr(s,1,4)+0;m=substr(s,6,2)+0;d=substr(s,9,2)+0;a=int((14-m)/12);y=y+4800-a;m=m+12*a-3;return d+int((153*m+2)/5)+365*y+int(y/4)-int(y/100)+int(y/400)-32045}
   NR==FNR{if($12=="Placed"&&$4!="NA"){k=$2" "sprintf("%.3f",$4);p[k]=p[k]" "$1";"$15";"$22}next}$5!="NA"{b="";n=split(p[$2" "sprintf("%.3f",$5)],x," ");for(i=1;i<=n;i++){split(x[i],q,";");if(q[1]<=$1&&q[1]>b){b=q[1];g=q[2];l=q[3]}}if(b!="")print $0,int(jd($1)/7)-int(jd(b)/7)+g,l}' "$W/y_list.tsv" "$W/y_fu.tsv" >"$W/y_fj.tsv"
{ printf "group\toutcome\t$DH"; for g in 'fails book test:$6==0' 'passes book test:$6==1' 'below 1:$7<1' '1 to 1.5:$7>=1&&$7<1.5' '1.5 to 2:$7>=1.5&&$7<2' '2 or more:$7>=2' 'fails book test, screen ratio below 2:$6==0&&$5!="NA"&&$5<2' 'fails book test, screen ratio 2 or more:$6==0&&$5!="NA"&&$5>=2' 'screen ratio below 2:$5!="NA"&&$5<2' 'screen ratio 2 or more:$5!="NA"&&$5>=2'; do for o in 4:trade 8:rest '9:12 weeks'; do printf '%s\t%s\t' "${g%%:*}" "${o#*:}"; a "(${g#*:})"'&&$'${o%:*}'!="NA"{print $'${o%:*}'}' "$W/y_fu.tsv" | dist; done; done; } >"$OUT/why_fill.tsv"
{ printf 'comparison\toutcome\tn_a\tn_b\tdiff_pp\tse_quarter\n'; for g in 'book test, pass minus fail:$6' '1.5x or more minus less:($7>=1.5)' 'book test fails, screen ratio 2 or more minus less:($6?"x":$5>=2)' 'screen ratio 2 or more, book test pass minus fail:($5>=2?$6:"x")'; do for o in 4:trade 8:rest '9:12 weeks'; do printf '%s\t%s\t' "${g%%:*}" "${o#*:}"; a '$'${o%:*}'!="NA"&&$5!="NA"{x='"${g#*:}"';if(x!="x")print $1,x,$'${o%:*}'}' "$W/y_fu.tsv" | qse; done; done
  for c in 0 60; do printf 'heavy week at the level when ordered, minus not\ttrade, clip %s\t' $c; a -v c=$c '$11!="NA"{v=$4;if(c&&v>c)v=c;if(c&&v<-c)v=-c;print $1,$11,v}' "$W/y_fj.tsv" | qse; done
  printf 'screen ratio, 2 or more minus less\ttrade, unique\t'; a '$5!="NA"{print $1,($5>=2),$4}' "$W/y_fu.tsv" | qse; printf 'screen ratio, 2 or more minus less\ttrade, all rows\t'; a '$5!="NA"{print $1,($5>=2),$4}' "$W/y_fill.tsv" | qse; } >"$OUT/why_fill_diff.tsv"

# 7. how old the heavy week is when the order fills; read 1: size of the slice below 2x, and the error on the plan's three estimates at T = 2.0
G=$(for k in 0 1 2 3 4; do awk -F, 'FNR==2{a=$2}{b=$2}END{print log(b/a)}' "$IN/k$k-eq.csv"; done | awk '{s+=$1/5}END{print s}')
{ printf 'item\tvalue\n'; a '{d[$1]=1;n++;z+=$12~/No_structural_stop/;if($3){e[$1]=1;m++}}END{for(x in d)D++;for(x in e)E++;printf "Fridays with a long list\t%d\nFridays the screen read\t%d\nlisted names the screen read, %%\t%.1f\nlisted names refused by the stop gate, %%\t%.1f\n",D,E,100*m/n,100*z/n}' "$W/y_rows.tsv"; cut -f10 "$W/y_fj.tsv" | sort -n | awk '{v[NR]=$1;o+=$1<=1}END{printf "unique fills matched to their order\t%d\nweeks from the heavy week to the fill, p25\t%d\nweeks from the heavy week to the fill, median\t%d\nweeks from the heavy week to the fill, p75\t%d\nfills within a week of the heavy week, %%\t%.1f\n",NR,v[int(NR*.25)+1],v[int(NR*.5)+1],v[int(NR*.75)+1],100*o/NR}'; awk -F"$T" -v G="$G" '$4=="NA"{next}{split($1,p," ");q=substr(p[2],1,4) int((substr(p[2],6,2)-1)/3)}$4<2{n++;w+=$6;a=-$6*$5/500;I[q]+=a;L[q]+=$6*$9/5;A[q]+=$6*$8/5;s+=a;f+=$6*$9/5;t+=$6*$8/5;U[$1]+=a;V[$1]+=$6*$9/5;if($5>=50){b-=a;if(!($1 in B)){B[$1]=1;m++}}}$4>=2{N++;P+=$5;D+=$8}
    END{r=P/D/100;for(q in I)k++;for(q in I){x+=(I[q]-s/k)^2;y+=(I[q]+r*L[q]-(s+r*f)/k)^2;z+=(I[q]+r*A[q]-(s+r*t)/k)^2}lo=1e9;hi=-1e9;for(u in U){v=s+r*f-U[u]-r*V[u];if(v<lo)lo=v;if(v>hi)hi=v}
    printf "log growth per seed, mean\t%.3f\nshare of entries below 2x, %%\t%.1f\nshare of growth from entries below 2x, %%\t%.1f\nentries below 2x per seed and year\t%.1f\nmean size, %% of account\t%.1f\n",G,100*n/(n+N),-100*s/G,n/5/26.5,100*w/n; printf "log growth from the %d unique trades below 2x that made 50 %% or more\t%.3f\n",m,b; printf "idle, estimate\t%.3f\nidle, se\t%.3f\nfull, estimate\t%.3f\nfull, se\t%.3f\nfull, leave one trade out, min\t%.3f\nfull, leave one trade out, max\t%.3f\nalways, estimate\t%.3f\nalways, se\t%.3f\n",s,sqrt(x),s+r*f,sqrt(y),lo,hi,s+r*t,sqrt(z)}' "$W/trades.tsv"
  for k in 0 1 2 3 4; do awk -F, 'FNR>1&&tolower($2)=="long"&&$15!=""{print ($15>=2),100*$25/($6*$8)}' "$IN/k$k-trades.csv"; done | awk '{n[$1]++;s[$1]+=$2}END{printf "dividends left out of trade profit, %% of entry, below 2x\t%.2f\ndividends left out of trade profit, %% of entry, 2x or more\t%.2f\n",s[0]/n[0],s[1]/n[1]}'; } >"$OUT/why_trades.tsv"
