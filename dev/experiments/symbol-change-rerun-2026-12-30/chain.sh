#!/bin/sh
# symbol-change-rerun-2026-12-30: the baseline again, on month-end lists that name a company by the symbol it carries
# after a change (#3957), five seeds over 26 years. Five Claude cloud sessions (docs/howtos/claude_cloud_sessions.md),
# one per seed K = 0..4, each running two cells:
#
#   scr-VOL-kK  scr-REN-kK plus true_dollar_volume true. The baseline candidate.
#   scr-REN-kK  ../live-rule-rerun-2026-12-28/specs/lrr-LR-kK.sexp with a new name and description; the lists it names
#               have the same file names and the renamed symbols. It separates the effect of the lists from the volume line's.
#
# Pre-registration: PREREG.md beside this file; run notes: README.md. NOT run by its author.
#
# Derived from ../live-rule-rerun-2026-12-28/chain.sh (README "What differs"). The published lrr-LR-kK cell of
# trading-results is the comparison (V6, LIVE).
#
# One data stage: warehouse live-rule-13161, corpact-2026-12-27, bars data-20261227, lists live-rule-lists-2026-12-30.
#
# Runs on the session host (POSIX sh) from the session's checkout at SC_SHA (the main commit at launch, which contains
# this kit). Every OCaml step runs in $IMG (default ghcr.io/dayfine/trading-ci:latest) with the checkout mounted at /w.
# Launch (a session's background task is killed at 2 h, so detach):
#   SC_SHA=<sha> setsid nohup sh dev/experiments/symbol-change-rerun-2026-12-30/chain.sh run K \
#     >> .sweep-output/live-rule-ab/run.out 2>&1 < /dev/null &
#
# Subcommands:
#   sh chain.sh dry-run [K]     print the cells of seed K (all five without K) after the tool, list and spec checks. No
#                               guards, container or network. Needs the lists under .sweep-output/live-rule-ab/lists.
#   sh chain.sh run K           lock -> image pull (first launch) -> guards -> tool checks -> build -> IMAGE_PIN -> stage
#                               -> list, spec and volume-file checks -> both preflights + LISTWIRED -> the VOL cell ->
#                               extracts, LISTWIRED, V6COUNT, MACROSERIES -> V6 and LIVE per pair -> review-pack inputs
#                               -> collect -> private push -> the same for REN, up to collect
#   sh chain.sh check K         tool, list and spec checks of seed K (needs the lists, as dry-run)
#   sh chain.sh tools           the tool checks alone; sh chain.sh flags = the build guard's code lines alone
#   sh chain.sh livelists       the md5, twin and renamed-symbol checks of the lists
#   sh chain.sh stage K | collect K | publish K    as in the model; publish pushes results/symbol-change-rerun-kK
#   sh chain.sh pack            the review pack over VOL k0..k4 from TR (dispatcher, after the publishes)
#   sh chain.sh card            the profile card, both arms against the published baseline (dispatcher, after the publishes)
#   sh chain.sh entries | nss | cascade AUDIT            extracts of one trade_audit.sexp
#   sh chain.sh listwired SPEC ENTRIES                   placed longs that are not on their governing list
#
# Resume: finished cells, preflights, extracts and V6 logs are skipped. A relaunch is pinned to the first launch's HEAD
# and to the image of the first successful build.
#
# Cell guard: CELL_TIMEOUT 28,000 s and CELL_GB 8. The published cells (12,208 names) took 2.2-2.6 h each. The two cells
# run one after the other.
# R2 credentials (R2_*) come from the environment and are never printed (dev/scripts/r2_bars.sh header).
set -u

CMD=${1:-}; [ $# -gt 0 ] && shift
REPO=${REPO:-$(cd "$(dirname "$0")/../../.." && pwd)}   # the checkout this script sits in
EXP=dev/experiments/symbol-change-rerun-2026-12-30
OLD=dev/experiments/live-rule-rerun-2026-12-28          # the source specs and the published baseline cells
TWINS=dev/experiments/live-rule-universe-2026-12-27/twin-pairs.txt
BRANCH=main                                            # SC_SHA must be on it
PIT=trading/test_data/backtest_scenarios/pit-v13
# The schedule's union and the names loaded (union + warehouse-extras.txt); every loadable name has bars.
UNION_N=12188; LOADED_N=12203
LISTS=$REPO/.sweep-output/live-rule-ab/lists   # fixed: the specs name it. Private lists, pulled from R2
LREL=../../../.sweep-output/live-rule-ab/lists
LISTS_NAME=live-rule-lists-2026-12-30; LISTS_N=318
HOLD_LINE='((liquidity_config ((min_hold_dollar_adv 50000.0))))'   # REN's last override
VOL_LINE='((liquidity_config ((true_dollar_volume true))))'         # VOL's one line more
# The section-G reference list: monster_scan breakouts on v13pit-12710 (trading-results 7eeca6e, README beside it).
MONSTERS_GZ=dev/experiments/scoring-axes-2026-12-07/profile-card/capture/breakouts-v13pit-12710.csv.gz
MONSTERS_MD5=334a60d874c38a1a83e7deb23b82a077
PACK_GZ_MAX_MB=95                               # a gzipped file above this is not kept (GitHub's 100 MB limit)
LONG_LINES=1000                                 # a public file at or above this many lines goes private + manifest
OUT=${OUT:-$REPO/.sweep-output/live-rule-ab}   # LISTS sits under it
TR=${TR:-$REPO/../trading-results}                    # the session's checkout of dayfine/trading-results
IMG=${IMG:-ghcr.io/dayfine/trading-ci:latest}
PULL=${PULL:-1}             # 1: a first launch (no IMAGE_PIN yet) pulls $IMG; 0: use the local image as is
RUNNER=${RUNNER:-run}       # run: docker run $IMG, checkout at /w (cloud). exec: docker exec into $CTR (local)
CTR=${CTR:-trading-1-dev}
if [ "$RUNNER" = exec ]; then CROOT=${CROOT:-/workspaces/trading-1}; else CROOT=/w; fi
ART=$OUT/art; WORK=$OUT/work; LOG=$OUT/chain.log
CELL_TIMEOUT=${CELL_TIMEOUT:-28000}
CELL_GB=8; MEM_RESERVE_GB=3
DISK_MIN_GB=${DISK_MIN_GB:-8}
# The commits the cells rest on: the bar store and snapshot fixes (#3510, #3547), the live-size lines (#3695, #3697), card
# section G (#3814), the momentum_period 40 default (#3874), the true-dollar list builder (#3910), the index
# previous-stage default (#3917) and the rename rule of the lists (#3969).
NEED="20824663d 8ee1ed797 e8e047ff9 c649c6dbf 091d7d215 80cb50863 197493956 e2778c7cf 356342d7c"
# macro_trend.sexp reads the index and breadth files, not the lists or the seed. With index_prior_stage_from_bars on it was
# MACRO_ON in all five index-prior-stage IP cells and all five half-ticket cells; off, MACRO_OFF in every cell of
# index-prior-stage REF and of the live-rule-universe kit.
WH_MANIFEST_MD5=ad9dd0d85d0354ff08da66ef183964e3  # live-rule-13161: the old run's warehouse plus AACH, ELGXQ and HILI
MACRO_ON=9ded2c4fce8fe10ad5488bc0c47e8953
MACRO_OFF=a0bd3c37cf1d4cae93d5f0edfc95e2c9
SEEDS="0 1 2 3 4"; ARMS="VOL REN"   # VOL, the baseline candidate, first
KINDS="actual.sexp trades.csv splits.csv params.sexp summary.sexp trade_audit.sexp open_positions.csv force_liquidations.sexp equity_curve.csv macro_trend.sexp final_prices.csv"

# The one data stage. Sets the names, the expected counts and the directories of stage $1.
use_stage() {
  case $1 in
    v13) WH_NAME=live-rule-13161; CA_NAME=corpact-2026-12-27; BARS_NAME=data-20261227; EXPECT_WH=13161; EXPECT_DIV=
         MMAP_HANDLES=16000; DISK_STAGE_GB=${DISK_STAGE_GB_V13:-17} ;;
    *) echo "unknown stage '$1' (v13)" >&2; exit 2 ;;
  esac
  SD=$OUT/$1; WH=$SD/warehouse; CA=$SD/corpact; BARS=$SD/bars; TD=$SD/td-full; STAGE=$1
}

DRY=0; [ "$CMD" = dry-run ] && DRY=1
case "$CMD" in run|stage|collect|publish|pack|card) mkdir -p "$OUT" "$ART" "$WORK" "$OUT/tmp"; export TMPDIR=$OUT/tmp ;; esac
log() { if [ "$DRY" = 1 ] || [ ! -d "$OUT" ]; then echo "$*"; else echo "[$(date -u '+%m-%d %H:%M:%S')Z] $*" | tee -a "$LOG"; fi; }
die() { log "ABORT: $*"; exit 1; }
cpath() { echo "$1" | sed "s#^$REPO#$CROOT#"; }       # host path -> container path
hpath() { echo "$1" | sed "s#^$CROOT#$REPO#"; }       # container path -> host path
dk() {
  if [ "$RUNNER" = exec ]; then docker exec -w "$CROOT/trading" "$CTR" bash -c "eval \$(opam env) 2>/dev/null && $1"
  else docker run --rm --user 0 -e HOME=/home/opam -v "$REPO:/w" -w /w/trading "$IMG" bash -c "eval \$(opam env) 2>/dev/null && $1"; fi
}
disk_ok() { g=$(df -BG --output=avail "$REPO" 2>/dev/null | tail -1 | tr -dc 0-9)
  [ -n "$g" ] || { log "disk free unknown (no GNU df)"; return 0; }; log "disk free ${g}G"; [ "$g" -ge "${1:-$DISK_MIN_GB}" ]; }
