#!/bin/sh
# Every record-config arm in the private repo: build, cash, list size, warehouse, five returns, log multiples.
TR=${TR:-${TRADING_RESULTS:-$HOME/Projects/trading-results}}
cd "$TR/dev/experiments" || exit 1
row() { # label glob-with-%k
  lab=$1; pat=$2; line="$lab"; cv=""
  for k in 0 1 2 3 4; do
    f=$(echo "$pat" | sed "s/%k/$k/g")
    if [ -f "$f-actual.sexp" ]; then
      r=$(grep -o 'total_return_pct [-0-9.]*' "$f-actual.sexp" | awk '{print $2}')
      cv=$(grep -o 'code_version [0-9a-f]*' "$f-params.sexp" 2>/dev/null | awk '{print substr($2,1,9)}')
      md=$(md5 -q "$f-trades.csv" 2>/dev/null | cut -c1-8)
    else r=NA; md=NA; fi
    line="$line|$r|$md"
  done
  echo "$cv|$line"
}
{
for b in 3c367cca7 96cacbe20 ecd77c760 d7697dec5 e2778c7cf; do row "obs-S@$b" "observatory/runs/$b/S/obs-S-k%k-s0"; done
row ns-F-1M   "nav-scale-participation-2026-11-23/results/k%k/ns-F-1M-k%k-s0"
row ns-P-1M   "nav-scale-participation-2026-11-23/results/k%k/ns-P-1M-k%k-s0"
row ns-F-100k "nav-scale-participation-2026-11-23/results/k%k/ns-F-100k-k%k-s0"
row ns-P-100k "nav-scale-participation-2026-11-23/results/k%k/ns-P-100k-k%k-s0"
row ud-S3     "universe-depth-2026-11-23/results/k%k/ud-S3-k%k-s0"
row udr-S3    "universe-depth-rerun-2026-11-26/results/k%k/udr-S3-k%k-s0"
row gbc-S3    "gate-before-cap-2026-11-30/results/k%k/gbc-S3-k%k-s0"
row sf-S3     "score-floor-2026-12-01/results/k%k/sf-S3-k%k-s0"
row sf2-S3    "score-floor-2-2026-12-01/results/k%k/sf2-S3-k%k-s0"
row sa-E0     "scoring-axes-2026-12-07/results/k%k/sa-E0-k%k-s0"
row sa-S3     "scoring-axes-2026-12-07/results/k%k/sa-S3-k%k-s0"
row mi-REF    "momentum-index-period-2026-12-15/results/k%k/mi-REF-k%k-s0"
row mi-MI40   "momentum-index-period-2026-12-15/results/k%k/mi-MI40-k%k-s0"
row asr-REF   "ad-splice-rescale-2026-12-22/results/k%k/asr-REF-k%k-s0"
row asr-RS    "ad-splice-rescale-2026-12-22/results/k%k/asr-RS-k%k-s0"
row ips-REF   "index-prior-stage-2026-12-26/results/k%k/ips-REF-k%k-s0"
row ips-IP    "index-prior-stage-2026-12-26/results/k%k/ips-IP-k%k-s0"
row lru-REF   "live-rule-universe-2026-12-27/results/k%k/lru-REF-k%k-s0"
row lru-LR    "live-rule-universe-2026-12-27/results/k%k/lru-LR-k%k-s0"
row lrr-LR    "live-rule-rerun-2026-12-28/results/k%k/lrr-LR-k%k-s0"
} | awk -F'|' '{printf "%-10s %-18s", $1,$2; for(i=3;i<=11;i+=2) printf " %8.2f", $i; printf "  log"; s=0; for(i=3;i<=11;i+=2){l=($i=="NA")?0:log(1+$i/100); s+=l; printf " %.3f", l}; printf "  mean %.3f  md5", s/5; for(i=4;i<=12;i+=2) printf " %s",$i; print ""}'
