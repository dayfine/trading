# out: LIST SYM RULE
FILENAME~/segments2/{if($1=="G"){n=++ns[$2];a[$2,n]=$4;z[$2,n]=$5}else fl[$2,$3]=1;next}
FILENAME~/fy.txt/{fy[$1,$2]=1;next}
FILENAME~/adv-td/{adv[$1,$2]=$3;next}
FILENAME~/barcheck-all/{px["live-" $1,$2]=$4;next}
{m++;L[m]=$1;Y[m]=$2;d=substr($1,6);y=substr(d,1,4);g=0;for(i=1;i<=ns[$2];i++)if(d>=a[$2,i])g=i;k=$2 SUBSEP g;sg[m]=k
 if(!((k,y) in sy)){sy[k,y]=1;ny[k]++;if(($2,y) in fy){nf[k]++;if(!(k in f0)||y<f0[k])f0[k]=y;if(y>f1[k])f1[k]=y}}
 if(px[$1,$2]>=999999)ph[m]=1}
END{for(i=1;i<=m;i++){k=sg[i];y=substr(L[i],6,4);r="";
 if(nf[k]>=2&&(nf[k]>=ny[k]/2||(y>=f0[k]&&y<=f1[k])))r="foreign";else if(i in ph)r="placeholder";else if((Y[i],y) in fl)r="flicker";else if(Y[i]~/^Z[A-Z]?ZZT$/)r="test-ticker";else if(Y[i]=="GC")r="gold-future"
 if(r!="")print L[i],Y[i],r}}
