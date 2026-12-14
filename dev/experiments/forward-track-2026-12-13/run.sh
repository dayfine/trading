#!/bin/sh
# run.sh -- one forward-track run: the record config from ORIGIN (2026-07-03) to END (a Friday), K = 5 tie seeds,
# on bars fetched through END. Plan: dev/plans/forward-track-2026-12-13.md §1. README "Steps" for each step.
#
# usage: END=YYYY-MM-DD sh run.sh <step> [<step> ...]     steps, in order:
#   coverage   last bar date of every universe name (the schedule's lists + the warehouse extras) -> coverage-pre.txt
#   fetch      re-fetch every name whose last bar is before END (EODHD; key from $EODHD_API_KEY, never printed)
#   recheck    coverage again -> coverage-post.txt
#   breadth    synthetic A-D through END on breadth-names.txt (overlap-gated), spliced onto the committed rows
#   warehouse  build_snapshots over the names minus pit-v13/quarantine.txt, 1998-01-01 .. END
#   td         the TRADING_DATA_DIR: data/ shards (symlinks) + the test_data top-level files the record's TD carried,
#              with breadth/synthetic_*.csv replaced by the spliced files of the breadth step
#   specs      make_specs.sh END
#   build      dune build of the six executables in this checkout
#   run        the five cells, one at a time, + post_run_validator per cell
#   monsters   monster_scan breakouts ORIGIN .. END over the warehouse (the card's aspect G list)
#   card       strategy_profile_bin over the five cells (tickers in: private only)
#   collect    copy the private set to $TR/dev/forward-track/record-<sha>/run-END/ (commit + push there by hand)
#   all        specs coverage build fetch recheck breadth warehouse td run monsters card collect
#
# Runs on the host; dune and the executables run in the dev container ($CTR) through docker exec. This checkout must
# sit under $MAIN (the container mounts $MAIN at $CROOT): the main checkout or a worktree under .claude/worktrees.
# The code must be the frozen SHA's (FROZEN below): the run step refuses a tree whose trading/ differs from it.
set -u

END=${END:?set END=YYYY-MM-DD (the last Friday with bars)}
ORIGIN=${ORIGIN:-2026-07-03}
FROZEN=${FROZEN:-484ae7c99}                 # README "Frozen"; a promotion starts a new track with a new SHA
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../../.." && pwd)
MAIN=${MAIN:-${REPO%%/.claude/worktrees/*}}
CTR=${CTR:-trading-1-dev}
CROOT=${CROOT:-/workspaces/trading-1}
TR=${TR:-$MAIN/../trading-results}
FT=$MAIN/.sweep-output/forward-track       # git-ignored; shared by runs (fetch logs, warehouses, TDs)
OUT=$FT/run-$END
WH=$FT/warehouse-$END
TD=$FT/td-$END
ART=$OUT/art
PIT=trading/test_data/backtest_scenarios/pit-v13
WH_START=1998-01-01                         # the PIT builder's start: resistance looks back 520 weeks
FETCH_BUCKETS=3                             # parallel fetchers; ten draw EODHD 429s on a ~1,800-name fetch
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
CTREE=$(cpath "$REPO")
dk() { docker exec -w "$CTREE/trading" "$CTR" bash -c "eval \$(opam env) 2>/dev/null; $1"; }

case "$REPO" in "$MAIN"|"$MAIN"/*) ;; *) echo "run.sh: $REPO is not under MAIN=$MAIN" >&2; exit 2 ;; esac
mkdir -p "$OUT" "$ART"

# The universe names: every list the specs' schedule names, plus the warehouse extras.
list_paths() { sed -n 's/^  ([0-9-]* "\(.*\)")$/\1/p' "$OUT/specs/fwd-k0.sexp"; }
universe_syms() {
  [ -s "$OUT/specs/fwd-k0.sexp" ] || sh "$HERE/make_specs.sh" "$END" "$OUT/specs" > /dev/null || exit 1
  { for l in $(list_paths); do sed -n 's/.*(symbol \([^)]*\)).*/\1/p' "$REPO/trading/test_data/backtest_scenarios/$l"; done
    cat "$REPO/$PIT/warehouse-extras.txt"; } | LC_ALL=C sort -u
}
coverage() { # $1 out file: "SYM last-date first-date" or "SYM MISSING"
  universe_syms | while read -r s; do
    f=$(printf %s "$s" | cut -c1); l=$(printf %s "$s" | rev | cut -c1); p=$MAIN/data/$f/$l/$s/data.csv
    if [ -s "$p" ]; then echo "$s $(tail -1 "$p" | cut -d, -f1) $(sed -n 2p "$p" | cut -d, -f1)"; else echo "$s MISSING"; fi
  done > "$1"
  n=$(wc -l < "$1" | tr -d ' '); m=$(grep -c MISSING "$1"); c=$(awk -v e="$END" '$2 == e' "$1" | wc -l | tr -d ' ')
  w=$(awk -v o="$ORIGIN" -v e="$END" '$2 != "MISSING" && $2 >= o && $2 < e' "$1" | wc -l | tr -d ' ')
  p=$(awk -v o="$ORIGIN" '$2 != "MISSING" && $2 < o' "$1" | wc -l | tr -d ' ')
  log "COVERAGE $(basename "$1"): $n names, $c through $END, $w end inside the window, $p end before $ORIGIN, $m missing"
}