seed_ok() { case "${1:-}" in 0|1|2|3|4) return 0 ;; *) return 1 ;; esac; }
md5_of() { { md5sum "$1" 2>/dev/null || md5 -q "$1" 2>/dev/null; } | cut -c1-32; }
logged() { grep -q "$1" "$LOG" 2>/dev/null; }
mem_gb() { awk '/^MemTotal/ { printf "%d", $2 / 1048576 }' /proc/meminfo 2>/dev/null; }
par_n() { m=$(mem_gb); p=$(( (${m:-0} - MEM_RESERVE_GB) / CELL_GB )); [ "$p" -ge 1 ] || p=1; echo "${PAR:-$p}"; }
G() { gd=$1; shift   # git in a checkout, with a fallback identity for a session that has none
  if git -C "$gd" config user.email > /dev/null; then git -C "$gd" "$@"
  else git -c user.name=symbol-change-rerun-chain -c user.email=noreply@anthropic.com -C "$gd" "$@"; fi; }
spec_of() { echo "$REPO/$EXP/specs/scr-$1-k$2.sexp"; }   # $1 arm, $2 seed: this kit's file
src_of() { echo "$REPO/$OLD/specs/lrr-LR-k$1.sexp"; }    # $1 seed: the source, the published baseline's spec
old_of() { echo "$TR/$OLD/results/k$1/lrr-LR-k$1-s0"; }  # $1 seed: the published baseline cell's files (prefix)
img_id() { docker image inspect -f '{{.Id}}' "$IMG" 2>/dev/null | cut -c1-19; }
pinned_id() { sed -n 's/.*\] IMAGE_PIN .* \(sha256:[0-9a-f]*\)$/\1/p' "$LOG" 2>/dev/null | head -1; }
# Price-bearing files to trading-results only; mark-free ones also to the public half (long ones: manifest).
classify() {
  case $1 in
    *-trade_audit.sexp) echo skip ;;   # raw, large; kept only gzipped below
    *-trade_audit.sexp.gz|*-trade_audit_report.md|*-trade_audit_report.html|*.packprep.log) echo private ;;
    *-actual.sexp|*-summary.sexp|*-params.sexp|*-macro_trend.sexp|*-entries.tsv|*-nss.tsv|*-cascade.tsv|*-absent.txt|*.rss|*.validator.log|*.v6diff-*.log|*-trades.md5.txt|*-listwired.tsv) echo public ;;
    *) echo private ;;   # trades, equity curve, open positions, splits, liquidations, validator reports, cell log
  esac
}

# ------------------------------------------------------------------------------------------------------------ image
# As in the model: a first launch (no IMAGE_PIN in chain.log) pulls $IMG; the pin is written after the first successful
# build; after it, a relaunch must run the pinned Id whatever IMG is called.
pull_image() {
  [ -z "$(pinned_id)" ] || { log "IMAGE pinned at $(pinned_id); no pull"; return 0; }
  case "$PULL:$IMG" in
    1:*/*) log "PULL image $IMG"; docker pull -q "$IMG" > /dev/null 2>&1 || die "docker pull $IMG failed" ;;
    *) log "no pull: using the local $IMG (PULL=$PULL; a name without a registry path is a local image)" ;;
  esac
}
pin_image() {
  [ -n "$(pinned_id)" ] && return 0
  log "IMAGE_PIN $IMG $(docker image inspect -f '{{index .RepoDigests 0}}' "$IMG" 2>/dev/null || echo no-digest) $(img_id)"
}

# ------------------------------------------------------------------------------------------------------------ guards
# The build guard: the code lines this kit's reading rests on (PREREG "What is run") are still
# there. It greps those lines; it does not test the behaviour.
flag_guards() {
  g() { git grep -q -F "$1" HEAD -- "$2" || die "HEAD lacks '$1' in $2 ($3)"; }
  sl=trading/trading/weinstein/strategy/lib; an=trading/analysis/weinstein
  g 'if Date.( <= ) e.date d then Some e else acc' trading/trading/backtest/scenarios/universe_schedule.ml 'an entry governs from its date to the next'
  g 'match membership_at with None -> true | Some m -> m ticker as_of' $an/screener/lib/screener.ml 'the schedule gates screening candidates'
  g 'index_prior_stage_from_bars = true;' $sl/weinstein_strategy_config.ml 'the default (#3917)'
  g 'momentum_period = 40;' $an/macro/lib/macro_types.ml 'the default (#3874)'
  g 'max_sector_exposure_pct = None;' trading/trading/weinstein/portfolio_risk/lib/portfolio_risk.ml 'no sector cap acts as in the old cells'
  g 'Weinstein_strategy.load_ad_bars ~config ~data_dir' trading/trading/backtest/lib/runner.ml 'breadth comes from the data dir, not the lists'
  g 'Option.some_if config.liquidity_config.true_dollar_volume' trading/trading/backtest/lib/panel_corporate_actions.ml 'VOL arms the split divisor (#3136)'
  g 'let apply_overrides' trading/trading/backtest/lib/overlay_validator.ml 'the deep merge'
  g 'monsters =' trading/trading/backtest/strategy_profile/bin/strategy_profile_bin.ml 'card section G (#3814)'
}
# Every exe the chain runs has its source in the checkout, and every script and data file it names exists. The last two
# kits each carried a stale path that surfaced only after the cells had run.
tool_checks() {
  me=$REPO/$EXP/chain.sh; nt=0
  for x in $(grep -o '_build/default/[A-Za-z0-9_/]*\.exe' "$me" | sed 's#^_build/default/##' | sort -u) \
           $(grep -o 'dune build [^>"]*' "$me" | tr ' ' '\n' | grep '\.exe$' | sort -u); do
    [ -f "$REPO/trading/${x%.exe}.ml" ] || die "TOOLS: $x has no source trading/${x%.exe}.ml"; nt=$((nt + 1)); done
  [ "$nt" -ge 8 ] || die "TOOLS: only $nt exe references found in chain.sh (the pattern no longer matches)"
  for f in dev/scripts/r2_bars.sh dev/scripts/review_pack.sh dev/scripts/review_pack_render.sh "$PIT/warehouse-extras.txt" \
           trading/test_data/share_classes.sexp "$EXP/lists.md5.txt" "$TWINS" "$EXP/specs.md5.txt"; do
    [ -s "$REPO/$f" ] || die "TOOLS: missing $f"; done
  log "TOOLS OK: $nt exe references resolve to sources; 8 scripts and data files present"
}
# The comparison cell is in the trading-results checkout, and its trades are the published ones (md5 in this repo).
old_checks() { # $1 seed
  op=$(old_of "$1"); for f in trades.csv entries.tsv validator.sexp.sexp; do
    [ -s "$op-$f" ] || die "old cell: missing $op-$f (TR=$TR must be a dayfine/trading-results checkout)"; done
  want=$(cut -c1-32 "$REPO/$OLD/results/k$1/lrr-LR-k$1-s0-trades.md5.txt")
  [ "$(md5_of "$op-trades.csv")" = "$want" ] || die "old cell: $op-trades.csv does not match $OLD/results/k$1"
  log "OLD CELL OK k$1: lrr-LR-k$1-s0 trades.csv md5 $want"
}
guards() { # $1 seed
  cd "$REPO" || exit 1
  [ "$(git rev-parse --is-shallow-repository)" = true ] && git fetch -q --unshallow origin "$BRANCH"
  git fetch -q origin "$BRANCH:refs/remotes/origin/$BRANCH" || die "git fetch origin $BRANCH failed"
  [ -n "${SC_SHA:-}" ] || die "SC_SHA unset (the launch brief names the one SHA all five sessions run)"
  sc=$(git rev-parse --verify -q "$SC_SHA^{commit}") || die "SC_SHA $SC_SHA is not a commit here"
  [ "$(git rev-parse HEAD)" = "$sc" ] || die "HEAD $(git rev-parse --short HEAD) is not SC_SHA $SC_SHA (git checkout $SC_SHA first)"
  git merge-base --is-ancestor "$sc" "origin/$BRANCH" || die "SC_SHA $SC_SHA is not on origin/$BRANCH"
  prev=$(sed -n 's/.*\] HEAD=\([0-9a-f]*\) .*/\1/p' "$LOG" | head -1)
  [ -z "$prev" ] || [ "$prev" = "$(git rev-parse --short=9 HEAD)" ] || die "HEAD differs from this chain.log's earlier HEAD=$prev"
  for c in $NEED; do git merge-base --is-ancestor "$c" HEAD || die "HEAD lacks $c"; done
  [ -z "$(git status --porcelain --untracked-files=no)" ] || die "checkout dirty"
  [ -f "$EXP/PREREG.md" ] && [ -f "$EXP/README.md" ] || die "$EXP not in the checkout (run kit not on $BRANCH?)"
  flag_guards
  old_checks "$1"
  m=$(mem_gb); iid=$(img_id); pid=$(pinned_id)
  [ -n "$iid" ] || die "docker image inspect $IMG gave no Id"
  [ -z "$pid" ] || [ "$pid" = "$iid" ] || die "image $IMG is $iid, but this chain.log's IMAGE_PIN is $pid"
  log "HEAD=$(git rev-parse --short=9 HEAD) image=$IMG $iid mem=${m:-?}G par=$(par_n); build guard OK "
  [ "${m:-0}" -ge $((CELL_GB + MEM_RESERVE_GB)) ] || die "MemTotal ${m:-?} GB < $((CELL_GB + MEM_RESERVE_GB)) (a 12,345-name cell peaked at 7.4 GB)"
}

