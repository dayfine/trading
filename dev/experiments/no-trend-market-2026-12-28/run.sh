#!/bin/sh
# run.sh -- the no-trend market test (dev/plans/no-trend-market-test-2026-12-28.md, amendments 1 and 2 included).
#
# usage: sh run.sh cell <nt|tr> <seed>     one market: generate, self-check, warehouse, backtest, collect
#        sh run.sh all [first] [last]      no-trend seeds first..last (default 0..39), then trend seeds 0..9
#                                          (trend only with the default range), JOBS at a time
#        sh run.sh table                   one row per finished cell -> $OUT/table.csv
#
# env: TREE  checkout whose build is used (required for cell / all; must be clean, its commit is recorded; `all` builds it)
#      OUT   output directory (default <this checkout>/.sweep-output/no-trend)
#      JOBS  cells at a time (default 4)
# A finished cell (art/<tag>.ok) is skipped, so a stopped run resumes. A market and its warehouse (~290 MB) are
# deleted once the cell's artifacts are out: the seed and commit rebuild them. nt = no-trend, tr = trend control.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
OUT=${OUT:-$REPO/.sweep-output/no-trend}
JOBS=${JOBS:-4}
TREND_CONFIG=${TREND_CONFIG:-$HERE/trend-config.sexp}
START=2013-01-01 END=2022-12-31       # the generator's calendar is 13 years from 2010-01-01; 3 are history
LAST_DAY=2022-12-30                   # last weekday of the window: a complete equity curve ends here
CELL_TIMEOUT=${CELL_TIMEOUT:-7200}    # about 8x the slowest of the practice cells (431-850 s, four at a time)
ART=$OUT/art
KINDS="actual.sexp summary.sexp params.sexp trades.csv equity_curve.csv open_positions.csv final_prices.csv macro_trend.sexp"

die() { echo "run.sh: $*" >&2; exit 1; }
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $*" >> "$OUT/run.log"; }

tree_clean() {
  [ -n "${TREE:-}" ] || die "set TREE"
  [ -z "$(git -C "$TREE" status --porcelain)" ] || die "$TREE is dirty"
}

# So the binaries are the recorded commit's.
build() {
  tree_clean
  ( cd "$TREE" && sh dev/lib/run-in-env.sh dune build analysis/data/synthetic/bin analysis/scripts/build_snapshots \
    trading/backtest/scenarios ) > "$OUT/build.log" 2>&1 || die "build failed ($OUT/build.log)"
}

tree_check() {
  tree_clean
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
    BEGIN { print "tag,symbol,leg,date,fill,open,high,low,close,quantity,trigger" }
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

# peak_rss_kb=N, the form other experiments' .rss files use. macOS time reports bytes, GNU time kilobytes.
case $(uname) in Darwin) TIME_FLAG=-l ;; *) TIME_FLAG=-v ;; esac
peak_rss() { # $1 tag
  awk '/maximum resident set size/ { print "peak_rss_kb=" int($1 / 1024) }
    /Maximum resident set size/ { print "peak_rss_kb=" $NF }' "$ART/$1.time" > "$ART/$1.rss"
  rm -f "$ART/$1.time"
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
  ( cd "$TREE/trading" && TRADING_DATA_DIR=$w/market TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 \
    /usr/bin/time $TIME_FLAG -o "$ART/$tag.time" timeout "$CELL_TIMEOUT" "$RUNNER" \
    --dir "$w/cell" --fixtures-root "$w/market" --snapshot-dir "$w/wh" --no-emit-all-eligible --progress-every 52 \
    --parallel 1 ) > "$ART/$tag.log" 2>&1 || ex=$?
  root=$(grep 'Output root' "$ART/$tag.log" | tail -1 | sed 's/.*: //')
  case $root in /*) ;; *) root=$TREE/trading/$root ;; esac
  [ -s "$root/$tag/actual.sexp" ] || die "$tag: no result, exit $ex ($ART/$tag.log)"
  # A runner that crashes still writes actual.sexp, and may leave a short equity curve that would read as a gain.
  grep -q '(crashed false)' "$root/$tag/actual.sexp" || die "$tag: the runner crashed, exit $ex ($ART/$tag.log)"
  for f in $KINDS; do [ ! -f "$root/$tag/$f" ] || cp "$root/$tag/$f" "$ART/$tag-$f"; done
  [ -s "$ART/$tag-equity_curve.csv" ] && [ -s "$ART/$tag-trades.csv" ] || die "$tag: artifacts missing in $root"
  last=$(tail -1 "$ART/$tag-equity_curve.csv" | cut -d, -f1)
  [ "$last" = "$LAST_DAY" ] || die "$tag: the equity curve ends on $last, not $LAST_DAY"
  peak_rss "$tag"
  fills "$tag" "$w/market"
  echo "commit $(git -C "$TREE" rev-parse HEAD) runner_exit $ex wall_s $(($(date +%s) - t0))" > "$ART/$tag.ok"
  # Two cells that start in the same second share $root, so only this cell's part goes.
  case $root in */backtest/scenarios-*) rm -rf "${root:?}/$tag"; rmdir "$root" 2> /dev/null || true ;; esac
  rm -rf "$w"
  log "DONE $tag exit $ex wall $(($(date +%s) - t0))s"
}

