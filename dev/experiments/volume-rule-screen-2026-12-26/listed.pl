# trade_audit.sexp -> long candidates seen on each placement Friday: symbol, Friday, volume ratio, funded(1)/skipped(0)
undef $/; $_ = <STDIN>; s/\s+/ /g;
for my $p (split /(?=\(\(entry \(\(symbol )/) {
  next unless $p =~ /^\(\(entry \(\(symbol ([^)]+)\)/; my $s = $1; $s =~ s/[ ()"]//g;
  my ($d) = $p =~ /\(placement_date ([\d-]+)\)/ or next;
  my ($head, $alt) = split /\(alternatives_considered /, $p, 2;
  if ($head =~ /\(side Long\)/i && $head =~ /\(volume_ratio \(([\d.e+-]+)\)\)/) { $o{"$s\t$d"} = "$1\t1" }
  while (defined $alt && $alt =~ /\(\(symbol ([^)]+)\) \(side Long\)(.*?)(?=\(\(symbol |$)/g) {
    my ($q, $r) = ($1, $2); $q =~ s/[ ()"]//g;
    $o{"$q\t$d"} //= "$1\t0" if $r =~ /\(volume_ratio \(([\d.e+-]+)\)\)/;
  }
}
print "$_\t$o{$_}\n" for sort keys %o;