# ---------------------------------------------------------------------------------------------------------- R2 pulls
# Unchanged from the model (its README "R2 pulls"): each pull is retried up to R2_TRIES times, cleared in between, with
# a pause of attempt x R2_PAUSE seconds and --jobs from R2_JOBS (the last value repeats).
R2_TRIES=${R2_TRIES:-4}
R2_PAUSE=${R2_PAUSE:-60}
R2_JOBS=${R2_JOBS:-16 8 4}
# shellcheck disable=SC2086
r2_jobs() { set -- "$1" $R2_JOBS; i=$1; shift; while [ "$i" -gt 1 ] && [ $# -gt 1 ]; do shift; i=$((i - 1)); done; echo "$1"; }
r2_retry() { # $1 label, $2 the destination (cleared before a retry), $3 pull-dir | pull, then r2_bars.sh's arguments
  lbl=$1; dst=$2; verb=$3; shift 3; try=1; att=$WORK/r2-attempt.log
  while :; do
    jb=; [ "$verb" = pull-dir ] && jb="--jobs $(r2_jobs "$try")"
    # shellcheck disable=SC2086
    $R2 "$verb" "$@" $jb > "$att" 2>&1; rc=$?; cat "$att" >> "$WORK/r2.log"
    [ "$rc" = 0 ] && { [ "$try" = 1 ] || log "R2 $lbl: ok on attempt $try"; return 0; }
    miss=$(sed -n 's/^missing: //p' "$att" | sort -u | wc -l | tr -d ' ')
    log "R2 $lbl: attempt $try of $R2_TRIES failed (exit $rc, $miss files missing${jb:+, $jb}; work/r2.log)"
    [ "$try" -lt "$R2_TRIES" ] || return 1
    rm -rf "$dst" "$dst".partial.*; sleep $((try * R2_PAUSE)); try=$((try + 1))
  done
}

# ------------------------------------------------------------------------------------------------------------- stage
stage() { # $1 v13: the data stage, parametrised by use_stage (unchanged from the model)
  use_stage "$1"; cd "$REPO" || exit 1; R2="sh dev/scripts/r2_bars.sh"
  if [ ! -f "$WH.done" ] || [ ! -f "$CA/.done" ] || [ ! -f "$TD/.done" ]; then
    disk_ok "$DISK_STAGE_GB" || die "disk < ${DISK_STAGE_GB}G before an unfinished $STAGE stage"; fi
  if [ ! -f "$TD/.done" ]; then   # before any pull
    # git-ignored test bars (dev/scripts/fetch_test_bars.sh) would replace full files here and spoil the volume correction
    tb=$(find "$REPO/trading/test_data" -name data.csv | head -3)
    [ -z "$tb" ] || die "test bar files under trading/test_data would overwrite the bar store (e.g. $tb): remove them"
  fi
  if [ -f "$WH.done" ]; then $R2 verify-dir --dir "$WH" --name "$WH_NAME" >> "$WORK/r2.log" 2>&1 || die "warehouse $WH_NAME verify failed"
  else rm -rf "$WH"; mkdir -p "$SD"
    log "PULL warehouse $WH_NAME"; r2_retry "warehouse $WH_NAME" "$WH" pull-dir --dest "$WH" --name "$WH_NAME" || die "pull-dir $WH_NAME ($R2_TRIES attempts)"
    touch "$WH.done"; fi
  n=$(grep -c '(symbol ' "$WH/manifest.sexp"); [ "$n" = "$EXPECT_WH" ] || die "$WH_NAME manifest has $n entries, expected $EXPECT_WH"
  m=$(md5_of "$WH/manifest.sexp"); [ "$m" = "$WH_MANIFEST_MD5" ] || die "$WH_NAME manifest.sexp md5 $m, expected $WH_MANIFEST_MD5"
  log "WAREHOUSE $WH_NAME manifest.sexp md5 $m"
  if [ ! -f "$CA/.done" ]; then rm -rf "$CA"
    log "PULL corpact $CA_NAME"; r2_retry "corpact $CA_NAME" "$CA" pull-dir --dest "$CA" --name "$CA_NAME" || die "pull-dir $CA_NAME ($R2_TRIES attempts)"
    touch "$CA/.done"; fi
  ex=$WORK/td-ca-extra-$STAGE.txt
  if [ ! -f "$TD/.done" ]; then
    rm -rf "$BARS" "$TD"
    log "PULL bars $BARS_NAME"; r2_retry "bars $BARS_NAME" "$BARS" pull --dest "$BARS" --name "$BARS_NAME" || die "pull $BARS_NAME ($R2_TRIES attempts)"
    root=$BARS; [ -d "$BARS/data/A" ] && root=$BARS/data
    [ -d "$root/A" ] || die "bars archive layout not recognised (no A/ shard under $BARS)"
    low=$(find "$root" -mindepth 2 -maxdepth 2 -type d -name '[a-z]' | head -3)
    [ -z "$low" ] || die "lower-case shard dirs in the bar store (e.g. $low): pre-#3510 layout"
    mv "$root" "$TD"; rm -rf "$BARS"
    (cd "$REPO/trading/test_data" && tar cf - .) | (cd "$TD" && tar xf -) || die "test_data overlay"
    # dividends and splits = exactly $CA_NAME: overwrite, then drop any file not in its list
    tar -xzf "$CA/corpact.tar.gz" -C "$TD" || die "corpact unpack"
    sed 's#^\./##' "$CA/files.txt" | LC_ALL=C sort > "$WORK/corpact-files-$STAGE.txt"
    (cd "$TD" && find . \( -name dividends.csv -o -name splits.csv \) | sed 's#^\./##' | LC_ALL=C sort) > "$WORK/td-ca-files-$STAGE.txt"
    LC_ALL=C comm -23 "$WORK/td-ca-files-$STAGE.txt" "$WORK/corpact-files-$STAGE.txt" > "$ex"
    (cd "$TD" && xargs rm -f < "$ex")
    log "TD $STAGE: removed $(wc -l < "$ex") dividends/splits files not in $CA_NAME"
    touch "$TD/.done"
  fi
  ed=${EXPECT_DIV:-$(sed 's#^\./##' "$CA/files.txt" | grep -c '/dividends\.csv$')}
  nd=$(find "$TD" -name dividends.csv | wc -l | tr -d ' ')
  [ "$nd" = "$ed" ] || die "TD $STAGE has $nd dividends.csv, expected $ed"
  for f in share_classes.sexp macro/tbill_3m_dtb3.csv breadth/nyse_advn.csv; do [ -s "$TD/$f" ] || die "TD $STAGE lacks $f"; done
  log "STAGE OK $STAGE: warehouse $WH_NAME $n entries, corpact $CA_NAME, bars $BARS_NAME, TD $nd dividends.csv"
}

build() {
  log "BUILD"
  dk "dune build trading/backtest/scenarios/scenario_runner.exe trading/backtest/validation/bin/post_run_validator_cli.exe trading/backtest/validation/bin/validator_diff.exe trading/backtest/reports/trade_audit/report/bin/trade_audit_report_bin.exe > $(cpath "$WORK")/build.log 2>&1" \
    || die "build failed (work/build.log)"
  log "BUILD_DONE"
}

# The live-rule lists: private (derived from EODHD prices), pulled from R2, each file checked against lists.md5.txt.
pull_lists() {
  if [ ! -f "$LISTS.done" ]; then rm -rf "$LISTS"; R2="sh dev/scripts/r2_bars.sh"; cd "$REPO" || exit 1
    log "PULL lists $LISTS_NAME"; r2_retry "lists $LISTS_NAME" "$LISTS" pull-dir --dest "$LISTS" --name "$LISTS_NAME" || die "pull-dir $LISTS_NAME ($R2_TRIES attempts)"
    touch "$LISTS.done"; fi
  live_lists
}
live_lists() {
  lm=$REPO/$EXP/lists.md5.txt; n=$(wc -l < "$lm" | tr -d ' '); [ "$n" = "$LISTS_N" ] || die "lists.md5.txt has $n lines, expected $LISTS_N"
  nf=$(find "$LISTS" -name 'live-*.sexp' 2>/dev/null | wc -l | tr -d ' '); [ "$nf" = "$LISTS_N" ] || die "$LISTS holds $nf lists, expected $LISTS_N"
  while read -r h f; do [ "$(md5_of "$LISTS/$f")" = "$h" ] || die "$f does not match lists.md5.txt"; done < "$lm"
  log "LIVE LISTS OK: $LISTS_N month-end lists match lists.md5.txt"
  twin_guard
  renamed_guard
}
# Data check 1: on no list do both names of a twin-pairs.txt row appear while the list's date is in the row's span.
twin_guard() {
  tp=$REPO/$TWINS; np=$(grep -vc '^#' "$tp"); [ "$np" -ge 3900 ] || die "twin-pairs.txt has $np rows, expected at least 3900"
  sed -n 's/.*(symbol \([^)]*\)).*/\1/p' "$LISTS"/live-*.sexp | grep -c . > "$LISTS.n"; nl=$(cat "$LISTS.n"); rm -f "$LISTS.n"
  tw=$(awk 'FNR == 1 { fi++; if (fi > 1) { d = FILENAME; sub(/.*\/live-/, "", d); sub(/\.sexp$/, "", d); D[++nd] = d } }
    fi == 1 { if ($0 !~ /^#/ && NF == 4) { n++; a[n] = $1; b[n] = $2; from[n] = $3; to[n] = $4; w[$1] = w[$2] = 1 } next }
    match($0, /\(symbol [^)]*\)/) { s++; y = substr($0, RSTART + 8, RLENGTH - 9); if (y in w) on[d, y] = 1 }
    END { for (i = 1; i <= n; i++) for (j = 1; j <= nd; j++) if (D[j] >= from[i] && D[j] <= to[i]) { c++
            if (((D[j], a[i]) in on) && ((D[j], b[i]) in on)) { v++; if (v <= 5) ex = ex " " a[i] "/" b[i] "@" D[j] } }
          print v + 0, c + 0, s + 0, n + 0, ex }' "$tp" "$LISTS"/live-*.sexp) || die "twin guard failed to run"
  nv=${tw%% *}; [ "$nv" = 0 ] || die "TWINS: $nv pair-lists where both names of a twin-pairs.txt row share a list:${tw#* * * *}"
  # shellcheck disable=SC2086
  set -- $tw; [ "$2" -gt 0 ] && [ "$3" = "$nl" ] || die "twin guard checked $2 pair-lists over $3 of $nl list entries"
  [ "$4" = "$np" ] || die "twin guard read $4 of $np twin-pairs.txt rows (a row without four fields?)"
  log "TWINS OK: $np twin-pairs.txt rows, $2 pair-lists checked, none shares a list"
}
# The renamed symbol the rerun is about (#3957): VTIQ is on no list dated before its change of 2020-06-04, NKLA is.
renamed_guard() {
  nq=$(grep -lE '\(symbol "?VTIQ"?\)' "$LISTS"/live-201[89]-*.sexp "$LISTS"/live-202[01]-*.sexp | wc -l | tr -d ' ')
  nk=$(grep -lE '\(symbol "?NKLA"?\)' "$LISTS"/live-2019-*.sexp "$LISTS"/live-2020-0[1-5]-*.sexp | wc -l | tr -d ' ')
  [ "$nq" = 0 ] && [ "$nk" -gt 0 ] || die "RENAMED: VTIQ on $nq lists of 2018-2021 (expected 0), NKLA on $nk before 2020-06 (expected some)"
  log "RENAMED OK: VTIQ on no list of 2018-2021, NKLA on $nk lists before 2020-06"
}

# ------------------------------------------------------------------------------------------------------- spec checks

# Normalised content: comments, the name and description lines and all whitespace dropped.
norm() { sed -e 's/;;.*$//' -e '/^((name "/d' -e '/^ (description "/d' ${1:+"$1"} | tr -d ' \t\n'; }   # $1 file, or stdin
sched_lists() { sed -n 's#^  ([0-9-]* "\([^"]*\.sexp\)")$#\1#p' "$1"; }
field_n() { norm "$1" | grep -o "$2" | wc -l | tr -d ' '; }
spec_checks() { # $1 seed
  src=$(src_of "$1"); rel=${src#"$REPO"/}; [ -s "$src" ] || die "missing $src"
  # the source is the published cell's spec byte for byte (specs.md5.txt); REN is the source below name and description,
  # and VOL is REN plus VOL_LINE as its last override
  want=$(awk -v p="$rel" '$2 == p { print $1 }' "$REPO/$EXP/specs.md5.txt")
  [ -n "$want" ] && [ "$(md5_of "$src")" = "$want" ] || die "$rel md5 $(md5_of "$src"), expected ${want:-no line} (specs.md5.txt)"
  hv=$(printf '%s%s' "$HOLD_LINE" "$VOL_LINE" | tr -d ' ')
  for arm in $ARMS; do
    s=$(spec_of "$arm" "$1"); [ -s "$s" ] || die "missing $s (sh make_specs.sh)"
    [ "$(grep -vF "$VOL_LINE" "$s" | norm)" = "$(norm "$src")" ] || die "$s is not $rel below its name and description"
    nv=$(grep -cF "$VOL_LINE" "$s"); tdv=$(field_n "$s" true_dollar_volume)
    case $arm in
      REN) [ "$nv/$tdv" = 0/0 ] || die "$s sets true_dollar_volume" ;;
      VOL) [ "$nv/$tdv" = 1/1 ] || die "$s has $nv true_dollar_volume lines ($tdv mentions), expected one"
           case "$(norm "$s")" in *"$hv)"*) ;; *) die "$s: true_dollar_volume is not the last override, after the hold line" ;; esac ;;
    esac
    grep -q "^((name \"scr-$arm-k$1\")" "$s" || die "$s: name is not scr-$arm-k$1"
    [ "$(sched_lists "$s")" = "$(awk -v p="$LREL" '{ print p "/" $2 }' "$REPO/$EXP/lists.md5.txt")" ] || die "$s: schedule is not lists.md5.txt's $LISTS_N lists in order"
    case "$(norm "$s")" in *"((screening_config((tiebreak_seed$1))))"*) ;; *) die "$s lacks tiebreak_seed $1" ;; esac
    [ "$(field_n "$s" index_prior_stage_from_bars)" = 0 ] || die "$s sets index_prior_stage_from_bars (this rerun takes main's default, on)"
    [ "$(field_n "$s" momentum_period)" = 0 ] || die "$s sets momentum_period (the default 40, #3874)"
    for l in $(sched_lists "$s"); do [ -s "$REPO/trading/test_data/backtest_scenarios/$l" ] || die "$s: $l missing (pull_lists)"; done
    un=$(universe_n "$s"); ln=$(loaded_n "$s")
    [ "$un" = "$UNION_N" ] && [ "$ln" = "$LOADED_N" ] || die "$s: schedule union $un / loads $ln, expected $UNION_N / $LOADED_N"
  done
  log "SPEC CHECKS OK k$1: scr-REN-k$1 = $rel below name and description, scr-VOL-k$1 = that plus true_dollar_volume; $LISTS_N lists, union/loads $un/$ln"
}
list_syms() { for l in $(sched_lists "$1"); do sed -n 's/.*(symbol \([^)]*\)).*/\1/p' "$REPO/trading/test_data/backtest_scenarios/$l"; done; }
universe_n() { list_syms "$1" | sort -u | wc -l | tr -d ' '; }
loaded_n() { { list_syms "$1"; cat "$REPO/$PIT/warehouse-extras.txt"; } | sort -u | wc -l | tr -d ' '; }
absent_syms() { sed -n 's/.*(symbol *\([^) ]*\)).*/\1/p' "$WH/manifest.sexp" | LC_ALL=C sort -u > "$WORK/manifest-$STAGE.txt"
  { list_syms "$1"; cat "$REPO/$PIT/warehouse-extras.txt"; } | LC_ALL=C sort -u | LC_ALL=C comm -23 - "$WORK/manifest-$STAGE.txt"; }
