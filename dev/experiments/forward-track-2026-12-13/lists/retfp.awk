BEGIN{FS=","}
function fl(i,r1,r2,r3){for(i=1;i+3<=n;i++){if((substr(d[i],1,4)*372+substr(d[i],6,2)*31+substr(d[i],9,2))%5!=0)continue;if(a[i]<=0||a[i+1]<=0||a[i+2]<=0)continue
 r1=a[i+1]/a[i]-1;r2=a[i+2]/a[i+1]-1;r3=a[i+3]/a[i+2]-1
 if(r1<.003&&r1>-.003&&r2<.003&&r2>-.003&&r3<.003&&r3>-.003)continue
 printf "%s|%.3f|%.3f|%.3f %s\n",d[i],r1,r2,r3,s}n=0}
FNR==1{if(s!="")fl();m=split(FILENAME,p,"/");s=p[m-1];next}
$1>=FROM{n++;d[n]=$1;a[n]=$6+0}
END{if(s!="")fl()}
