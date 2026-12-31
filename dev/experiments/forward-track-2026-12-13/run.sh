#!/bin/sh
# run.sh -- one forward-track run: the record config from ORIGIN (2026-07-03) to END (exclusive), K = 5 tie seeds,
# on bars fetched through END. Plan: dev/plans/forward-track-2026-12-13.md §1. README "Steps" for each step.
#
# usage: TRACK=<id> END=YYYY-MM-DD sh run.sh <step> [<step> ...]     steps, in order:
#   tree       create the run tree (a detached git worktree at FROZEN) if absent, then check it
#   refresh    live-rule tracks, before live_lists.sh: re-fetch every store name whose last bar is in REFRESH_FROM .. END
#              (a name with stale bars drops off the later month-end lists); then build the lists, then "all"
#   lists      live-rule tracks only: copy the cleaned month-end lists (live_lists.sh) into the run tree, md5-checked
#   coverage   last bar date of every universe name (the schedule's lists + the warehouse extras) -> coverage-pre.txt
#   fetch      re-fetch every name whose last bar is before END (EODHD; key from $EODHD_API_KEY, never printed)
#   recheck    coverage again -> coverage-post.txt
#   breadth    synthetic A-D through END via dev/lib/breadth_extend.sh (overlap-gated), spliced onto the committed rows
#   warehouse  build_snapshots over the names minus pit-v13/quarantine.txt, 1998-01-01 .. END
#   td         the TRADING_DATA_DIR: data/ shards (symlinks) + the test_data top-level files the record's TD carried,
#              with breadth/synthetic_*.csv replaced by the spliced files of the breadth step
#   specs      make_specs.sh END
#   build      dune build of the seven executables in the run tree
#   run        the five cells, one at a time, + post_run_validator per cell
#   monsters   monster_scan breakouts ORIGIN .. END over the warehouse (the card's aspect G list)
#   card       strategy_profile_bin over the five cells (tickers in: private only)
#   parity     dev/weekly-picks/parity.sh: names the weekly picks and seed k0 both shortlist, per week, with k1 against
#              k0 as the yardstick -> parity.txt (counts only)
#   collect    copy the private set to $TR/dev/forward-track/$TRACK/run-END/ (commit + push there by hand)
#   all        tree lists specs coverage build fetch recheck breadth warehouse td run monsters card parity collect
#
# Two trees (README "Two trees"). The RUN tree is a detached git worktree at FROZEN under .claude/worktrees/: every
# executable is built there, and the fixtures (scenario lists, test_data breadth/macro, share classes) are read from
# it, so a moving main never changes the track's code. Its HEAD must be FROZEN and it must be clean (whole tree), checked
# before build, run, monsters and card. This checkout (the KIT) supplies only the scripts: run.sh, make_specs.sh,
# dev/lib/breadth_extend.sh and breadth_names.txt, dev/weekly-picks/{weekly_lib,fetch_buckets,parity}.sh. Runs on the host;
# dune and the executables run where dev/lib/env_mode.sh puts the toolchain: natively (the trading-native switch) or
# in the dev container ($TRADING_CONTAINER_NAME) through docker exec, so both trees sit under $MAIN.
# One run per END at a time (lock $OUT.lock).
set -u

END=${END:?set END=YYYY-MM-DD (the last Friday with bars)}
ORIGIN=${ORIGIN:-2026-07-03}
# The track (README "The tracks"): its id is the private directory; a promotion starts a new one. Each has its own code
# (FROZEN; README "Frozen" says when it may move), cells and directories, so both can run to the same END.
TRACK=${TRACK:?set TRACK=live-rule-9168dddd7 (the record), or a control: live-rule-afdefa549, record-484ae7c99}
case "$TRACK" in
  record-484ae7c99) FROZEN=${FROZEN:-484ae7c99}; CELLS=yearly; RECORD=; SFX= ;;
  live-rule-afdefa549) FROZEN=${FROZEN:-afdefa549}; CELLS=live-rule; RECORD=record-live-rule-2026-12-28; SFX=-$TRACK ;;
  live-rule-9168dddd7) FROZEN=${FROZEN:-9168dddd7}; CELLS=live-rule; RECORD=record-live-rule-2026-12-30; SFX=-$TRACK ;;
  *) echo "run.sh: unknown TRACK $TRACK" >&2; exit 2 ;;
