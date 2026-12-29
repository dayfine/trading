# per list date: shared returns so far, matches in the last 120, in the last 20, trailing run (all), non-flat in last 20, equal volumes in last 20
BEGIN{FS=",";nd=split(DATES,D," ")}
FNR==1{f++}
f==1&&$1~/^[0-9]/{aa[$1]=$6+0;va[$1]=$7+0;next}
f==2&&$1~/^[0-9]/{if(!($1 in aa))next;if(pd!=""){pa=aa[pd];if(pa>0&&pb>0){ra=aa[$1]/pa;x=ra-($6+0)/pb;n++;dt[n]=$1;ok=(x<=1e-3&&x>=-1e-3);c[n]=c[n-1]+ok;r[n]=ok?r[n-1]+1:0;w[n]=w[n-1]+((ra>1.003||ra<.997)?1:0);q[n]=q[n-1]+((va[$1]==$7+0&&$7>0)?1:0)}}pd=$1;pb=$6+0}
END{j=0;for(i=1;i<=nd;i++){while(j<n&&dt[j+1]<=D[i])j++;l=j>120?j-120:0;s=j>20?j-20:0;print D[i],A,B,SRC,j,j-l,c[j]-c[l],j-s,c[j]-c[s],r[j]+0,w[j]-w[s],q[j]-q[s],(j?dt[j]:"-")}}
