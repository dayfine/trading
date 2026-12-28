#!/bin/sh
# Rebuilds every derived number in the half-ticket reading from the lane's artifacts.
#
#   TR=<trading-results clone> REPO=<trading checkout> BARS=<local bar store, data/> sh run.sh <empty work dir>
#
# Reads TR/dev/experiments/observatory/runs/{e2778c7cf,d7697dec5} (private), the T-bill series and two public
# macrodiff tables in REPO, and daily bars and dividends in BARS (private). Needs gawk; takes about 100 seconds.
# The work dir ends up holding vendor-priced daily marks: keep it out of every repo. derived.txt holds only
# percentages, log ratios, counts, tickers and dates. inputs.md5 lists the md5 of the private lane files, of the SPY bars, and one md5 over all other bar files read.
set -eu
: "${TR:?}" "${REPO:?}" "${BARS:?}"
here=$(cd "$(dirname "$0")" && pwd)
out=${1:?usage: run.sh <work dir>}
mkdir -p "$out"; cd "$out"
G=${GAWK:-gawk}
R=$TR/dev/experiments/observatory/runs/e2778c7cf
O=$TR/dev/experiments/observatory/runs/d7697dec5
T=$TR/dev/experiments/observatory/reads/half-ticket@e2778c7cf
W=$TR/dev/experiments/observatory/drift/e2778c7cf-vs-d7697dec5
E=$REPO/dev/experiments
TAB=$(printf '\t')
seeds="0 1 2 3 4"
say() { printf '\n== %s\n' "$1"; }

# ---- inputs, flattened (private)
: > pos.tsv; : > splits.tsv; : > nav.tsv; : > actual.txt; : > winmdd.tsv; : > refused.txt; : > rej.tsv
for a in S half-ticket; do for k in $seeds; do
  p=$R/$a/obs-$a-k$k-s0; t=$a-k$k
  awk -F, -v r="$t" 'BEGIN{OFS="\t"} NR>1{print r,$1,$3,$4,$8,$6,$7,$9,$25,$13,$10,$17,$20,$22}' "$p-trades.csv" >> pos.tsv
  awk -F, -v r="$t" 'BEGIN{OFS="\t"} NR>1{print r,$1,$3,"OPEN",$5,$4,"",0,0,"open","","","",""}' "$p-open_positions.csv" >> pos.tsv
  awk -F, -v r="$t" 'BEGIN{OFS="\t"} NR>1{print r,$1,$2,$3}' "$p-splits.csv" >> splits.tsv
  awk -F, -v r="$t" 'NR>1{printf "%s\t%s\t%s\n",r,$1,$2}' "$p-equity_curve.csv" >> nav.tsv
  awk -v ARM="$a" -v K="$k" -f "$here/winmdd.awk" "$p-equity_curve.csv" >> winmdd.tsv
  echo "$a $k $(grep -c 'Insufficient cash for trade' "$p.log" || true)" >> refused.txt
  grep -o 'portfolio rejected fill for [A-Za-z0-9._-]* (side=[A-Za-z.]* qty=[0-9.]* price=[0-9.]*)' "$p.log" | tr -d '()' | sed 's/side=//; s/qty=//; s/price=//' | awk -v r="$t" 'BEGIN{OFS="\t"}{print r,$5,$7,$8}' >> rej.tsv
  tr '()\n' '   ' < "$p-actual.sexp" | awk -v a="$a" -v k="$k" '{for(i=1;i<NF;i++)v[$i]=$(i+1); print a,k,v["total_return_pct"],v["max_drawdown_pct"],v["total_trades"],v["sharpe_ratio"],v["calmar_ratio"]}' >> actual.txt
done; done
cut -d, -f1 "$R/S/obs-S-k0-s0-equity_curve.csv" | tail -n +2 > cal.txt
cut -f2 pos.tsv | sort -u | while read -r s; do
  f=$(printf %s "$s" | cut -c1); l=$(printf %s "$s" | tail -c1)
  echo "$s $BARS/$f/$l/$s/data.csv $BARS/$f/$l/$s/dividends.csv"