esac
export CELLS RECORD
HERE=$(cd "$(dirname "$0")" && pwd)
KIT=$(cd "$HERE/../../.." && pwd)
MAIN=${MAIN:-${KIT%%/.claude/worktrees/*}}
RUN=${RUN:-$MAIN/.claude/worktrees/forward-track-$(echo "$FROZEN" | cut -c1-9)}
. "$KIT/dev/lib/env_mode.sh" || exit 2
CROOT=${CROOT:-$(trading_croot "$MAIN")}
[ -n "$TRADING_GNU_TIME" ] || { echo "run.sh: no GNU time for the RSS reads (brew install gnu-time)" >&2; exit 2; }
TR=${TR:-$MAIN/../trading-results}
FT=$MAIN/.sweep-output/forward-track       # git-ignored; shared by runs (fetch logs, warehouses, TDs)
LISTS=${LISTS:-$MAIN/.sweep-output/forward-lists}   # live_lists.sh's out-dir (live-rule tracks)
OUT=$FT/run-$END$SFX
WH=$FT/warehouse-$END$SFX
TD=$FT/td-$END$SFX
BD=$FT/breadth-$END$SFX
ART=$OUT/art
PIT=trading/test_data/backtest_scenarios/pit-v13
WH_START=1998-01-01                         # the PIT builder's start: resistance looks back 520 weeks
FETCH_BUCKETS=3                             # parallel fetchers; ten draw EODHD 429s on a ~1,800-name fetch
# Timeouts (seconds). The first run (2026-12-11; 5-month window + the 364-day warmup) took 194-336 s per cell at
# ~2.39 GB peak RSS and 1,781 s for the warehouse. A cell's span grows by a quarter each run, so 3,600 s is ~10x the
# slowest first cell and leaves room for some years of growth; raise it, citing the new measurement, if a cell nears it.
CELL_TIMEOUT=${CELL_TIMEOUT:-3600}
WAREHOUSE_TIMEOUT=${WAREHOUSE_TIMEOUT:-10800}   # ~6x the first build
TOOL_TIMEOUT=${TOOL_TIMEOUT:-1800}             # compute_synthetic_adl, validator, monster_scan, card: each < 2 min first run
DISK_MIN_GB=${DISK_MIN_GB:-5}                  # free space before the warehouse step (the first one is 1.5 GB)
KINDS="actual.sexp trades.csv splits.csv params.sexp summary.sexp trade_audit.sexp open_positions.csv force_liquidations.sexp equity_curve.csv macro_trend.sexp final_prices.csv"
B=./_build/default
EXES="trading/backtest/scenarios/scenario_runner.exe trading/backtest/validation/bin/post_run_validator_cli.exe
trading/backtest/strategy_profile/bin/strategy_profile_bin.exe trading/backtest/monster_scan/bin/monster_scan.exe
analysis/scripts/build_snapshots/build_snapshots.exe analysis/scripts/fetch_symbols/fetch_symbols.exe
analysis/scripts/compute_synthetic_adl/compute_synthetic_adl.exe"

log() { printf '%s %s\n' "$(date -u +%FT%TZ)" "$*" | tee -a "$OUT/run.log"; }
die() { log "FATAL: $*"; exit 1; }
cpath() { printf '%s%s' "$CROOT" "${1#"$MAIN"}"; }        # host path under $MAIN -> container path
hpath() { printf '%s%s' "$MAIN" "${1#"$CROOT"}"; }        # and back
CRUN=$(cpath "$RUN")
CKIT=$(cpath "$KIT")
dk() { trading_sh "$CRUN/trading" "$1"; }

case "$KIT" in "$MAIN"|"$MAIN"/*) ;; *) echo "run.sh: $KIT is not under MAIN=$MAIN" >&2; exit 2 ;; esac
case "$RUN" in "$MAIN"/.claude/worktrees/?*) ;; *) echo "run.sh: RUN=$RUN must be a worktree under $MAIN/.claude/worktrees/" >&2; exit 2 ;; esac
mkdir -p "$OUT" "$ART"
mkdir "$OUT.lock" 2> /dev/null || { echo "run.sh: $OUT.lock exists: another run for $END is live (remove it if not)" >&2; exit 2; }
trap 'rmdir "$OUT.lock" 2> /dev/null' EXIT
trap 'exit 130' INT TERM

# The universe names: every list the specs' schedule names, plus the warehouse extras.
list_paths() { sed -n 's/^  ([0-9-]* "\(.*\)")$/\1/p' "$OUT/specs/fwd-k0.sexp"; }
universe_syms() {
  [ -s "$OUT/specs/fwd-k0.sexp" ] || FIXREPO=$RUN sh "$HERE/make_specs.sh" "$END" "$OUT/specs" > /dev/null || exit 1
  { for l in $(list_paths); do sed -n 's/.*(symbol \([^)]*\)).*/\1/p' "$RUN/trading/test_data/backtest_scenarios/$l"; done
    cat "$RUN/$PIT/warehouse-extras.txt"; } | LC_ALL=C sort -u
}
coverage() { # $1 out file: "SYM last-date first-date" or "SYM MISSING"
  universe_syms | while read -r s; do
    f=$(printf %s "$s" | cut -c1); l=$(printf %s "$s" | rev | cut -c1); p=$MAIN/data/$f/$l/$s/data.csv
    if [ -s "$p" ]; then echo "$s $(tail -1 "$p" | cut -d, -f1) $(sed -n 2p "$p" | cut -d, -f1)"; else echo "$s MISSING"; fi
  done > "$1"
  n=$(wc -l < "$1" | tr -d ' '); m=$(grep -c MISSING "$1"); c=$(awk -v e="$END" '$2 != "MISSING" && $2 >= e' "$1" | wc -l | tr -d ' ')
  w=$(awk -v o="$ORIGIN" -v e="$END" '$2 != "MISSING" && $2 >= o && $2 < e' "$1" | wc -l | tr -d ' ')
  p=$(awk -v o="$ORIGIN" '$2 != "MISSING" && $2 < o' "$1" | wc -l | tr -d ' ')
  log "COVERAGE $(basename "$1"): $n names, $c through $END, $w end inside the window, $p end before $ORIGIN, $m missing"
}

