BEGIN{FS="\t"}
ARGIND==1{nav[$1,$2]=$3; dd[$1,++c[$1]]=$2; next}
ARGIND==2{ r=$1; a=(r~/^S/)?"S":"H"; ed=$3; v=$5*$6; n=nav[r,ed]; if(n==""){next} w=100*v/n; t[a]++; W[a,t[a]]=w; s[a]+=w }
END{for(a in t){delete q; for(i=1;i<=t[a];i++)q[i]=W[a,i]; asort(q); m=t[a]; printf "%s tickets %d entry weight%% mean %.2f p10 %.2f p25 %.2f med %.2f p75 %.2f p90 %.2f max %.2f",a,m,s[a]/m,q[int(m*.1)],q[int(m*.25)],q[int(m*.5)],q[int(m*.75)],q[int(m*.9)],q[m]; cap=(a=="S")?14:7; nn=0; for(i=1;i<=m;i++) if(q[i]>cap*0.97) nn++; printf " at-ceiling(>97%% of cap) %.3f\n",nn/m}}