done > syms.lst
macro() { tr -d '()' < "$1" | awk '{for(i=1;i<=NF;i++){if($i=="date")d=$(i+1); if($i=="trend")print d"\t"$(i+1)}}'; }
macro "$R/S/obs-S-k0-s0-macro_trend.sexp" > macro.tsv
macro "$O/S/obs-S-k0-s0-macro_trend.sexp" > macro_old.tsv
awk -F'\t' 'BEGIN{OFS="\t"}{print $1,$3,$5*$6}' pos.tsv > buys.tsv
for f in 10 35; do "$G" -v FEE=$f -f "$here/rate.awk" "$REPO/trading/test_data/macro/tbill_3m_dtb3.csv" cal.txt > rate$f.tsv; done
awk -F'\t' 'BEGIN{OFS="\t"}{print $1,0,$3}' rate10.tsv > rate0.tsv
"$G" -f "$here/marks.awk" cal.txt splits.tsv pos.tsv syms.lst
"$G" -f "$here/daily.awk" rate10.tsv posday.tsv nav.tsv > daily.tsv 2> dailychk.txt
"$G" -f "$here/contrib.awk" daily.tsv posday.tsv pos.tsv 2> contribchk.txt
"$G" -f "$here/spy.awk" rate10.tsv cal.txt "$BARS/S/Y/SPY/data.csv" > spy.txt
for b in d7697dec5 e2778c7cf; do for k in $seeds; do
  awk -F, -v B=$b -v K="$k" 'NR==1{for(i=1;i<=NF;i++)h[$i]=i;next}{print B,K,$h["symbol"],$h["entry_date"],$h["exit_date"],$h["pnl_percent"]}' "$TR/dev/experiments/observatory/runs/$b/S/obs-S-k$k-s0-trades.csv"
done; done > drift_tr.txt
for b in d7697dec5 e2778c7cf; do for k in $seeds; do
  awk -F, -v B=$b -v K="$k" 'NR==1{for(i=1;i<=NF;i++)h[$i]=i;next}{print B,K,$h["symbol"],$h["entry_date"],"OPEN"}' "$TR/dev/experiments/observatory/runs/$b/S/obs-S-k$k-s0-open_positions.csv"
done; done > drift_op.txt

