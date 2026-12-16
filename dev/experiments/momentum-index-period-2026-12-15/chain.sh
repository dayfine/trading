#!/bin/sh
# momentum-index-period-2026-12-15: a paired 26-year A/B of the macro Momentum Index period (issue #3831). Five Claude
# cloud sessions (docs/howtos/claude_cloud_sessions.md), one per seed K = 0..4, each running two cells:
#
#   mi-REF-kK   the scoring-axes wave's S3 control (the record config at live size), as-built: momentum_period 200,
#               i.e. the mean of the last 200 WEEKLY A-D nets (about 4 years)
#   mi-MI40-kK  REF + ((macro_config ((indicator_thresholds ((momentum_period 40)))))): 40 weekly nets, about the
#               book's 200-day MA of daily net A-D (weinstein-book-reference.md section 2.3)
#
# Pre-registration: PREREG.md beside this file; run notes: README.md. NOT run by its author.
#
# Derived from ../scoring-axes-akr-rerun-2026-12-07/chain.sh (itself from ../scoring-axes-2026-12-07/chain.sh). What
# changed, and nothing else (README "What differs"):
#   - cells: REF then MI40 on every seed; specs are this kit's (make_specs.sh), REF = the wave's sa-S3-kK below its
#     header (specs.md5.txt pins the five wave specs), MI40 = REF + one line;
#   - no tripwire against older cells: both arms run on one SC_SHA and one image per seed. A REFNOTE line records
#     whether REF reproduces the wave's committed sa-S3-kK trades.csv md5 (description only, never a gate);
#   - guards: no source guard, no originals; the build guard is flag_guards: HEAD declares momentum_period, its default
#     is still 200, the strategy still feeds weekly A-D bars (Ad_bars_aggregation.daily_to_weekly) into
#     Ad_series_cache.of_weekly_ad_bars with config.macro_config.indicator_thresholds.momentum_period, and the momentum
#     vote is still the sign of that mean;
#   - MIWIRED (preflight and full cells): the Momentum Index value the audit records at each entry decision differs
#     between REF and MI40 on shared decision dates, i.e. the override reached Ad_series_cache;
#   - reads add MACRODIFF (Fridays whose macro trend differs between the arms) and macrodiff.tsv;
#   - card (dispatcher, after the five publishes): strategy_profile_bin over both arms, reference REF, with section G
#     (--monsters, the v13pit-12710 breakout list in trading-results);
#   - outputs under .sweep-output/momentum-index-period/; publish pushes the public half to
#     results/momentum-index-period-kK.
# Kept as in the akr kit: the SC_SHA guard, the lock, the image pull and IMAGE_PIN, the v13 stage and its R2 retry,
# qlists (the specs name the wave's qlists directory), the pit-v13 list guards, preflight, run_cell, CELL_TIMEOUT, the
# entries / nss / cascade extracts, V6, LIVE, packprep, collect.
#
# One data stage: warehouse v13pit-12710, corpact-2026-11-23, bars data-20261123 (the wave's).
#
# Runs on the session host (POSIX sh) from the session's checkout at SC_SHA (the main commit at launch, which contains
# this kit). Every OCaml step runs in $IMG (default ghcr.io/dayfine/trading-ci:latest) with the checkout mounted at /w.
# Launch (a session's background task is killed at 2 h, so detach):
#   SC_SHA=<sha> setsid nohup sh dev/experiments/momentum-index-period-2026-12-15/chain.sh run K \
#     >> .sweep-output/momentum-index-period/run.out 2>&1 < /dev/null &
#
# Subcommands:
#   sh chain.sh dry-run [K]     derive the lists (under .sweep-output/ only) and print the cells of seed K (all five
#                               without K); runs the spec and list checks. No guards, no container, no network.
#   sh chain.sh run K           lock -> image pull (first launch) -> guards -> list checks + qlists -> spec checks ->
#                               build -> IMAGE_PIN -> v13 stage -> list checks again -> preflight (+ MIWIRED) -> REF ->
#                               MI40 -> extracts -> V6 -> LIVE, MIWIRED, MACRODIFF -> review-pack inputs -> collect
#   sh chain.sh check K         qlists, the spec checks and list checks of seed K
#   sh chain.sh lists | qlists  as in the wave
#   sh chain.sh stage v13 | collect K | publish K    as in the akr kit; publish pushes results/momentum-index-period-kK
#   sh chain.sh pack ARM        REF or MI40 over k0..k4 from TR (dispatcher, after the publishes)
#   sh chain.sh card            the profile card with section G over both arms (dispatcher, after the publishes)
#   sh chain.sh entries | nss | cascade | mival AUDIT     extracts of one trade_audit.sexp
#   sh chain.sh macrodiff REF_MACRO MI40_MACRO           the per-Friday macro-trend difference of two macro_trend.sexp
#
# Resume: finished cells, preflights, extracts and V6 logs are skipped. A relaunch is pinned to the first launch's HEAD
# and to the image of the first successful build.
#
# Cell guard: CELL_TIMEOUT 28,000 s and CELL_GB 7. The wave's S3 walls were 6,388-8,731 s at about 6.1 GB peak RSS.
# R2 credentials (R2_*) come from the environment and are never printed (dev/scripts/r2_bars.sh header).
set -u

