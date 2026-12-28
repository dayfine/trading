# does REF -> MI40 -> IP reproduce the old-build -> new-build macro change exactly?
ARGIND==1{ old[$1]=$2; d[++n]=$1; next }
ARGIND==2{ new[$1]=$2; next }
ARGIND==3 && FNR>1{ mi[$1]=$2; mn[$1]=$3; next }
ARGIND==4 && FNR>1{ ip[$1]=$2; in_[$1]=$3; next }
END{ for(i=1;i<=n;i++){ x=d[i]; s=old[x]; if(x in mi){ if(mi[x]!=s) badmi++; s=mn[x]; cm++ } if(x in ip){ if(ip[x]!=s) badip++; s=in_[x]; ci++ } if(x in mi && x in ip)both++; if(s!=new[x]){ bad++; if(bad<=10)print "mismatch",x,"composed",s,"actual",new[x]} if(old[x]!=new[x])df++ }
 printf "changed MI %d, IP %d, both %d; actual differ %d; start mismatch MI %d IP %d; composed != actual on %d of %d\n",cm,ci,both,df,badmi+0,badip+0,bad+0,n }
