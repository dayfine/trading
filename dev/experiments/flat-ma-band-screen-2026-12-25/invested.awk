# marked invested share per seed and trading day (closed long trades only). files: the index bars (calendar: equity curves also carry weekday-holiday rows), k<K>-eq.csv, then
# sym k pid entry exit dollars_at_entry sorted by sym. out: k date share
BEGIN{FS=OFS="\t"}
FILENAME~/INDX/{if($0~/^[12]/)CAL[substr($0,1,10)]=1;next}
FILENAME~/eq\.csv$/{if(FNR==1)next;split($0,e_,",");kk=FILENAME;sub(/.*\/k/,"",kk);sub(/-eq.*/,"",kk);EQ[kk" "e_[1]]=e_[2];next}
{if($1!=cs){load($1);cs=$1} ia=find($4);iz=find($5);if(!ia||!iz)next;for(i=ia;i<iz;i++)INV[$2" "D_[i]]+=$6*C[i]/C[ia]}
END{for(j in EQ){split(j,b_," ");if(b_[2] in CAL)print b_[1],b_[2],(INV[j]+0)/EQ[j]}}