# true_dollar_volume reads data.csv and splits.csv under TRADING_DATA_DIR, and a missing file silently reads as "no
# splits". So: every scheduled name has its data.csv here, and NKLA's covers 2020-03 and carries its later 1:30 split.
volume_files() { # $1 seed
  vm=$WORK/volume-missing.txt; list_syms "$(spec_of VOL "$1")" | tr -d '"' | LC_ALL=C sort -u \
    | awk -v d="$TD" '{ n = length($0); print d "/" toupper(substr($0, 1, 1)) "/" toupper(substr($0, n, 1)) "/" $0 }' > "$WORK/volume-dirs.txt"
  : > "$vm"; ns=0; nt=0
  while read -r p; do nt=$((nt + 1)); [ -s "$p/data.csv" ] || echo "${p##*/}" >> "$vm"; [ -f "$p/splits.csv" ] || ns=$((ns + 1)); done < "$WORK/volume-dirs.txt"
  [ "$nt" = "$UNION_N" ] || die "VOLUME FILES: read $nt names, expected $UNION_N"
  [ ! -s "$vm" ] || die "VOLUME FILES: $(wc -l < "$vm" | tr -d ' ') scheduled names have no data.csv in the data dir (work/volume-missing.txt)"
  grep -q '^2020-03-13,' "$TD/N/A/NKLA/data.csv" || die "VOLUME FILES: NKLA data.csv has no 2020-03-13 row"
  grep -q '^2024-06-2[0-9],' "$TD/N/A/NKLA/splits.csv" || die "VOLUME FILES: NKLA splits.csv lacks the June 2024 split"
  log "VOLUME FILES OK: $nt scheduled names have data.csv, $ns have no splits.csv (read as no splits)"
}

