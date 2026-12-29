#!/bin/sh
# run.sh -- the no-trend market test (dev/plans/no-trend-market-test-2026-12-28.md, amendment 1 included).
#
# usage: sh run.sh cell <nt|tr> <seed>     one market: generate, self-check, warehouse, backtest, collect
#        sh run.sh all [first] [last]      no-trend seeds first..last (default 0..39), then trend seeds 0..9
#                                          (trend only with the default range), JOBS at a time
#        sh run.sh table                   one row per finished cell -> $OUT/table.csv
#
# env: TREE  checkout whose build is used (required for cell / all; must be clean, its commit is recorded)
#      OUT   output directory (default <this checkout>/.sweep-output/no-trend)
#      JOBS  cells at a time (default 3)
# A finished cell (art/<tag>.ok) is skipped, so a stopped run resumes. A market and its warehouse (~290 MB) are
# deleted once the cell's artifacts are out: the seed and commit rebuild them. nt = no-trend, tr = trend control.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
OUT=${OUT:-$REPO/.sweep-output/no-trend}
JOBS=${JOBS:-3}
TREND_CONFIG=${TREND_CONFIG:-$HERE/trend-config.sexp}
START=2013-01-01 END=2022-12-31       # the generator's calendar is 13 years from 2010-01-01; 3 are history
CELL_TIMEOUT=${CELL_TIMEOUT:-7200}
ART=$OUT/art
KINDS="actual.sexp summary.sexp params.sexp trades.csv equity_curve.csv open_positions.csv final_prices.csv macro_trend.sexp"

die() { echo "run.sh: $*" >&2; exit 1; }
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $*" >> "$OUT/run.log"; }

tree_check() {
  [ -n "${TREE:-}" ] || die "set TREE"
  [ -z "$(git -C "$TREE" status --porcelain)" ] || die "$TREE is dirty"
  B=$TREE/trading/_build/default
  GEN=$B/analysis/data/synthetic/bin/generate_fair_market.exe
  CHK=$B/analysis/data/synthetic/bin/check_fair_market.exe
  SNAP=$B/analysis/scripts/build_snapshots/build_snapshots.exe
  RUNNER=$B/trading/backtest/scenarios/scenario_runner.exe
  for x in "$GEN" "$CHK" "$SNAP" "$RUNNER"; do [ -x "$x" ] || die "$x missing: dune build in $TREE"; done
}

# Each trade's fill beside that day's bar: tag,symbol,leg,date,fill,open,high,low,close,quantity,trigger
fills() { # $1 tag, $2 market dir
  awk -F, -v tag="$1" -v m="$2" '
    function bar(s, d,   f, l, a) {
      if (!(s in seen)) {
        seen[s] = 1; f = m "/" substr(s, 1, 1) "/" substr(s, length(s), 1) "/" s "/data.csv"
        while ((getline l < f) > 0) { split(l, a, ","); b[s, a[1]] = a[2] "," a[3] "," a[4] "," a[5] }
        close(f)
      }
      return (s, d) in b ? b[s, d] : ",,,"
    }
    NR == 1 { next }
    { print tag "," $1 ",entry," $3 "," $6 "," bar($1, $3) "," $8 ","
      print tag "," $1 ",exit," $4 "," $7 "," bar($1, $4) "," $8 "," $13 }' "$ART/$1-trades.csv" > "$ART/$1-fills.csv"
}

