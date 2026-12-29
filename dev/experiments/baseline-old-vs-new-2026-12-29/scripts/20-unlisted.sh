#!/bin/sh
# 20: for every one-sided position whose name the other arm's governing list did not hold: which rule or cut kept it off, tested on the bars at
# that list's own date (raw close, 60-calendar-day mean true dollars = close x volume over later split factors, first bar, types).
# Missing list "live": close under $5; under $1M a day; real-estate label; never on any live list (removed by type/exchange/name); else other.
# Missing list v12/v13: no bars 60 days before the May 31; else dollars below the smallest average on that list (the cut); else above the cut.
. "$(dirname "$0")/bon-env.sh"
bar() { echo "$DATA/$(printf '%s' "$1" | cut -c1)/$(printf '%s' "$1" | awk '{print substr($0,length($0),1)}')/$1/data.csv"; }
V=$W/unl; mkdir -p $V
for p in A-C A-B B-C P100k-U13; do
 case $p in A-C) lx=live; ly=v12 ;; A-B) lx=v13; ly=v12 ;; B-C) lx=live; ly=v13 ;; P100k-U13) lx=v13; ly=v12 ;; esac
 $G -F'\t' -v OFS='\t' -v lx=$lx -v ly=$ly -v p=$p 'FILENAME~/listdates/{L[$1]=L[$1] " " $2;next} FILENAME~/twins-/{tx[$1,$2]=1;ty[$3,$4]=1;next}
  $13!="NOTLISTED"&&$13!="UNLISTED"{next} {if($2=="X"&&(($3,$5) in tx))next;if($2=="Y"&&(($3,$5) in ty))next; l=($2=="X")?lx:ly;n=split(L[l],D," ");g="";for(i=1;i<=n;i++)if(D[i]<=$4&&D[i]>g)g=D[i];print p,$1,$2,$3,$4,$5,$7,$9,$10,l,g}' $W/listdates.tsv $W/twins-$p.tsv $W/why/$p.tsv; done > $V/rows.tsv
wc -l < $V/rows.tsv; cut -f1,10 $V/rows.tsv | sort | uniq -c
cut -f4,11 $V/rows.tsv | sort -u > $V/q.tsv; wc -l < $V/q.tsv
[ -s $V/f.tsv ] || for s in $(cut -f1 $V/q.tsv | sort -u); do f=$(bar "$s"); [ -f "$f" ] || { echo "nofile $s"; continue; }; sp="$(dirname "$f")/splits.csv"; [ -f "$sp" ] || sp=/dev/null
 ds=$($G -F'\t' -v s="$s" '$1==s{printf "%s ",$2}' $V/q.tsv)
 $G -F, -v s="$s" -v ds="$ds" -v SP="$sp" 'function jd(a, y,m,dd,t){split(a,t,"-");y=t[1];m=t[2];dd=t[3];if(m<3){y--;m+=12}return int(365.25*y)+int(30.6001*(m+1))+dd}
  BEGIN{while((getline l<SP)>0){n=split(l,q,",");if(q[1]~/^[12][0-9][0-9][0-9]-/){m=split(q[2],r,"/");if(m<2)m=split(q[2],r,":");x=(m==2&&r[2]>0)?r[1]/r[2]:q[2];if(x>0){ns++;sd[ns]=q[1];sr[ns]=x}}} nd=split(ds,D," ")}
  FNR>1{if(first=="")first=$1;b[++nb]=$1;v[nb]=$5*$7;cl[nb]=$5;ad[nb]=$6}
  END{for(z=1;z<=nd;z++){d=D[z];J=jd(d);hi=0;for(i=1;i<=nb;i++)if(b[i]<=d)hi=i;else break;if(hi==0){printf "%s\t%s\t%s\t-\t0\t0\t0\t0\t%d\n",s,d,first,J-jd(first);continue} f=1;for(i=1;i<=ns;i++)if(sd[i]>d)f*=sr[i];if(cl[hi]>0&&ad[hi]/cl[hi]>.9999999&&ad[hi]/cl[hi]<1.0000001)f=1;t=0;k=0;for(i=hi;i>0&&J-jd(b[i])<=60;i--){t+=v[i];k++}
   printf "%s\t%s\t%s\t%s\t%.4f\t%.0f\t%.0f\t%d\t%d\n",s,d,first,b[hi],cl[hi],(k?t/k/f:0),(k?t/k:0),k,J-jd(first)}}' "$f" >> $V/f.tsv; done
wc -l < $V/f.tsv
$G -F'\t' '$1=="live"{print $3}' $W/memall.tsv | sort -u > $V/anylive.txt
$G -F'\t' -v OFS='\t' 'FILENAME~/f.tsv/{F[$1,$2]=$5 FS $6 FS $7 FS $9 FS $3;next} FILENAME~/cut/{cut[$1,$2]=$4;next} FILENAME~/anylive/{al[$1]=1;next} FILENAME~/label/{lab[$1]=$2;next}
 {split(F[$4,$11],z,FS);cl=z[1]+0;tr=z[2]+0;st=z[3]+0;age=z[4]+0;l=$10;
  if(l=="live"){r=(cl<5)?"close under $5":(tr<1e6)?"under $1M a day":(lab[$4]~/Real Estate/)?"real-estate label":!($4 in al)?"on no live list ever (type, exchange or name rule)":"other (on live lists at other dates)"}
  else{c=cut[l,$11];r=(age<60)?"no bars 60 days before the list date":(tr<c)?"below the size cut":(tr<1.25*c)?"within 25% above the cut":"clears the cut, not listed"}
  print $0,r,cl,tr,st,age,c}' $V/f.tsv $W/cut.tsv $V/anylive.txt $W/label.tsv $V/rows.tsv > $V/reason.tsv
for p in A-C A-B B-C P100k-U13; do echo "== $p"; $G -F'\t' -v p=$p '$1==p{r=$3 " off " $10 ": " $12;n[r,$2]++;N[r]++;S[r]+=$7;R[r]=1;if($8>=100)D[r]++;key=$4 " " $5;if(!((r,key) in z)){z[r,key]=1;d[r]++}W2[r,key]+=$7;C2[r,key]++;RR[r,key]=$8}
  END{m=asorti(R,o);for(i=1;i<=m;i++){r=o[i];printf "%-66s a seed %5.1f distinct %3d  log points a seed %+.3f  doublers a seed %.1f\n",r,N[r]/5,d[r],S[r]/5,D[r]/5;delete t;c=0;for(x in W2){split(x,y,SUBSEP);if(y[1]==r)t[x]=(W2[x]<0)?-W2[x]:W2[x]}k=asorti(t,u,"@val_num_desc");s="";for(j=1;j<=k&&j<=6;j++){split(u[j],y,SUBSEP);s=s sprintf("%s %+.3f n%d (%+.0f%%); ",y[2],W2[u[j]]/5,C2[u[j]],RR[u[j]])}print "      " s}}' $V/reason.tsv; done