CMD=${1:-}; [ $# -gt 0 ] && shift
REPO=${REPO:-$(cd "$(dirname "$0")/../../.." && pwd)}   # the checkout this script sits in
EXP=dev/experiments/momentum-index-period-2026-12-15
WAVE=dev/experiments/scoring-axes-2026-12-07            # the wave: REF's source specs and its committed S3 md5s
SF2Q=dev/experiments/score-floor-2-basfy-rerun-2026-12-05   # qlists.md5.txt (the BASFY-free lists)
PIT=trading/test_data/backtest_scenarios/pit-v13
TWIN_CHECK=trading/devtools/checks/pit_twin_cooccur_check.sh
COMP_MD5=140ae53e42ab75d812ebbe4350fd5688   # md5 of $PIT/composition.md5 as #3734 (0890f9eb9) left it; 58 lists
COMP_N=58
QSYM=BASFY                                  # the quarantined name (#3775), as in the wave
QL=$REPO/.sweep-output/scoring-axes/qlists  # fixed: the wave's specs (so REF's) name it
QREL=../../../.sweep-output/scoring-axes/qlists/composition
QN_WITH=20                                  # schedule lists that hold BASFY (2001-13, 2015-20, 2022)
EXPECT_UNION_Q=9582; EXPECT_LOADED_Q=9597   # every cell here reads the lists minus BASFY
EXPECT_ABSENT="DNGFF HLAN MDFI SYNI"
HOLD_LINE='((liquidity_config ((min_hold_dollar_adv 50000.0))))'   # the last REF override; MI40's line goes after it
MI_LINE='((macro_config ((indicator_thresholds ((momentum_period 40))))))'
arm_lines() { # $1 arm -> its override line (none for REF)
  case $1 in MI40) echo "$MI_LINE" ;; esac
}
ARM_FIELDS="momentum_period indicator_thresholds"
# The section-G reference list: monster_scan breakouts on v13pit-12710 (trading-results 7eeca6e, README beside it).
MONSTERS_GZ=dev/experiments/scoring-axes-2026-12-07/profile-card/capture/breakouts-v13pit-12710.csv.gz
MONSTERS_MD5=334a60d874c38a1a83e7deb23b82a077
PACK_GZ_MAX_MB=95                               # a gzipped file above this is not kept (GitHub's 100 MB limit)
LONG_LINES=1000                                 # a public file at or above this many lines goes private + manifest
OUT=${OUT:-$REPO/.sweep-output/momentum-index-period}
TR=${TR:-$REPO/../trading-results}                    # the session's checkout of dayfine/trading-results
IMG=${IMG:-ghcr.io/dayfine/trading-ci:latest}
PULL=${PULL:-1}             # 1: a first launch (no IMAGE_PIN yet) pulls $IMG; 0: use the local image as is
RUNNER=${RUNNER:-run}       # run: docker run $IMG, checkout at /w (cloud). exec: docker exec into $CTR (local)
CTR=${CTR:-trading-1-dev}
if [ "$RUNNER" = exec ]; then CROOT=${CROOT:-/workspaces/trading-1}; else CROOT=/w; fi
ART=$OUT/art; WORK=$OUT/work; LOG=$OUT/chain.log
CELL_TIMEOUT=${CELL_TIMEOUT:-28000}
CELL_GB=7; MEM_RESERVE_GB=3
DISK_MIN_GB=${DISK_MIN_GB:-8}
# The wave's NEED + 6a2048f4a (#3788, the wave kit: REF's source specs) + 2baf85e63 (#3814, card section G).
NEED="20824663d 8ee1ed797 e8e047ff9 c649c6dbf 6a6f89de8 96b4eb2b6 0890f9eb9 7671cf519 5fd37382a 52fa6b4f3 d0083593d 1033bbf10 e74bc1681 2983bfa89 aa53870a1 6a2048f4a 2baf85e63"
SEEDS="0 1 2 3 4"
cells_of() { echo "REF MI40"; }
KINDS="actual.sexp trades.csv splits.csv params.sexp summary.sexp trade_audit.sexp open_positions.csv force_liquidations.sexp equity_curve.csv macro_trend.sexp final_prices.csv"

# The one data stage. Sets the names, the expected counts and the directories of stage $1.
use_stage() {
  case $1 in
    v13) WH_NAME=v13pit-12710; CA_NAME=corpact-2026-11-23; BARS_NAME=data-20261123; EXPECT_WH=12710; EXPECT_DIV=
         MMAP_HANDLES=16000; DISK_STAGE_GB=${DISK_STAGE_GB_V13:-16} ;;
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
  else git -c user.name=momentum-index-period-chain -c user.email=noreply@anthropic.com -C "$gd" "$@"; fi; }
spec_of() { echo "$REPO/$EXP/specs/mi-$1-k$2.sexp"; }   # $1 cell (REF, MI40), $2 seed: this kit's file
src_of() { echo "$REPO/$WAVE/specs/sa-S3-k$1.sexp"; }    # REF's source: the wave's S3 of seed $1
ctrl_of() { case $1 in MI40) echo REF ;; *) echo - ;; esac; }   # the PREREG paired read
img_id() { docker image inspect -f '{{.Id}}' "$IMG" 2>/dev/null | cut -c1-19; }
pinned_id() { sed -n 's/.*\] IMAGE_PIN .* \(sha256:[0-9a-f]*\)$/\1/p' "$LOG" 2>/dev/null | head -1; }
# Price-bearing files to trading-results only; mark-free ones also to the public half (long ones: manifest).
classify() {
  case $1 in
    *-trade_audit.sexp) echo skip ;;   # raw, large; kept only gzipped below
    *-trade_audit.sexp.gz|*-trade_audit_report.md|*-trade_audit_report.html|*.packprep.log) echo private ;;
    *-actual.sexp|*-summary.sexp|*-params.sexp|*-macro_trend.sexp|*-entries.tsv|*-nss.tsv|*-cascade.tsv|*-absent.txt|*.rss|*.validator.log|*.v6diff-*.log|*-trades.md5.txt|*-mival.tsv|*-macrodiff.tsv) echo public ;;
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
# The build guard (PREREG "Build"): what MI40's one line means must not have moved since the kit was written. HEAD must
# declare the field, keep its default at 200 (so REF is the as-built index), still aggregate daily A-D bars to weekly
# before the cache, still pass the config's momentum_period into Ad_series_cache.of_weekly_ad_bars, and still vote on
# the sign of the mean (Bullish above 0, else Bearish).
flag_guards() {
  g() { git grep -q "$1" HEAD -- "$2" || die "HEAD lacks '$1' in $2 ($3)"; }
  g 'momentum_period : int;' trading/analysis/weinstein/macro/lib/macro_types.mli 'the field'
  g 'momentum_period = 200;' trading/analysis/weinstein/macro/lib/macro_types.ml 'the default 200: REF is the as-built index'
  g 'Ad_bars_aggregation.daily_to_weekly ad_bars' trading/trading/weinstein/strategy/lib/weinstein_strategy.ml 'weekly A-D bars into the cache'
  g '~momentum_period:config.macro_config.indicator_thresholds.momentum_period' trading/trading/weinstein/strategy/lib/weinstein_strategy.ml 'the config reaches Ad_series_cache'
  g 'let period = min t.momentum_period k in' trading/trading/weinstein/strategy/lib/ad_series_cache.ml 'the mean of the last momentum_period nets'
  g 'if Float.(ma > 0.0) then' trading/analysis/weinstein/macro/lib/macro_indicators.ml 'the vote is the sign of the mean'
  g 'let apply_overrides' trading/trading/backtest/lib/overlay_validator.ml 'the deep merge'
  g 'monsters =' trading/trading/backtest/strategy_profile/bin/strategy_profile_bin.ml 'card section G (#3814)'
}
guards() {
  cd "$REPO" || exit 1
  [ "$(git rev-parse --is-shallow-repository)" = true ] && git fetch -q --unshallow origin main
  git fetch -q origin main
  [ -n "${SC_SHA:-}" ] || die "SC_SHA unset (the launch brief names the one SHA all five sessions run)"
  sc=$(git rev-parse --verify -q "$SC_SHA^{commit}") || die "SC_SHA $SC_SHA is not a commit here"
  [ "$(git rev-parse HEAD)" = "$sc" ] || die "HEAD $(git rev-parse --short HEAD) is not SC_SHA $SC_SHA (git checkout $SC_SHA first)"
  git merge-base --is-ancestor "$sc" origin/main || die "SC_SHA $SC_SHA is not on origin/main"
  prev=$(sed -n 's/.*\] HEAD=\([0-9a-f]*\) .*/\1/p' "$LOG" | head -1)
  [ -z "$prev" ] || [ "$prev" = "$(git rev-parse --short=9 HEAD)" ] || die "HEAD differs from this chain.log's earlier HEAD=$prev"
  for c in $NEED; do git merge-base --is-ancestor "$c" HEAD || die "HEAD lacks $c"; done
  [ -z "$(git status --porcelain --untracked-files=no)" ] || die "checkout dirty"
  [ -f "$EXP/PREREG.md" ] && [ -f "$EXP/README.md" ] || die "$EXP not in the checkout (run kit not merged?)"
  flag_guards
  m=$(mem_gb); iid=$(img_id); pid=$(pinned_id)
  [ -n "$iid" ] || die "docker image inspect $IMG gave no Id"
  [ -z "$pid" ] || [ "$pid" = "$iid" ] || die "image $IMG is $iid, but this chain.log's IMAGE_PIN is $pid"
  log "HEAD=$(git rev-parse --short=9 HEAD) image=$IMG $iid mem=${m:-?}G par=$(par_n); build guard OK (momentum_period 200 default, weekly A-D bars, config -> Ad_series_cache, sign vote)"
  [ "${m:-0}" -ge $((CELL_GB + MEM_RESERVE_GB)) ] || die "MemTotal ${m:-?} GB < $((CELL_GB + MEM_RESERVE_GB)) (a cell peaks near 6.1 GB)"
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
  if [ -f "$WH.done" ]; then $R2 verify-dir --dir "$WH" --name "$WH_NAME" >> "$WORK/r2.log" 2>&1 || die "warehouse $WH_NAME verify failed"
  else rm -rf "$WH"; mkdir -p "$SD"
    log "PULL warehouse $WH_NAME"; r2_retry "warehouse $WH_NAME" "$WH" pull-dir --dest "$WH" --name "$WH_NAME" || die "pull-dir $WH_NAME ($R2_TRIES attempts)"
    touch "$WH.done"; fi
  n=$(grep -c '(symbol ' "$WH/manifest.sexp"); [ "$n" = "$EXPECT_WH" ] || die "$WH_NAME manifest has $n entries, expected $EXPECT_WH"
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
  dk "dune build trading/backtest/scenarios/scenario_runner.exe trading/backtest/validation/bin/post_run_validator_cli.exe trading/backtest/validation/bin/validator_diff.exe > $(cpath "$WORK")/build.log 2>&1" \
    || die "build failed (work/build.log; README \"Image\" for the fallback)"
  log "BUILD_DONE"
}