# ------------------------------------------------------------------------------------------------------------- cells
runner() { # $1 spec dir, $2 log, $3 prefix (time and timeout), $4 extra runner flags; the stage set by use_stage
  dk "TRADING_DATA_DIR=$(cpath "$TD") TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 SNAPSHOT_MAX_MMAP_HANDLES=$MMAP_HANDLES $3 ./_build/default/trading/backtest/scenarios/scenario_runner.exe --dir $(cpath "$1") --fixtures-root $CROOT/trading/test_data/backtest_scenarios --snapshot-dir $(cpath "$WH") --no-emit-all-eligible ${4:-} --progress-every 26 --parallel 1 > $(cpath "$2") 2>&1; echo exit=\$? >> $(cpath "$2")"
}
out_of() { hpath "$(grep 'Output root' "$1" | tail -1 | sed 's/.*: //')"; }   # $1 runner log -> the output root
rm_root() { case $1 in */dev/backtest/scenarios-*) rm -rf "$1" ;; esac; }   # never anything but a runner's own root

# Three months of the cell (2000-01-03 .. 2000-03-31) on the v13 stage: the spec parses at this build,
# params.sexp carries the cash, the live-size lines and the schedule's union, and the cache loads the expected symbol
# count with no name absent. Hard gate on its output: LISTWIRED.
preflight() { # $1 arm, $2 seed
  name=scr-$1-k$2; pd=$WORK/preflight-$name; s=$(spec_of "$1" "$2")
  if logged "PREFLIGHT_OK $name "; then log "SKIP preflight $name (done)"; return 0; fi
  rm -rf "$pd"; mkdir -p "$pd"
  sed "s/(end_date 2026-06-26)/(end_date 2000-03-31)/" "$s" > "$pd/$name.sexp"
  grep -q "(end_date 2000-03-31)" "$pd/$name.sexp" || die "preflight $name: end_date not rewritten"
  log "PREFLIGHT $name (to 2000-03-31)"; t0=$(date +%s); runner "$pd" "$pd.log" "timeout 3600" ""
  po=$(out_of "$pd.log")
  [ -s "$po/$name/actual.sexp" ] || die "preflight $name wrote no actual.sexp (see $pd.log)"
  p=$(tr -d ' \t\n' < "$po/$name/params.sexp")
  ic=$(echo "$p" | sed -n 's/.*(initial_cash\([0-9.]*\)).*/\1/p')
  awk -v a="$ic" 'BEGIN { exit !(a + 0 == 100000) }' || die "preflight $name: params.sexp initial_cash '$ic', expected 100000"
  case "$p" in *'(max_entry_adv_participation(0.10))'*'(min_entry_dollar_adv100000.0)'*'(min_hold_dollar_adv50000.0)'*) ;;
    *) die "preflight $name: params.sexp lacks the live-size lines in order" ;; esac
  case "$p" in *require_structural_stopfalse*) die "preflight $name: params carries require_structural_stop false (the cell keeps the gate)" ;; esac
  last=$HOLD_LINE; [ "$1" = VOL ] && last=$HOLD_LINE$VOL_LINE; last=$(printf '%s' "$last" | tr -d ' ')
  case "$p" in *"$last)"*) ;; *) die "preflight $name: params.sexp does not end its overrides with $last" ;; esac
  us=$(echo "$p" | sed -n 's/.*(universe_size\([0-9]*\)).*/\1/p'); ue=$(universe_n "$s")
  [ "$us" = "$ue" ] || die "preflight $name: params universe_size $us, expected the schedule's union $ue"
  cache=$(grep -h 'Panel_runner: snapshot cache hits' "$pd.log" | tail -1)
  nsy=$(echo "$cache" | sed -n 's/.* n_symbols=\([0-9]*\) .*/\1/p'); na=$(echo "$cache" | sed -n 's/.*n_symbols_absent=\([0-9]*\).*/\1/p')
  le=$(loaded_n "$s")
  t=$name; absent_syms "$s" > "$ART/$t-absent.txt"; ab=$(wc -l < "$ART/$t-absent.txt" | tr -d ' ')
  log "ABSENT $name: $ab of $le loadable names not in the $WH_NAME manifest (art/$t-absent.txt)"
  [ "$nsy" = "$le" ] && [ -n "$na" ] && [ "$na" -le "$ab" ] \
    || die "preflight $name: n_symbols=$nsy n_symbols_absent=$na (expected $le and at most the $ab names of art/$t-absent.txt)"
  [ "$le" = "$LOADED_N" ] || die "preflight $name: loads $le, expected $LOADED_N"
  [ "$ab" = 0 ] || die "preflight $name: $ab names without bars (art/$t-absent.txt), expected none"
  entries_extract "$po/$name/trade_audit.sexp" > "$WORK/preflight-$name.entries.tsv" || die "preflight $name: entries extract"
  np=$(awk -F'\t' '$4 == "placed"' "$WORK/preflight-$name.entries.tsv" | wc -l | tr -d ' '); [ "$np" -gt 0 ] || die "preflight $name placed nothing, so LISTWIRED cannot be read"
  listwired "$s" "$WORK/preflight-$name.entries.tsv" > "$WORK/preflight-$name.listwired.tsv" || die "preflight $name: listwired failed"
  nb=$(($(wc -l < "$WORK/preflight-$name.listwired.tsv") - 1)); [ "$nb" = 0 ] || die "LISTWIRED preflight $name: $nb of $np placed names not on their governing list"
  log "LISTWIRED preflight $name: OK, all $np placed names are on their governing list"
  rm_root "$po"; log "PREFLIGHT_OK $name ($(( $(date +%s) - t0 ))s, initial_cash=$ic, universe_size=$us, n_symbols=$nsy absent=$na)"
}

# One 26y cell. Its files land in $3 as <tag>-<kind>; the .ok marker is written last.
run_cell() { # $1 tag, $2 scenario name, $3 artifact dir, $4 spec file, $5 extra runner flags
  tag=$1; name=$2; a=$3; d=$WORK/cell-$tag
  [ -f "$a/$tag.ok" ] && { log "SKIP $tag (done)"; return 0; }
  rm -rf "$d"; mkdir -p "$d"; rm -f "$a/$tag"-* "$a/$tag".*; cp "$4" "$d/" || return 1
  log "RUN $tag (stage $STAGE${5:+, $5})"; t0=$(date +%s)
  runner "$d" "$a/$tag.log" "/usr/bin/time -f 'peak_rss_kb=%M' -o $(cpath "$a")/$tag.rss timeout $CELL_TIMEOUT" "${5:-}"
  root=$(out_of "$a/$tag.log"); ex=$(tail -1 "$a/$tag.log"); rss=$(tail -1 "$a/$tag.rss" 2>/dev/null)
  for f in $KINDS; do cp "$root/$name/$f" "$a/$tag-$f" 2>/dev/null; done
  if [ "$ex" != exit=0 ] || [ ! -s "$a/$tag-actual.sexp" ] || [ ! -s "$a/$tag-trades.csv" ]; then
    rm -f "$a/$tag"-*; log "CELL FAILED $tag: $ex ${rss:-no rss} (wall $(( $(date +%s) - t0 ))s)"; return 1; fi
  dk "./_build/default/trading/backtest/validation/bin/post_run_validator_cli.exe -run-dir $(cpath "$root/$name") -data-dir $(cpath "$TD") -share-classes $CROOT/trading/test_data/share_classes.sexp -out $(cpath "$a")/$tag-validator.sexp > $(cpath "$a")/$tag.validator.log 2>&1; echo exit=\$? >> $(cpath "$a")/$tag.validator.log"
  rm_root "$root"
  [ -s "$a/$tag-validator.sexp.sexp" ] || { log "CELL FAILED $tag: no validator report (see $tag.validator.log)"; return 1; }
  md5_of "$a/$tag-trades.csv" > "$a/$tag-trades.md5.txt"
  touch "$a/$tag.ok"
  r=$(sed -n 's/.*(total_return_pct \([-0-9.eE+]*\)).*/\1/p' "$a/$tag-actual.sexp" | head -1)
  dd=$(sed -n 's/.*(max_drawdown_pct \([-0-9.eE+]*\)).*/\1/p' "$a/$tag-actual.sexp" | head -1)
  lr=$(awk -v r="$r" 'BEGIN { if (r == "") print "?"; else printf "%.4f", log(1 + r / 100) }')
  log "RESULT $tag => log_nav_ratio $lr total_return_pct ${r:-?} max_drawdown_pct ${dd:-?} $rss (wall $(( $(date +%s) - t0 ))s)"
}

