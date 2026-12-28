BEGIN{FS="\t"; np=split("2000-2002 2003-2007 2008-2009 2010-2013 2014-2016 2017-2018 2019-2024 2025-2026",P," ")}
function per(y, i,q){for(i=1;i<=np;i++){split(P[i],q,"-"); if(y>=q[1]&&y<=q[2])return i} return 0}
ARGIND==1{ k=substr($1,length($1),1); id=$2 SUBSEP $3; if($1~/^S/){S[k,id]=$5; inS[k,id]=1} else {H[k,id]=$5; inH[k,id]=1} e[k,id]=substr($3,1,4); next }
END{ for(z in e){ split(z,q,SUBSEP); k=q[1]; p=per(e[z]); sh=(z in inS)&&(z in inH); if(sh){ sd[p,k]+=H[z]-S[z] } else if(z in inH){ad[p,k]+=H[z];na[p,k]++} else {so[p,k]+=S[z]} }
 print "entry years | same trades at smaller size (k0..k4, median) | added trades | n added | S-only trades"
 for(p=1;p<=np;p++){ printf "%s |",P[p]; for(k=0;k<5;k++){printf " %+.3f",sd[p,k]; t[k+1]=sd[p,k]} asort(t); printf " med %+.3f |",t[3]; for(k=0;k<5;k++){printf " %+.3f",ad[p,k];t[k+1]=ad[p,k]+0} asort(t); printf " med %+.3f |",t[3]; for(k=0;k<5;k++)printf " %d",na[p,k]; printf " |"; for(k=0;k<5;k++)printf " %+.3f",so[p,k]; print "" } }
