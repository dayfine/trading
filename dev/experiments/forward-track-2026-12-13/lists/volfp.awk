BEGIN{FS=","}
FNR==1{n=split(FILENAME,p,"/");s=p[n-1];next}
$1>=FROM&&$7+0>=5000{if((substr($1,1,4)*372+substr($1,6,2)*31+substr($1,9,2))%5==0)printf "%s|%d %s\n",$1,$7,s}