step_coverage() { coverage "$OUT/coverage-pre.txt"; }
step_recheck() { coverage "$OUT/coverage-post.txt"; }

# fetch_list <names file> <work dir>: re-fetch the names (full history), in shard-disjoint buckets (#3645), then once
# more for the names that failed (EODHD answers 429 to ten parallel fetchers; three buckets stay under the limit).
fetch_list() {
  fd=$2; rm -rf "$fd"; mkdir -p "$fd/logs" "$fd/retry/logs"
  [ -s "$1" ] || return 0
  [ -n "${EODHD_API_KEY:-}" ] || die "EODHD_API_KEY is not set"
  . "$KIT/dev/weekly-picks/weekly_lib.sh"
  bucket_shards "$1" "$fd/batch" "$FETCH_BUCKETS" 2> /dev/null; fetch_buckets "$fd"
  grep -h -B1 'ERROR: {' "$fd"/logs/*.log | sed -n 's/^Fetching \(.*\) \.\.\.$/\1/p' | LC_ALL=C sort -u > "$fd/retry.txt"
  [ -s "$fd/retry.txt" ] || return 0
  log "FETCH retry $(wc -l < "$fd/retry.txt" | tr -d ' ') failed names"
  bucket_shards "$fd/retry.txt" "$fd/retry/batch" "$FETCH_BUCKETS" 2> /dev/null; fetch_buckets "$fd/retry"
}
fetch_buckets() { # $1 a dir of batch_NN.txt
  TRADING_SH_ENV=EODHD_API_KEY trading_sh "$CROOT" "sh '$CKIT/dev/weekly-picks/fetch_buckets.sh' \
    '$CRUN/trading/$B/analysis/scripts/fetch_symbols/fetch_symbols.exe' '$CROOT/data' '$(cpath "$1")' '$(cpath "$1")/logs'" \
    > "$1/run.log" 2>&1 || die "fetch_buckets failed (see $1/run.log)"
  log "FETCH $(cat "$1/run.log")"
}

step_fetch() {
  [ -s "$OUT/coverage-pre.txt" ] || step_coverage
  awk -v e="$END" '$2 == "MISSING" || $2 < e { print $1 }' "$OUT/coverage-pre.txt" > "$OUT/fetch-stale.txt"
  log "FETCH $(wc -l < "$OUT/fetch-stale.txt" | tr -d ' ') names (missing or last bar before $END)"
  fetch_list "$OUT/fetch-stale.txt" "$OUT/fetch"
}

# Breadth (A-D). Ad_bars reads <TRADING_DATA_DIR>/breadth, whose committed synthetic_{advn,decln}.csv end where
# compute_synthetic_adl was last run. Every run extends them through END with the shared helper
# dev/lib/breadth_extend.sh (also used by the weekly picks, #3753): the same names the committed rows were computed
# on (dev/lib/breadth_names.txt, README "Breadth names"), committed rows byte for byte, an overlap gate before the
# splice, and the set's stale names re-fetched first. data/breadth/ and the committed files are never written.
. "$KIT/dev/lib/breadth_extend.sh"
step_breadth() {
  bd=$BD; old=$RUN/trading/test_data/breadth; rm -rf "$bd"; mkdir -p "$bd"
  breadth_stale_names "$KIT/dev/lib/breadth_names.txt" "$MAIN" "$old" "$END" "$bd/stale.txt"
  log "BREADTH re-fetch $(wc -l < "$bd/stale.txt" | tr -d ' ') breadth names whose last bar is before $END"
  fetch_list "$bd/stale.txt" "$bd/fetch"
  breadth_prepare "$KIT/dev/lib/breadth_names.txt" "$MAIN" "$bd/data" "$old"
  dk "timeout $TOOL_TIMEOUT $B/analysis/scripts/compute_synthetic_adl/compute_synthetic_adl.exe -data-dir $(cpath "$bd/data") > $(cpath "$bd")/compute.log 2>&1" \
    || die "compute_synthetic_adl failed (see $bd/compute.log)"
  ( breadth_splice "$old" "$bd/data/breadth" "$bd/spliced" ) > "$bd/splice.log" 2>&1 \
    || { rm -rf "$bd/spliced"; die "breadth splice failed: $(tail -1 "$bd/splice.log")"; }
  while read -r l; do log "BREADTH $l"; done < "$bd/splice.log"
}

step_warehouse() {
  g=$(df -k "$FT" | awk 'NR == 2 { printf "%d", $4 / 1048576 }')
  [ "$g" -ge "$DISK_MIN_GB" ] || die "warehouse: ${g}G free under $FT, need $DISK_MIN_GB"
  cut -d' ' -f1 "$RUN/$PIT/quarantine.txt" | LC_ALL=C sort -u > "$OUT/quarantine.txt"
  universe_syms | LC_ALL=C comm -23 - "$OUT/quarantine.txt" > "$OUT/warehouse-syms.txt"
  { echo "(Pinned ("; awk '{ printf "  ((symbol %s) (sector \"\"))\n", $1 }' "$OUT/warehouse-syms.txt"; echo "))"; } > "$OUT/warehouse-universe.sexp"
  log "WAREHOUSE $(wc -l < "$OUT/warehouse-syms.txt" | tr -d ' ') names (quarantine dropped) $WH_START .. $END -> $WH"
  dk "timeout $WAREHOUSE_TIMEOUT $B/analysis/scripts/build_snapshots/build_snapshots.exe -universe-path $(cpath "$OUT/warehouse-universe.sexp") \
    -csv-data-dir $CROOT/data -output-dir $(cpath "$WH") -benchmark-symbol GSPC.INDX -start-date $WH_START -end-date $END \
    -incremental -dedupe-rename-twins -twin-basis returns -tail-exceptions $CRUN/trading/test_data/warehouse_exceptions.sexp \
    -progress-every 250 > $(cpath "$OUT")/warehouse-build.log 2>&1; echo exit=\$? >> $(cpath "$OUT")/warehouse-build.log"
  [ "$(tail -1 "$OUT/warehouse-build.log")" = exit=0 ] || die "build_snapshots failed (see $OUT/warehouse-build.log)"
  log "WAREHOUSE $(grep -c '(symbol ' "$WH/manifest.sexp") manifest entries, $(du -sh "$WH" | cut -f1)"
}

# The record's TD was the bar store + a tar of trading/test_data on top + one corpact snapshot. Here the bar store is
# data/ itself (fetched through END, dividends and splits included), linked shard by shard, with the test_data
# top-level files copied on top as the record had them (share_classes.sexp, sectors.csv, macro/, breadth/).
step_td() {
  rm -rf "$TD"; mkdir -p "$TD"
  for d in "$MAIN"/data/?; do ln -s "../../../data/$(basename "$d")" "$TD/$(basename "$d")"; done
  for f in share_classes.sexp sectors.csv macro breadth; do cp -R "$RUN/trading/test_data/$f" "$TD/" || die "td: $f"; done
  sp=$BD/spliced
  [ -s "$sp/synthetic_advn.csv" ] && [ -s "$sp/synthetic_decln.csv" ] || die "td: no spliced breadth in $sp (run the breadth step)"
  cp "$sp"/synthetic_advn.csv "$sp"/synthetic_decln.csv "$TD/breadth/"
  log "TD $TD: $(ls "$TD" | wc -l | tr -d ' ') entries; tbill series ends $(tail -1 "$TD/macro/tbill_3m_dtb3.csv" | cut -d, -f1) (forward-filled past it); synthetic A-D ends $(tail -1 "$TD/breadth/synthetic_advn.csv" | cut -d, -f1)"
}

# The store is refreshed name by name by whatever job last needed a name, so a live name can lag by weeks. A name whose
# bars stop before REFRESH_FROM is taken as gone. Works off data/, not a list: it runs before the lists exist.
REFRESH_FROM=${REFRESH_FROM:-2026-05-15}
step_refresh() {
  find "$MAIN/data" -maxdepth 4 -name data.csv | xargs -n 500 tail -n 1 -v 2> /dev/null > "$OUT/refresh-last.txt"
  awk -v f="$REFRESH_FROM" -v e="$END" '/^==> /{ n = split($2, p, "/"); s = p[n - 1]; next } /^[0-9]/ { d = substr($0, 1, 10); if (d >= f && d < e) print s }' \
    "$OUT/refresh-last.txt" | LC_ALL=C sort -u > "$OUT/refresh.txt"
  log "REFRESH $(wc -l < "$OUT/refresh.txt" | tr -d ' ') store names with a last bar in $REFRESH_FROM .. $END"
  fetch_list "$OUT/refresh.txt" "$OUT/refresh"
}

# The month-end lists are vendor-derived, so they are git-ignored; their md5s are committed (lists.md5.txt). The specs
# name them by a path inside the run tree (.sweep-output/ is ignored there, so the tree stays clean).
step_lists() {
  [ "$CELLS" = live-rule ] || return 0
  ld=$RUN/.sweep-output/forward-lists; rm -rf "$ld"; mkdir -p "$ld"; n=0
  while read -r m f; do
    [ "$(md5 -q "$LISTS/clean/$f" 2> /dev/null || md5sum "$LISTS/clean/$f" | cut -d' ' -f1)" = "$m" ] || die "LISTS $f does not match lists.md5.txt"
    cp "$LISTS/clean/$f" "$ld/"; n=$((n + 1))
  done < "$HERE/lists.md5.txt"
  log "LISTS $n month-end lists, md5 ok"
}

step_specs() { rm -rf "$OUT/specs"; FIXREPO=$RUN sh "$HERE/make_specs.sh" "$END" "$OUT/specs" | tee -a "$OUT/run.log"; }

step_build() {
  tree_check
  dk "dune build $(echo $EXES) > $(cpath "$OUT")/build.log 2>&1" || die "dune build failed (see $OUT/build.log)"
  log "BUILD OK"
}

# The run tree: a detached git worktree at FROZEN (dev/rules/sweep-hygiene.md "Pinned-worktree builds"). Created once
# per FROZEN and reused by later quarters; never the parent checkout. tree_check holds it to HEAD = FROZEN and a clean
# working tree (tracked and untracked files, ignored build output aside), and logs the HEAD the binaries come from.
step_tree() {
  if [ ! -e "$RUN/.git" ]; then
    git -C "$MAIN" rev-parse --verify -q "$FROZEN^{commit}" > /dev/null || die "FROZEN $FROZEN is not a commit in $MAIN (git fetch)"
    git -C "$MAIN" worktree add --detach "$RUN" "$FROZEN" > "$OUT/tree.log" 2>&1 || die "git worktree add $RUN failed (see $OUT/tree.log)"
    log "TREE created $RUN at $FROZEN"
  fi
  tree_check
}
tree_check() {
  [ "$(git -C "$RUN" rev-parse --show-toplevel 2>/dev/null)" = "$RUN" ] || die "TREE: $RUN is not a git worktree (sh run.sh tree)"
  h=$(git -C "$RUN" rev-parse HEAD) && f=$(git -C "$RUN" rev-parse --verify -q "$FROZEN^{commit}") || die "TREE: cannot resolve HEAD / $FROZEN"
  [ "$h" = "$f" ] || die "TREE: $RUN HEAD $(echo "$h" | cut -c1-9) is not FROZEN $FROZEN"
  [ -z "$(git -C "$RUN" status --porcelain)" ] || die "TREE: $RUN is dirty (git -C $RUN status)"
  log "TREE HEAD=$(echo "$h" | cut -c1-9) = FROZEN, clean ($RUN)"
}

run_cell() { # $1 seed
  tag=fwd-k$1; d=$OUT/cell-$tag; a=$ART
  [ -f "$a/$tag.ok" ] && { log "SKIP $tag (done)"; return 0; }
  rm -rf "$d"; mkdir -p "$d"; rm -f "$a/$tag"-* "$a/$tag".*; cp "$OUT/specs/$tag.sexp" "$d/"
  log "RUN $tag (timeout ${CELL_TIMEOUT}s)"; t0=$(date +%s)
  dk "TRADING_DATA_DIR=$(cpath "$TD") TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 SNAPSHOT_MAX_MMAP_HANDLES=16000 \
    $TRADING_GNU_TIME -f 'peak_rss_kb=%M' -o $(cpath "$a")/$tag.rss timeout $CELL_TIMEOUT $B/trading/backtest/scenarios/scenario_runner.exe \
    --dir $(cpath "$d") --fixtures-root $CRUN/trading/test_data/backtest_scenarios --snapshot-dir $(cpath "$WH") \
    --no-emit-all-eligible --progress-every 26 --parallel 1 > $(cpath "$a")/$tag.log 2>&1; echo exit=\$? >> $(cpath "$a")/$tag.log"
  root=$(hpath "$(grep 'Output root' "$a/$tag.log" | tail -1 | sed 's/.*: //')")
  for f in $KINDS; do cp "$root/$tag/$f" "$a/$tag-$f" 2>/dev/null; done
  ex=$(tail -1 "$a/$tag.log")
  [ "$ex" = exit=0 ] && [ -s "$a/$tag-actual.sexp" ] || die "$tag failed: $ex (124 = CELL_TIMEOUT; see $a/$tag.log)"
  dk "timeout $TOOL_TIMEOUT $B/trading/backtest/validation/bin/post_run_validator_cli.exe -run-dir $(cpath "$root/$tag") -data-dir $(cpath "$TD") \
    -share-classes $CRUN/trading/test_data/share_classes.sexp -out $(cpath "$a")/$tag-validator.sexp \
    > $(cpath "$a")/$tag.validator.log 2>&1; echo exit=\$? >> $(cpath "$a")/$tag.validator.log"
  case $root in */dev/backtest/scenarios-*) rm -rf "$root" ;; esac
  [ "$(tail -1 "$a/$tag.validator.log")" = exit=0 ] || die "$tag validator failed (see $a/$tag.validator.log)"
  touch "$a/$tag.ok"
  r=$(sed -n 's/.*(total_return_pct \([-0-9.eE+]*\)).*/\1/p' "$a/$tag-actual.sexp" | head -1)
  dd=$(sed -n 's/.*(max_drawdown_pct \([-0-9.eE+]*\)).*/\1/p' "$a/$tag-actual.sexp" | head -1)
  log "RESULT $tag total_return_pct ${r:-?} max_drawdown_pct ${dd:-?} $(tail -1 "$a/$tag.rss" 2>/dev/null) (wall $(( $(date +%s) - t0 ))s)"
}
step_run() { tree_check; for k in 0 1 2 3 4; do run_cell "$k"; done; }

