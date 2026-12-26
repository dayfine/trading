# input sorted by group then value: group \t value ; prints one TSV row per group
BEGIN{FS=OFS="\t"}
$1!=c{if(n)row();c=$1;n=0;s=0;w=0}
{a[++n]=$2;x=$2>60?60:($2<-60?-60:$2);s+=x;if($2>0)w++}
END{if(n)row()}
function q(p){return sprintf("%.2f",a[int(n*p)+1])}
function row(){print TAG,c,n,sprintf("%.2f",s/n),q(.1),q(.25),q(.5),q(.75),q(.9),sprintf("%.0f",100*w/n)}