# LISTWIRED (PREREG "Validity"): the placed names that are not on the list governing their decision date, i.e. the latest
# schedule entry dated on or before it (before the first entry, the first). TSV: position_id symbol date list.
listwired() { # $1 spec, $2 entries.tsv
  sed -n 's#^  (\([0-9-]*\) "\([^"]*\.sexp\)")$#\1 \2#p' "$1" > "$WORK/lw-sched.txt"
  printf 'position_id\tsymbol\tdecision_date\tlist\n'
  awk -v root="$REPO/trading/test_data/backtest_scenarios/" '
    NR == FNR { n++; dt[n] = $1; fl[n] = $2; next }
    FNR == 1 { FS = "\t"; $0 = $0 }
    $4 == "placed" { i = 1; for (j = 2; j <= n; j++) if (dt[j] <= $3) i = j
      if (!(i in rd)) { rd[i] = 1; p = root fl[i]; k = 0
        while ((getline l < p) > 0) if (match(l, /\(symbol [^)]*\)/)) { on[i, substr(l, RSTART + 8, RLENGTH - 9)] = 1; k++ }
        close(p); if (k == 0) { print "empty list " p > "/dev/stderr"; exit 3 } }
      if (!((i, $2) in on)) print $1 "\t" $2 "\t" $3 "\t" dt[i] }' "$WORK/lw-sched.txt" "$2"
}

cell() { # $1 arm, $2 seed
  use_stage v13
  run_cell "scr-$1-k$2-s0" "scr-$1-k$2" "$ART" "$(spec_of "$1" "$2")" "" \
    || die "CELL FAILED scr-$1-k$2-s0 (art/scr-$1-k$2-s0.log); a relaunch re-runs it"
  disk_ok || die "disk < ${DISK_MIN_GB}G"
}

# ---------------------------------------------------------------------------------------------------------- extracts
# The audit as one record per line (NAV-scale's, unchanged).
audit_records() { tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(entry \(/, "\n&"); print }'; }
# The model's placed/skipped extract, plus column 8: the placed entry's rs_trend at decision (the entry record's first
# (rs_trend (X)); alternatives carry none, so the first match is the entry's own; '-' when None or skipped).
entries_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'position_id\tsymbol\tdecision_date\tkind\tside\tskip_reason\tstop_floor_kind\trs_trend\n'
  audit_records "$1" | awk '
    /^\(\(entry \(/ {
      sym = ""; d = ""; id = ""; side = ""; sk = "?"; rt = "-"
      if (match($0, /\(symbol [^ )]+\)/)) sym = substr($0, RSTART + 8, RLENGTH - 9)
      if (match($0, /\(entry_date [0-9-]+\)/)) d = substr($0, RSTART + 12, RLENGTH - 13)
      if (match($0, /\(position_id [^ )]+\)/)) id = substr($0, RSTART + 13, RLENGTH - 14)
      if (match($0, /\(side [A-Za-z]+\)/)) side = substr($0, RSTART + 6, RLENGTH - 7)
      if (match($0, /\(stop_floor_kind [A-Za-z_]+\)/)) sk = substr($0, RSTART + 17, RLENGTH - 18)
      if (match($0, /\(rs_trend \([A-Za-z_]+\)\)/)) rt = substr($0, RSTART + 11, RLENGTH - 13)
      print id "\t" sym "\t" d "\tplaced\t" side "\t-\t" sk "\t" rt
      s = $0; i = index(s, "(alternatives_considered"); if (i == 0) next; s = substr(s, i)
      while (match(s, /\(symbol [^ )]+\) \(side [A-Za-z]+\) \(score [^ )]+\) \(grade [A-Za-z_]+\) \(reason_skipped [A-Za-z_]+\)/)) {
        r = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        split(r, t, /[() ]+/)
        k = d "|" t[3] "|" t[11]
        if (!(k in seen)) { seen[k] = 1; print "-\t" t[3] "\t" d "\tskipped\t" t[5] "\t" t[11] "\t-\t-" } } }' |
    LC_ALL=C sort -t "$(printf '\t')" -k3,3 -k4,4 -k1,1
}
# Metric 8: No_structural_stop skips per year, from the weekly decision record (cascade_summaries, #3139).
nss_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'year\tno_structural_stop_skips\tscreening_fridays\n'
  tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks /, "\n&"); gsub(/\(cascade_summaries /, "\n&"); print }' | awk '
    index($0, "(cascade_summaries ") == 1 { on = 1; next }
    on && /^\(\(date [0-9]+-/ { y = substr($0, 8, 4); f[y]++; s[y] += gsub(/\(Skipped No_structural_stop\)/, "&") }
    END { for (y in f) printf "%s\t%d\t%d\n", y, s[y] + 0, f[y] }' | LC_ALL=C sort
}
# Per screening Friday, the cascade counts (cascade_summaries, #3139). Counts only. RG's gate drops names at the
# breakout phase (Stock_analysis.Rs_declining), so long_breakout_admitted is where it shows.
cascade_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'date\tmacro_trend\tlong_breakout_admitted\tlong_grade_admitted\tlong_top_n_admitted\tentered\n'
  tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks /, "\n&"); print }' | awk '
    function f(n,   v) { v = "?"; if (match($0, "\\(" n " [^ )]+\\)")) v = substr($0, RSTART + length(n) + 2, RLENGTH - length(n) - 3); return v }
    /^\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks / {
      print substr($0, 8, 10) "\t" f("macro_trend") "\t" f("long_breakout_admitted") "\t" f("long_grade_admitted") "\t" f("long_top_n_admitted") "\t" f("entered") }' |
    LC_ALL=C sort -u
}
# Placed long entries in which arms $1 and $2 differ: placed by one and not the other, joined on symbol and decision
# date (description only). Prints "<only in $1> <only in $2>".
diff_longs() { awk -F'\t' 'FNR == 1 { f++ } $4 == "placed" && $5 == "Long" { k = $2 FS $3; if (f == 1) a[k] = 1; else { b[k] = 1; if (!(k in a)) nb++ } }
    END { for (k in a) if (!(k in b)) na++; print na + 0, nb + 0 }' "$1" "$2"; }
entries_line() { # $1 entries.tsv
  awk -F'\t' '$4 == "placed" { n++; if ($5 == "Long") l++; k[$7]++ } $4 == "skipped" { s++ } END {
      printf "placed %d (long %d) placed_Buffer_fallback %d (%.1f%%) skipped %d", n, l, k["Buffer_fallback"], (n ? 100 * k["Buffer_fallback"] / n : 0), s }' "$1"
}
cascade_line() { # $1 cascade.tsv
  awk -F'\t' 'NR > 1 { n++; if ($4 + 0 < 20) c++; if ($4 + 0 == 0) z++ } END { printf "%d Fridays, long_grade_admitted < 20 on %d, = 0 on %d", n, c, z }' "$1"
}

# Runs "$@" into file $1 if it is not there yet: through a temporary name, so a step that failed leaves no file and a
# relaunch runs it again.
once() { of=$1; shift; [ -s "$of" ] && return 0; "$@" > "$of.part" && mv "$of.part" "$of" || { rm -f "$of.part"; return 1; }; }
v6_count() { tr -s '\n\t ' '   ' < "$1" | sed -n 's/.*(id V6) (severity [A-Za-z]*) (passed [a-z]*) (n_violations \([0-9]*\)).*/\1/p'; }   # $1 validator .sexp

