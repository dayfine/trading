#!/bin/sh
# 22: from trade_audit: per funded position, its own score, the scores of the other names of that Friday's 20 that were recorded with it, and how many
# of them share the lowest score kept. Out: work/scorecut.tsv  arm k pid sym entry_date placement_date own n_alt min_alt n_at_min max_alt
. "$(dirname "$0")/bon-env.sh"
: > $W/scorecut.tsv
for a in B C LRR LRL M40; do for k in 0 1 2 3 4; do f=$(stem $a $k)-trade_audit.sexp.gz; [ -f "$f" ] || { echo "none $a k$k"; continue; }
 gzip -dc "$f" | $G -v a=$a -v k=$k '
  function flush( m,i,c,mx){if(pid=="")return; m=1e9;mx=-1;for(i=1;i<=na;i++){if(s[i]<m)m=s[i];if(s[i]>mx)mx=s[i]}c=0;for(i=1;i<=na;i++)if(s[i]==m)c++;printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%d\t%s\t%d\t%s\n",a,k,pid,sym,ed,pd,own,na,(na?m:"-"),c,(na?mx:"-");pid=""}
  /^ *\(\(symbol [^)]*\) \(entry_date/{flush(); match($0,/symbol ([^)]*)\)/,q);sym=q[1];match($0,/entry_date ([^)]*)\)/,q);ed=q[1];match($0,/position_id ([^)]*)\)/,q);pid=q[1];na=0;own="";pd="";next}
  /cascade_score [0-9]/{match($0,/cascade_score ([0-9.]+)\)/,q);own=q[1]}
  /placement_date/{match($0,/placement_date ([0-9-]+)\)/,q);pd=q[1]}
  /\(\(symbol [^)]*\) \(side/{if(match($0,/\(score ([0-9.]+)\)/,q))s[++na]=q[1]}
  END{flush()}' >> $W/scorecut.tsv; done; done
wc -l < $W/scorecut.tsv; head -3 $W/scorecut.tsv
$G -F'\t' '{n[$1]++;if($8>0){d[$1]++;if($7==$9)t[$1]++;if($7<$9)u[$1]++;if($7>$9)v[$1]++;m[$1]+=$10}} END{for(a in n)printf "%s positions %d with alternatives %d: own score equals the lowest kept %.0f%%, below it %.0f%%, above it %.0f%%; mean names at the lowest kept score %.1f\n",a,n[a],d[a],100*t[a]/d[a],100*u[a]/d[a],100*v[a]/d[a],m[a]/d[a]}' $W/scorecut.tsv | sort
for q in "APPS 2020-06-12" "MSTR 2020-09-18" "CLS 2023-06-30" "NFLX 2010-02-12" "LAD 2012-08-10" "FOSL 2010-08-13" "SKX 2014-03-07" "GDI1 2005-08-12" "WING 2017-05-12" "SGEN 2019-10-11" "VICR 2021-07-23" "LGND 2012-12-14" "HURN 2006-03-10" "ADMA 2023-08-18" "VTIQ 2020-03-13" "TRGT 2009-07-31"; do set -- $q; $G -F'\t' -v s="$1" -v d="$2" '$4==s&&$6==d{x=x sprintf(" %s-k%s own %s, lowest kept %s (%d names), highest %s;",$1,$2,$7,$9,$10,$11)} END{print s,d ":" x}' $W/scorecut.tsv; done
