# worst days: date, day return and invested share the evening before, for S and half-ticket. ARGV: daily.tsv
BEGIN{FS="\t"}
{ r=$1; if(r==pr){ ret[r,$2]=$3/$11-1; e[r,$2]=pe } pr=r; pe=$4/$3; dates[$2]=1 }
function top(run,n, a,i,d,m,s){ s=""; delete used; for(i=1;i<=n;i++){ m=9; for(d in dates) if(((run,d) in ret)&&!(d in used)&&ret[run,d]<m){m=ret[run,d]; a=d} used[a]=1; s=s sprintf(" %s %.2f%% (invested %.0f%%)",a,100*m,100*e[run,a]) } return s }
END{ for(k=0;k<5;k++) for(j=1;j<=2;j++){ arm=j==1?"S":"half-ticket"; print arm "-k" k top(arm "-k" k,3) } }
