# retime2.tsv (short_retime2.awk): the wait-minus-take difference of wait_policy.awk with a quarter-clustered SE. -v b= -v c=4|5
BEGIN{FS=OFS="\t"}
function cl(x){return x>60?60:(x<-60?-60:x)}
$1==b&&$c!="NA"{r=0;if($3=="reached")r=$(c+2);if(r=="NA")next;d=cl(r)-cl($c);n++;S+=d;x[n]=d;q[n]=substr($2,1,4)"-"int((substr($2,6,2)-1)/3)}
END{m=S/n;for(i=1;i<=n;i++)Q[q[i]]+=x[i]-m;for(i in Q){s+=Q[i]^2;nq++}se=sqrt(s)/n;printf "%s\t%s\t%d\t%.2f\t%.2f\t%d\t%.1f\n",b,(c==4?"4w":"12w"),n,m,se,nq,2.8*se}
