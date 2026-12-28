# max DD within fixed windows; peak is reset at window start
BEGIN{FS=","; nw=split("2000-01-01:2003-12-31 2004-01-01:2006-12-31 2007-01-01:2009-12-31 2010-01-01:2010-12-31 2011-01-01:2013-06-30 2013-07-01:2017-12-31 2018-01-01:2020-10-31 2020-11-01:2024-10-31 2024-11-01:2026-06-30",W," ")
 for(i=1;i<=nw;i++){split(W[i],z,":"); a[i]=z[1]; b[i]=z[2]}}
FNR==1{next}
{for(i=1;i<=nw;i++) if($1>=a[i]&&$1<=b[i]){ if($2+0>pk[i]){pk[i]=$2+0; pd[i]=$1} dd=1-$2/pk[i]; if(dd>mx[i]){mx[i]=dd; md[i]=pd[i]"->"$1}}}
END{for(i=1;i<=nw;i++) printf "%s\t%s\t%s\t%.2f\t%s\n",ARM,K,W[i],100*mx[i],md[i]}
