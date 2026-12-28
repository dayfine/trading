#!/bin/sh
# Robustness tables for the flat-MA-band screen (#3883 D1/D2). Run after screen.sh, which writes the intermediates in WORK. Read-only; output is aggregate only.
#   IN BARS WORK  as in screen.sh, plus IN/k<K>-eq.csv (asr-REF-k<K>-s0-equity_curve.csv) and IN/k0-macro_trend.sexp (asr-REF-k0-s0-macro_trend.sexp)
#   OUT           directory for the tables
#   SEC           optional subset of the sections: sim tighten shorts entries index sector cash (tighten and cash need sim once, sector needs entries once)
set -eu
: "${IN:?}" "${BARS:?}" "${WORK:?}" "${OUT:?}"
H=$(cd "$(dirname "$0")" && pwd); T=$(printf '\t'); W="$WORK"; D="$BARS"; mkdir -p "$OUT"
a() { awk -F"$T" "$@"; }
want() { case " ${SEC:-all} " in *" all "*|*" $1 "*) return 0 ;; esac; return 1; }
SIG="0.75 1.0 1.5 2.0 late"
tr '()' '  ' <"$IN/k0-macro_trend.sexp" | awk '{for(i=1;i<=NF;i++){if($i=="date")d=$(i+1);if($i=="trend")print d"\t"$(i+1)}}' >"$W/k0-trend.tsv"

if want sim; then # --- simulation with extra columns, the change list against the T=0.5 control, and trade weights
awk -v ROOT="$D" -v INCL=0 -f "$H/lib.awk" -f "$H/tighten_sim2.awk" "$W/trades.tsv" >"$W/x_sim.tsv" 2>/dev/null
awk -v ROOT="$D" -v INCL=1 -f "$H/lib.awk" -f "$H/tighten_sim2.awk" "$W/trades.tsv" >"$W/x_sim_all.tsv" 2>/dev/null
awk -v ROOT="$D" -f "$H/lib.awk" -f "$H/excluded.awk" "$W/trades.tsv" >"$W/x_excl.tsv"
chg() { a -v OFS="$T" '$1=="0.5"{c[$3" "$2]=$7;f[$3" "$2]=$13;next}{n++;t[n]=$1;k[n]=$2;p[n]=$3;u[n]=$4" "$5;y[n]=substr($5,1,4);r[n]=$7;act[n]=$8;b[n]=$12;fr[n]=$13}END{for(i=1;i<=n;i++){j=p[i]" "k[i];e=r[i]-((j in c)?c[j]:act[i]);if(e>0.05||e<-0.05)print t[i],e,k[i],y[i],act[i],u[i],b[i],fr[i]-((j in f)?f[j]:0),p[i]}}' "$1"; }
chg "$W/x_sim.tsv" >"$W/x_chg.tsv"; chg "$W/x_sim_all.tsv" >"$W/x_chg_all.tsv"
: >"$W/x_w.tsv"
for k in 0 1 2 3 4; do awk -F, -v k=$k 'NR==FNR{if(FNR>1){d[++n]=$1;v[n]=$2}next}FNR>1&&tolower($2)=="long"{lo=1;hi=n;while(lo<hi){m=int((lo+hi+1)/2);if(d[m]<=$3)lo=m;else hi=m-1}print $20"\t"k"\t"$6*$8/v[lo]"\t"$5"\t"$10}' "$IN/k$k-eq.csv" "$IN/k$k-trades.csv" >>"$W/x_w.tsv"; done
fi

