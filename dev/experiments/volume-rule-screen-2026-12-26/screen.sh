#!/bin/sh
# usage: screen.sh <inputs dir> <bars dir> <work dir> <invested.tsv>   (inputs: k0..k4 -trades.csv, -eq.csv, k0-trade_audit.sexp)
# <invested.tsv> is x_inv.tsv from ../flat-ma-band-screen-2026-12-25/extra.sh (section 9). Set OUT to write summaries elsewhere.
set -eu
IN=$1; BARS=$2; W=$3; INV=$4; H=$(cd "$(dirname "$0")" && pwd); OUT=${OUT:-$H/summary}; T=$(printf '\t'); export LC_ALL=C
mkdir -p "$OUT" "$W"
set --; for k in 0 1 2 3 4; do set -- "$@" "$IN/k$k-eq.csv"; done; for k in 0 1 2 3 4; do set -- "$@" "$IN/k$k-trades.csv"; done
awk -f "$H/trades.awk" "$INV" "$@" >"$W/trades.tsv"
# trade_audit.sexp -> long candidates on each Friday an order was placed: symbol, Friday, volume ratio, funded(1)/skipped(0)
cat >"$W/listed.pl" <<'PL'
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
PL
perl "$W/listed.pl" <"$IN/k0-trade_audit.sexp" | sort -t"$T" -k1,1 -k2,2 >"$W/listed.tsv"
awk -v ROOT="$BARS" -v END_=2026-06-26 -f "$H/lib.awk" -f "$H/forward.awk" "$W/listed.tsv" >"$W/listings.tsv"
dist() { sort -n | awk '{v[NR]=$1;s+=$1;g+=$1>=50;p+=$1>0}END{q="\t";printf "%d\t%.2f\t%.2f\t%.2f\t%.2f\t%.0f\t%.1f\n",NR,s/NR,v[int(NR*.5)+1],v[int(NR*.1)+1],v[int(NR*.9)+1],100*p/NR,100*g/NR}'; }
bands="0:2 2:3 3:4 4:9999 2:9999"
{ printf 'ratio_from\tratio_to\tn\tmean\tmedian\tp10\tp90\tpct_up\tpct_50plus\n'
  for b in $bands; do lo=${b%:*}; hi=${b#*:}; printf '%s\t%s\t' "$lo" "$hi"; awk -F"$T" -v a="$lo" -v b="$hi" '$4!="NA"&&$4>=a&&$4<b&&!($1 in s){s[$1]=1;print $5}' "$W/trades.tsv" | dist; done; } >"$OUT/trades_by_ratio.tsv"
{ printf 'seed\tn_below2\tmean_below2\tn_2plus\tmean_2plus\n'; awk -F"$T" '$4!="NA"{g=$4>=2;n[$2,g]++;s[$2,g]+=$5}END{for(k=0;k<5;k++)printf "%d\t%d\t%.2f\t%d\t%.2f\n",k,n[k,0],s[k,0]/n[k,0],n[k,1],s[k,1]/n[k,1]}' "$W/trades.tsv"; } >"$OUT/trades_by_seed.tsv"
{ printf 'threshold\tfreed_cash\trows\tunique\tpct_days_over_60pct_invested\tdlog_mean\tseeds_positive\tseed_min\tseed_max\tloyo_min\tloyo_max\n'; for t in 2.0 2.5 3.0 4.0; do awk -v T=$t -f "$H/drop.awk" "$W/trades.tsv"; done; } >"$OUT/drop_below.tsv"
{ printf 'ratio_from\tratio_to\tweeks\tn\tmean\tmedian\tp10\tp90\tpct_up\tpct_50plus\n'
  for b in $bands; do lo=${b%:*}; hi=${b#*:}; for h in 6:4 7:8 8:12 9:26; do printf '%s\t%s\t%s\t' "$lo" "$hi" "${h#*:}"; awk -F"$T" -v a="$lo" -v b="$hi" -v c="${h%:*}" '$2>=a&&$2<b&&$c!="NA"&&$c!=""{print $c}' "$W/listings.tsv" | dist; done; done; } >"$OUT/listings_by_ratio.tsv"
{ printf 'split\tweeks\tclip\tn_a\tn_b\tlisting_weeks\tdiff_pp\tse_quarter\tloyo_min\tloyo_max\n'
  for s in ratio:2 ratio:2.5 ratio:3 ratio:4 age:2; do for h in 6:4 7:8 8:12 9:26; do for c in 0 60; do printf '%s\t%s\t%s\t' "$s" "${h#*:}" "$c"; awk -v mode="${s%:*}" -v T="${s#*:}" -v c="${h%:*}" -v CLIP=$c -f "$H/same_week.awk" "$W/listings.tsv"; done; done; done; } >"$OUT/same_week.tsv"
{ printf 'peak_age_weeks\tn\tmedian_ratio\n'; for a in 0 1 2 3 4 5 6 7; do printf '%s\t' $a; awk -F"$T" -v a=$a '$4!="NA"&&$4==a{print $2}' "$W/listings.tsv" | sort -n | awk '{v[NR]=$1}END{printf "%d\t%.2f\n",NR,v[int(NR/2)+1]}'; done; } >"$OUT/peak_age.tsv"
awk -F"$T" '$5!="NA"{n++;x=$5/$2-1;if(x<0)x=-x;if(x<.01)a++;if(x<.05)b++}$5=="NA"{m++}END{printf "listings\tno_bars\twithin_1pct\twithin_5pct\n%d\t%d\t%d\t%d\n",n+m,m,a,b}' "$W/listings.tsv" >"$OUT/ratio_replay.tsv"
