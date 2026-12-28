#!/bin/sh
# Flat-MA-band screen (#3883 D1/D2). Read-only. Rebuilds summary/*.tsv from private inputs.
#   IN    dir with k<K>-trades.csv, k<K>-trade_audit.sexp (trading-results, ad-splice-rescale-2026-12-22, arm REF)
#         and sho<K>.csv (trading-results, observatory/lifecycle/d7697dec5/obs-sho-1-k<K>-s0-lifecycle.csv), K=0..4
#   BARS  the repo's data/ directory (daily bars, CSV store)
#   WORK  scratch dir for the per-name intermediates; they carry prices and names, never commit them
set -eu
: "${IN:?}" "${BARS:?}" "${WORK:?}"
H=$(cd "$(dirname "$0")" && pwd)
OUT="$H/summary"
mkdir -p "$OUT" "$WORK"
T=$(printf '\t')
KS="0 1 2 3 4"
split_pairs() { tr -s ' \n' ' ' <"$1" | awk '{gsub(/\(\(entry \(\(symbol/,"\n&");print}'; }

# --- inputs -> flat tables
: >"$WORK/entries.u"; : >"$WORK/events.u"; : >"$WORK/trades.u"; : >"$WORK/shorts.u"
for k in $KS; do
  split_pairs "$IN/k$k-trade_audit.sexp" >"$WORK/pairs"
  awk -v k="$k" 'match($0,/\(\(entry \(\(symbol [^)]+\) \(entry_date [0-9-]+\) \(position_id [^)]+\)/){split(substr($0,RSTART,RLENGTH),a,/[() ]+/);s="NA";if(match($0,/\(ma_slope_pct [0-9.e+-]+/))s=substr($0,RSTART+14,RLENGTH-14)*100;print a[4]"\t"a[6]"\t"k"\t"a[8]"\t"s}' "$WORK/pairs" >>"$WORK/entries.u"
  awk -v k="$k" '{sym="";if(match($0,/\(\(entry \(\(symbol [^)]+/))sym=substr($0,RSTART+17,RLENGTH-17);gsub(/[() ]/,"",sym);n=split($0,r,/\(\(date /);for(i=2;i<=n;i++)if(r[i]~/reason Entered_tightening/){split(r[i],a,/[() ]+/);t="-";if(match(r[i],/tighten_trigger \(?[A-Za-z0-9_]+/)){t=substr(r[i],RSTART+16,RLENGTH-16);gsub(/\(/,"",t)};print sym"\t"a[1]"\t"k"\t"a[3]"\t"t}}' "$WORK/pairs" >>"$WORK/events.u"
  awk -F, -v k="$k" 'NR>1&&tolower($2)=="long"{print $1"\t"k"\t"$20"\t"$3"\t"$4"\t"$10"\t"$6"\t"$7"\t"$13}' "$IN/k$k-trades.csv" >>"$WORK/trades.u"
  awk -F, -v k="$k" 'NR>1&&$2=="short"{print $1"\t"$6"\t"k"\t"$4"\t"$5"\t"$15"\t"$16"\t"$17"\t"$11}' "$IN/sho$k.csv" >>"$WORK/shorts.u"
done
for f in entries events trades shorts; do sort -t"$T" -k1,1 "$WORK/$f.u" >"$WORK/$f.tsv"; done
for f in entries events shorts; do awk -v ROOT="$BARS" -f "$H/slope.awk" "$WORK/$f.tsv" >"$WORK/$f.slope.tsv"; done
HEAD="n${T}mean_clipped60${T}p10${T}p25${T}median${T}p75${T}p90${T}pct_positive"

# --- 1. does the recomputed slope match the audit?
{ printf 'entries\tno_bars\twithin_0.05pp\tworse\n'
  awk -F"$T" '{n++;if($6=="NA"){x++;next}d=$5-$6;if(d<0)d=-d;if(d<0.05)a++;else b++}END{printf "%d\t%d\t%d\t%d\n",n,x,a,b}' "$WORK/entries.slope.tsv"; } >"$OUT/validation.tsv"

# --- 2. slope at every tightening event
{ printf 'slope_4w_pct\ttrigger\tevents_5_seeds\n'
  awk -F"$T" '{x=$6;b=x=="NA"?"no bars":(x>0.5?"e >+0.5":(x>-0.5?"d -0.5..+0.5":(x>-1?"c -1.0..-0.5":(x>-1.5?"b -1.5..-1.0":"a <=-1.5"))));c[b"\t"$5]++}END{for(i in c)print i"\t"c[i]}' "$WORK/events.slope.tsv" | sort; } >"$OUT/tighten_events.tsv"