# ----------------------------------------------------------------------------------------------------------- qlists
# The basfy kit's derivation, unchanged but for the output directory: the 27 lists the schedule names, each the
# committed pit-v13 list with BASFY's one entry deleted (lists without BASFY copied byte for byte). Every result must
# match that kit's committed qlists.md5.txt, hold no BASFY, and differ from its source in BASFY's lines only.
q_years() { seq 1999 2025; }
qlists() {
  qd=$QL/composition; mkdir -p "$qd"; nw=0
  for y in $(q_years); do f=top-3000-$y.sexp; src=$REPO/$PIT/composition/$f; dst=$qd/$f
    [ -s "$src" ] || die "qlists: missing $src"
    awk -v s="$QSYM" '
      function bal(l,   o, c) { o = gsub(/\(/, "(", l); c = gsub(/\)/, ")", l); return o - c }
      skip { b += bal($0); if (b <= 0) { skip = 0; if (b < 0) { bad = 1 } } next }
      index($0, "   ((symbol " s ") ") == 1 { skip = 1; b = bal($0); n++; if (b <= 0) { skip = 0; if (b < 0) bad = 1 } next }
      index($0, "(((symbol " s ") ") { bad = 1 }
      { print }
      END { if (bad || n > 1) exit 3 }' "$src" > "$dst.tmp" || die "qlists: $f: $QSYM entry not deletable as a middle entry"
    mv "$dst.tmp" "$dst"
    if grep -q "(symbol $QSYM)" "$src"; then nw=$((nw + 1))
      d=$(diff "$src" "$dst" | grep -c '^<'); a=$(diff "$src" "$dst" | grep -c '^>')
      [ "$a" = 0 ] && [ "$d" -ge 1 ] && [ "$d" -le 3 ] || die "qlists: $f differs from its source by -$d +$a lines"
    else cmp -s "$src" "$dst" || die "qlists: $f (no $QSYM) is not a byte copy"; fi
    ! grep -q "(symbol $QSYM)" "$dst" || die "qlists: $f still holds $QSYM"
    want=$(awk -v p="$f" '$2 == p { print $1 }' "$REPO/$SF2Q/qlists.md5.txt")
    [ "$(md5_of "$dst")" = "$want" ] || die "qlists: $f md5 $(md5_of "$dst"), expected ${want:-none} ($SF2Q/qlists.md5.txt)"
  done
  [ "$nw" = "$QN_WITH" ] || die "qlists: $nw source lists hold $QSYM, expected $QN_WITH"
  log "QLISTS OK: 27 lists under $(echo "$qd" | sed "s#^$REPO/##") match $SF2Q/qlists.md5.txt ($nw had $QSYM, deleted; $((27 - nw)) copied)"
}



# ------------------------------------------------------------------------------------------------------- spec checks
# Normalised content: comments, the name and description lines and all whitespace dropped.
norm() { sed -e 's/;;.*$//' -e '/^((name "/d' -e '/^ (description "/d' ${1:+"$1"} | tr -d ' \t\n'; }   # $1 file, or stdin
sched_lists() { sed -n 's#^  ([0-9-]* "\([^"]*/top-[0-9]*-[0-9]*\.sexp\)")$#\1#p' "$1"; }
field_n() { norm "$1" | grep -o "$2" | wc -l | tr -d ' '; }
spec_checks() { # $1 seed
  src=$(src_of "$1"); rel=${src#"$REPO"/}; [ -s "$src" ] || die "missing $src"
  # REF's source is the wave's spec byte for byte (specs.md5.txt)
  want=$(awk -v p="$rel" '$2 == p { print $1 }' "$REPO/$EXP/specs.md5.txt")
  [ -n "$want" ] && [ "$(md5_of "$src")" = "$want" ] || die "$rel md5 $(md5_of "$src"), expected ${want:-no line} (specs.md5.txt)"
  ref=$(spec_of REF "$1"); mi=$(spec_of MI40 "$1"); [ -s "$ref" ] && [ -s "$mi" ] || die "missing $ref or $mi (sh make_specs.sh)"
  # REF = the wave's S3 below the name and description; MI40 = REF + exactly one line after the hold line
  [ "$(norm "$ref")" = "$(norm "$src")" ] || die "$ref is not $rel below its name and description"
  [ "$(grep -v '^;;' "$mi" | grep -cF "$MI_LINE")" = 1 ] || die "$mi: the line $MI_LINE must be there once"
  nr=$(grep -v '^;;' "$ref" | wc -l | tr -d ' '); nm=$(grep -v '^;;' "$mi" | wc -l | tr -d ' ')
  [ "$nm" = $((nr + 1)) ] || die "$mi has $nm body lines, $ref has $nr (expected exactly 1 more)"
  want=$(norm "$ref" | sed "s#$(printf '%s' "$HOLD_LINE" | tr -d ' ')#&$(echo "$MI_LINE" | tr -d ' ')#")
  [ "$(norm "$mi")" = "$want" ] || die "$mi is not $ref plus $MI_LINE after the last override"
  for c in $(cells_of "$1"); do s=$(spec_of "$c" "$1")
    grep -q "^((name \"mi-$c-k$1\")" "$s" || die "$s: name is not mi-$c-k$1"
    case "$(norm "$s")" in *'((require_structural_stoptrue))'*) ;; *) die "$s lacks ((require_structural_stop true))" ;; esac
    case "$(norm "$s")" in *"((screening_config((tiebreak_seed$1))))"*) ;; *) die "$s lacks tiebreak_seed $1" ;; esac
    case "$(norm "$s")" in *'((macro_config((breadth_direction((enabledtrue))))))'*) ;; *) die "$s lacks the record's breadth_direction line" ;; esac
    [ "$(field_n "$s" momentum_period)" = "$([ "$c" = MI40 ] && echo 1 || echo 0)" ] || die "$s: momentum_period set $(field_n "$s" momentum_period) times"
    [ "$(sched_lists "$s" | grep -c "^$QREL/top-3000-")" = 27 ] || die "$s: expected 27 schedule lines under $QREL"
    grep -q 'universe_path "pit-v13/composition/top-3000-' "$s" || die "$s: universe_path is not a pit-v13 top-3000 list"
    ! grep -qi 'sp500' "$s" || die "$s names an sp500 universe (universe-discipline.md)"
    ! list_syms "$s" | grep -qx "$QSYM" || die "$s: $QSYM is in a schedule list"
    for l in $(sched_lists "$s"); do [ -s "$REPO/trading/test_data/backtest_scenarios/$l" ] || die "$s: $l not in the checkout (sh chain.sh qlists)"; done
    un=$(universe_n "$s"); ln=$(loaded_n "$s")
    [ "$un" = "$EXPECT_UNION_Q" ] && [ "$ln" = "$EXPECT_LOADED_Q" ] || die "$s: schedule union $un / loads $ln, expected $EXPECT_UNION_Q / $EXPECT_LOADED_Q"
  done
  log "SPEC CHECKS OK k$1: REF = the wave's sa-S3-k$1 (specs.md5.txt) below name and description; MI40 = REF + $MI_LINE; union/loads $EXPECT_UNION_Q/$EXPECT_LOADED_Q"
}