cell_reads() { # $1 arm, $2 seed
  t=scr-$1-k$2-s0
  once "$ART/$t-entries.tsv" entries_extract "$ART/$t-trade_audit.sexp" || die "ENTRIES $t: extract FAILED"
  once "$ART/$t-nss.tsv" nss_extract "$ART/$t-trade_audit.sexp" || die "NSS $t: extract FAILED"
  once "$ART/$t-cascade.tsv" cascade_extract "$ART/$t-trade_audit.sexp" || die "CASCADE $t: extract FAILED"
  once "$ART/$t-listwired.tsv" listwired "$(spec_of "$1" "$2")" "$ART/$t-entries.tsv" || die "LISTWIRED $t: check FAILED to run"
  log "EXTRACT $t: $(entries_line "$ART/$t-entries.tsv") | No_structural_stop skips $(awk -F'\t' 'NR > 1 { s += $2 } END { print s + 0 }' "$ART/$t-nss.tsv") | cascade $(cascade_line "$ART/$t-cascade.tsv")"
  nb=$(($(wc -l < "$ART/$t-listwired.tsv") - 1)); lw=OK; [ "$nb" = 0 ] || lw=FAIL
  log "LISTWIRED $t: $lw, $nb placed names not on their governing list (art/$t-listwired.tsv)"
  log "VALIDATOR $t: $(tail -2 "$ART/$t.validator.log" | tr '\n' ' ')"
  vn=$(v6_count "$ART/$t-validator.sexp.sexp"); vs=FAIL; [ "$vn" = 0 ] && vs=OK
  log "V6COUNT $t: $vs, ${vn:-?} violations (PREREG expects 0)"
  mm=$(md5_of "$ART/$t-macro_trend.sexp"); ms=FAIL; [ "$mm" = "$MACRO_ON" ] && ms=OK
  [ "$mm" != "$MACRO_OFF" ] || ms="FAIL (the flag-off series: the default did not reach the run)"
  log "MACROSERIES $t: $ms, macro_trend.sexp md5 $mm, expected the flag-on series $MACRO_ON"
}
pair_reads() { # $1 seed, $2 base label, $3 base validator report, $4 base file prefix, $5 arm label, $6 arm file prefix
  v=$6.v6diff-$2.log
  if [ ! -s "$v" ]; then
    dk "./_build/default/trading/backtest/validation/bin/validator_diff.exe -check V6 -report pair=$(cpath "$3") -report arm=$(cpath "$6")-validator.sexp.sexp > $(cpath "$v").part 2>&1; echo exit=\$? >> $(cpath "$v").part"
    case $(tail -1 "$v.part" 2>/dev/null) in exit=0|exit=1) mv "$v.part" "$v" ;; *) die "V6 k$1 $5 vs $2: validator_diff did not run ($v.part)" ;; esac
  fi
  same=differ; cmp -s "$4-trades.csv" "$6-trades.csv" && same=IDENTICAL
  log "PAIR k$1 $5 vs $2: trades.csv $same; V6 $(tail -1 "$v")"
  dl=$(diff_longs "$4-entries.tsv" "$6-entries.tsv"); so=${dl% *}; fo=${dl#* }
  log "LIVE k$1 $5 vs $2: $(( so + fo )) placed long entries differ ($so $2-only, $fo $5-only; description only)"
}
reads() { # $1 seed, $2 arm just finished: its extracts, LISTWIRED, V6COUNT, MACROSERIES, then V6 and LIVE per pair; files are written once
  cell_reads "$2" "$1"
  op=$(old_of "$1"); vol=$ART/scr-VOL-k$1-s0; ren=$ART/scr-REN-k$1-s0
  # the old report is copied under $OUT: the container sees only the checkout
  cp "$op-validator.sexp.sexp" "$WORK/old-validator.sexp" || die "V6 k$1: no old validator report"
  if [ "$2" = VOL ]; then pair_reads "$1" OLD "$WORK/old-validator.sexp" "$op" VOL "$vol"; return; fi
  pair_reads "$1" OLD "$WORK/old-validator.sexp" "$op" REN "$ren"
  pair_reads "$1" REN "$ren-validator.sexp.sexp" "$ren" VOL "$vol"
}

# ------------------------------------------------------------------------------------------------ review-pack inputs
# As in the model: per cell, the trade_audit_report (.md and .html) and the audit gzipped, all PRIVATE. A failure here
# is logged and does not stop the session.
packprep_cell() { # $1 tag; packprep set nobin
  t=$1; [ -f "$ART/$t.packprep.ok" ] && { log "SKIP packprep $t (done)"; return 0; }
  pd=$WORK/pack-$t; rm -rf "$pd"; mkdir -p "$pd"
  for f in trades.csv trade_audit.sexp summary.sexp equity_curve.csv open_positions.csv final_prices.csv; do
    [ -f "$ART/$t-$f" ] && cp "$ART/$t-$f" "$pd/$f"; done
  if [ -z "${nobin:-}" ]; then
    dk "timeout 3600 ./_build/default/trading/backtest/reports/trade_audit/report/bin/trade_audit_report_bin.exe --scenario-dir $(cpath "$pd") --snapshot-dir $(cpath "$WH") --out $(cpath "$ART")/$t-trade_audit_report.md --html $(cpath "$ART")/$t-trade_audit_report.html --benchmark-symbol SPY > $(cpath "$ART")/$t.packprep.log 2>&1; echo exit=\$? >> $(cpath "$ART")/$t.packprep.log"
    [ -s "$ART/$t-trade_audit_report.md" ] || log "PACKPREP WARN $t: no trade_audit_report.md ($t.packprep.log); the pack's audit cards will read n/a"
  fi
  gzip -9 -c "$ART/$t-trade_audit.sexp" > "$ART/$t-trade_audit.sexp.gz" || { log "PACKPREP WARN $t: gzip failed"; rm -f "$ART/$t-trade_audit.sexp.gz"; }
  mb=$(( $(wc -c < "$ART/$t-trade_audit.sexp.gz" 2>/dev/null || echo 0) / 1048576 ))
  if [ "$mb" -gt "$PACK_GZ_MAX_MB" ]; then rm -f "$ART/$t-trade_audit.sexp.gz"
    log "PACKPREP WARN $t: gzipped audit ${mb} MB > $PACK_GZ_MAX_MB MB, not kept (the pack's audit-derived cards read n/a)"; fi
  rm -rf "$pd"; touch "$ART/$t.packprep.ok"
  log "PACKPREP $t: report $([ -s "$ART/$t-trade_audit_report.md" ] && echo yes || echo no), audit.gz $([ -s "$ART/$t-trade_audit.sexp.gz" ] && echo "${mb} MB" || echo no)"
}
packprep() { # $1 seed, $2 arm
  log "PACKPREP k$1 $2: build trade_audit_report_bin"; nobin=
  dk "dune build trading/backtest/reports/trade_audit/report/bin/trade_audit_report_bin.exe > $(cpath "$WORK")/build-pack.log 2>&1" \
    || { log "PACKPREP WARN k$1: trade_audit_report_bin build failed (work/build-pack.log); no reports"; nobin=1; }
  packprep_cell "scr-$2-k$1-s0"
}

# On the dispatcher's machine, after the five publishes: one pack over k0..k4 from the trading-results checkout
# at TR. Host-only (--no-container). DATA = a bar store whose SPY covers 1999- (default $REPO/data).
pack() {
  runs=; for k in $SEEDS; do t=scr-VOL-k$k-s0; src=$TR/$EXP/results/k$k
    [ -s "$src/$t-trades.csv" ] || { log "PACK: no k$k in $src (not published yet?)"; continue; }
    d=$OUT/pack/k$k; rm -rf "$d"; mkdir -p "$d"
    for f in "$src/$t"-*; do b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; done
    [ -s "$d/trade_audit.sexp.gz" ] && gunzip -f "$d/trade_audit.sexp.gz"
    runs="$runs k$k=$d/"; done
  [ -n "$runs" ] || die "pack: no published seed under $TR"
  # shellcheck disable=SC2086
  sh "$REPO/dev/scripts/review_pack.sh" --out "$OUT/review" --no-container --run-kind seed --data-dir "${DATA:-$REPO/data}" \
    --title "Renamed symbols, corrected volume" $runs || die "review_pack.sh failed"
  log "PACK: $OUT/review/site (render: sh dev/scripts/review_pack_render.sh --site $OUT/review/site)"
}

# Card section G, on the dispatcher's machine after the five publishes: strategy_profile_bin
# over the published baseline and the two arms, k0..k4, reference OLD, --monsters = the v13pit-12710 breakout list (MONSTERS_GZ in TR, md5
# pinned). The cells' files are copied under $OUT (the container sees only the checkout). Writes $OUT/card/ (tickers:
# private, to trading-results $EXP/card/) and $OUT/card-public/ (--no-tickers: to $EXP/card/ in the results PR).
# DATA = a bar store with GSPC.INDX (default $REPO/data).
card() {
  [ -s "$TR/$MONSTERS_GZ" ] || die "card: no $MONSTERS_GZ in TR=$TR"
  [ "$(md5_of "$TR/$MONSTERS_GZ")" = "$MONSTERS_MD5" ] || die "card: $MONSTERS_GZ md5 $(md5_of "$TR/$MONSTERS_GZ"), expected $MONSTERS_MD5"
  ci=$OUT/cardin; rm -rf "$ci"; mkdir -p "$ci"; gunzip -c "$TR/$MONSTERS_GZ" > "$ci/monsters.csv" || die "card: gunzip"
  cells=; for a in OLD REN VOL; do for k in $SEEDS
    do if [ "$a" = OLD ]; then t=lrr-LR-k$k-s0; src=$TR/$OLD/results/k$k; else t=scr-$a-k$k-s0; src=$TR/$EXP/results/k$k; fi
    for f in equity_curve.csv trades.csv macro_trend.sexp summary.sexp; do
      [ -s "$src/$t-$f" ] || die "card: missing $src/$t-$f (all five seeds published?)"; cp "$src/$t-$f" "$ci/"; done
    cells="$cells --cell $a:k$k:$(cpath "$ci")/$t"; done; done
  dk "dune build trading/backtest/strategy_profile/bin/strategy_profile_bin.exe > $(cpath "$ci")/build.log 2>&1" || die "card: build (cardin/build.log)"
  for m in card card-public; do nt=; [ "$m" = card-public ] && nt=--no-tickers; rm -rf "${OUT:?}/$m"; mkdir -p "$OUT/$m"
    dk "./_build/default/trading/backtest/strategy_profile/bin/strategy_profile_bin.exe $cells --data-dir $(cpath "${DATA:-$REPO/data}") --reference OLD --monsters $(cpath "$ci")/monsters.csv --out-dir $(cpath "$OUT/$m") $nt > $(cpath "$OUT/$m").log 2>&1" \
      || die "card: strategy_profile_bin failed ($m.log)"; done
  log "CARD $OUT/card/card.md (private: trading-results $EXP/card/) and $OUT/card-public/card.md (public: $EXP/card/)"
}