# --- 3. long entries by slope band
{ printf 'set\tslope_band\t%s\n' "$HEAD"
  awk -F"$T" 'NR==FNR{p[$2" "$3]=$6;next}(($3" "$4) in p)&&$5!="NA"{x=$5;k=x<1?"a 0.5-1":(x<1.5?"b 1-1.5":(x<2?"c 1.5-2":(x<3?"d 2-3":(x<5?"e 3-5":"f >5"))));print k"\t"p[$3" "$4]}' "$WORK/trades.tsv" "$WORK/entries.slope.tsv" | sort -t"$T" -k1,1 -k2,2n | awk -v TAG=long_entries_pnl -f "$H/dist.awk"; } >"$OUT/long_entries_by_slope.tsv"

# --- 4. D2: tighten earlier, at slope <= T, against the T=0.5 control
awk -v ROOT="$BARS" -f "$H/tighten_sim.awk" "$WORK/trades.tsv" >"$WORK/sim.tsv" 2>"$OUT/tighten_sim_coverage.txt"
{ printf 'T_pct\tn_changed\tunique_trades\tmean\tp10\tp25\tmedian\tp75\tp90\tpct_better\tsum_pp\tn_winners_ge50\tsum_winners_ge50\tk0\tk1\tk2\tk3\tk4\tloyo_min\tloyo_max\n'
  for t in 0.75 1.0 1.5 2.0; do
    awk -F"$T" -v T=$t '$1=="0.5"{c[$3" "$2]=$8}$1==T{k=$3" "$2;r[k]=$8;act[k]=$9;y[k]=substr($5,1,4);s[k]=$4" "$5;d[k]=$2}END{for(k in r){b=(k in c)?c[k]:act[k];e=r[k]-b;if(e>0.05||e<-0.05)print e"\t"d[k]"\t"y[k]"\t"act[k]"\t"s[k]}}' "$WORK/sim.tsv" | sort -n |
    awk -F"$T" -v T=$t '{a[++n]=$1;s+=$1;p[$2]+=$1;y[$3]+=$1;if($1>0)w++;u[$5]=1;if($4>=50){b++;bs+=$1}}END{for(i in u)nu++;lo=1e9;hi=-1e9;for(i in y){v=s-y[i];if(v<lo){lo=v;l=i};if(v>hi){hi=v;h=i}};printf "%s\t%d\t%d\t%.2f\t%.1f\t%.1f\t%.2f\t%.1f\t%.1f\t%.0f\t%.0f\t%d\t%.0f\t%.0f\t%.0f\t%.0f\t%.0f\t%.0f\t%.0f (drop %s)\t%.0f (drop %s)\n",T,n,nu,s/n,a[int(n*.1)+1],a[int(n*.25)+1],a[int(n*.5)+1],a[int(n*.75)+1],a[int(n*.9)+1],100*w/n,s,b,bs,p[0],p[1],p[2],p[3],p[4],lo,l,hi,h}'
  done; } >"$OUT/earlier_tightening.tsv"

# --- 5. listed shorts by slope band (seed 0: the listed pool is nearly the same in every seed), and placed (pooled)
{ printf 'set\tslope_band\t%s\n' "$HEAD"
  for h in 6 7 8; do for g in listed placed; do
    awk -F"$T" -v h=$h -v g=$g '((g=="listed"&&$3==0)||(g=="placed"&&$5=="true"))&&$h!=""&&$10!="NA"{x=$10;b=x>-0.5?"a >-0.5":(x>-1?"b -1..-0.5":(x>-1.5?"c -1.5..-1":(x>-2?"d -2..-1.5":(x>-3?"e -3..-2":(x>-5?"f -5..-3":"g <=-5")))));print b"\t"$h*100}' "$WORK/shorts.slope.tsv" | sort -t"$T" -k1,1 -k2,2n | awk -v TAG="${g}_$(( (h - 5) * 4 ))w" -f "$H/dist.awk"
  done; done; } >"$OUT/shorts_by_slope.tsv"

# --- 6. D1 on shorts: a wider band delays the short, it does not drop it
awk -F"$T" '$3==0' "$WORK/shorts.slope.tsv" | awk -v ROOT="$BARS" -f "$H/short_retime.awk" >"$WORK/retime.tsv"
{ printf 'set\tgroup\t%s\n' "$HEAD"
  for b in 1.0 1.5 2.0; do for c in 4 5; do
    w=$(( (c - 4) * 8 + 4 ))w
    awk -F"$T" -v b=$b -v c=$c '$1==b&&$c!="NA"{print $3" from_listing\t"$c;if($3=="reached"&&$(c+2)!="NA"){print "reached from_wait\t"$(c+2);print "reached paired_diff\t"$(c+2)-$c}}' "$WORK/retime.tsv" | sort -t"$T" -k1,1 -k2,2n | awk -v TAG="b=$b $w" -f "$H/dist.awk"
  done; done; } >"$OUT/short_wait_groups.tsv"
{ printf 'b_pct\thorizon\tn\tmean_at_listing\tmean_wait\tdiff\tloyo_min\tloyo_max\tyears_wait_better\n'
  for b in 1.0 1.5 2.0; do for c in 4 5; do awk -v b=$b -v c=$c -f "$H/wait_policy.awk" "$WORK/retime.tsv"; done; done; } >"$OUT/short_wait_policy.tsv"