step_coverage() { coverage "$OUT/coverage-pre.txt"; }
step_recheck() { coverage "$OUT/coverage-post.txt"; }

# fetch_list <names file> <work dir>: re-fetch the names (full history), in shard-disjoint buckets (#3645), then once
# more for the names that failed (EODHD answers 429 to ten parallel fetchers; three buckets stay under the limit).
fetch_list() {
  [ -n "${EODHD_API_KEY:-}" ] || die "EODHD_API_KEY is not set"
  fd=$2; rm -rf "$fd"; mkdir -p "$fd/logs" "$fd/retry/logs"
  [ -s "$1" ] || return 0
  . "$MAIN/dev/weekly-picks/weekly_lib.sh"
  bucket_shards "$1" "$fd/batch" "$FETCH_BUCKETS" 2> /dev/null; fetch_buckets "$fd"
  grep -h -B1 'ERROR: {' "$fd"/logs/*.log | sed -n 's/^Fetching \(.*\) \.\.\.$/\1/p' | LC_ALL=C sort -u > "$fd/retry.txt"
  [ -s "$fd/retry.txt" ] || return 0
  log "FETCH retry $(wc -l < "$fd/retry.txt" | tr -d ' ') failed names"
  bucket_shards "$fd/retry.txt" "$fd/retry/batch" "$FETCH_BUCKETS" 2> /dev/null; fetch_buckets "$fd/retry"
}
fetch_buckets() { # $1 a dir of batch_NN.txt
  docker exec -e EODHD_API_KEY -w "$CROOT" "$CTR" sh dev/weekly-picks/fetch_buckets.sh \
    "$CTREE/trading/$B/analysis/scripts/fetch_symbols/fetch_symbols.exe" "$CROOT/data" "$(cpath "$1")" "$(cpath "$1")/logs" \
    > "$1/run.log" 2>&1 || die "fetch_buckets failed (see $1/run.log)"
  log "FETCH $(cat "$1/run.log")"
}

step_fetch() {
  [ -s "$OUT/coverage-pre.txt" ] || step_coverage
  awk -v e="$END" '$2 == "MISSING" || $2 < e { print $1 }' "$OUT/coverage-pre.txt" > "$OUT/fetch-stale.txt"
  log "FETCH $(wc -l < "$OUT/fetch-stale.txt" | tr -d ' ') names (missing or last bar before $END)"
  fetch_list "$OUT/fetch-stale.txt" "$OUT/fetch"
}

# Breadth (A-D). Ad_bars reads <TRADING_DATA_DIR>/breadth: NYSE counts to 2020-02-14, then synthetic_{advn,decln}.csv,
# which data/ and test_data hold only through 2026-06-22. Every run extends them through END on the SAME names the
# committed rows were computed on (breadth-names.txt, README "Breadth names"), so the series stays on one scale:
# compute_synthetic_adl runs in a scratch data dir whose sectors.csv holds only those names (the tool writes beside its
# input, never data/breadth/). The committed rows stay byte for byte; only rows after their last date are added. Before
# splicing, the recomputed rows of the committed rows' last calendar year must match them (overlap gate below), else the
# step stops. The set's names whose last bar falls between that date and END are re-fetched first.
BREADTH_MIN_IDENTICAL_PCT=90   # overlap gate: share of days whose counts are identical, per series
BREADTH_MAX_DIFF=2             # overlap gate: largest |recomputed - committed| on any day
step_breadth() {
  bd=$FT/breadth-$END; sd=$bd/data; rm -rf "$bd"; mkdir -p "$sd/breadth" "$bd/spliced"
  old=$REPO/trading/test_data/breadth; last=$(tail -1 "$old/synthetic_advn.csv" | cut -d, -f1)
  lastiso=$(echo "$last" | sed 's/\(....\)\(..\)\(..\)/\1-\2-\3/'); from=$(echo "$last" | cut -c1-4)0101
  { echo "symbol,sector"; awk -F, 'NR == FNR { k[$1]; next } FNR > 1 && ($1 in k)' "$HERE/breadth-names.txt" "$MAIN/data/sectors.csv"; } > "$sd/sectors.csv"
  tail -n +2 "$sd/sectors.csv" | cut -d, -f1 | while read -r s; do
    f=$(printf %s "$s" | cut -c1); l=$(printf %s "$s" | rev | cut -c1); p=$MAIN/data/$f/$l/$s/data.csv
    [ -s "$p" ] && echo "$s $(tail -1 "$p" | cut -d, -f1)"; done > "$bd/names-coverage.txt"
  awk -v a="$lastiso" -v e="$END" '$2 >= a && $2 < e { print $1 }' "$bd/names-coverage.txt" > "$bd/stale.txt"
  log "BREADTH $(($(wc -l < "$sd/sectors.csv") - 1)) of $(wc -l < "$HERE/breadth-names.txt" | tr -d ' ') breadth names in sectors.csv; re-fetch $(wc -l < "$bd/stale.txt" | tr -d ' ') whose last bar is in [$lastiso, $END)"
  fetch_list "$bd/stale.txt" "$bd/fetch"
  for d in "$MAIN"/data/?; do ln -s "../../../../data/$(basename "$d")" "$sd/$(basename "$d")"; done
  cp "$old/nyse_advn.csv" "$old/nyse_decln.csv" "$sd/breadth/"
  dk "$B/analysis/scripts/compute_synthetic_adl/compute_synthetic_adl.exe -data-dir $(cpath "$sd") > $(cpath "$bd")/compute.log 2>&1" \
    || die "compute_synthetic_adl failed (see $bd/compute.log)"
  for k in advn decln; do
    ov=$(overlap "$old/synthetic_$k.csv" "$sd/breadth/synthetic_$k.csv" "$from")
    log "BREADTH $k overlap: $ov"
    echo "$ov" | awk -v p="$BREADTH_MIN_IDENTICAL_PCT" -v m="$BREADTH_MAX_DIFF" '{ exit !($1 > 0 && $5 * 100 >= p * $1 && $9 <= m) }' \
      || die "breadth $k overlap is not close (gate: >= $BREADTH_MIN_IDENTICAL_PCT % identical, max |diff| <= $BREADTH_MAX_DIFF); not splicing"
    { cat "$old/synthetic_$k.csv"; awk -F, -v l="$last" '$1 > l' "$sd/breadth/synthetic_$k.csv"; } > "$bd/spliced/synthetic_$k.csv"
    log "BREADTH $k: $last + $(awk -F, -v l="$last" '$1 > l' "$sd/breadth/synthetic_$k.csv" | wc -l | tr -d ' ') new rows to $(tail -1 "$bd/spliced/synthetic_$k.csv" | cut -d, -f1)"
  done
}
overlap() { # $1 committed, $2 recomputed, $3 from (YYYYMMDD) -> "<days> days from <from>: <n> identical, max |diff| <m>"
  awk -F', *' -v f="$3" 'NR == FNR { o[$1] = $2; next } ($1 in o) && $1 >= f { n++; d = $2 - o[$1]; if (d < 0) d = -d
    if (d == 0) s++; if (d > m) m = d }
    END { printf "%d days from %s: %d identical, max |diff| %d\n", n, f, s, m }' "$1" "$2"
}

step_warehouse() {
  cut -d' ' -f1 "$REPO/$PIT/quarantine.txt" | LC_ALL=C sort -u > "$OUT/quarantine.txt"
  universe_syms | LC_ALL=C comm -23 - "$OUT/quarantine.txt" > "$OUT/warehouse-syms.txt"
  { echo "(Pinned ("; awk '{ printf "  ((symbol %s) (sector \"\"))\n", $1 }' "$OUT/warehouse-syms.txt"; echo "))"; } > "$OUT/warehouse-universe.sexp"
  log "WAREHOUSE $(wc -l < "$OUT/warehouse-syms.txt" | tr -d ' ') names (quarantine dropped) $WH_START .. $END -> $WH"
  dk "$B/analysis/scripts/build_snapshots/build_snapshots.exe -universe-path $(cpath "$OUT/warehouse-universe.sexp") \
    -csv-data-dir $CROOT/data -output-dir $(cpath "$WH") -benchmark-symbol GSPC.INDX -start-date $WH_START -end-date $END \
    -incremental -dedupe-rename-twins -twin-basis returns -tail-exceptions $CTREE/trading/test_data/warehouse_exceptions.sexp \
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
  for f in share_classes.sexp sectors.csv macro breadth; do cp -R "$REPO/trading/test_data/$f" "$TD/" || die "td: $f"; done
  sp=$FT/breadth-$END/spliced
  [ -s "$sp/synthetic_advn.csv" ] && [ -s "$sp/synthetic_decln.csv" ] || die "td: no spliced breadth in $sp (run the breadth step)"
  cp "$sp"/synthetic_advn.csv "$sp"/synthetic_decln.csv "$TD/breadth/"
  log "TD $TD: $(ls "$TD" | wc -l | tr -d ' ') entries; tbill series ends $(tail -1 "$TD/macro/tbill_3m_dtb3.csv" | cut -d, -f1) (forward-filled past it); synthetic A-D ends $(tail -1 "$TD/breadth/synthetic_advn.csv" | cut -d, -f1)"
}

step_specs() { rm -rf "$OUT/specs"; sh "$HERE/make_specs.sh" "$END" "$OUT/specs" | tee -a "$OUT/run.log"; }

step_build() {
  dk "dune build $(echo $EXES) > $(cpath "$OUT")/build.log 2>&1" || die "dune build failed (see $OUT/build.log)"
  log "BUILD OK"
}

tree_check() {
  # A jj workspace has no .git of its own (git would answer for the main checkout), so ask jj first.
  if [ "$(jj -R "$REPO" root 2>/dev/null)" = "$REPO" ]; then
    n=$(jj -R "$REPO" diff --from "$FROZEN" --to @ --name-only trading | wc -l | tr -d ' ')
    [ "$n" = 0 ] || die "trading/ differs from the frozen $FROZEN in $n files"
    log "TREE jj @=$(jj -R "$REPO" log -r @ --no-graph -T 'commit_id.short(9)'), trading/ = $FROZEN's"
  elif [ "$(git -C "$REPO" rev-parse --show-toplevel 2>/dev/null)" = "$REPO" ]; then
    git -C "$REPO" diff --quiet "$FROZEN" HEAD -- trading || die "trading/ differs from the frozen $FROZEN"
    log "TREE HEAD=$(git -C "$REPO" rev-parse --short=9 HEAD), trading/ = $FROZEN's"
  else die "TREE: $REPO is neither a jj workspace root nor a git top level"; fi
}

run_cell() { # $1 seed
  tag=fwd-k$1; d=$OUT/cell-$tag; a=$ART
  [ -f "$a/$tag.ok" ] && { log "SKIP $tag (done)"; return 0; }
  rm -rf "$d"; mkdir -p "$d"; rm -f "$a/$tag"-* "$a/$tag".*; cp "$OUT/specs/$tag.sexp" "$d/"
  log "RUN $tag"; t0=$(date +%s)
  dk "TRADING_DATA_DIR=$(cpath "$TD") TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 SNAPSHOT_MAX_MMAP_HANDLES=16000 \
    /usr/bin/time -f 'peak_rss_kb=%M' -o $(cpath "$a")/$tag.rss $B/trading/backtest/scenarios/scenario_runner.exe \
    --dir $(cpath "$d") --fixtures-root $CTREE/trading/test_data/backtest_scenarios --snapshot-dir $(cpath "$WH") \
    --no-emit-all-eligible --progress-every 26 --parallel 1 > $(cpath "$a")/$tag.log 2>&1; echo exit=\$? >> $(cpath "$a")/$tag.log"
  root=$(hpath "$(grep 'Output root' "$a/$tag.log" | tail -1 | sed 's/.*: //')")
  for f in $KINDS; do cp "$root/$tag/$f" "$a/$tag-$f" 2>/dev/null; done
  [ "$(tail -1 "$a/$tag.log")" = exit=0 ] && [ -s "$a/$tag-actual.sexp" ] || die "$tag failed (see $a/$tag.log)"
  dk "$B/trading/backtest/validation/bin/post_run_validator_cli.exe -run-dir $(cpath "$root/$tag") -data-dir $(cpath "$TD") \
    -share-classes $CTREE/trading/test_data/share_classes.sexp -out $(cpath "$a")/$tag-validator.sexp \
    > $(cpath "$a")/$tag.validator.log 2>&1; echo exit=\$? >> $(cpath "$a")/$tag.validator.log"
  case $root in */dev/backtest/scenarios-*) rm -rf "$root" ;; esac
  touch "$a/$tag.ok"
  r=$(sed -n 's/.*(total_return_pct \([-0-9.eE+]*\)).*/\1/p' "$a/$tag-actual.sexp" | head -1)
  dd=$(sed -n 's/.*(max_drawdown_pct \([-0-9.eE+]*\)).*/\1/p' "$a/$tag-actual.sexp" | head -1)
  log "RESULT $tag total_return_pct ${r:-?} max_drawdown_pct ${dd:-?} $(tail -1 "$a/$tag.rss" 2>/dev/null) (wall $(( $(date +%s) - t0 ))s)"
}
step_run() { tree_check; for k in 0 1 2 3 4; do run_cell "$k"; done; }

