# list max-DD (peak date, trough date, recovery date) and all episodes >= MIN deep
BEGIN{FS=","}
NR>1 && NF>=2 { n++; d[n]=$1; v[n]=$2+0 }
END{
  peak=v[1]; pi=1; inep=0; ne=0; tro=v[1]; ti=1
  for(i=2;i<=n;i++){
    if(v[i]>=peak){ if(inep && (1-tro/peak)>=MIN){ne++; ep[ne]=d[pi]","d[ti]","d[i]; dep[ne]=1-tro/peak} peak=v[i]; pi=i; tro=v[i]; ti=i; inep=0 }
    else { inep=1; if(v[i]<tro){tro=v[i]; ti=i} }
  }
  if(inep && (1-tro/peak)>=MIN){ne++; ep[ne]=d[pi]","d[ti]",open"; dep[ne]=1-tro/peak}
  mx=0; for(i=1;i<=ne;i++) if(dep[i]>dep[mx+0]||mx==0) mx=i
  printf "%s MAX %.3f %s\n", TAG, 100*dep[mx], ep[mx]
  for(i=1;i<=ne;i++) printf "%s   ep %.2f %s\n", TAG, 100*dep[i], ep[i]
}