cell() { # $1 arm, $2 seed
  tree_check
  case $1 in nt) tf= ;; tr) tf="-trend -config $TREND_CONFIG" ;; *) die "arm $1" ;; esac
  tag=$1-$2; w=$OUT/work/$tag; mkdir -p "$ART" "$OUT/work"
  [ ! -f "$ART/$tag.ok" ] || { log "SKIP $tag"; return 0; }
  rm -rf "$w"; mkdir -p "$w/cell"; t0=$(date +%s)
  "$GEN" -seed "$2" $tf -continuous-extremes -output-dir "$w/market" > "$w/gen.log" 2>&1 || die "$tag: generate failed ($w/gen.log)"
  "$CHK" -market-dir "$w/market" > "$ART/$tag-selfcheck.txt" 2>&1 || true   # a FAIL is counted in the table, not fatal
  grep -q '^SELF-CHECK' "$ART/$tag-selfcheck.txt" || die "$tag: self-check did not run"
  cp "$w/market/market_config.sexp" "$ART/$tag-market_config.sexp"
  # Amendment 1, item 1: without it a fill at the stop gains by itself. The generator's default is off.
  grep -q '(continuous_extremes true)' "$ART/$tag-market_config.sexp" || die "$tag: continuous extremes are off"
  ulimit -n 4096
  "$SNAP" -universe-path "$w/market/warehouse_universe.sexp" -csv-data-dir "$w/market" -output-dir "$w/wh" \
    -benchmark-symbol GSPC.INDX > "$w/snap.log" 2>&1 || die "$tag: warehouse failed ($w/snap.log)"
  sh "$HERE/make_spec.sh" "$tag" "$2" "$START" "$END" > "$w/cell/$tag.sexp"
  ex=0
  ( cd "$TREE/trading" && TRADING_DATA_DIR=$w/market TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 timeout "$CELL_TIMEOUT" "$RUNNER" \
    --dir "$w/cell" --fixtures-root "$w/market" --snapshot-dir "$w/wh" --no-emit-all-eligible --progress-every 52 \
    --parallel 1 ) > "$ART/$tag.log" 2>&1 || ex=$?
  root=$(grep 'Output root' "$ART/$tag.log" | tail -1 | sed 's/.*: //')
  case $root in /*) ;; *) root=$TREE/trading/$root ;; esac
  [ -s "$root/$tag/actual.sexp" ] || die "$tag: no result, exit $ex ($ART/$tag.log)"
  for f in $KINDS; do [ ! -f "$root/$tag/$f" ] || cp "$root/$tag/$f" "$ART/$tag-$f"; done
  [ -s "$ART/$tag-equity_curve.csv" ] && [ -s "$ART/$tag-trades.csv" ] || die "$tag: artifacts missing in $root"
  fills "$tag" "$w/market"
  echo "commit $(git -C "$TREE" rev-parse HEAD) runner_exit $ex wall_s $(($(date +%s) - t0))" > "$ART/$tag.ok"
  # Two cells that start in the same second share $root, so only this cell's part goes.
  case $root in */backtest/scenarios-*) rm -rf "${root:?}/$tag"; rmdir "$root" 2> /dev/null || true ;; esac
  rm -rf "$w"
  log "DONE $tag exit $ex wall $(($(date +%s) - t0))s"
}

all() {
  tree_check; mkdir -p "$OUT"
  { i=${1:-0}; while [ "$i" -le "${2:-39}" ]; do echo "nt $i"; i=$((i + 1)); done
    [ $# -gt 0 ] || { i=0; while [ "$i" -le 9 ]; do echo "tr $i"; i=$((i + 1)); done; }
  } | OUT=$OUT TREE=$TREE xargs -P "$JOBS" -n 2 sh "$HERE/run.sh" cell
  log "ALL finished"
}

# tag,arm,seed,selfcheck,start,end,trades,open,commission,gain,net_gain,max_dd_pct
# commission = max(1, 0.01 x shares) a fill (runner_metrics.ml): two fills a closed trade, one an open position.
# gain = (end + commission) / start - 1, the plan's G per market.
table() {
  echo "tag,arm,seed,selfcheck,start,end,trades,open,commission,gain,net_gain,max_dd_pct" > "$OUT/table.csv"
  for ok in "$ART"/*.ok; do
    tag=$(basename "$ok" .ok); sc=$(sed -n 's/^SELF-CHECK //p' "$ART/$tag-selfcheck.txt")
    op=$ART/$tag-open_positions.csv; [ -f "$op" ] || op=/dev/null
    awk -F, -v tag="$tag" -v sc="$sc" '
      function fee(q) { q = q < 0 ? -q : q; return q * 0.01 > 1 ? q * 0.01 : 1 }
      FNR == 1 { f++; for (i = 1; i <= NF; i++) if ($i == "quantity") q[f] = i; next }
      FILENAME ~ /equity_curve/ { e = $2; if (e > pk) pk = e; if (pk > 0 && 1 - e / pk > dd) dd = 1 - e / pk; next }
      FILENAME ~ /trades.csv$/ { n++; c += 2 * fee($q[f]); next }
      { o++; c += fee($q[f]) }
      END { split(tag, t, "-"); s = 100000
        printf "%s,%s,%s,%s,%d,%.2f,%d,%d,%.2f,%.5f,%.5f,%.2f\n", tag, t[1], t[2], sc, s, e, n, o, c, (e + c) / s - 1, e / s - 1, 100 * dd }
      ' "$ART/$tag-equity_curve.csv" "$ART/$tag-trades.csv" "$op"
  done | sort -t, -k2,2 -k3,3n >> "$OUT/table.csv"
  echo "$(($(wc -l < "$OUT/table.csv") - 1)) cells -> $OUT/table.csv"
}

case ${1:-} in
  cell) [ $# -eq 3 ] || die "cell <nt|tr> <seed>"; cell "$2" "$3" ;;
  all) shift; all "$@" ;;
  table) table ;;
  *) sed -n '3,16p' "$0" >&2; exit 2 ;;
esac