# Public files of LONG_LINES lines or more (entries.tsv, cascade.tsv, macro_trend.sexp) stay in the private half only;
# results/kK/private-manifest.md5 in the public half lists each one's md5, line count and repo path (as in the wave).
collect() { # $1 seed
  k=$1; pub=$OUT/results/k$k/public/$EXP/results/k$k; prv=$OUT/results/k$k/private/$EXP/results/k$k
  rm -rf "$OUT/results/k$k"; mkdir -p "$pub" "$prv"
  for f in "$ART"/scr-*-k"$k"-s0[.-]* "$ART"/scr-*-k"$k"-absent.txt; do [ -f "$f" ] || continue; b=${f##*/}; c=$(classify "$b")
    case $b in *.ok) continue ;; esac
    [ "$c" = skip ] && continue; cp "$f" "$prv/"; [ "$c" = private ] || cp "$f" "$pub/"; done
  man=$pub/private-manifest.md5; echo "# Files kept in dayfine/trading-results at the same path (>= $LONG_LINES lines). md5  lines  path" > "$man"
  for f in "$pub"/*; do b=${f##*/}; [ "$b" = private-manifest.md5 ] && continue
    n=$(wc -l < "$f" | tr -d ' '); [ "$n" -ge "$LONG_LINES" ] || continue
    printf '%s  %s  %s\n' "$(md5_of "$f")" "$n" "$EXP/results/k$k/$b" >> "$man"; rm -f "$f"; done
  cp "$LOG" "$prv/chain-k$k.log"   # so the early save carries its own record of commit, image and checks
  cp "$LOG" "$pub/chain-k$k.log"; cp "$WORK"/td-ca-extra-*.txt "$pub/" 2>/dev/null
  log "COLLECT k$k: public $(find "$pub" -type f | wc -l | tr -d ' ') files ($(( $(wc -l < "$man") - 1 )) long files in the manifest), private $(find "$prv" -type f | wc -l | tr -d ' ') files ($OUT/results/k$k)"
}

# The private half into trading-results main (as in the wave), then the public half as one commit on top of HEAD,
# pushed to the branch results/symbol-change-rerun-kK (the wave's results/<kit>-kK convention). The dispatcher
# opens the results PR from that branch.
publish_private() { # $1 seed; safe to repeat: a later call adds a commit with what is new
  k=$1; src=$OUT/results/k$k/private; pubsrc=$OUT/results/k$k/public
  [ -d "$src/$EXP" ] && [ -d "$pubsrc/$EXP" ] || die "nothing collected for k$k (sh chain.sh collect $k)"
  [ -d "$TR/.git" ] && git -C "$TR" remote get-url origin 2>/dev/null | grep -q trading-results || die "no dayfine/trading-results checkout at TR=$TR"
  # rebase, not fast-forward: an early save that was committed but not pushed leaves a local commit behind other seeds' pushes
  { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && G "$TR" rebase -q --autostash origin/main; } \
    || die "trading-results at $TR does not rebase onto origin/main"
  cp -R "$src"/. "$TR/"; git -C "$TR" add "$EXP"
  git -C "$TR" diff --cached --quiet || G "$TR" commit -q -m "symbol-change-rerun k$k: price-bearing and long files" || die "trading-results commit"
  i=0; until git -C "$TR" push -q origin HEAD:main 2>/dev/null; do i=$((i + 1))
    [ "$i" -le 3 ] && G "$TR" pull -q --rebase origin main || die "push trading-results main"; done
  trh=$(git -C "$TR" rev-parse --short=9 HEAD)
  log "PUBLISH k$k private: dayfine/trading-results main at $trh"
}
publish() { # $1 seed
  publish_private "$1"
  br=results/symbol-change-rerun-k$k; wt=$OUT/pubwt-k$k
  git -C "$REPO" worktree remove --force "$wt" 2>/dev/null; rm -rf "$wt"; git -C "$REPO" worktree prune
  git -C "$REPO" worktree add -q --detach "$wt" HEAD || die "git worktree add $wt"
  cp -R "$pubsrc"/. "$wt/"; git -C "$wt" add "$EXP/results/k$k"
  G "$wt" commit -q -m "symbol-change-rerun k$k: public results (scr-REN-k$k, scr-VOL-k$k)

Private half: dayfine/trading-results $trh." || die "public commit"
  git -C "$wt" push -q origin "HEAD:refs/heads/$br" || die "push $br (exists already? the dispatcher decides; never forced)"
  log "PUBLISH k$k public: branch $br at $(git -C "$wt" rev-parse --short=9 HEAD)"
  git -C "$REPO" worktree remove --force "$wt"
}

dry_run() { # [$1 seed]
  seeds=${1:-$SEEDS}
  echo "symbol-change-rerun dry run: no guards, no container, no network"
  for k in $seeds; do seed_ok "$k" || { echo "usage: sh $0 dry-run [0..4]" >&2; exit 2; }; done
  tool_checks
  live_lists
  use_stage v13
  for k in $seeds; do
    echo "== session k$k (SC_SHA=<sha> sh $EXP/chain.sh run $k)"
    spec_checks "$k"
    echo "  stage v13 ($WH_NAME, $CA_NAME, $BARS_NAME; mmap handles $MMAP_HANDLES), lists $LISTS_NAME"
    for arm in $ARMS; do echo "  preflight to 2000-03-31 and cell scr-$arm-k$k-s0 (spec md5 $(md5_of "$(spec_of "$arm" "$k")"))"; done
    echo "  checks against $OLD k$k and between the arms, collect"
    echo "  publish $k: trading-results main + branch results/symbol-change-rerun-k$k"
  done
}

ren_failed() { REN_OK=0; log "REN FAILED k$1 at $2 (ABORT line above): the seed goes on with VOL alone; report it, a relaunch retries REN"; }
# VOL decides the seed, so it is finished, read, packed and saved to trading-results before REN starts, and a REN failure (run
# in a subshell, where die ends only that step) never stops it.
cmd_run() { # $1 seed
  seed_ok "${1:-}" || { echo "usage: sh $0 run K   (K in 0..4)" >&2; exit 2; }
  exec 9>"$OUT/chain.lock"; flock -n 9 || die "another chain.sh run holds $OUT/chain.lock"
  rm -rf "$OUT/tmp"/r2_bars.* "$OUT"/v13/warehouse.partial.*   # a restart mid-pull's leftovers, safe under the lock
  log "symbol-change-rerun k$1; SC_SHA=${SC_SHA:-unset} CELL_TIMEOUT=${CELL_TIMEOUT}s"
  pull_image
  guards "$1"; disk_ok || die "disk < ${DISK_MIN_GB}G"
  tool_checks
  build
  pin_image
  stage v13
  pull_lists
  spec_checks "$1"
  volume_files "$1"
  REN_OK=1
  preflight VOL "$1"
  (preflight REN "$1") || ren_failed "$1" preflight
  cell VOL "$1"; reads "$1" VOL; packprep "$1" VOL; collect "$1"
  (publish_private "$1") || log "EARLY SAVE WARN k$1: VOL not pushed to trading-results yet; publish retries it"
  if [ "$REN_OK" = 1 ]; then (cell REN "$1" && reads "$1" REN && packprep "$1" REN) || ren_failed "$1" "cell or reads"; collect "$1"; fi
  with="VOL and REN"; [ "$REN_OK" = 1 ] || with="VOL only"
  log "SYMBOL-CHANGE-RERUN k$1 DONE ($with). Next: sh $EXP/chain.sh publish $1 (trading-results main + branch results/symbol-change-rerun-k$1)."
}

case "$CMD" in
  dry-run) dry_run "${1:-}" ;;
  run) cmd_run "${1:-}" ;;
  stage) seed_ok "${1:-}" || { echo "usage: sh $0 stage K" >&2; exit 2; }; guards "$1"; stage v13; pull_lists ;;
  check) seed_ok "${1:-}" || { echo "usage: sh $0 check K   (K in 0..4)" >&2; exit 2; }; tool_checks; live_lists; spec_checks "$1" ;;
  livelists) live_lists ;;
  pack) pack ;;
  card) card ;;
  collect) seed_ok "${1:-}" || { echo "usage: sh $0 collect K" >&2; exit 2; }; collect "$1" ;;
  publish) seed_ok "${1:-}" || { echo "usage: sh $0 publish K" >&2; exit 2; }; publish "$1" ;;
  entries) entries_extract "${1:?usage: sh $0 entries AUDIT}" ;;
  nss) nss_extract "${1:?usage: sh $0 nss AUDIT}" ;;
  cascade) cascade_extract "${1:?usage: sh $0 cascade AUDIT}" ;;
  listwired) WORK=${TMPDIR:-/tmp}; listwired "${1:?usage: sh $0 listwired SPEC ENTRIES}" "${2:?}" ;;
  tools) tool_checks ;;
  flags) cd "$REPO" && flag_guards && log "BUILD GUARD OK: every code line is in HEAD" ;;
  *) echo "usage: sh $0 {dry-run [K]|run K|check K|livelists|stage K|collect K|publish K|pack|card|entries AUDIT|nss AUDIT|cascade AUDIT|listwired SPEC ENTRIES|tools|flags}" >&2; exit 2 ;;
esac
