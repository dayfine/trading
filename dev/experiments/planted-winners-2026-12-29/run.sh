#!/bin/sh
# run.sh -- the planted-winners test (dev/plans/planted-winners-test-2026-12-29.md).
#
# usage: sh run.sh cell <seed>           one market: generate, warehouse, backtest, count, collect
#        sh run.sh all [first] [last]    seeds first..last (default 100..119, the test's), JOBS at a time.
#                                        Practice seeds start at 1000 and go to another OUT.
#
# env: TREE  checkout whose build is used (required; must be clean, its commit is recorded; `all` builds it)
#      OUT   output directory (default <this checkout>/.sweep-output/planted-winners)
#      JOBS  cells at a time (default 4)
#      INDEX_DRIFT  index log drift a year (default 0.12, raised once from 0.08 under the plan's void rule)
# A finished cell (art/<tag>.ok) is skipped, so a stopped run resumes. A market and its warehouse (~290 MB) are
# deleted once the cell's artifacts are out: the seed and commit rebuild them.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
OUT=${OUT:-$REPO/.sweep-output/planted-winners}
JOBS=${JOBS:-4}
INDEX_DRIFT=${INDEX_DRIFT:-0.12}
START=2013-01-01 END=2022-12-31       # the generator's calendar is 13 years from 2010-01-01; 3 are history
LAST_DAY=2022-12-30                   # last weekday of the window: a complete equity curve ends here
CELL_TIMEOUT=${CELL_TIMEOUT:-7200}    # 12 practice markets took 556-621 s each, four at a time: about 12 times that
ART=$OUT/art
KINDS="actual.sexp summary.sexp params.sexp trades.csv equity_curve.csv open_positions.csv macro_trend.sexp trade_audit.sexp candidates.sexp"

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
    trading/backtest/scenarios trading/backtest/planted_capture/bin ) > "$OUT/build.log" 2>&1 \
    || die "build failed ($OUT/build.log)"
}

tree_check() {
  tree_clean
  B=$TREE/trading/_build/default
  GEN=$B/analysis/data/synthetic/bin/generate_fair_market.exe
  SNAP=$B/analysis/scripts/build_snapshots/build_snapshots.exe
  RUNNER=$B/trading/backtest/scenarios/scenario_runner.exe
  COUNT=$B/trading/backtest/planted_capture/bin/planted_capture_bin.exe
  for x in "$GEN" "$SNAP" "$RUNNER" "$COUNT"; do [ -x "$x" ] || die "$x missing: dune build in $TREE"; done
}

# peak_rss_kb=N, the form other experiments' .rss files use. macOS time reports bytes, GNU time kilobytes.
case $(uname) in Darwin) TIME_FLAG=-l ;; *) TIME_FLAG=-v ;; esac
peak_rss() { # $1 tag
  awk '/maximum resident set size/ { print "peak_rss_kb=" int($1 / 1024) }
    /Maximum resident set size/ { print "peak_rss_kb=" $NF }' "$ART/$1.time" > "$ART/$1.rss"
  rm -f "$ART/$1.time"
}

cell() { # $1 seed
  tree_check
  tag=pw-$1; w=$OUT/work/$tag; mkdir -p "$ART" "$OUT/work"
  [ ! -f "$ART/$tag.ok" ] || { log "SKIP $tag"; return 0; }
  rm -rf "$w"; mkdir -p "$w/cell"; t0=$(date +%s)
  "$GEN" -seed "$1" -index-drift "$INDEX_DRIFT" -winners -continuous-extremes -output-dir "$w/market" \
    > "$w/gen.log" 2>&1 || die "$tag: generate failed ($w/gen.log)"
  [ -s "$w/market/planted.csv" ] || die "$tag: no planted.csv"
  cp "$w/market/planted.csv" "$ART/$tag-planted.csv"
  cp "$w/market/market_config.sexp" "$ART/$tag-market_config.sexp"
  grep -q '(continuous_extremes true)' "$ART/$tag-market_config.sexp" || die "$tag: continuous extremes are off"
  ulimit -n 4096
  "$SNAP" -universe-path "$w/market/warehouse_universe.sexp" -csv-data-dir "$w/market" -output-dir "$w/wh" \
    -benchmark-symbol GSPC.INDX > "$w/snap.log" 2>&1 || die "$tag: warehouse failed ($w/snap.log)"
  # The no-trend test's spec: the live-rule record's settings on a generated market. Tie seed = market seed.
  sh "$HERE/../no-trend-market-2026-12-28/make_spec.sh" "$tag" "$1" "$START" "$END" > "$w/cell/$tag.sexp"
  ex=0
  ( cd "$TREE/trading" && TRADING_DATA_DIR=$w/market TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 \
    /usr/bin/time $TIME_FLAG -o "$ART/$tag.time" timeout "$CELL_TIMEOUT" "$RUNNER" --dir "$w/cell" --fixtures-root "$w/market" --snapshot-dir "$w/wh" \
    --no-emit-all-eligible --emit-candidates --progress-every 52 --parallel 1 ) > "$ART/$tag.log" 2>&1 || ex=$?
  root=$(grep 'Output root' "$ART/$tag.log" | tail -1 | sed 's/.*: //')
  case $root in /*) ;; *) root=$TREE/trading/$root ;; esac
  [ -s "$root/$tag/actual.sexp" ] || die "$tag: no result, exit $ex ($ART/$tag.log)"
  grep -q '(crashed false)' "$root/$tag/actual.sexp" || die "$tag: the runner crashed, exit $ex ($ART/$tag.log)"
  for f in $KINDS; do
    [ -s "$root/$tag/$f" ] || die "$tag: $f missing in $root"
    cp "$root/$tag/$f" "$ART/$tag-$f"
  done
  last=$(tail -1 "$ART/$tag-equity_curve.csv" | cut -d, -f1)
  [ "$last" = "$LAST_DAY" ] || die "$tag: the equity curve ends on $last, not $LAST_DAY"
  peak_rss "$tag"
  "$COUNT" --market "$tag" --planted "$ART/$tag-planted.csv" --run "$ART/$tag-" --out "$ART/$tag-capture.csv" \
    || die "$tag: the counter failed"
  gzip -f "$ART/$tag-candidates.sexp" "$ART/$tag-trade_audit.sexp"
  echo "commit $(git -C "$TREE" rev-parse HEAD) index_drift $INDEX_DRIFT runner_exit $ex wall_s $(($(date +%s) - t0))" \
    > "$ART/$tag.ok"
  # Two cells that start in the same second share $root, so only this cell's part goes.
  case $root in */backtest/scenarios-*) rm -rf "${root:?}/$tag"; rmdir "$root" 2> /dev/null || true ;; esac
  rm -rf "$w"
  log "DONE $tag exit $ex wall $(($(date +%s) - t0))s"
}

all() {
  mkdir -p "$OUT"; build; tree_check
  i=${1:-100}
  while [ "$i" -le "${2:-119}" ]; do echo "$i"; i=$((i + 1)); done \
    | OUT=$OUT TREE=$TREE INDEX_DRIFT=$INDEX_DRIFT xargs -P "$JOBS" -n 1 sh "$HERE/run.sh" cell
  log "ALL finished"
}

case ${1:-} in
  cell) [ $# -eq 2 ] || die "cell <seed>"; cell "$2" ;;
  all) shift; all "$@" ;;
  *) sed -n '3,16p' "$0" >&2; exit 2 ;;
esac