if want tighten; then
# --- 1. does the T=0.5 control reproduce the audited tightening?
{ printf 'check\tn\n'
  a 'FILENAME~/events/{ev[$4" "$3]=$2;next}FILENAME~/trades/{en[$3" "$2]=$4;next}$1=="0.5"{j=$3" "$2;s++;in_[j]=1;if(j in ev){m++;if(ev[j]==$18)d++}else x++;g=$7-$8;if(g>1||g<-1){o++;u[$4" "$5]=1;S+=g}}
   END{for(j in ev)if(!(j in in_)){if(ev[j]<=en[j])b++;else c++}for(i in u)nu++;print "simulated tightenings\t"s"\nof these audited\t"m"\naudited, same day\t"d"\nnot audited\t"x+0"\naudited but not simulated, on or before the entry day\t"b"\naudited but not simulated, other (excluded trades)\t"c"\nsimulated exits more than 1 pp off the real exit\t"o"\n  unique trades among them\t"nu"\n  sum of the differences, pp\t"sprintf("%.0f",S)}' "$W/events.tsv" "$W/trades.tsv" "$W/x_sim.tsv"; } >"$OUT/control_vs_audit.tsv"

# --- 2. arming: when does each trigger fire, and what is left of the gain by then? gain columns: trades armed more than 60 bars after entry; last four: the same trades under every trigger
{ printf 'signal\tarmed\tarmed_unique\tcut\tpct_armed_within_10_bars\tpct_entry_slope_le_T\tuncut_but_real_exit_above_stop\tarmed_after_60_bars\tpeak_gain\topen_gain_at_arming\tsame_trades\tbars_earlier\topen_gain_at_T\topen_gain_at_0.5\n'
  for t in 0.5 $SIG; do a -v t=$t '$1=="0.5"&&$12>60{b0[$3" "$2]=$12;o0[$3" "$2]=$11}$1==t{n++;u[$4" "$5]=1;if($15=="cut")c++;else if($14=="stop_loss"&&$17>$16*1.001)z++;if($12<=10)e++;if(t!="late"&&$9<=t+0)l++;if($12>60){m++;P+=$10;O+=$11}B[$3" "$2]=$12;G[$3" "$2]=$11}
   END{for(i in u)nu++;for(j in b0)if(j in B){s++;d+=b0[j]-B[j];g+=G[j];h+=o0[j]}printf "%s\t%d\t%d\t%d\t%.0f\t%s\t%d\t%d\t%.1f\t%.1f\t%d\t%.1f\t%.1f\t%.1f\n",t,n,nu,c,100*e/n,(t=="late"?"NA":sprintf("%.0f",100*l/n)),z,m,P/m,O/m,s,d/s,g/s,h/s}' "$W/x_sim.tsv"; done; } >"$OUT/tighten_arming.tsv"

# --- 3. the change list de-duplicated to unique trades, its concentration, and the NAV scale: first-order change in log NAV per seed, without and with
#        the freed bars earning the book's average return per bar
{ printf 'signal\trows\tunique\tsum_pp\tloyo_min\tloyo_max\tseeds_negative\tunique_mean\tunique_median\tunique_pct_better\tworst3_unique_sum_pp\tleave_one_trade_out_min\tleave_one_trade_out_max\tdlnnav_mean\tdlnnav_min\tdlnnav_max\tredeployed_mean\tredeployed_min\tredeployed_max\tbreakeven_pp_per_bar\tbook_pp_per_bar\n'
  for t in $SIG; do a -v t=$t 'FILENAME~/x_w/{w[$1" "$2]=$3;PP+=$5;DD+=$4;next}$1==t{n++;s+=$2;k[$3]+=$2;y[$4]+=$2;us[$6]+=$2;un[$6]++;L[$3]+=w[$9" "$3]*$2/100;R[$3]+=w[$9" "$3]*$8/100;F+=$8}
   function mm(A, i){MI=1e9;MA=-1e9;MM=0;for(i=0;i<5;i++){MM+=A[i]/5;if(A[i]<MI)MI=A[i];if(A[i]>MA)MA=A[i]}return sprintf("%.3f\t%.3f\t%.3f",MM,MI,MA)}
   END{bk=PP/(DD*252/365.25);lo=1e9;hi=-1e9;for(i in y){v=s-y[i];if(v<lo)lo=v;if(v>hi)hi=v}for(i in k)if(k[i]<0)g++;for(i in us){m[++q]=us[i]/un[i];z[q]=us[i];M+=m[q];if(m[q]>0)b++}
    for(i=2;i<=q;i++){x=m[i];for(j=i-1;j>0&&m[j]>x;j--)m[j+1]=m[j];m[j+1]=x}for(i=2;i<=q;i++){x=z[i];for(j=i-1;j>0&&z[j]>x;j--)z[j+1]=z[j];z[j+1]=x}
    for(i=0;i<5;i++)E[i]=L[i]+R[i]*bk
    printf "%s\t%d\t%d\t%.0f\t%.0f\t%.0f\t%d\t%.2f\t%.2f\t%.0f\t%.0f\t%.2f\t%.2f\t%s\t%s\t%.3f\t%.3f\n",t,n,q,s,lo,hi,g+0,M/q,m[int(q*.5)+1],100*b/q,z[1]+z[2]+z[3],(M-m[q])/(q-1),(M-m[1])/(q-1),mm(L),mm(E),-s/F,bk}' "$W/x_w.tsv" "$W/x_chg.tsv"; done; } >"$OUT/tighten_robustness.tsv"
{ printf 'signal\trows\tunique\tsum_pp\tloyo_min\tloyo_max\n'
  for t in $SIG; do a -v t=$t '$1==t{n++;s+=$2;y[$4]+=$2;u[$6]=1}END{lo=1e9;hi=-1e9;for(i in y){v=s-y[i];if(v<lo)lo=v;if(v>hi)hi=v}for(i in u)q++;printf "%s\t%d\t%d\t%.0f\t%.0f\t%.0f\n",t,n,q,s,lo,hi}' "$W/x_chg_all.tsv"; done; } >"$OUT/tighten_with_excluded.tsv"
{ printf 'group\trows\tunique\tboth_fills_inside_the_days_range\tmean_pnl\tn_ge50\tn_ge100\n'
  a '$1=="kept"||$1=="excluded"{g=$1;n[g]++;if(!((g,$2,$5) in u)){u[g,$2,$5]=1;q[g]++}s[g]+=$7;if($13==1&&$14==1)r[g]++;if($7>=50)h[g]++;if($7>=100)c[g]++}END{for(g in n)printf "%s\t%d\t%d\t%d\t%.2f\t%d\t%d\n",g,n[g],q[g],r[g],s[g]/n[g],h[g],c[g]}' "$W/x_excl.tsv" | sort; } >"$OUT/excluded_rows.tsv"

# --- 4. the same list split by how long after entry the stop was armed
{ printf 'signal\tarmed_after_bars\trows\tunique\tsum_pp\tloyo_min\tloyo_max\tdlnnav_mean\tredeployed_mean\n'
  for t in $SIG; do for m in 0 20 30 40 60 80 120; do a -v t=$t -v M=$m 'FILENAME~/x_w/{w[$1" "$2]=$3;PP+=$5;DD+=$4;next}$1==t&&$7>M{n++;s+=$2;y[$4]+=$2;u[$6]=1;L+=w[$9" "$3]*$2/500;R+=w[$9" "$3]*$8/500}END{lo=1e9;hi=-1e9;for(i in y){v=s-y[i];if(v<lo)lo=v;if(v>hi)hi=v}for(i in u)q++;if(n)printf "%s\t%s\t%d\t%d\t%.0f\t%.0f\t%.0f\t%.3f\t%.3f\n",t,M,n,q,s,lo,hi,L,L+R*PP/(DD*252/365.25)}' "$W/x_w.tsv" "$W/x_chg.tsv"; done; done; } >"$OUT/tighten_maturity.tsv"
{ printf 'exit_trigger\ttrades_5_seeds\tpct\n'; a '{c[$9]++;n++}END{for(i in c)printf "%s\t%d\t%.1f\n",i,c[i],100*c[i]/n}' "$W/trades.tsv" | sort -t"$T" -k2,2nr; } >"$OUT/exit_mix.tsv"
fi

if want shorts; then # --- 5. wait policy with clustered errors, same-week comparison, unique placed trades
awk -F"$T" '$3==0' "$W/shorts.slope.tsv" | awk -v ROOT="$D" -f "$H/lib.awk" -f "$H/short_retime2.awk" >"$W/retime2.tsv"
{ printf 'b_pct\thorizon\tn\tdiff\tse_quarter\tquarters\tdetectable_80pct\n'; for b in 1.0 1.5 2.0; do for c in 4 5; do awk -v b=$b -v c=$c -f "$H/wait_se.awk" "$W/retime2.tsv"; done; done; } >"$OUT/short_wait_clustered.tsv"
# the lifecycle returns are raw-close returns: measure that, then use adjusted closes for everything below
awk -v ROOT="$D" -f "$H/lib.awk" -f "$H/short_basis.awk" "$W/shorts.slope.tsv" >"$W/shorts.basis.tsv"
a -v OFS="$T" '{for(h=6;h<=8;h++){v=$(1+2*h);$h=v=="NA"?"":v}NF=12;print}' "$W/shorts.basis.tsv" >"$W/shorts.adj.tsv"
{ printf 'horizon\tlisted_seed0\tequals_raw_close_return\tequals_adjusted_close_return\toff_by_more_than_5pp\toff_by_more_than_20pp\tmean_lifecycle_minus_adjusted_pp\n'
  a 'function ab(x){return x<0?-x:x}$3==0&&$10!="NA"{for(h=6;h<=8;h++){v=$(1+2*h);r=$(2+2*h);if($h==""||v=="NA")continue;d=$h-v;n[h]++;s[h]+=d;if(ab($h-r)<0.002)R[h]++;if(ab(d)<0.002)A[h]++;if(ab(d)>0.05)f[h]++;if(ab(d)>0.2)t[h]++}}END{for(h=6;h<=8;h++)printf "%dw\t%d\t%d\t%d\t%d\t%d\t%.2f\n",(h-5)*4,n[h],R[h],A[h],f[h],t[h],100*s[h]/n[h]}' "$W/shorts.basis.tsv"; } >"$OUT/short_return_basis.tsv"
{ printf 'set\tslope_band\tn\tmean_clipped60\tp10\tp25\tmedian\tp75\tp90\tpct_positive\n'
  for h in 6 7 8; do for g in listed placed; do
    a -v h=$h -v g=$g '((g=="listed"&&$3==0)||(g=="placed"&&$5=="true"))&&$h!=""&&$10!="NA"{x=$10;b=x>-0.5?"a >-0.5":(x>-1?"b -1..-0.5":(x>-1.5?"c -1.5..-1":(x>-2?"d -2..-1.5":(x>-3?"e -3..-2":(x>-5?"f -5..-3":"g <=-5")))));print b"\t"$h*100}' "$W/shorts.adj.tsv" | sort -t"$T" -k1,1 -k2,2n | awk -v TAG="${g}_$(( (h - 5) * 4 ))w" -f "$H/dist.awk"
  done; done; } >"$OUT/shorts_by_slope_adjusted.tsv"
{ printf 'shallow_band\thorizon\tn\tweeks\tdiff\tse_quarter\tloyo_min\tloyo_max\tequal_week_diff\tequal_week_se\n'; for x in -1 -1.5 -2; do for h in 6 7 8; do awk -v h=$h -v HI=$x -f "$H/within_week.awk" "$W/shorts.adj.tsv"; done; done; } >"$OUT/short_same_week.tsv"
{ printf 'slope_band\trows\tunique\tweeks\tclipped60_4w\tclipped60_8w\tclipped60_12w\n'
  a '$5=="true"&&$10!="NA"{x=$10;b=x>-0.5?"a >-0.5":(x>-1?"b -1..-0.5":(x>-1.5?"c -1.5..-1":(x>-2?"d -2..-1.5":(x>-3?"e -3..-2":(x>-5?"f -5..-3":"g <=-5")))));r[b]++;if(($1" "$2) in s)next;s[$1" "$2]=1;n[b]++;if(!((b" "$2) in wk)){wk[b" "$2]=1;ww[b]++}for(h=6;h<=8;h++)if($h!=""){v=$h*100;v=v>60?60:(v<-60?-60:v);S[b,h]+=v;N[b,h]++}}END{for(b in n){printf "%s\t%d\t%d\t%d",b,r[b],n[b],ww[b];for(h=6;h<=8;h++)printf "\t%s",N[b,h]?sprintf("%.2f",S[b,h]/N[b,h]):"NA";print ""}}' "$W/shorts.adj.tsv" | sort; } >"$OUT/placed_short_unique.tsv"
fi

if want entries; then # --- 6. D1 on the entry score: replay the stage sequence with a wider lower band, relabel "Stage 1 -> 2" (30 points) and "early Stage 2" (15)
sort -t"$T" -k1,1 -k2,2 "$W/entries.tsv" | awk -v ROOT="$D" -f "$H/lib.awk" -f "$H/stage_replay.awk" >"$W/stage_replay.tsv"
: >"$W/entry_label.tsv"; : >"$W/entry_sector.tsv"
for k in 0 1 2 3 4; do tr -s ' \n' ' ' <"$IN/k$k-trade_audit.sexp" | awk '{gsub(/\(\(entry \(\(symbol/,"\n&");print}' >"$W/pairs1"; awk -v k=$k -f "$H/entry_label.awk" "$W/pairs1" >>"$W/entry_label.tsv"; awk -v k=$k -f "$H/entry_sector.awk" "$W/pairs1" >>"$W/entry_sector.tsv"; done
{ printf 'lower_band\tgroup\taudited_entries\tfilled\tfilled_unique\tmean_pnl\tmedian_pnl\tn_ge50\n'
  for b in 1 2 3; do a -v b=$b 'FILENAME~/stage_replay/{for(i=1;i<=3;i++){st=$(3*i);w=$(3*i+1);p=$(3*i+2);L[$1" "$2,i]=(st==2&&w==1&&p==1)?"S1S2":"early"}next}FILENAME~/trades/{P[$3" "$2]=$6;next}($3" "$4,1) in L{o=$5;j=$3" "$4;r=L[j,1];if(o!="none"){print "0 replay reproduces the audited label\t"(r==o?"yes":"no")"\t\t"$3" "$4;}
    n=L[j,b];g=(r=="S1S2"&&n!="S1S2")?"30 -> 15":((r!="S1S2"&&n=="S1S2")?"15 -> 30":(r=="S1S2"?"stays 30":"stays 15"));print "1 "g"\t\t"((($2" "$1) in P)?P[$2" "$1]:"")"\t"$3" "$4}' "$W/stage_replay.tsv" "$W/trades.tsv" "$W/entry_label.tsv" |
   sort -t"$T" -k1,1 -k2,2 -k3,3n | a -v B=$b 'BEGIN{split("-0.5 -1.0 -1.5",N," ")}$1" "$2!=c{if(n)row();c=$1" "$2;l=$1" "$2;n=f=s=g=q=0;split("",v);split("",u)}{n++;if($3!=""){v[++f]=$3;s+=$3;if($3>=50)g++;if(!($4 in u)){u[$4]=1;q++}}}END{if(n)row()}function row(){if(l~/^0/&&B>1)return;printf "%s\t%s\t%d\t%s\n",N[B],substr(l,3),n,f?sprintf("%d\t%d\t%.2f\t%.2f\t%d",f,q,s/f,v[int(f*.5)+1],g):"\t\t\t\t"}'; done; } >"$OUT/entry_score_replay.tsv"
{ printf 'change_at_-1.0\tstage_before_stage_2_at_-0.5\tstage_before_stage_2_at_-1.0\taudited_entries\n'
  a 'FILENAME~/stage_replay/{for(i=1;i<=2;i++){j=$1" "$2;L[j,i]=($(3*i)==2&&$(3*i+1)==1&&$(3*i+2)==1);P[j,i]=$(3*i+2)}next}(($3" "$4),1) in L{j=$3" "$4;if(L[j,1]!=L[j,2])c[(L[j,1]?"30 -> 15":"15 -> 30")"\t"P[j,1]"\t"P[j,2]]++}END{for(i in c)print i"\t"c[i]}' "$W/stage_replay.tsv" "$W/entry_label.tsv" | sort; } >"$OUT/entry_score_why.tsv"
{ printf 'slope_band\ttrades_5_seeds\tunique\tmean_unclipped\tsum_pp\tn_ge50\tunique_ge50\n'
  a 'NR==FNR{p[$2" "$3]=$6;next}(($3" "$4) in p)&&$5!="NA"{x=$5;k=x<1?"a 0.5-1":(x<1.5?"b 1-1.5":(x<2?"c 1.5-2":(x<3?"d 2-3":(x<5?"e 3-5":"f >5"))));v=p[$3" "$4];n[k]++;s[k]+=v;if(v>=50)g[k]++;if(!((k,$1,$2) in u)){u[k,$1,$2]=1;q[k]++;if(v>=50)G[k]++}}END{for(k in n)printf "%s\t%d\t%d\t%.2f\t%.0f\t%d\t%d\n",k,n[k],q[k],s[k]/n[k],s[k],g[k],G[k]}' "$W/trades.tsv" "$W/entries.slope.tsv" | sort; } >"$OUT/long_entries_unclipped.tsv"
fi

if want index; then # --- 7. D1 on the index: the composite macro trend under wider bands and with the prior stage threaded; fills per week by regime for scale
awk -f "$H/macro_replay.awk" "$D/G/X/GSPC.INDX/data.csv" "$D/G/X/GDAXI.INDX/data.csv" "$D/N/X/N225.INDX/data.csv" "$D/I/E/ISF.LSE/data.csv" "$D/breadth/nyse_advn.csv" "$D/breadth/nyse_decln.csv" "$D/breadth/synthetic_advn.csv" "$D/breadth/synthetic_decln.csv" >"$W/macro_replay.tsv"
{ printf 'variant\tvotes\tfridays_replayed\tfridays_matching_run\ttrend_changes\tbearish_to_open\topen_to_bearish\tbullish_to_neutral\tneutral_to_bullish\n'
  a 'FILENAME~/trend/{r[$1]=$2;next}($1 in r){n++;if(r[$1]!=$8)next;m++;b=$8;for(v=1;v<=4;v++)for(g=0;g<2;g++){x=$(8+2*v-1+g);j=v" "g;if(x!=b){c[j]++;if(b=="Bearish")o[j]++;else if(x=="Bearish")k[j]++;else if(b=="Bullish")s[j]++;else t[j]++}}}END{split("lower -1.0;lower -1.5;both 1.0;prior stage threaded, band as today",L,";");for(v=1;v<=4;v++)for(g=0;g<2;g++){if(v==4&&g)continue;j=v" "g;printf "%s\t%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\n",L[v],(g?"index + global":"index only"),n,m,c[j]+0,o[j]+0,k[j]+0,s[j]+0,t[j]+0}}' "$W/k0-trend.tsv" "$W/macro_replay.tsv"; } >"$OUT/index_band_trend.tsv"
{ printf 'regime_on_the_last_friday_before_the_fill\tweeks\tlong_fills_5_seeds\tfills_per_week_per_seed\n'
  a 'FILENAME~/trend/{d[++n]=$1;r[n]=$2;w[$2]++;next}{lo=0;hi=n;while(lo<hi){m=int((lo+hi+1)/2);if(d[m]<$4)lo=m;else hi=m-1}if(lo)f[r[lo]]++}END{for(i in w)printf "%s\t%d\t%d\t%.2f\n",i,w[i],f[i],f[i]/w[i]/5}' "$W/k0-trend.tsv" "$W/trades.tsv" | sort; } >"$OUT/fills_by_regime.tsv"
fi

if want sector; then # --- 8. D1 on the sector gate (needs entry_sector.tsv from the entries section)
set --; for s in XLK XLF XLE XLV XLI XLP XLY XLU XLB XLRE XLC; do set -- "$@" "$D/X/$(printf %s "$s" | tail -c1)/$s/data.csv"; done
awk -f "$H/sector_replay.awk" "$D/G/X/GSPC.INDX/data.csv" "$@" >"$W/sector_replay.tsv"
{ printf 'lower_band\taudited_entries_with_a_sector\trating_matches\tsector_weeks_longs_open\tweak_to_open\topen_to_weak\tstrong_to_neutral\tneutral_to_strong\n'
  a 'BEGIN{n=split("Information Technology;Financials;Energy;Health Care;Industrials;Consumer Staples;Consumer Discretionary;Utilities;Materials;Real Estate;Communication Services",S,";");for(i=1;i<=n;i++)I[S[i]]=i}
   FILENAME~/trend/{r[$1]=$2;next}FILENAME~/sector_replay/{R[$1" "$2]=$7;if(($1 in r)&&r[$1]!="Bearish"){N++;for(b=1;b<=2;b++){x=$(7+b);if(x!=$7){if($7=="Weak")o[b]++;else if(x=="Weak")k[b]++;else if(x=="Neutral")g[b]++;else h[b]++}}}next}
   $4!="Unknown"{t++;if(R[$3" "I[$4]]==$5)m++}END{for(b=1;b<=2;b++)printf "%s\t%d\t%d\t%d\t%d\t%d\t%d\t%d\n",(b==1?"-1.0":"-1.5"),t,m,N,o[b],k[b],g[b],h[b]}' "$W/k0-trend.tsv" "$W/sector_replay.tsv" "$W/entry_sector.tsv"; } >"$OUT/sector_band_rating.tsv"
fi

if want cash; then # --- 9. was the cash freed by an earlier exit scarce? (needs sim; the config caps the book at 70 % invested, the mean entry is 9.6 % of equity)
for k in 0 1 2 3 4; do awk -F, -v k=$k 'NR>1&&tolower($2)=="long"{print $1"\t"k"\t"$20"\t"$3"\t"$4"\t"$6*$8}' "$IN/k$k-trades.csv"; done | sort -t"$T" -k1,1 >"$W/x_dollars.tsv"
awk -v ROOT="$D" -f "$H/lib.awk" -f "$H/invested.awk" "$D/G/X/GSPC.INDX/data.csv" "$IN/k0-eq.csv" "$IN/k1-eq.csv" "$IN/k2-eq.csv" "$IN/k3-eq.csv" "$IN/k4-eq.csv" "$W/x_dollars.tsv" | sort -t"$T" -k1,1n -k2,2 >"$W/x_inv.tsv"
{ printf 'period\tregime\tmean_invested_share\tdays_per_seed\n'
  a 'FILENAME~/trend/{d[++n]=$1;r[n]=$2;next}{lo=0;hi=n;while(lo<hi){m=int((lo+hi+1)/2);if(d[m]<=$2)lo=m;else hi=m-1}if(!lo)next;p=int((substr($2,1,4)-2000)/5);q=(2000+5*p)"-"(p==5?2026:2004+5*p);g=r[lo];for(i=0;i<4;i++){j=(i%2?q:"all")"\t"(i>1?g:"all");S[j]+=$3;N[j]++}}END{for(j in N)printf "%s\t%.2f\t%d\n",j,S[j]/N[j],N[j]/5}' "$W/k0-trend.tsv" "$W/x_inv.tsv" | sort; } >"$OUT/invested_share.tsv"
a -v OFS="$T" 'FILENAME~/x_w/{w[$1" "$2]=$3;next}FILENAME~/x_chg/{ch[$1" "$9" "$3]=$2;yr[$1" "$9" "$3]=$4;next}$1=="0.5"{f0[$3" "$2]=$13;next}{R[++n]=$0}END{for(i=1;i<=n;i++){split(R[i],r,"\t");p=r[3]" "r[2];j=r[1]" "p;if(j in ch)print r[4],r[1],r[2],r[5],r[6],r[13],(p in f0?f0[p]:0),w[p],ch[j],yr[j]}}' "$W/x_w.tsv" "$W/x_chg.tsv" "$W/x_sim.tsv" | sort -t"$T" -k1,1 >"$W/x_freed.in"
{ printf 'no_room_above\tsignal\trows\tfreed_bars\tmean_invested_on_them\tpct_no_room\tdlnnav_cash_idle\tdlnnav_no_room_days\tseed_min\tseed_max\tloyo_min\tloyo_max\tleave_one_trade_out_min\tdlnnav_all_days\tall_loyo_min\tall_loyo_max\n'
  for thr in 0.55 0.60 0.65 0.70; do awk -v THR=$thr -v ROOT="$D" -f "$H/lib.awk" -f "$H/freed.awk" "$W/x_inv.tsv" "$W/x_freed.in" >"$W/x_freed.tsv"
    for t in $SIG; do a -v t=$t -v H=$thr 'FILENAME~/x_w/{PP+=$5;DD+=$4;next}$1==t{n++;l=$4*$5/500;L+=l;Lk[$2]+=5*l;Ly[$6]+=l;s=$4*$8/500;Sk[$2]+=5*s;Sy[$6]+=s;S+=s;r=$4*$7/500;A+=r;Ay[$6]+=r;Lt[$3]+=l;St[$3]+=s;b+=$7;c+=$8;h+=$9}
      END{bk=PP/(DD*252/365.25);E=L+S*bk;F=L+A*bk;lo=la=ly=lt=1e9;hi=ha=hy=-1e9;for(k=0;k<5;k++){x=Lk[k]+Sk[k]*bk;if(x<lo)lo=x;if(x>hi)hi=x}for(y in Ly){x=E-Ly[y]-Sy[y]*bk;if(x<ly)ly=x;if(x>hy)hy=x;x=F-Ly[y]-Ay[y]*bk;if(x<la)la=x;if(x>ha)ha=x}for(p in Lt){x=E-Lt[p]-St[p]*bk;if(x<lt)lt=x}
       printf "%s\t%s\t%d\t%d\t%.2f\t%.0f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\t%.3f\n",H,t,n,b,h/b,100*c/b,L,E,lo,hi,ly,hy,lt,F,la,ha}' "$W/x_w.tsv" "$W/x_freed.tsv"; done; done; } >"$OUT/freed_cash.tsv"
fi
