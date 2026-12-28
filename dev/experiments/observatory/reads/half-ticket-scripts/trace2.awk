BEGIN{FS="\t"; nw=split(WANT,ww," "); for(i=1;i<=nw;i++)want[ww[i]]=1}
ARGIND==1{ r=$1; nd[r]++; dt[r,nd[r]]=$2; nav[r,$2]=$3; inv[r,$2]=$4; nm[r,$2]=$5; cs[r,$2]=$6; next }
ARGIND==2{ lc[$1,$2,$3]=$5; next }
{ id=$2 "@" $3; if(id in want){ r=$1; p=""; for(i=1;i<=nd[r];i++){ if(dt[r,i]>=$3)break; p=dt[r,i] }
  w=100*$5*$6/nav[r,p]; key=id; line[key]=line[key] sprintf("  %-15s out %-10s ret %+7.1f%% trig %-18s w@entry %5.2f%%  logc %+.4f | prior day: invested %4.1f%% cash %4.1f%% names %d\n",r,$4,$11,$10,w,lc[$1,$2,$3],100*inv[r,p]/nav[r,p],100*cs[r,p]/nav[r,p],nm[r,p]); have[key,r]=1 } }
END{ for(i=1;i<=nw;i++){ print ww[i]; printf "%s",line[ww[i]]; split(ww[i],q,"@"); for(k=0;k<5;k++)for(a=1;a<=2;a++){ r=(a==1?"S":"half-ticket") "-k" k; if(!((ww[i],r) in have)){ p=""; for(j=1;j<=nd[r];j++){ if(dt[r,j]>=q[2])break; p=dt[r,j] } printf "  %-15s NOT HELD | prior day: invested %4.1f%% cash %4.1f%% names %d\n",r,100*inv[r,p]/nav[r,p],100*cs[r,p]/nav[r,p],nm[r,p] } } } }
