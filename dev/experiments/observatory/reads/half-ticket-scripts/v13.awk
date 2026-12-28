# Validator V13 (a fill outside its day's bar, or on a day with no bar): how far outside, in percent, and the split during the hold.
# ARGV: splits.tsv (run symbol date factor), pos.tsv, then the ten validator .md files. Prints ratios only, never a price.
ARGIND==1{ split($0,q,"\t"); ns[q[1],q[2]]++; sd[q[1],q[2],ns[q[1],q[2]]]=q[3]; sf[q[1],q[2],ns[q[1],q[2]]]=q[4]+0; next }
ARGIND==2{ split($0,q,"\t"); out[q[1],q[2],q[3]]=q[4]; next }
FNR==1{ r=FILENAME; sub(/.*obs-/,"",r); sub(/-s0-validator.*/,"",r); p=0 }
/^V[0-9]+ /{ p=($1=="V13"); if(p) n[r]=$3; if($1=="V7") v7[r]=$3; next }
p && NF>1 && $2~/^[0-9]+-/{ sym=$1; d=$2; key=sym "@" d; x=out[r,sym,d]
  if(match($0,/entry_price=[0-9.]+/)){ v=substr($0,RSTART+12,RLENGTH-12)+0; b=$0; sub(/.*bar \[/,"",b); sub(/\].*/,"",b); split(b,z,/, */); lo=z[1]+0
     f=1; for(i=1;i<=ns[r,sym];i++) if(sd[r,sym,i]>d && sd[r,sym,i]<=x) f*=sf[r,sym,i]
     hi=z[2]+0; t[key]=sprintf("entry %+.1f%% from the day's low; split during the hold x%.3f; undone, the entry is %s the day's bar",100*(v/lo-1),f,(v*f>=lo*0.999&&v*f<=hi*1.001)?"inside":"OUTSIDE") }
  else t[key]="no bar on the exit date"
  c[key]++; w[key]=w[key] " " r }
END{ for(a=0;a<2;a++){ s=a?"half-ticket":"S"; printf "%-11s V7",s; for(k=0;k<5;k++) printf " %d",v7[s "-k" k]; printf " | V13"; for(k=0;k<5;k++) printf " %d",n[s "-k" k]; print "" }
  m=0; for(k in c) o[++m]=k; asort(o); for(i=1;i<=m;i++) printf "%s: %s | %d runs:%s\n",o[i],t[o[i]],c[o[i]],w[o[i]] }