step_monsters() {
  tree_check
  dk "timeout $TOOL_TIMEOUT $B/trading/backtest/monster_scan/bin/monster_scan.exe -snapshot-dir $(cpath "$WH") -start $ORIGIN -end $END \
    -out $(cpath "$OUT")/monsters.csv > $(cpath "$OUT")/monsters.log 2>&1" || die "monster_scan failed (see $OUT/monsters.log)"
  log "MONSTERS $(($(wc -l < "$OUT/monsters.csv") - 1)) breakouts, $(awk -F, 'NR > 1 && $9 != "nan" && $9 + 0 >= 100' "$OUT/monsters.csv" | wc -l | tr -d ' ') with fwd_run_pct >= 100 (forward runs clipped at $END)"
}

step_card() {
  tree_check
  cells=""; for k in 0 1 2 3 4; do cells="$cells --cell FWD:k$k:$(cpath "$ART")/fwd-k$k"; done
  dk "timeout $TOOL_TIMEOUT $B/trading/backtest/strategy_profile/bin/strategy_profile_bin.exe $cells --data-dir $CROOT/data \
    --monsters $(cpath "$OUT")/monsters.csv --out-dir $(cpath "$OUT")/card > $(cpath "$OUT")/card.log 2>&1" \
    || die "strategy_profile_bin failed (see $OUT/card.log)"
  log "CARD $OUT/card/card.md"
}

