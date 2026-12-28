# Weeks with no macro record: every gap in macro.tsv longer than 7 days, and the first missing Fridays.
BEGIN{FS="\t"}
{split($1,q,"-"); t=mktime(q[1] " " q[2] " " q[3] " 12 0 0"); n++; c[$2]++
 if(n>1){g=int((t-p)/86400+0.5); if(g>7){m=g/7-1; miss+=m; if(shown<4){first=first " " strftime("%Y-%m-%d",p+7*86400); shown++}; len[g]++}} p=t; last=$1}
END{printf "records %d: Bullish %d Neutral %d Bearish %d; last %s; missing weeks %d; first missing%s;",n,c["Bullish"],c["Neutral"],c["Bearish"],last,miss,first; for(g in len)printf " %d gaps of %d days;",len[g],g; print ""}