# ------------------------------------------------------------------------------------------------------- list checks
# The source lists are #3727's twin repair as re-nested by #3734 (unchanged checks), and the derived lists are qlists'.
list_checks() {
  cm=$REPO/$PIT/composition.md5
  [ "$(md5_of "$cm")" = "$COMP_MD5" ] || die "$PIT/composition.md5 md5 $(md5_of "$cm"), expected $COMP_MD5 (#3734)"
  n=$(wc -l < "$cm" | tr -d ' '); [ "$n" = "$COMP_N" ] || die "$PIT/composition.md5 has $n lines, expected $COMP_N"
  nf=$(find "$REPO/$PIT/composition" -name '*.sexp' | wc -l | tr -d ' ')
  [ "$nf" = "$COMP_N" ] || die "$PIT/composition/ holds $nf lists, expected $COMP_N"
  while read -r h f; do
    [ "$(md5_of "$REPO/$PIT/composition/$f")" = "$h" ] || die "$PIT/composition/$f does not match composition.md5"
  done < "$cm"
  tc=$(cd "$REPO" && sh "$TWIN_CHECK" 2>&1) || { printf '%s\n' "$tc"; die "$TWIN_CHECK FAILED"; }
  printf '%s\n' "$tc" | grep -q '^OK: pit-v13: no pit-v12 twin pair co-occurs' || die "$TWIN_CHECK did not check pit-v13 against pit-v12"
  log "LIST CHECKS OK: composition.md5 $COMP_MD5 ($COMP_N lists match); $(printf '%s\n' "$tc" | tail -1)"
  qlists
}
list_syms() { for l in $(sched_lists "$1"); do sed -n 's/.*(symbol \([^)]*\)).*/\1/p' "$REPO/trading/test_data/backtest_scenarios/$l"; done; }
universe_n() { list_syms "$1" | sort -u | wc -l | tr -d ' '; }
loaded_n() { { list_syms "$1"; cat "$REPO/$PIT/warehouse-extras.txt"; } | sort -u | wc -l | tr -d ' '; }
absent_syms() { sed -n 's/.*(symbol *\([^) ]*\)).*/\1/p' "$WH/manifest.sexp" | LC_ALL=C sort -u > "$WORK/manifest-$STAGE.txt"
  { list_syms "$1"; cat "$REPO/$PIT/warehouse-extras.txt"; } | LC_ALL=C sort -u | LC_ALL=C comm -23 - "$WORK/manifest-$STAGE.txt"; }

# ------------------------------------------------------------------------------------------------------------- cells
runner() { # $1 spec dir, $2 log, $3 prefix (time and timeout), $4 extra runner flags; the stage set by use_stage
  dk "TRADING_DATA_DIR=$(cpath "$TD") TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 SNAPSHOT_MAX_MMAP_HANDLES=$MMAP_HANDLES $3 ./_build/default/trading/backtest/scenarios/scenario_runner.exe --dir $(cpath "$1") --fixtures-root $CROOT/trading/test_data/backtest_scenarios --snapshot-dir $(cpath "$WH") --no-emit-all-eligible ${4:-} --progress-every 26 --parallel 1 > $(cpath "$2") 2>&1; echo exit=\$? >> $(cpath "$2")"
}
out_of() { hpath "$(grep 'Output root' "$1" | tail -1 | sed 's/.*: //')"; }   # $1 runner log -> the output root
rm_root() { case $1 in */dev/backtest/scenarios-*) rm -rf "$1" ;; esac; }   # never anything but a runner's own root


