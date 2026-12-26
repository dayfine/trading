# appended to the bar loader of why.sh. stdin: friday symbol sample [pnl], sorted by symbol
# out: friday symbol sample pnl flat ceiling last_high sd52 above_ma ride doubler full_history
sub flat{ my ($w,$f)=@_; my $m=wma($w); return "NA" if $m<=0; my $k=0; for my $o(1..156){ my $q=$w-$o; last if $q-29<$f; my $x=wma($q)/$m; last if $x<0.9||$x>1.1; $k=$o } return $k }
sub ceiling{ my ($w,$f)=@_; my $top=0; for my $o(1..8){ return "NA" if $w-$o<$f; $top=$Wh[$w-$o] if $Wh[$w-$o]>$top } my $k=8; for my $o(9..156){ my $q=$w-$o; last if $q<$f||$Wh[$q]>$top; $k=$o } return $k }
sub lasthigh{ my ($w,$f)=@_; for my $o(9..156){ my $q=$w-$o; return $o-1 if $q-52<$f; my $m=0; for($q-52..$q-1){ $m=$Wh[$_] if $Wh[$_]>$m } return $o if $Wh[$q]>$m } return 156 }
sub doubler{ my ($i)=@_; return "NA" if $J[$i]+364>$ej; for my $q($WI[$i]+1..$WI[$i]+52){ last if $q>$#Wj||$We[$q]>=$NB[$i]; return 1 if $Wa[$q]>=2*$A[$i] } return 0 }
my $ps=""; while(<STDIN>){ chomp; my ($d,$s,$g,$p)=split /\t/; $p//="NA"; if($s ne $ps){load($s);$ps=$s} my $i=find(jd($d),\@J); if($i<0){ out($d,$s,$g,$p,("NA")x7,0); next }
  my $w=$WI[$i]; my $f=$WI[$PB[$i]]; if($w-$f<30){ out($d,$s,$g,$p,("NA")x7,0); next }
  out($d,$s,$g,$p,flat($w,$f),ceiling($w,$f),lasthigh($w,$f),sd52($w),ext($w),ride($i),doubler($i),$w-$f>=186?1:0) }