# When a picks record was written: its commit time, or the file's own time if it is not committed yet (as weekly.sh).
record_time() {
  _t=$(git -C "$TR" log -1 --format=%ct -- "$1" 2>/dev/null || true)
  [ -n "$_t" ] || _t=$(stat -c %Y "$1" 2>/dev/null || stat -f %m "$1")
  echo "$_t"
}

# The newest record of each week wins (weekly.sh rebuilds a week under a new build id). A count that cannot be made is
# logged and does not stop the run: the track's own numbers do not depend on it.
step_parity() {
  rm -rf "$OUT/picks"; mkdir -p "$OUT/picks"
  for f in "$TR"/dev/weekly-picks/*/????-??-??.sexp; do
    if [ -f "$f" ]; then printf '%s %s\n' "$(record_time "$f")" "$f"; fi
  done | sort -n | while read -r _ f; do cp "$f" "$OUT/picks/"; done
  if sh "$KIT/dev/weekly-picks/parity.sh" "$OUT/picks" "$ART/fwd-k0-trade_audit.sexp" "$ART/fwd-k1-trade_audit.sexp" > "$OUT/parity.txt" 2>&1
  then log "PARITY $(grep '^picks shortlist' "$OUT/parity.txt"); $(grep '^seed shortlist' "$OUT/parity.txt")"
  else log "PARITY not counted: $(tail -1 "$OUT/parity.txt")"; fi
}

# The private set, keyed by the track id (not by FROZEN: a justified FROZEN move stays in the same track). breadth/
# keeps the A-D inputs the run changed: the spliced files, the recomputed series, and the splice / compute logs.
step_collect() {
  [ -e "$TR/.git" ] || die "TR=$TR is not a git checkout of the private results repo"
  dst=$TR/dev/forward-track/$TRACK/run-$END; bd=$BD
  mkdir -p "$dst/art" "$dst/card" "$dst/specs" "$dst/breadth/spliced" "$dst/breadth/recomputed"
  cp "$ART"/fwd-k* "$dst/art/"; cp "$OUT"/card/* "$dst/card/"; cp "$OUT"/specs/*.sexp "$dst/specs/"
  for f in monsters.csv parity.txt coverage-pre.txt coverage-post.txt run.log warehouse-build.log; do [ -s "$OUT/$f" ] && cp "$OUT/$f" "$dst/"; done
  cp "$bd"/spliced/synthetic_advn.csv "$bd"/spliced/synthetic_decln.csv "$dst/breadth/spliced/" || die "collect: no spliced breadth in $bd"
  cp "$bd"/data/breadth/synthetic_advn.csv "$bd"/data/breadth/synthetic_decln.csv "$dst/breadth/recomputed/" || die "collect: no recomputed breadth in $bd"
  for f in splice.log compute.log stale.txt; do cp "$bd/$f" "$dst/breadth/" || die "collect: $bd/$f missing"; done
  gzip -f "$dst/monsters.csv" "$dst/warehouse-build.log" 2>/dev/null
  log "COLLECT -> $dst ($(du -sh "$dst" | cut -f1)); FROZEN $FROZEN; commit and push it in $TR"
}

[ $# -ge 1 ] || { sed -n '2,34p' "$0"; exit 2; }
for s in "$@"; do
  case $s in
    all) for t in tree lists specs coverage build fetch recheck breadth warehouse td run monsters card parity collect; do "step_$t"; done ;;
    tree|refresh|lists|coverage|fetch|recheck|breadth|warehouse|td|specs|build|run|monsters|card|parity|collect) "step_$s" ;;
    *) echo "run.sh: unknown step $s" >&2; exit 2 ;;
  esac
done
