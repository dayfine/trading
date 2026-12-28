function epoch(d, a){split(d,a,"-");return int(mktime(a[1]" "a[2]" "a[3]" 12 0 0")/86400)}
{ key=$2 SUBSEP $3 SUBSEP $4; has[$1,key]=1; if(!(key in s)){s[key]=1; ks[++n]=key}; p[$1,key]=$6; x[$1,key]=$5 }
END{ for(i=1;i<=n;i++){ split(ks[i],q,SUBSEP); k=q[1]; o=(("d7697dec5",ks[i]) in has); w=(("e2778c7cf",ks[i]) in has); if(o&&w){both[k]++; if(x["d7697dec5",ks[i]]!=x["e2778c7cf",ks[i]]){xd[k]++}; continue}
   y=substr(q[3],1,4); side=o?"old":"new"; c[side,k]++; cy[side,y]++; if(k==0)printf "%s %s %s %s\n",side,q[3],q[2],o?p["d7697dec5",ks[i]]:p["e2778c7cf",ks[i]] > "dtr_k0.txt"}
 for(k=0;k<5;k++)printf "k%d both %d (exit differs %d), only old build %d, only new build %d\n",k,both[k],xd[k],c["old",k],c["new",k];
 printf "only-new entries by year (5 seeds):";for(y=2000;y<=2026;y++)if(("new",y"") in cy)printf " %d:%d",y,cy["new",y""];print ""; printf "only-old entries by year (5 seeds):";for(y=2000;y<=2026;y++)if(("old",y"") in cy)printf " %d:%d",y,cy["old",y""];print "" }
