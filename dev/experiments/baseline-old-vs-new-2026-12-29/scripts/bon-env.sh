# Paths shared by the bon-*.sh scripts (baseline old vs new). Read-only on every input.
# work/ holds vendor-priced daily marks: keep it out of every repo.
S=$(cd "$(dirname "$0")" && pwd)
W=${BON_WORK:-$HOME/.cache/baseline-old-vs-new}  # outside the repo on purpose
mkdir -p "$W"
X=${TRADING_RESULTS:-$HOME/Projects/trading-results}/dev/experiments
R=${REPO:-$(git rev-parse --show-toplevel)}
DATA=${MAIN_CHECKOUT:-$HOME/Projects/trading-1}/data
LISTS=${MAIN_CHECKOUT:-$HOME/Projects/trading-1}/.sweep-output/live-rule-universe/lists-v2
PIT12=$R/trading/test_data/backtest_scenarios/pit-v12/composition
PIT13=$R/trading/test_data/backtest_scenarios/pit-v13/composition
G=/opt/homebrew/bin/gawk
ARMS="A F1M P100k U13 SA M40 B LRR LRL C"
stem() { # arm seed -> path stem of the cell's files
  case $1 in
    A)     echo "$X/observatory/runs/e2778c7cf/S/obs-S-k$2-s0" ;;
    F1M)   echo "$X/nav-scale-participation-2026-11-23/results/k$2/ns-F-1M-k$2-s0" ;;
    F100k) echo "$X/nav-scale-participation-2026-11-23/results/k$2/ns-F-100k-k$2-s0" ;;
    P1M)   echo "$X/nav-scale-participation-2026-11-23/results/k$2/ns-P-1M-k$2-s0" ;;
    P100k) echo "$X/nav-scale-participation-2026-11-23/results/k$2/ns-P-100k-k$2-s0" ;;
    U13)   echo "$X/universe-depth-rerun-2026-11-26/results/k$2/udr-S3-k$2-s0" ;;
    SA)    echo "$X/scoring-axes-2026-12-07/results/k$2/sa-S3-k$2-s0" ;;
    M40)   echo "$X/index-prior-stage-2026-12-26/results/k$2/ips-REF-k$2-s0" ;;
    B)     echo "$X/index-prior-stage-2026-12-26/results/k$2/ips-IP-k$2-s0" ;;
    LRR)   echo "$X/live-rule-universe-2026-12-27/results/k$2/lru-REF-k$2-s0" ;;
    LRL)   echo "$X/live-rule-universe-2026-12-27/results/k$2/lru-LR-k$2-s0" ;;
    C)     echo "$X/live-rule-rerun-2026-12-28/results/k$2/lrr-LR-k$2-s0" ;;
  esac; }
startcash() { case $1 in A|F1M|P1M) echo 1000000 ;; *) echo 100000 ;; esac; }