# Three months of each cell (2000-01-03 .. 2000-03-31) on the v13 stage, as in the wave: the spec parses at this build,
# params.sexp carries the cash, the live-size lines, the arm's line in that arm only and the schedule's union, and the
# cache loads the expected symbol count with exactly the quarantine four absent. Each cell's Momentum Index values at its
# entry decisions go to work/ for the MIWIRED preflight gate.
preflight() { # $1 seed
  for c in $(cells_of "$1"); do name=mi-$c-k$1; pd=$WORK/preflight-$name; s=$(spec_of "$c" "$1")
    if logged "PREFLIGHT_OK $name "; then log "SKIP preflight $name (done)"; continue; fi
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
    case "$p" in *require_structural_stopfalse*) die "preflight $name: params carries require_structural_stop false (all cells keep the gate)" ;; esac
    hold=$(printf '%s' "$HOLD_LINE" | tr -d ' '); al=$(arm_lines "$c" | tr -d ' \n')
    case "$p" in *"$hold$al)"*) ;; *) die "preflight $name: params.sexp does not end its overrides with the hold line${al:+ then $al}" ;; esac
    if [ "$(ctrl_of "$c")" = - ]; then for fd in $ARM_FIELDS; do case "$p" in *"$fd"*) die "preflight $name: the control's params carry $fd" ;; esac; done
    else log "ARM $name: params.sexp carries $(arm_lines "$c")"; fi
    us=$(echo "$p" | sed -n 's/.*(universe_size\([0-9]*\)).*/\1/p'); ue=$(universe_n "$s")
    [ "$us" = "$ue" ] || die "preflight $name: params universe_size $us, expected the schedule's union $ue"
    cache=$(grep -h 'Panel_runner: snapshot cache hits' "$pd.log" | tail -1)
    nsy=$(echo "$cache" | sed -n 's/.* n_symbols=\([0-9]*\) .*/\1/p'); na=$(echo "$cache" | sed -n 's/.*n_symbols_absent=\([0-9]*\).*/\1/p')
    le=$(loaded_n "$s")
    t=mi-$c-k$1; absent_syms "$s" > "$ART/$t-absent.txt"; ab=$(wc -l < "$ART/$t-absent.txt" | tr -d ' ')
    log "ABSENT $name: $ab of $le loadable names not in the $WH_NAME manifest (art/$t-absent.txt)"
    [ "$nsy" = "$le" ] && [ -n "$na" ] && [ "$na" -le "$ab" ] \
      || die "preflight $name: n_symbols=$nsy n_symbols_absent=$na (expected $le and at most the $ab names of art/$t-absent.txt)"
    [ "$le" = "$EXPECT_LOADED_Q" ] || die "preflight $name: loads $le, expected $EXPECT_LOADED_Q"
    [ "$(tr '\n' ' ' < "$ART/$t-absent.txt" | sed 's/ $//')" = "$EXPECT_ABSENT" ] \
      || die "preflight $name: absent names '$(tr '\n' ' ' < "$ART/$t-absent.txt")', expected '$EXPECT_ABSENT'"
    mival_extract "$po/$name/trade_audit.sexp" > "$WORK/preflight-$name.mival.tsv" || die "preflight $name: mival extract failed"
    rm_root "$po"; log "PREFLIGHT_OK $name ($(( $(date +%s) - t0 ))s, initial_cash=$ic, universe_size=$us, n_symbols=$nsy absent=$na)"
  done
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