all() {
  mkdir -p "$OUT"; build; tree_check
  { i=${1:-0}; while [ "$i" -le "${2:-39}" ]; do echo "nt $i"; i=$((i + 1)); done
    [ $# -gt 0 ] || { i=0; while [ "$i" -le 9 ]; do echo "tr $i"; i=$((i + 1)); done; }
  } | OUT=$OUT TREE=$TREE xargs -P "$JOBS" -n 2 sh "$HERE/run.sh" cell
  log "ALL finished"
}

# tag,arm,seed,selfcheck,start,end,trades,open,commission,gain,net_gain,max_dd_pct,runner_exit
# commission = max(1, 0.01 x shares) a fill (runner_metrics.ml): two fills a closed trade, one an open position.
# gain = (end + commission) / start - 1, the plan's G per market.
# Cells of more than one build are not pooled: a run resumed on another commit needs its older cells removed first.
table() {
  rm -f "$OUT/table.csv"; rows=$OUT/table.rows; : > "$rows"
  commits=$(sed -n 's/^commit \([0-9a-f]*\) .*/\1/p' "$ART"/*.ok | sort -u)
  [ "$(echo "$commits" | grep -c .)" -eq 1 ] || die "the finished cells name more or less than one commit: "$commits
  for ok in "$ART"/*.ok; do
    tag=$(basename "$ok" .ok); ex=$(sed -n 's/.*runner_exit \([0-9]*\).*/\1/p' "$ok")
    for f in "$ART/$tag-selfcheck.txt" "$ART/$tag-equity_curve.csv" "$ART/$tag-trades.csv"; do [ -s "$f" ] || die "$f missing"; done
    sc=$(sed -n 's/^SELF-CHECK //p' "$ART/$tag-selfcheck.txt")
    op=$ART/$tag-open_positions.csv; [ -f "$op" ] || op=/dev/null
    awk -F, -v tag="$tag" -v sc="$sc" -v ex="$ex" '
      function fee(q) { q = q < 0 ? -q : q; return q * 0.01 > 1 ? q * 0.01 : 1 }
      FNR == 1 { f++; for (i = 1; i <= NF; i++) if ($i == "quantity") q[f] = i; next }
      FILENAME ~ /equity_curve/ { e = $2; if (e > pk) pk = e; if (pk > 0 && 1 - e / pk > dd) dd = 1 - e / pk; next }
      FILENAME ~ /trades.csv$/ { n++; c += 2 * fee($q[f]); next }
      { o++; c += fee($q[f]) }
      END { split(tag, t, "-"); s = 100000
        printf "%s,%s,%s,%s,%d,%.2f,%d,%d,%.2f,%.5f,%.5f,%.2f,%s\n", tag, t[1], t[2], sc, s, e, n, o, c, (e + c) / s - 1, e / s - 1, 100 * dd, ex }
      ' "$ART/$tag-equity_curve.csv" "$ART/$tag-trades.csv" "$op" >> "$rows"
  done
  { echo "tag,arm,seed,selfcheck,start,end,trades,open,commission,gain,net_gain,max_dd_pct,runner_exit"
    sort -t, -k2,2 -k3,3n "$rows"; } > "$OUT/table.csv"
  rm -f "$rows"
  echo "$(($(wc -l < "$OUT/table.csv") - 1)) cells -> $OUT/table.csv"
}

case ${1:-} in
  cell) [ $# -eq 3 ] || die "cell <nt|tr> <seed>"; cell "$2" "$3" ;;
  all) shift; all "$@" ;;
  table) table ;;
  *) sed -n '3,17p' "$0" >&2; exit 2 ;;
esac
