# the lane's per-seed row, labelled. ARGV: seeds.tsv
BEGIN{ FS="\t"; m=split("6:negative_years 5:positive_years 4:years 7:D_bullish 8:D_neutral 9:D_bearish 11:D_bull_years 12:D_bear_years 13:largest_step_share 15:maxDD_diff_pp 16:ulcer_diff 17:names_held_diff 18:entries_per_year_diff 19:trades_only_S 20:trades_only_arm",F," ") }
{ n++; for(i=1;i<=NF;i++) v[n,i]=$i }
END{ for(j=1;j<=m;j++){ split(F[j],q,":"); s=""; for(k=1;k<=n;k++) s=s " " v[k,q[1]]; print q[2] ":" s } }