# -------------------------------------------------------------------------------------------------- MIWIRED, REFNOTE
# The Momentum Index value each entry decision saw, from the audit's macro_indicators ("Momentum index positive (X)" or
# "... negative (X)"): one row per decision date (the first entry record of that date; every record of a date carries
# the same macro reading).
mival_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'decision_date\tmomentum_index\n'
  audit_records "$1" | awk '
    /^\(\(entry \(/ {
      d = ""; v = ""
      if (match($0, /\(entry_date [0-9-]+\)/)) d = substr($0, RSTART + 12, RLENGTH - 13)
      if (match($0, /Momentum index (positive|negative) \([-0-9.]+\)/)) { v = substr($0, RSTART, RLENGTH); sub(/.*\(/, "", v); sub(/\)$/, "", v) }
      if (d != "" && v != "" && !(d in seen)) { seen[d] = 1; print d "\t" v } }' | LC_ALL=C sort
}
# "<shared dates> <dates whose value differs>" of two mival TSVs.
mival_cmp() { awk -F'\t' 'FNR == 1 { f++; next } f == 1 { a[$1] = $2; next } ($1 in a) { n++; if ($2 != a[$1]) d++ } END { print n + 0, d + 0 }' "$1" "$2"; }
# Preflight form (hard gate): with a shared decision date in the three months, the values must differ on at least one;
# with none, the check falls to the full cells (reads).
mival_gate_pre() { # $1 seed
  r=$WORK/preflight-mi-REF-k$1.mival.tsv; m=$WORK/preflight-mi-MI40-k$1.mival.tsv
  [ -f "$r" ] && [ -f "$m" ] || die "MIWIRED k$1: preflight mival files missing"
  mc=$(mival_cmp "$r" "$m"); ns=${mc% *}; nd=${mc#* }
  if [ "$ns" = 0 ]; then log "MIWIRED k$1 preflight: no shared entry decision date in the three months; checked on the full cells"
  elif [ "$nd" = 0 ]; then die "MIWIRED k$1 preflight: the Momentum Index is identical on all $ns shared decision dates; the override does not reach Ad_series_cache"
  else log "MIWIRED k$1 preflight: the Momentum Index differs on $nd of $ns shared decision dates"; fi
}
# Description only, never a gate (PREREG "No tripwire"): does REF reproduce the wave's committed sa-S3-kK trades.csv?
refnote() { # $1 seed
  w=$REPO/$WAVE/results/k$1/sa-S3-k$1-s0-trades.md5.txt; got=$(cat "$ART/mi-REF-k$1-s0-trades.md5.txt")
  if [ ! -s "$w" ]; then log "REFNOTE k$1: no committed wave md5 at $w"
  elif [ "$(cut -c1-32 "$w")" = "$got" ]; then log "REFNOTE k$1: REF trades.csv md5 $got = the wave's sa-S3-k$1 (description only)"
  else log "REFNOTE k$1: REF trades.csv md5 $got differs from the wave's sa-S3-k$1 $(cut -c1-32 "$w") (description only; both arms share this build)"; fi
}

# REF, then MI40; never side by side.
cells() { # $1 seed
  use_stage v13; log "CELLS k$1: $(cells_of "$1") in this order (PAR $(par_n), unused)"
  for c in $(cells_of "$1"); do
    run_cell "mi-$c-k$1-s0" "mi-$c-k$1" "$ART" "$(spec_of "$c" "$1")" "" \
      || die "CELL FAILED mi-$c-k$1-s0 (art/mi-$c-k$1-s0.log); a relaunch re-runs only unfinished cells"
    disk_ok || die "disk < ${DISK_MIN_GB}G"
    [ "$c" = REF ] && refnote "$1"
  done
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
# date (PREREG liveness). Prints "<only in $1> <only in $2>".
diff_longs() { awk -F'\t' 'FNR == 1 { f++ } $4 == "placed" && $5 == "Long" { k = $2 FS $3; if (f == 1) a[k] = 1; else { b[k] = 1; if (!(k in a)) nb++ } }
    END { for (k in a) if (!(k in b)) na++; print na + 0, nb + 0 }' "$1" "$2"; }
entries_line() { # $1 entries.tsv
  awk -F'\t' '$4 == "placed" { n++; if ($5 == "Long") l++; k[$7]++ } $4 == "skipped" { s++ } END {
      printf "placed %d (long %d) placed_Buffer_fallback %d (%.1f%%) skipped %d", n, l, k["Buffer_fallback"], (n ? 100 * k["Buffer_fallback"] / n : 0), s }' "$1"
}
cascade_line() { # $1 cascade.tsv
  awk -F'\t' 'NR > 1 { n++; if ($4 + 0 < 20) c++; if ($4 + 0 == 0) z++ } END { printf "%d Fridays, long_grade_admitted < 20 on %d, = 0 on %d", n, c, z }' "$1"
}



# ---------------------------------------------------------------------------------------------------- MACRODIFF
# The mechanism read (PREREG "Mechanism read"): the Fridays whose macro reading differs between REF ($1) and MI40 ($2),
# from the two macro_trend.sexp files, joined on date. Prints a TSV of the differing Fridays (trend or breadth_state).
macro_rows() { sed -n 's/.*(date \([0-9-]*\)) (trend \([A-Za-z]*\))\( (breadth_state \([A-Za-z_]*\))\)\{0,1\}.*/\1 \2 \4/p' "$1"; }   # one Friday per line (sexp_hum)
macrodiff() { # $1 REF macro_trend.sexp, $2 MI40 macro_trend.sexp -> stdout TSV
  [ -s "$1" ] && [ -s "$2" ] || { echo "macrodiff: missing $1 or $2" >&2; return 1; }
  macro_rows "$1" > "$WORK/macro.r.$$"; macro_rows "$2" > "$WORK/macro.m.$$"
  printf 'date\tref_trend\tmi40_trend\tref_breadth\tmi40_breadth\n'
  awk 'FNR == 1 { f++ } f == 1 { t[$1] = $2; b[$1] = $3; next }
       ($1 in t) && (t[$1] != $2 || b[$1] != $3) { print $1 "\t" t[$1] "\t" $2 "\t" b[$1] "\t" $3 }' "$WORK/macro.r.$$" "$WORK/macro.m.$$"
  rm -f "$WORK/macro.r.$$" "$WORK/macro.m.$$"
}
macrodiff_line() { # $1 macrodiff.tsv, $2 REF macro_trend.sexp
  n=$(macro_rows "$2" | wc -l | tr -d ' ')
  awk -F'\t' -v n="$n" 'NR > 1 { if ($2 != $3) { t++; k[$2 ">" $3]++; y[substr($1, 1, 4)]++ } else b++ }
    END { printf "%d of %d Fridays differ in trend (", t + 0, n; s = ""; for (x in k) { printf "%s%s %d", s, x, k[x]; s = ", " }
          printf "), %d more in breadth_state only; trend-differing Fridays by year:", b + 0
          for (x in y) printf " %s:%d", x, y[x]; printf "\n" }' "$1"
}

reads() { # $1 seed: extracts, V6 (MI40 vs REF), LIVE, MIWIRED and MACRODIFF, each skipped once written
  for c in $(cells_of "$1"); do t=mi-$c-k$1-s0
    [ -s "$ART/$t-entries.tsv" ] || { entries_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-entries.tsv" || die "ENTRIES $t: extract FAILED"; }
    [ -s "$ART/$t-nss.tsv" ] || { nss_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-nss.tsv" || die "NSS $t: extract FAILED"; }
    [ -s "$ART/$t-cascade.tsv" ] || { cascade_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-cascade.tsv" || die "CASCADE $t: extract FAILED"; }
    [ -s "$ART/$t-mival.tsv" ] || { mival_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-mival.tsv" || die "MIVAL $t: extract FAILED"; }
    log "EXTRACT $t: $(entries_line "$ART/$t-entries.tsv") | No_structural_stop skips $(awk -F'\t' 'NR > 1 { s += $2 } END { print s + 0 }' "$ART/$t-nss.tsv") | cascade $(cascade_line "$ART/$t-cascade.tsv")"
  done
  ct=mi-REF-k$1-s0; at=mi-MI40-k$1-s0; v=$ART/$at.v6diff-REF.log
  [ -s "$v" ] || dk "./_build/default/trading/backtest/validation/bin/validator_diff.exe -check V6 -report pair=$(cpath "$ART")/$ct-validator.sexp.sexp -report arm=$(cpath "$ART")/$at-validator.sexp.sexp > $(cpath "$v") 2>&1; echo exit=\$? >> $(cpath "$v")"
  same=differ; cmp -s "$ART/$ct-trades.csv" "$ART/$at-trades.csv" && same=IDENTICAL
  log "PAIR k$1 MI40 vs REF: trades.csv $same; V6 $(tail -1 "$v")"
  dl=$(diff_longs "$ART/$ct-entries.tsv" "$ART/$at-entries.tsv"); so=${dl% *}; fo=${dl#* }
  log "LIVE k$1 MI40: $(( so + fo )) placed long entries differ from REF ($so REF-only, $fo MI40-only; description, PREREG \"Liveness\")"
  mc=$(mival_cmp "$ART/$ct-mival.tsv" "$ART/$at-mival.tsv"); ns=${mc% *}; nd=${mc#* }
  if [ "$nd" -gt 0 ]; then log "MIWIRED k$1: the Momentum Index differs on $nd of $ns shared entry decision dates"
  else log "MIWIRED FAIL k$1: the Momentum Index differs on 0 of $ns shared decision dates; MI40 k$1 is INVALID unless traced (PREREG)"; fi
  md=$ART/$at-macrodiff.tsv
  [ -s "$md" ] || macrodiff "$ART/$ct-macro_trend.sexp" "$ART/$at-macro_trend.sexp" > "$md" || die "MACRODIFF k$1: FAILED"
  log "MACRODIFF k$1: $(macrodiff_line "$md" "$ART/$ct-macro_trend.sexp") (art/$at-macrodiff.tsv)"
}

# ------------------------------------------------------------------------------------------------ review-pack inputs
# As in the model: per cell, the trade_audit_report (.md and .html) and the audit gzipped, all PRIVATE. A failure here
# is logged and does not stop the session.
packprep() { # $1 seed
  log "PACKPREP k$1: build trade_audit_report_bin"; nobin=
  dk "dune build trading/backtest/bin/trade_audit_report_bin.exe > $(cpath "$WORK")/build-pack.log 2>&1" \
    || { log "PACKPREP WARN k$1: trade_audit_report_bin build failed (work/build-pack.log); no reports"; nobin=1; }
  for c in $(cells_of "$1"); do t=mi-$c-k$1-s0; [ -f "$ART/$t.packprep.ok" ] && { log "SKIP packprep $t (done)"; continue; }
    pd=$WORK/pack-$t; rm -rf "$pd"; mkdir -p "$pd"
    for f in trades.csv trade_audit.sexp summary.sexp equity_curve.csv open_positions.csv final_prices.csv; do
      [ -f "$ART/$t-$f" ] && cp "$ART/$t-$f" "$pd/$f"; done
    if [ -z "${nobin:-}" ]; then
      dk "timeout 3600 ./_build/default/trading/backtest/bin/trade_audit_report_bin.exe --scenario-dir $(cpath "$pd") --snapshot-dir $(cpath "$WH") --out $(cpath "$ART")/$t-trade_audit_report.md --html $(cpath "$ART")/$t-trade_audit_report.html --benchmark-symbol SPY > $(cpath "$ART")/$t.packprep.log 2>&1; echo exit=\$? >> $(cpath "$ART")/$t.packprep.log"
      [ -s "$ART/$t-trade_audit_report.md" ] || log "PACKPREP WARN $t: no trade_audit_report.md ($t.packprep.log); the pack's audit cards will read n/a"
    fi
    gzip -9 -c "$ART/$t-trade_audit.sexp" > "$ART/$t-trade_audit.sexp.gz" || { log "PACKPREP WARN $t: gzip failed"; rm -f "$ART/$t-trade_audit.sexp.gz"; }
    mb=$(( $(wc -c < "$ART/$t-trade_audit.sexp.gz" 2>/dev/null || echo 0) / 1048576 ))
    if [ "$mb" -gt "$PACK_GZ_MAX_MB" ]; then rm -f "$ART/$t-trade_audit.sexp.gz"
      log "PACKPREP WARN $t: gzipped audit ${mb} MB > $PACK_GZ_MAX_MB MB, not kept (the pack's audit-derived cards read n/a)"; fi
    rm -rf "$pd"; touch "$ART/$t.packprep.ok"
    log "PACKPREP $t: report $([ -s "$ART/$t-trade_audit_report.md" ] && echo yes || echo no), audit.gz $([ -s "$ART/$t-trade_audit.sexp.gz" ] && echo "${mb} MB" || echo no)"
  done
}



# On the dispatcher's machine, after the five publishes: one pack per arm over k0..k4 from the trading-results checkout
# at TR. Host-only (--no-container). DATA = a bar store whose SPY covers 1999- (default $REPO/data).
pack() { # $1 arm
  case "${1:-}" in REF|MI40) ;; *) echo "usage: sh $0 pack REF|MI40" >&2; exit 2 ;; esac
  runs=; for k in $SEEDS; do t=mi-$1-k$k-s0; src=$TR/$EXP/results/k$k
    [ -s "$src/$t-trades.csv" ] || { log "PACK $1: no k$k in $src (not published yet?)"; continue; }
    d=$OUT/pack/$1/k$k; rm -rf "$d"; mkdir -p "$d"
    for f in "$src/$t"-*; do b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; done
    [ -s "$d/trade_audit.sexp.gz" ] && gunzip -f "$d/trade_audit.sexp.gz"
    runs="$runs k$k=$d/"; done
  [ -n "$runs" ] || die "pack $1: no published seed under $TR"
  # shellcheck disable=SC2086
  sh "$REPO/dev/scripts/review_pack.sh" --out "$OUT/review-$1" --no-container --run-kind seed --data-dir "${DATA:-$REPO/data}" \
    --title "Momentum Index period $1 (top-3000 minus BASFY)" $runs || die "review_pack.sh failed for $1"
  log "PACK $1: $OUT/review-$1/site (render: sh dev/scripts/review_pack_render.sh --site $OUT/review-$1/site)"
}

# Card section G (PREREG "Mechanism read"), on the dispatcher's machine after the five publishes: strategy_profile_bin
# over REF and MI40, k0..k4, reference REF, --monsters = the v13pit-12710 breakout list (MONSTERS_GZ in TR, md5
# pinned). The cells' files are copied under $OUT (the container sees only the checkout). Writes $OUT/card/ (tickers:
# private, to trading-results $EXP/card/) and $OUT/card-public/ (--no-tickers: to $EXP/card/ in the results PR).
# DATA = a bar store with GSPC.INDX (default $REPO/data).
card() {
  [ -s "$TR/$MONSTERS_GZ" ] || die "card: no $MONSTERS_GZ in TR=$TR"
  [ "$(md5_of "$TR/$MONSTERS_GZ")" = "$MONSTERS_MD5" ] || die "card: $MONSTERS_GZ md5 $(md5_of "$TR/$MONSTERS_GZ"), expected $MONSTERS_MD5"
  ci=$OUT/cardin; rm -rf "$ci"; mkdir -p "$ci"; gunzip -c "$TR/$MONSTERS_GZ" > "$ci/monsters.csv" || die "card: gunzip"
  cells=; for a in REF MI40; do for k in $SEEDS; do t=mi-$a-k$k-s0; src=$TR/$EXP/results/k$k
    for f in equity_curve.csv trades.csv macro_trend.sexp summary.sexp; do
      [ -s "$src/$t-$f" ] || die "card: missing $src/$t-$f (all five seeds published?)"; cp "$src/$t-$f" "$ci/"; done
    cells="$cells --cell $a:k$k:$(cpath "$ci")/$t"; done; done
  dk "dune build trading/backtest/strategy_profile/bin/strategy_profile_bin.exe > $(cpath "$ci")/build.log 2>&1" || die "card: build (cardin/build.log)"
  for m in card card-public; do nt=; [ "$m" = card-public ] && nt=--no-tickers; rm -rf "${OUT:?}/$m"; mkdir -p "$OUT/$m"
    dk "./_build/default/trading/backtest/strategy_profile/bin/strategy_profile_bin.exe $cells --data-dir $(cpath "${DATA:-$REPO/data}") --reference REF --monsters $(cpath "$ci")/monsters.csv --out-dir $(cpath "$OUT/$m") $nt > $(cpath "$OUT/$m").log 2>&1" \
      || die "card: strategy_profile_bin failed ($m.log)"; done
  log "CARD $OUT/card/card.md (private: trading-results $EXP/card/) and $OUT/card-public/card.md (public: $EXP/card/)"
}


# Public files of LONG_LINES lines or more (entries.tsv, cascade.tsv, macro_trend.sexp) stay in the private half only;
# results/kK/private-manifest.md5 in the public half lists each one's md5, line count and repo path (as in the wave).
collect() { # $1 seed
  k=$1; pub=$OUT/results/k$k/public/$EXP/results/k$k; prv=$OUT/results/k$k/private/$EXP/results/k$k
  rm -rf "$OUT/results/k$k"; mkdir -p "$pub" "$prv"
  for f in "$ART"/mi-*-k"$k"-s0[.-]* "$ART"/mi-*-k"$k"-absent.txt; do [ -f "$f" ] || continue; b=${f##*/}; c=$(classify "$b")
    case $b in *.ok) continue ;; esac
    [ "$c" = skip ] && continue; cp "$f" "$prv/"; [ "$c" = private ] || cp "$f" "$pub/"; done
  man=$pub/private-manifest.md5; echo "# Files kept in dayfine/trading-results at the same path (>= $LONG_LINES lines). md5  lines  path" > "$man"
  for f in "$pub"/*; do b=${f##*/}; [ "$b" = private-manifest.md5 ] && continue
    n=$(wc -l < "$f" | tr -d ' '); [ "$n" -ge "$LONG_LINES" ] || continue
    printf '%s  %s  %s\n' "$(md5_of "$f")" "$n" "$EXP/results/k$k/$b" >> "$man"; rm -f "$f"; done
  cp "$LOG" "$pub/chain-k$k.log"; cp "$WORK"/td-ca-extra-*.txt "$pub/" 2>/dev/null
  log "COLLECT k$k: public $(find "$pub" -type f | wc -l | tr -d ' ') files ($(( $(wc -l < "$man") - 1 )) long files in the manifest), private $(find "$prv" -type f | wc -l | tr -d ' ') files ($OUT/results/k$k)"
}

# The private half into trading-results main (as in the wave), then the public half as one commit on top of HEAD,
# pushed to the branch results/momentum-index-period-kK (the wave's results/<kit>-kK convention). The dispatcher
# opens the results PR from that branch.
publish() { # $1 seed
  k=$1; src=$OUT/results/k$k/private; pubsrc=$OUT/results/k$k/public
  [ -d "$src/$EXP" ] && [ -d "$pubsrc/$EXP" ] || die "nothing collected for k$k (sh chain.sh collect $k)"
  [ -d "$TR/.git" ] && git -C "$TR" remote get-url origin 2>/dev/null | grep -q trading-results || die "no dayfine/trading-results checkout at TR=$TR"
  { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && git -C "$TR" merge -q --ff-only origin/main; } \
    || die "trading-results at $TR does not fast-forward to origin/main"
  cp -R "$src"/. "$TR/"; git -C "$TR" add "$EXP"
  git -C "$TR" diff --cached --quiet || G "$TR" commit -q -m "momentum-index-period k$k: price-bearing and long files" || die "trading-results commit"
  i=0; until git -C "$TR" push -q origin HEAD:main 2>/dev/null; do i=$((i + 1))
    [ "$i" -le 3 ] && G "$TR" pull -q --rebase origin main || die "push trading-results main"; done
  trh=$(git -C "$TR" rev-parse --short=9 HEAD)
  log "PUBLISH k$k private: dayfine/trading-results main at $trh"
  br=results/momentum-index-period-k$k; wt=$OUT/pubwt-k$k
  git -C "$REPO" worktree remove --force "$wt" 2>/dev/null; rm -rf "$wt"; git -C "$REPO" worktree prune
  git -C "$REPO" worktree add -q --detach "$wt" HEAD || die "git worktree add $wt"
  cp -R "$pubsrc"/. "$wt/"; git -C "$wt" add "$EXP/results/k$k"
  G "$wt" commit -q -m "momentum-index-period k$k: public results ($(cells_of "$k"))

Private half: dayfine/trading-results $trh." || die "public commit"
  git -C "$wt" push -q origin "HEAD:refs/heads/$br" || die "push $br (exists already? the dispatcher decides; never forced)"
  log "PUBLISH k$k public: branch $br at $(git -C "$wt" rev-parse --short=9 HEAD)"
  git -C "$REPO" worktree remove --force "$wt"
}


dry_run() { # [$1 seed]
  seeds=${1:-$SEEDS}
  echo "momentum-index-period dry run: no guards, no container, no network; writes only the derived lists under $(echo "$QL" | sed "s#^$REPO/##"). PAR=$(par_n) (cells run one after the other regardless)"
  for k in $seeds; do seed_ok "$k" || { echo "usage: sh $0 dry-run [0..4]" >&2; exit 2; }; done
  list_checks
  use_stage v13
  for k in $seeds; do
    echo "== session k$k (SC_SHA=<sha> sh $EXP/chain.sh run $k)"
    spec_checks "$k"
    echo "  0. image: docker pull $IMG on a first launch (PULL=0 skips); IMAGE_PIN after the first successful build"
    echo "  0. guards: SC_SHA on origin/main, NEED, the build guard (momentum_period 200 default, weekly A-D bars into Ad_series_cache, sign vote)"
    echo "  1. stage v13 ($WH_NAME, $CA_NAME, $BARS_NAME; mmap handles $MMAP_HANDLES), then the list checks and qlists again"
    echo "  2. preflight to 2000-03-31: mi-REF-k$k mi-MI40-k$k (ABSENT = $EXPECT_ABSENT; the MI40 line in MI40 only); MIWIRED preflight"
    echo "  3. cells in order: mi-REF-k$k-s0 (then REFNOTE, description only) mi-MI40-k$k-s0"
    for c in $(cells_of "$k"); do s=$EXP/specs/mi-$c-k$k.sexp; al=$(arm_lines "$c"); [ -n "$al" ] || al="none"
      printf '     cell mi-%s-k%s-s0  spec %s (md5 %s)  union %s, loads %s  arm line: %s\n' \
        "$c" "$k" "$s" "$(md5_of "$REPO/$s")" "$(universe_n "$REPO/$s")" "$(loaded_n "$REPO/$s")" "$al"; done
    echo "  4. extracts (entries, nss, cascade, mival), V6 MI40 vs REF, LIVE, MIWIRED, MACRODIFF -> review-pack inputs"
    echo "     -> collect: public -> $EXP/results/k$k/ (long tables in private-manifest.md5); private -> trading-results $EXP/results/k$k/; end line MOMENTUM-INDEX-PERIOD k$k DONE"
    echo "     -> publish $k: trading-results main + branch results/momentum-index-period-k$k"
  done
  echo "== dispatcher, after all five publishes: pack REF, pack MI40, card (section G, reference REF)"
}

cmd_run() { # $1 seed
  seed_ok "${1:-}" || { echo "usage: sh $0 run K   (K in 0..4)" >&2; exit 2; }
  exec 9>"$OUT/chain.lock"; flock -n 9 || die "another chain.sh run holds $OUT/chain.lock"
  rm -rf "$OUT/tmp"/r2_bars.* "$OUT"/v13/warehouse.partial.*   # a restart mid-pull's leftovers, safe under the lock
  log "momentum-index-period k$1; SC_SHA=${SC_SHA:-unset} CELL_TIMEOUT=${CELL_TIMEOUT}s"
  pull_image
  guards; disk_ok || die "disk < ${DISK_MIN_GB}G"
  list_checks
  spec_checks "$1"
  build
  pin_image
  stage v13
  list_checks
  preflight "$1"
  mival_gate_pre "$1"
  cells "$1"
  reads "$1"
  packprep "$1"
  collect "$1"
  log "MOMENTUM-INDEX-PERIOD k$1 DONE. Next: sh $EXP/chain.sh publish $1 (trading-results main + branch results/momentum-index-period-k$1)."
}

case "$CMD" in
  dry-run) dry_run "${1:-}" ;;
  run) cmd_run "${1:-}" ;;
  stage) case "${1:-}" in v13) guards; stage "$1" ;; *) echo "usage: sh $0 stage v13" >&2; exit 2 ;; esac ;;
  check) seed_ok "${1:-}" || { echo "usage: sh $0 check K   (K in 0..4)" >&2; exit 2; }; list_checks; spec_checks "$1" ;;
  lists) list_checks ;;
  qlists) qlists ;;
  pack) pack "${1:-}" ;;
  card) card ;;
  collect) seed_ok "${1:-}" || { echo "usage: sh $0 collect K" >&2; exit 2; }; collect "$1" ;;
  publish) seed_ok "${1:-}" || { echo "usage: sh $0 publish K" >&2; exit 2; }; publish "$1" ;;
  entries) entries_extract "${1:?usage: sh $0 entries AUDIT}" ;;
  nss) nss_extract "${1:?usage: sh $0 nss AUDIT}" ;;
  cascade) cascade_extract "${1:?usage: sh $0 cascade AUDIT}" ;;
  mival) mival_extract "${1:?usage: sh $0 mival AUDIT}" ;;
  macrodiff) WORK=${TMPDIR:-/tmp}; macrodiff "${1:?usage: sh $0 macrodiff REF_MACRO MI40_MACRO}" "${2:?usage: sh $0 macrodiff REF_MACRO MI40_MACRO}" ;;
  *) echo "usage: sh $0 {dry-run [K]|run K|check K|lists|qlists|stage v13|collect K|publish K|pack ARM|card|entries AUDIT|nss AUDIT|cascade AUDIT|mival AUDIT|macrodiff REF MI40}" >&2; exit 2 ;;
esac
