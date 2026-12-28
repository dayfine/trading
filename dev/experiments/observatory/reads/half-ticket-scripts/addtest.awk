# unique added trades across seeds, year-clustered mean; and same for shared; per-trade return and the 4 %-trim check for S
BEGIN{FS="\t"; srand(7)}
ARGIND==1{ if($1~/^S/) inS[substr($1,length($1),1),$2,$3]=1; else H[++n]=$0; if($1~/^S/){m=substr($1,length($1),1); cnt[m]++; sv[m,cnt[m]]=$5} next }
END{ for(i=1;i<=n;i++){ split(H[i],q,"\t"); k=substr(q[1],length(q[1]),1); g=((k,q[2],q[3]) in inS)?"shared":"added"; id=q[2] "@" q[3]; if(q[4]=="OPEN")continue; u[g,id]=q[6]; yr[g,id]=substr(q[3],1,4); cn[g,id]++ }
 for(x in u){ split(x,q,SUBSEP); g=q[1]; N[g]++; S[g]+=u[x]; ys[g,yr[x]]+=u[x]; yn[g,yr[x]]++; if(u[x]>0)W[g]++; if(cn[x]==5)al[g]++ }
 for(g in N){ mu=S[g]/N[g]; B=4000; delete b; for(t=1;t<=B;t++){ s=0;c=0; for(j=1;j<=27;j++){ y=2000+int(rand()*27); s+=ys[g,y ""]; c+=yn[g,y ""] } b[t]=(c>0)?s/c:0 } asort(b); printf "%s: %d distinct trades (%d in all five seeds), mean %+.2f%%, year-block bootstrap 5-95%% %+.2f .. %+.2f, win %.1f%%\n",g,N[g],al[g],mu,b[int(B*.05)],b[int(B*.95)],100*W[g]/N[g] }
 for(k=0;k<5;k++){ delete z; for(i=1;i<=cnt[k];i++)z[i]=sv[k,i]; c=asort(z); t=0;for(i=1;i<=c;i++)t+=z[i]; d=int(c*.04+.5); s=t; for(i=0;i<d;i++)s-=z[c-i]; printf "S k%d total %+.3f, without its top 4%% (%d trades) %+.3f\n",k,t,d,s } }
