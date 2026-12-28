# Growth of the cash leg (T-bill less the fee) over the run calendar, whole window and by block. Input: rate10.tsv
BEGIN{FS="\t"; nb=split("2000-2002 2003-2007 2008-2009 2010-2017 2018-2019 2020-2021 2022-2026",b," ")}
{y=substr($1,1,4)+0; l=log(1+$2); T+=l; if(!f)f=$1; e=$1; for(i=1;i<=nb;i++){split(b[i],q,"-"); if(y>=q[1]&&y<=q[2]){B[i]+=l; if(!(i in s))s[i]=$1; z[i]=$1}}}
END{printf "cash leg ln growth %.3f over the window, %.2f%% a year;",T,100*(exp(T/26.482)-1); for(i=1;i<=nb;i++)printf " %s %.3f;",b[i],B[i]; print ""}