# ---- derived numbers (price-free)
{
say "headline: ten actual.sexp files"; "$G" -f "$here/headline.awk" actual.txt
say "the lane's per-seed row (seeds.tsv), k0..k4"; "$G" -f "$here/seeds.awk" "$T/seeds.tsv"
say "yearly D per seed (years-kK.tsv), k0..k4; bull or bear is SPY's price-only year"; "$G" -f "$here/years.awk" "$T"/years-k[0-4].tsv
say "reconstruction check: my totals over the simulator's (summary.sexp), largest unexplained day, share of log growth left over"
for a in S half-ticket; do for k in $seeds; do
  s=$R/$a/obs-$a-k$k-s0-summary.sexp
  i=$(grep -o 'cashinteresttotal [0-9.]*' "$s" | awk '{print $2}'); d=$(grep -o 'dividendincometotal [0-9.]*' "$s" | awk '{print $2}')
  awk -v r="$a-k$k" -v i="$i" -v d="$d" 'FNR==NR{if($1==r){a=$3/i;b=$7/d;m=$13;o=$15} next} $1==r{printf "%s interest ratio %.4f dividend ratio %.4f largest daily residual %s on %s log remainder %s\n",r,a,b,m,o,$NF}' dailychk.txt contribchk.txt
done; done
say "max drawdown dates, and every episode of 12 % or more (peak, trough, recovery)"
for a in S half-ticket; do for k in $seeds; do awk -v TAG="$a-k$k" -v MIN=0.12 -f "$here/dd.awk" "$R/$a/obs-$a-k$k-s0-equity_curve.csv"; done; done
say "max drawdown inside nine fixed windows, peak reset at each window start: arm seed window pct dates"; cat winmdd.tsv
say "paired window differences, k0..k4"
"$G" -F'\t' '{v[$1,$2,$3]=$4; if(!($3 in s)){s[$3]=1;w[++n]=$3}} END{for(i=1;i<=n;i++){printf "%s",w[i]; for(k=0;k<5;k++){d=v["half-ticket",k,w[i]]-v["S",k,w[i]]; t[k+1]=d; if(d<0)c++; q++; printf " %+.1f",d} asort(t); printf " | median %+.1f\n",t[3]} printf "half-ticket shallower in %d of %d window-seed pairs\n",c,q}' winmdd.tsv
"$G" -f "$here/exdd.awk" winmdd.tsv
say "S / half-ticket / constant S + T-bill blends (T-bill less 10 bp)"; "$G" -f "$here/blend.awk" rate10.tsv daily.tsv
say "what a point of max drawdown costs, by route"; "$G" -f "$here/blend.awk" rate10.tsv daily.tsv | "$G" -f "$here/price.awk"
for f in 35 0; do say "same comparison, cash leg variant: rate$f"; "$G" -f "$here/blend.awk" rate$f.tsv daily.tsv | sed -n '/half-ticket minus/,$p'; done
say "rebalancing, fixed weights, cross-seed pairs"; "$G" -f "$here/blend2.awk" rate10.tsv daily.tsv
say "worst periods: S, half-ticket, exposure-matched blend"; "$G" -f "$here/bworst.awk" rate10.tsv daily.tsv
say "three worst days of each run, with the share invested the evening before"; "$G" -f "$here/days.awk" daily.tsv
say "8 August 2011 up close"; "$G" -v D=2011-08-08 -v EVE="2011-08-03 2011-08-04 2011-08-05 2011-08-08" -f "$here/daylook.awk" daily.tsv posday.tsv
say "growth by calendar block, and yearly regression of D on S"; "$G" -f "$here/blkgrow.awk" rate10.tsv daily.tsv
say "leave one year out, leave one seed out"; "$G" -f "$here/loo.awk" rate10.tsv daily.tsv
say "monthly regression and block bootstrap"; "$G" -f "$here/reg.awk" rate10.tsv daily.tsv
say "exposure against mix, by macro state"; "$G" -f "$here/expo.awk" rate10.tsv macro.tsv posday.tsv daily.tsv buys.tsv
say "exposure by year"; "$G" -f "$here/expyr.awk" daily.tsv
say "exposure and return by SPY regime and period (UP / MIXED / DOWN, lagged one week)"; "$G" -f "$here/rv2.awk" "$BARS/S/Y/SPY/data.csv" spyret.tsv daily.tsv
say "share of days above 70 % and 95 % invested"
awk -F'\t' '{e=$4/$3; r=$1; n[r]++; if(e>0.7)a[r]++; if(e>0.95)b[r]++} END{for(r in n)printf "%s above70 %.3f above95 %.3f\n",r,a[r]/n[r],b[r]/n[r]}' daily.tsv | sort
say "names held, and buys refused for lack of cash (runner logs), k0..k4"; "$G" -f "$here/held.awk" daily.tsv refused.txt
say "buys S had a ticket for but could not pay at the fill, and what they made in half-ticket"; "$G" -f "$here/refused.awk" splits.tsv rej.tsv contrib.tsv pos.tsv
say "is it the same book: overlap of holdings, same seed and day"; "$G" -f "$here/overlap.awk" daily.tsv posday.tsv posday.tsv
say "how alike an arm's five seeds are"; "$G" -f "$here/common.awk" contrib.tsv
say "single-name risk"; "$G" -f "$here/single.awk" daily.tsv posday.tsv
say "one-bar price errors while a name was held (ratios only)"; "$G" -f "$here/badbar.awk" syms.lst splits.tsv pos.tsv | sort
say "two names held at once that are really one"; "$G" -f "$here/twins.awk" posday.tsv | sort
say "validator V7 and V13 counts, k0..k4, and each V13 fill against its day's bar (ratios only)"; "$G" -f "$here/v13.awk" splits.tsv pos.tsv "$R"/*/obs-*-s0-validator.sexp.md
say "entry weight as % of NAV, all seeds"; "$G" -f "$here/wt.awk" nav.tsv pos.tsv
say "entry weight of the same trade, half-ticket over S"; "$G" -f "$here/ratio.awk" nav.tsv pos.tsv
say "how full S was the day before each half-ticket entry"; "$G" -f "$here/room.awk" daily.tsv contrib.tsv
say "D split into parts that add to it, k0..k4"; "$G" -f "$here/dsum.awk" contrib.tsv contribchk.txt
say "D by trade class (exact log contributions)"; "$G" -f "$here/classes.awk" contrib.tsv; "$G" -f "$here/shr.awk" contrib.tsv; sort contribchk.txt
say "added trades: concentration"; "$G" -f "$here/armonly.awk" contrib.tsv
say "added trades against shared trades, distinct trades across seeds"; "$G" -f "$here/addtest.awk" contrib.tsv
say "per-trade returns inside half-ticket"; "$G" -f "$here/dist.awk" contrib.tsv contrib.tsv
say "trade classes by entry period"; "$G" -f "$here/addyr.awk" contrib.tsv
say "traced trades"; "$G" -v WANT="APPS@2020-06-15 CRS@2024-04-22 INVX@2005-10-12 ADMA@2023-12-19 MSTR@2020-10-12 NFLX@2010-02-25 NEM@2002-03-06 SMSC@2007-04-23 BASFY@2017-09-08 GC@2020-04-06" -f "$here/trace2.awk" daily.tsv contrib.tsv pos.tsv
say "every entry each run made around four of those dates"; "$G" -v WIN="APPS:2020-06-08:2020-06-22 CRS:2024-04-12:2024-04-26 INVX:2005-10-03:2005-10-21 SMSC:2007-04-16:2007-04-27" -f "$here/near.awk" nav.tsv contrib.tsv pos.tsv
say "D in 2020 by name, k0..k4"; "$G" -v Y=2020 -v NAME=APPS -f "$here/yearname.awk" daily.tsv posday.tsv
say "the cash leg"; "$G" -f "$here/tbill.awk" rate10.tsv
say "SPY with dividends on the run calendar"; cat spy.txt; "$G" -f "$here/spyblend.awk" rate10.tsv spyret.tsv
say "baseline drift: macro verdicts, old build + #3874 diff + #3917 diff against the new build"
"$G" -f "$here/compose.awk" macro_old.tsv macro.tsv "$E/momentum-index-period-2026-12-15/results/k0/mi-MI40-k0-s0-macrodiff.tsv" "$E/index-prior-stage-2026-12-26/results/k0/ips-IP-k0-s0-macrodiff.tsv"
say "weeks with no macro record (same in both arms and all seeds)"; "$G" -f "$here/gaps.awk" macro.tsv
say "baseline drift: trades"; "$G" -f "$here/dtr.awk" drift_tr.txt drift_op.txt
say "baseline drift by period (drift years-kK.tsv), and named trades by build"; "$G" -f "$here/drift2.awk" "$W"/years-k[0-4].tsv drift_tr.txt drift_op.txt
} > derived.txt
# ---- what was read (md5 only)
md5of() { if command -v md5sum >/dev/null; then md5sum "$1" | cut -d' ' -f1; else md5 -q "$1"; fi; }
md5in() { if command -v md5sum >/dev/null; then md5sum | cut -d' ' -f1; else md5 -q; fi; }
{
for f in "$R"/*/obs-*-s0-trades.csv "$R"/*/obs-*-s0-equity_curve.csv "$R"/*/obs-*-s0-open_positions.csv "$R"/*/obs-*-s0-splits.csv "$R"/*/obs-*-s0-validator.sexp.md "$R"/*/obs-*-s0.log "$O"/S/obs-*-s0-trades.csv "$O"/S/obs-*-s0-open_positions.csv "$T"/seeds.tsv "$T"/years-k[0-4].tsv "$W"/years-k[0-4].tsv; do
  printf '%s  trading-results/%s\n' "$(md5of "$f")" "${f#"$TR"/}"
done
printf '%s  bar-store/S/Y/SPY/data.csv\n' "$(md5of "$BARS/S/Y/SPY/data.csv")"
printf '%s  bar-store: data.csv and dividends.csv of the %d symbols held, joined in name order\n' "$(while read -r s b v; do cat "$b" "$v" 2>/dev/null || true; done < syms.lst | md5in)" "$(grep -c . syms.lst)"
} > inputs.md5
echo "wrote $out/derived.txt and $out/inputs.md5"
