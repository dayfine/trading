# audit pairs on stdin -> k, pid, sym, decision date, own stage-score label, own cascade score
{ if(!match($0,/\(\(entry \(\(symbol [^)]+\) \(entry_date [0-9-]+\) \(position_id [^)]+\)/))next
 split(substr($0,RSTART,RLENGTH),a,/[() ]+/); i=index($0,"(cascade_score_components"); j=index($0,"(cascade_rationale"); if(!i||!j)next
 s=substr($0,i,j-i); lab=(index(s,"Stage1")&&index(s,"Stage2 breakout"))?"S1S2":(index(s,"\"Early Stage2\"")?"early":"none")
 cs="NA";if(match($0,/\(cascade_score -?[0-9]+/))cs=substr($0,RSTART+15,RLENGTH-15)
 wa="NA";if(match($0,/\(weeks_advancing [0-9]+/))wa=substr($0,RSTART+17,RLENGTH-17)
 print k"\t"a[8]"\t"a[4]"\t"a[6]"\t"lab"\t"cs"\t"wa }