step_monsters() {
  dk "$B/trading/backtest/monster_scan/bin/monster_scan.exe -snapshot-dir $(cpath "$WH") -start $ORIGIN -end $END \
    -out $(cpath "$OUT")/monsters.csv > $(cpath "$OUT")/monsters.log 2>&1" || die "monster_scan failed (see $OUT/monsters.log)"
  log "MONSTERS $(($(wc -l < "$OUT/monsters.csv") - 1)) breakouts, $(awk -F, 'NR > 1 && $9 != "nan" && $9 + 0 >= 100' "$OUT/monsters.csv" | wc -l | tr -d ' ') with fwd_run_pct >= 100 (forward runs clipped at $END)"
}

step_card() {
  cells=""; for k in 0 1 2 3 4; do cells="$cells --cell FWD:k$k:$(cpath "$ART")/fwd-k$k"; done
  dk "$B/trading/backtest/strategy_profile/bin/strategy_profile_bin.exe $cells --data-dir $CROOT/data \
    --monsters $(cpath "$OUT")/monsters.csv --out-dir $(cpath "$OUT")/card > $(cpath "$OUT")/card.log 2>&1" \
    || die "strategy_profile_bin failed (see $OUT/card.log)"
  log "CARD $OUT/card/card.md"
}

step_collect() {
  [ -e "$TR/.git" ] || die "TR=$TR is not a git checkout of the private results repo"
  sha=$(echo "$FROZEN" | cut -c1-9); dst=$TR/dev/forward-track/record-$sha/run-$END
  mkdir -p "$dst/art" "$dst/card" "$dst/specs"
  cp "$ART"/fwd-k* "$dst/art/"; cp "$OUT"/card/* "$dst/card/"; cp "$OUT"/specs/*.sexp "$dst/specs/"
  for f in monsters.csv coverage-pre.txt coverage-post.txt run.log warehouse-build.log; do [ -s "$OUT/$f" ] && cp "$OUT/$f" "$dst/"; done
  gzip -f "$dst/monsters.csv" "$dst/warehouse-build.log" 2>/dev/null
  log "COLLECT -> $dst ($(du -sh "$dst" | cut -f1)); commit and push it in $TR"
}

[ $# -ge 1 ] || { sed -n '2,25p' "$0"; exit 2; }
for s in "$@"; do
  case $s in
    all) for t in specs coverage build fetch recheck breadth warehouse td run monsters card collect; do "step_$t"; done ;;
    coverage|fetch|recheck|breadth|warehouse|td|specs|build|run|monsters|card|collect) "step_$s" ;;
    *) echo "run.sh: unknown step $s" >&2; exit 2 ;;
  esac
done
