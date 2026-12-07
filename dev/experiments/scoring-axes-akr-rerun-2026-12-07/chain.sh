#!/bin/sh
# scoring-axes-akr-rerun-2026-12-07: rerun, on a build that carries the dividend plausibility cap (#3791, issue #3790),
# the three scoring-axes cells that held AKR across its corrupt 2005-06-28 dividend row and were credited $6.9-8.4M of
# phantom cash: sa-T2-k3, sa-T4-k4, sa-T2-k4. Two Claude cloud sessions (docs/howtos/claude_cloud_sessions.md), one per
# seed. Pre-registration addendum: PREREG.md beside this file; run notes: README.md. NOT run by its author.
#
#   session k3:  sa-S3-k3 (tripwire, md5 = the wave's committed sa-S3-k3), sa-T2-k3
#   session k4:  sa-S3-k4 (tripwire, md5 = the wave's committed sa-S3-k4), sa-T4-k4, sa-T2-k4
#
# Every spec is the wave's own file, read in place from ../scoring-axes-2026-12-07/specs/ and checked byte for byte
# (specs.md5.txt, and no diff from the wave's SC_SHA 328be0825). The lists are the wave's BASFY-free lists, derived the
# same way into the same directory the specs name (.sweep-output/scoring-axes/qlists/). Same data stage (v13).
#
# Derived from ../scoring-axes-2026-12-07/chain.sh. What changed, and nothing else (README "What differs"):
#   - cells: S3 then T2 on k3; S3 then T4, T2 on k4. No E0, S3u, RC, RG or RL13; no parts / top-N / RGGATE / RLLABEL;
#   - guards: NEED adds 6a2048f4a (#3788, the wave kit) and 328be0825 (the wave's SC_SHA); HEAD must declare
#     dividend_max_price_fraction (#3791); the source guard: since 328be0825 the only commit that touches trading/ is
#     #3791's (any other only by SRC_ALLOW, on the user's word);
#   - the tripwire md5s are the wave's sa-S3-k3 / k4 (= the basfy rerun's sf2q-S3-k3 / k4), pinned in TRIP_MD5_*;
#   - AKRCHECK after each rerun cell against the wave's original cell (orig.md5.txt, read from trading-results): the
#     run is identical before 2005-06-28, and the AKR trade carries less than $100 of dividends (PREREG addendum);
#   - outputs under .sweep-output/scoring-axes-akr/; publish pushes the public half to results/scoring-axes-akr-kK too;
#   - pack T2 / T4 / S3 mixes the rerun cells with the wave's other seeds.
# Kept as in the wave: the SC_SHA guard, the lock, the image pull and IMAGE_PIN, the v13 stage and its R2 retry, qlists,
# the pit-v13 list guards, preflight, run_cell, CELL_TIMEOUT, TRIPWIRE_WAIVE, the entries / nss / cascade extracts, V6,
# LIVE (>= 30), packprep, collect.
#
# One data stage: warehouse v13pit-12710, corpact-2026-11-23, bars data-20261123 (the wave's).
#
# Runs on the session host (POSIX sh) from the session's checkout at SC_SHA (the main commit at launch, which contains
# this kit and #3791). Every OCaml step runs in $IMG (default ghcr.io/dayfine/trading-ci:latest, not pinned by digest:
# the build changed) with the checkout mounted at /w. Launch (a session's background task is killed at 2 h, so detach):
#   SC_SHA=<sha> setsid nohup sh dev/experiments/scoring-axes-akr-rerun-2026-12-07/chain.sh run K \
#     >> .sweep-output/scoring-axes-akr/run.out 2>&1 < /dev/null &
#
# Subcommands:
#   sh chain.sh dry-run [K]     derive the lists (under .sweep-output/ only) and print the cells of seed K (both without
#                               K); runs the spec, tripwire-md5 and list checks. No guards, no container, no network.
#   sh chain.sh run K           lock -> image pull (first launch) -> guards -> originals -> list checks + qlists -> spec
#                               checks -> build -> IMAGE_PIN -> v13 stage -> list checks again -> preflight -> S3 ->
#                               TRIPWIRE (hard gate) -> each arm cell + its AKRCHECK -> extracts -> V6 -> LIVE ->
#                               review-pack inputs -> collect
#   sh chain.sh check K         qlists, the spec checks, the tripwire-md5 checks and list checks of seed K
#   sh chain.sh lists | qlists  as in the wave
#   sh chain.sh originals K     verify the wave's original cells of seed K in the trading-results checkout at TR
#   sh chain.sh qcheck ARM K [TRADES EQUITY]   AKRCHECK of one rerun cell (default: art/ of this run) against the
#                               wave's original sa-ARM-kK in TR. No guards, no container.
#   sh chain.sh stage v13 | collect K | publish K    as in the wave; publish also pushes results/scoring-axes-akr-kK
#   sh chain.sh pack ARM        S3, T4 or T2 over k0..k4: this kit's cells where it reran them, the wave's otherwise
#   sh chain.sh entries | nss | cascade AUDIT     the wave's extracts of one trade_audit.sexp
#
# TRIPWIRE_WAIVE="<reason>" as in the wave (on the user's word only; a waived seed is invalid unless the cause is traced).
# SRC_ALLOW="<sha> ..." lets the source guard accept other commits that touch trading/ since 328be0825 (on the user's
# word only; logged; the tripwire then carries the build check alone).
#
# Resume: as in the wave (finished cells, a logged TRIPWIRE MATCH / WAIVED, logged AKRCHECKs, preflights, extracts and
# V6 logs are skipped). A relaunch is pinned to the first launch's HEAD and to the image of the first successful build.
#
# Cell guard: CELL_TIMEOUT 28,000 s and CELL_GB 7. The wave's walls for these cells: S3 7,339 / 7,034 s (k3 / k4), T2
# 6,680 / 6,724 s, T4-k4 6,524 s, at about 6.1 GB peak RSS.
# R2 credentials (R2_*) come from the environment and are never printed (dev/scripts/r2_bars.sh header).
set -u

CMD=${1:-}; [ $# -gt 0 ] && shift
REPO=${REPO:-$(cd "$(dirname "$0")/../../.." && pwd)}   # the checkout this script sits in
EXP=dev/experiments/scoring-axes-akr-rerun-2026-12-07
WAVE=dev/experiments/scoring-axes-2026-12-07            # the wave: the specs, and the original cells in trading-results
WAVE_SHA=328be0825                                      # the wave's SC_SHA (all five sessions)
FIX_PR=3791                                             # the dividend plausibility cap (issue #3790)
UDR=dev/experiments/universe-depth-rerun-2026-11-26     # the model run: S3 specs
SF2Q=dev/experiments/score-floor-2-basfy-rerun-2026-12-05   # qlists.md5.txt, and sf2q-S3-k3 / k4 (= the tripwire md5s)
PIT=trading/test_data/backtest_scenarios/pit-v13
TWIN_CHECK=trading/devtools/checks/pit_twin_cooccur_check.sh
COMP_MD5=140ae53e42ab75d812ebbe4350fd5688   # md5 of $PIT/composition.md5 as #3734 (0890f9eb9) left it; 58 lists
COMP_N=58
QSYM=BASFY                                  # the quarantined name (#3775), as in the wave
QL=$REPO/.sweep-output/scoring-axes/qlists  # fixed: the wave's specs name it (its make_specs.sh QREL)
QREL=../../../.sweep-output/scoring-axes/qlists/composition
QN_WITH=20                                  # schedule lists that hold BASFY (2001-13, 2015-20, 2022)
EXPECT_UNION_Q=9582; EXPECT_LOADED_Q=9597   # every cell here reads the lists minus BASFY
EXPECT_ABSENT="DNGFF HLAN MDFI SYNI"
HOLD_LINE='((liquidity_config ((min_hold_dollar_adv 50000.0))))'   # the last S3 override; an arm's lines go after it
arm_lines() { # $1 arm -> its override lines (none for S3)
  case $1 in
    T4) echo '((screening_config ((score_tier_edges (85 95 105)))))' ;;
    T2) echo '((screening_config ((score_tier_edges (95)))))' ;;
  esac
}
ARM_FIELDS="w_positive_rs_flat enable_rs_positive_declining rs_trend_lookback score_tier_edges"
# The tripwire: the wave's committed sa-S3-kK trades.csv md5 (origin/results/scoring-axes-kK, its chain log's TRIPWIRE
# MATCH line), which is also the basfy rerun's sf2q-S3-kK md5 (committed on main) and orig.md5.txt's sa-S3-kK line.
TRIP_MD5_3=0711f5e307c9dbe38cb2ba9b3054cc2d
TRIP_MD5_4=14295077f76471d3763ad786a99351f7
# AKRCHECK (PREREG addendum): the corrupt row's date, the held position, and the dividend bound on the rerun's AKR trade.
AKR_CUT=2005-06-28; AKR_SYM=AKR; AKR_ENTRY=2005-05-25; AKR_DIV_MAX=100
PACK_GZ_MAX_MB=95                               # a gzipped file above this is not kept (GitHub's 100 MB limit)
LONG_LINES=1000                                 # a public file at or above this many lines goes private + manifest
OUT=${OUT:-$REPO/.sweep-output/scoring-axes-akr}
TR=${TR:-$REPO/../trading-results}                    # the session's checkout of dayfine/trading-results
IMG=${IMG:-ghcr.io/dayfine/trading-ci:latest}
PULL=${PULL:-1}             # 1: a first launch (no IMAGE_PIN yet) pulls $IMG; 0: use the local image as is
RUNNER=${RUNNER:-run}       # run: docker run $IMG, checkout at /w (cloud). exec: docker exec into $CTR (local smoke)
CTR=${CTR:-trading-1-dev}
if [ "$RUNNER" = exec ]; then CROOT=${CROOT:-/workspaces/trading-1}; else CROOT=/w; fi
ART=$OUT/art; WORK=$OUT/work; LOG=$OUT/chain.log
CELL_TIMEOUT=${CELL_TIMEOUT:-28000}
CELL_GB=7; MEM_RESERVE_GB=3
DISK_MIN_GB=${DISK_MIN_GB:-8}
# The wave's NEED + 6a2048f4a (#3788, the wave kit) + 328be0825 (the wave's SC_SHA). #3791 is checked by its
# declaration and by the source guard, since its merge SHA is not known here.
NEED="20824663d 8ee1ed797 e8e047ff9 c649c6dbf 6a6f89de8 96b4eb2b6 0890f9eb9 7671cf519 5fd37382a 52fa6b4f3 d0083593d 1033bbf10 e74bc1681 2983bfa89 aa53870a1 6a2048f4a 328be0825"
# The arms rerun on seed $1 (the AKR-hit cells), in the wave's order.
arms_of() { case $1 in 3) echo T2 ;; 4) echo "T4 T2" ;; esac; }
cells_of() { echo "S3 $(arms_of "$1")"; }
trip_md5() { case $1 in 3) echo "$TRIP_MD5_3" ;; 4) echo "$TRIP_MD5_4" ;; esac; }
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
case "$CMD" in run|stage|collect|publish|pack) mkdir -p "$OUT" "$ART" "$WORK" "$OUT/tmp"; export TMPDIR=$OUT/tmp ;; esac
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
seed_ok() { case "${1:-}" in 3|4) return 0 ;; *) return 1 ;; esac; }
md5_of() { { md5sum "$1" 2>/dev/null || md5 -q "$1" 2>/dev/null; } | cut -c1-32; }
logged() { grep -q "$1" "$LOG" 2>/dev/null; }
mem_gb() { awk '/^MemTotal/ { printf "%d", $2 / 1048576 }' /proc/meminfo 2>/dev/null; }
par_n() { m=$(mem_gb); p=$(( (${m:-0} - MEM_RESERVE_GB) / CELL_GB )); [ "$p" -ge 1 ] || p=1; echo "${PAR:-$p}"; }
G() { gd=$1; shift   # git in a checkout, with a fallback identity for a session that has none
  if git -C "$gd" config user.email > /dev/null; then git -C "$gd" "$@"
  else git -c user.name=scoring-axes-akr-chain -c user.email=noreply@anthropic.com -C "$gd" "$@"; fi; }
spec_of() { echo "$REPO/$WAVE/specs/sa-$1-k$2.sexp"; }   # $1 cell (S3, T4, T2), $2 seed: the wave's own file
ctrl_of() { case $1 in T4|T2) echo S3 ;; *) echo - ;; esac; }   # the PREREG paired read
img_id() { docker image inspect -f '{{.Id}}' "$IMG" 2>/dev/null | cut -c1-19; }
pinned_id() { sed -n 's/.*\] IMAGE_PIN .* \(sha256:[0-9a-f]*\)$/\1/p' "$LOG" 2>/dev/null | head -1; }
# Price-bearing files to trading-results only; mark-free ones also to the public half (long ones: manifest).
classify() {
  case $1 in
    *-trade_audit.sexp) echo skip ;;   # raw, large; kept only gzipped below
    *-trade_audit.sexp.gz|*-trade_audit_report.md|*-trade_audit_report.html|*.packprep.log) echo private ;;
    *-actual.sexp|*-summary.sexp|*-params.sexp|*-macro_trend.sexp|*-entries.tsv|*-nss.tsv|*-cascade.tsv|*-absent.txt|*.rss|*.validator.log|*.v6diff-*.log|*-trades.md5.txt|*.akrcheck.log) echo public ;;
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
# HEAD must carry the wave's four builds (B1-B4, as the wave checked them) and the dividend cap (#3791).
flag_guards() {
  g() { git grep -q "$1" HEAD -- "$2" || die "HEAD lacks '$1' in $2 ($3 not merged?)"; }
  g 'w_positive_rs_flat : int option' trading/analysis/weinstein/screener/lib/screener_scoring.mli 'B2 #3784'
  g 'score_tier_edges : int list' trading/analysis/weinstein/screener/lib/screener.mli 'B4 #3785'
  g 'score_components : (string \* int) list' trading/trading/backtest/lib/candidate_log.mli 'B1 #3786'
  g 'rs_trend_lookback : int option' trading/trading/weinstein/strategy/lib/weinstein_strategy_config.mli 'B3 #3787'
  g 'dividend_max_price_fraction : float' trading/trading/weinstein/strategy/lib/weinstein_strategy_config.mli "#$FIX_PR"
}
# The source guard (PREREG addendum "Build"): HEAD's trading/ differs from the wave's build only by #3791. The commits
# since WAVE_SHA that touch trading/ must be exactly the one whose subject ends "(#3791)", plus any SRC_ALLOW names.
fix_commit() { git log --format='%H %s' "$WAVE_SHA..HEAD" | awk -v p="(#$FIX_PR)" 'substr($0, length($0) - length(p) + 1) == p { print $1 }'; }
src_guard() {
  git merge-base --is-ancestor "$WAVE_SHA" HEAD || die "HEAD does not contain the wave's SC_SHA $WAVE_SHA"
  fix=$(fix_commit); n=$(echo "$fix" | grep -c .)
  [ "$n" = 1 ] || die "expected one commit '... (#$FIX_PR)' in $WAVE_SHA..HEAD, found $n"
  git diff --quiet "$fix^" "$fix" -- trading/ && die "the #$FIX_PR commit $fix touches nothing under trading/"
  allow=; for a in ${SRC_ALLOW:-}; do allow="$allow $(git rev-parse --verify -q "$a^{commit}" || die "SRC_ALLOW $a is not a commit")"; done
  for c in $(git log --format=%H "$WAVE_SHA..HEAD" -- trading/); do
    [ "$c" = "$fix" ] && continue
    case " $allow " in *" $c "*) log "SRC_ALLOW $(git log -1 --format='%h %s' "$c") (trading/ change accepted by SRC_ALLOW)"; continue ;; esac
    die "commit $(git log -1 --format='%h %s' "$c") touches trading/ since $WAVE_SHA (PREREG: only #$FIX_PR may; SRC_ALLOW on the user's word)"
  done
  log "SOURCE GUARD OK: trading/ since $WAVE_SHA changed by #$FIX_PR $(git rev-parse --short=9 "$fix")${SRC_ALLOW:+ and SRC_ALLOW $SRC_ALLOW} only"
}
guards() {
  cd "$REPO" || exit 1
  [ "$(git rev-parse --is-shallow-repository)" = true ] && git fetch -q --unshallow origin main
  git fetch -q origin main
  [ -n "${SC_SHA:-}" ] || die "SC_SHA unset (the launch brief names the one SHA both sessions run)"
  sc=$(git rev-parse --verify -q "$SC_SHA^{commit}") || die "SC_SHA $SC_SHA is not a commit here"
  [ "$(git rev-parse HEAD)" = "$sc" ] || die "HEAD $(git rev-parse --short HEAD) is not SC_SHA $SC_SHA (git checkout $SC_SHA first)"
  git merge-base --is-ancestor "$sc" origin/main || die "SC_SHA $SC_SHA is not on origin/main"
  prev=$(sed -n 's/.*\] HEAD=\([0-9a-f]*\) .*/\1/p' "$LOG" | head -1)
  [ -z "$prev" ] || [ "$prev" = "$(git rev-parse --short=9 HEAD)" ] || die "HEAD differs from this chain.log's earlier HEAD=$prev"
  for c in $NEED; do git merge-base --is-ancestor "$c" HEAD || die "HEAD lacks $c"; done
  [ -z "$(git status --porcelain --untracked-files=no)" ] || die "checkout dirty"
  [ -f "$EXP/PREREG.md" ] && [ -f "$EXP/README.md" ] || die "$EXP not in the checkout (run kit not merged?)"
  flag_guards
  src_guard
  m=$(mem_gb); iid=$(img_id); pid=$(pinned_id)
  [ -n "$iid" ] || die "docker image inspect $IMG gave no Id"
  [ -z "$pid" ] || [ "$pid" = "$iid" ] || die "image $IMG is $iid, but this chain.log's IMAGE_PIN is $pid"
  log "HEAD=$(git rev-parse --short=9 HEAD) image=$IMG $iid mem=${m:-?}G par=$(par_n); B1-B4 and #$FIX_PR declared"
  [ "${m:-0}" -ge $((CELL_GB + MEM_RESERVE_GB)) ] || die "MemTotal ${m:-?} GB < $((CELL_GB + MEM_RESERVE_GB)) (an S3 cell peaks near 6.1 GB)"
}

# ------------------------------------------------------------------------------------------------------- originals
# The wave's original cells (and its S3) of seed $1 in the trading-results checkout at TR, each checked against
# orig.md5.txt. A missing or different file triggers one fast-forward of TR to origin/main, then the check again.
orig_dir() { echo "$TR/$WAVE/results/k$1"; }
orig_ok() { # $1 seed; quiet; 1 when a file is missing or differs
  grep "/k$1/" "$REPO/$EXP/orig.md5.txt" | while read -r h p; do [ "$(md5_of "$TR/$p" 2>/dev/null)" = "$h" ] || exit 1; done; }
originals() { # $1 seed
  [ -d "$TR/.git" ] || die "no trading-results checkout at TR=$TR (originals: AKRCHECK reads the wave's cells from it)"
  if ! orig_ok "$1"; then
    log "ORIGINALS k$1: not all present / matching in $TR; fast-forwarding it to origin/main"
    { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && git -C "$TR" merge -q --ff-only origin/main; } \
      || die "trading-results at $TR does not fast-forward to origin/main"
    orig_ok "$1" || { grep "/k$1/" "$REPO/$EXP/orig.md5.txt" | while read -r h p; do
        echo "  $p: $(md5_of "$TR/$p" 2>/dev/null || echo missing), expected $h"; done; die "originals k$1 do not match orig.md5.txt"; }
  fi
  log "ORIGINALS OK k$1: $(grep -c "/k$1/" "$REPO/$EXP/orig.md5.txt") files in $TR match orig.md5.txt (trading-results $(git -C "$TR" rev-parse --short=9 HEAD))"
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
to_q() { sed "s#^\(  ([0-9-]* \"\)pit-v13/composition/\(top-3000-[0-9]*\.sexp\")\)\$#\1$QREL/\2#" "$1"; }   # lists moved
field_n() { norm "$1" | grep -o "$2" | wc -l | tr -d ' '; }
# The tripwire md5 of seed $1 must be the same in three places: TRIP_MD5_K, the basfy rerun's committed
# sf2q-S3-kK-s0-trades.md5.txt, and orig.md5.txt's line for the wave's sa-S3-kK trades.csv.
trip_checks() { # $1 seed
  want=$(trip_md5 "$1"); sf=$REPO/$SF2Q/results/k$1/sf2q-S3-k$1-s0-trades.md5.txt; [ -s "$sf" ] || die "missing $sf"
  [ "$(cut -c1-32 "$sf")" = "$want" ] || die "$sf is $(cut -c1-32 "$sf"), TRIP_MD5_$1 is $want"
  om=$(awk -v p="$WAVE/results/k$1/sa-S3-k$1-s0-trades.csv" '$2 == p { print $1 }' "$REPO/$EXP/orig.md5.txt")
  [ "$om" = "$want" ] || die "orig.md5.txt gives the wave's sa-S3-k$1 trades.csv ${om:-no line}, TRIP_MD5_$1 is $want"
}
spec_checks() { # $1 seed
  udr=$REPO/$UDR/specs/udr-S3-k$1.sexp; [ -s "$udr" ] || die "missing $udr"
  trip_checks "$1"
  for c in $(cells_of "$1"); do s=$(spec_of "$c" "$1"); rel=${s#"$REPO"/}; [ -s "$s" ] || die "missing $s"
    # byte for byte the wave's spec: the pinned md5, and no change since the wave's SC_SHA
    want=$(awk -v p="$rel" '$2 == p { print $1 }' "$REPO/$EXP/specs.md5.txt")
    [ -n "$want" ] && [ "$(md5_of "$s")" = "$want" ] || die "$rel md5 $(md5_of "$s"), expected ${want:-no line} (specs.md5.txt)"
    if git -C "$REPO" cat-file -e "$WAVE_SHA^{commit}" 2>/dev/null; then
      git -C "$REPO" diff --quiet "$WAVE_SHA" -- "$rel" || die "$rel differs from the wave's $WAVE_SHA"; fi
  done
  # the wave's own relations, re-checked: S3 = udr-S3-kK with the lists moved = sf2q-S3-kK; each arm = S3 + its line
  s3=$(spec_of S3 "$1")
  [ "$(norm "$s3")" = "$(to_q "$udr" | norm)" ] || die "$s3 is not $udr with the schedule lists moved to $QREL"
  sq=$REPO/$SF2Q/specs/sf2q-S3-k$1.sexp; [ -s "$sq" ] || die "missing $sq"
  [ "$(norm "$s3")" = "$(norm "$sq" | sed 's#score-floor-2-basfy/qlists#scoring-axes/qlists#g')" ] || die "$s3 is not $sq with the qlists directory renamed"
  ns3=$(grep -v '^;;' "$s3" | wc -l | tr -d ' ')
  for a in $(arms_of "$1"); do f=$(spec_of "$a" "$1"); al=$(arm_lines "$a")
    [ "$(grep -v '^;;' "$f" | grep -cF "$al")" = 1 ] || die "$f: the line $al must be there once"
    nf=$(grep -v '^;;' "$f" | wc -l | tr -d ' ')
    [ "$nf" = $((ns3 + 1)) ] || die "$f has $nf body lines, $s3 has $ns3 (expected exactly 1 more)"
    want=$(norm "$s3" | sed "s#$(printf '%s' "$HOLD_LINE" | tr -d ' ')#&$(echo "$al" | tr -d ' \n')#")
    [ "$(norm "$f")" = "$want" ] || die "$f is not $s3 plus $al after the last override"
  done
  for c in $(cells_of "$1"); do s=$(spec_of "$c" "$1")
    grep -q "^((name \"sa-$c-k$1\")" "$s" || die "$s: name is not sa-$c-k$1"
    case "$(norm "$s")" in *'((require_structural_stoptrue))'*) ;; *) die "$s lacks ((require_structural_stop true))" ;; esac
    case "$(norm "$s")" in *"((screening_config((tiebreak_seed$1))))"*) ;; *) die "$s lacks tiebreak_seed $1" ;; esac
    [ "$(field_n "$s" min_score_override)" = 0 ] || die "$s sets min_score_override"
    [ "$(field_n "$s" dividend_max_price_fraction)" = 0 ] || die "$s sets dividend_max_price_fraction (the default 0.5 is the fix)"
    case $(ctrl_of "$c") in -) for fd in $ARM_FIELDS; do [ "$(field_n "$s" "$fd")" = 0 ] || die "$s: the control sets $fd"; done ;; esac
    [ "$(sched_lists "$s" | grep -c "^$QREL/top-3000-")" = 27 ] || die "$s: expected 27 schedule lines under $QREL"
    ! list_syms "$s" | grep -qx "$QSYM" || die "$s: $QSYM is in a schedule list"
    for l in $(sched_lists "$s"); do [ -s "$REPO/trading/test_data/backtest_scenarios/$l" ] || die "$s: $l not in the checkout (sh chain.sh qlists)"; done
    un=$(universe_n "$s"); ln=$(loaded_n "$s")
    [ "$un" = "$EXPECT_UNION_Q" ] && [ "$ln" = "$EXPECT_LOADED_Q" ] || die "$s: schedule union $un / loads $ln, expected $EXPECT_UNION_Q / $EXPECT_LOADED_Q"
  done
  log "SPEC CHECKS OK k$1 (cells $(cells_of "$1"): the wave's specs byte for byte (specs.md5.txt, unchanged since $WAVE_SHA); S3 = udr-S3-k$1 minus BASFY = sf2q-S3-k$1; each arm = S3 + its line; tripwire md5 $(trip_md5 "$1") = sf2q-S3-k$1 = orig.md5.txt; union/loads $EXPECT_UNION_Q/$EXPECT_LOADED_Q)"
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
# cache loads the expected symbol count with exactly the quarantine four absent.
preflight() { # $1 seed
  for c in $(cells_of "$1"); do name=sa-$c-k$1; pd=$WORK/preflight-$name; s=$(spec_of "$c" "$1")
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
    t=sa-$c-k$1; absent_syms "$s" > "$ART/$t-absent.txt"; ab=$(wc -l < "$ART/$t-absent.txt" | tr -d ' ')
    log "ABSENT $name: $ab of $le loadable names not in the $WH_NAME manifest (art/$t-absent.txt)"
    [ "$nsy" = "$le" ] && [ -n "$na" ] && [ "$na" -le "$ab" ] \
      || die "preflight $name: n_symbols=$nsy n_symbols_absent=$na (expected $le and at most the $ab names of art/$t-absent.txt)"
    [ "$le" = "$EXPECT_LOADED_Q" ] || die "preflight $name: loads $le, expected $EXPECT_LOADED_Q"
    [ "$(tr '\n' ' ' < "$ART/$t-absent.txt" | sed 's/ $//')" = "$EXPECT_ABSENT" ] \
      || die "preflight $name: absent names '$(tr '\n' ' ' < "$ART/$t-absent.txt")', expected '$EXPECT_ABSENT'"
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


# PREREG "Tripwire" (unchanged from the wave on k3 / k4): S3's trades.csv md5 must equal the wave's committed sa-S3-kK.
# Hard gate, checked before any arm cell runs. A match also proves the dividend cap is a no-op for a cell that never held
# a symbol across a row it skips.
tripwire() { # $1 seed
  t=sa-S3-k$1-s0; want=$(trip_md5 "$1")
  if logged "TRIPWIRE MATCH $t \|TRIPWIRE WAIVED for $t:"; then log "SKIP tripwire $t (done)"; return 0; fi
  got=$(cat "$ART/$t-trades.md5.txt")
  if [ "$got" = "$want" ]; then log "TRIPWIRE MATCH $t trades.csv md5 $got = the wave's sa-S3-k$1 ($(wc -l < "$ART/$t-trades.csv" | tr -d ' ') lines)"
  else
    log "TRIPWIRE MISMATCH $t trades.csv md5 $got, expected $want (the wave's sa-S3-k$1)"
    [ -n "${TRIPWIRE_WAIVE:-}" ] || die "tripwire: $t does not reproduce the wave's sa-S3-k$1; stop (PREREG). Diagnose the build, image or stage; no further cell is run."
    log "TRIPWIRE WAIVED for $t: $TRIPWIRE_WAIVE"
  fi
}

# ---------------------------------------------------------------------------------------------------------- AKRCHECK
# PREREG addendum "AKRCHECK": a rerun cell against the wave's original of the same spec. Before AKR_CUT the two runs saw
# the same inputs and state, so they must agree there; from the corrupt row on, the original's phantom cash changes
# sizing and everything after. PASS needs all of:
#   - the same trades.csv header, and every row with the header's field count;
#   - every position opened before AKR_CUT identical on ENTRY_COLS (position_id included: the lists are the same);
#   - every round trip closed before AKR_CUT identical in full;
#   - every equity_curve.csv row dated before AKR_CUT identical;
#   - exactly one AKR trade entered AKR_ENTRY in each run, the rerun's with dividends_received < AKR_DIV_MAX;
#   - none of the three compared sets empty.
# It prints one line of dates, counts and the AKR dividend figures (no price), and returns 0 on PASS.
ENTRY_COLS="entry_date symbol side entry_price quantity entry_stop entry_stage entry_volume_ratio stop_initial_distance_pct screener_score_at_entry position_id entry_anchor"
cols() { f=$1; shift   # column numbers of the named trades.csv columns, from the header of $f, in the given order
  head -1 "$f" | tr -d '\r' | awk -F, -v want="$*" '{ for (i = 1; i <= NF; i++) c[$i] = i; n = split(want, w, " ")
    s = ""; for (j = 1; j <= n; j++) { if (!(w[j] in c)) exit 1; s = s (j > 1 ? " " : "") c[w[j]] }; print s }'; }
akr_check() { # $1 rerun trades.csv, $2 rerun equity_curve.csv, $3 original trades.csv, $4 original equity_curve.csv
  for f in "$1" "$2" "$3" "$4"; do [ -s "$f" ] || { echo "FAIL: missing $f"; return 1; }; done
  w=$(mktemp -d "${TMPDIR:-/tmp}/akrcheck.XXXXXX") || return 1; fail=
  [ "$(head -1 "$1")" = "$(head -1 "$3")" ] || fail="$fail header-differs"
  ec=$(cols "$3" $ENTRY_COLS) && xd=$(cols "$3" exit_date) && sy=$(cols "$3" symbol) && ed=$(cols "$3" entry_date) \
    && dv=$(cols "$3" dividends_received) || { echo "FAIL: trades.csv header lacks a needed column"; rm -rf "$w"; return 1; }
  for s in r o; do if [ "$s" = r ]; then t=$1; e=$2; else t=$3; e=$4; fi
    awk -F, -v cols="$ec" -v cut="$AKR_CUT" -v ed="$ed" -v xd="$xd" -v w="$w" -v s="$s" '
      NR == 1 { nf = NF; next } NF != nf { bad++ }
      { n = split(cols, c, " "); k = $c[1]; for (j = 2; j <= n; j++) k = k "," $c[j]; print k > (w "/ent-all." s)
        if ($ed < cut) print k > (w "/ent." s); if ($xd != "" && $xd < cut) print $0 > (w "/trip." s); print $0 > (w "/all." s) }
      END { exit bad > 0 }' "$t" || fail="$fail field-count($s)"
    awk -F, -v cut="$AKR_CUT" 'NR > 1 && $1 < cut' "$e" > "$w/eq.$s"
    awk -F, -v sy="$sy" -v ed="$ed" -v dv="$dv" -v a="$AKR_SYM" -v d="$AKR_ENTRY" '$sy == a && $ed == d { print $dv }' "$t" > "$w/akr.$s"
    for f in ent-all ent trip all; do touch "$w/$f.$s"; LC_ALL=C sort -o "$w/$f.$s" "$w/$f.$s"; done
  done
  ne=$(wc -l < "$w/ent.o" | tr -d ' '); nt=$(wc -l < "$w/trip.o" | tr -d ' '); nq=$(wc -l < "$w/eq.o" | tr -d ' ')
  cmp -s "$w/ent.r" "$w/ent.o" || fail="$fail entries-before-cut($(LC_ALL=C comm -3 "$w/ent.r" "$w/ent.o" | wc -l | tr -d ' ') differ)"
  cmp -s "$w/trip.r" "$w/trip.o" || fail="$fail trips-closed-before-cut($(LC_ALL=C comm -3 "$w/trip.r" "$w/trip.o" | wc -l | tr -d ' ') differ)"
  cmp -s "$w/eq.r" "$w/eq.o" || fail="$fail equity-before-cut"
  [ "$ne" -gt 0 ] && [ "$nt" -gt 0 ] && [ "$nq" -gt 0 ] || fail="$fail empty-prefix"
  ar=$(tr '\n' ' ' < "$w/akr.r" | sed 's/ $//'); ao=$(tr '\n' ' ' < "$w/akr.o" | sed 's/ $//')
  [ "$(wc -l < "$w/akr.o" | tr -d ' ')" = 1 ] || fail="$fail original-AKR-rows($(wc -l < "$w/akr.o" | tr -d ' '))"
  if [ "$(wc -l < "$w/akr.r" | tr -d ' ')" = 1 ]; then
    awk -v v="$ar" -v m="$AKR_DIV_MAX" 'BEGIN { exit !(v != "" && v + 0 < m + 0) }' || fail="$fail AKR-dividends>=$AKR_DIV_MAX"
  else fail="$fail rerun-AKR-rows($(wc -l < "$w/akr.r" | tr -d ' '))"; fi
  fd=$(LC_ALL=C comm -3 "$w/ent-all.r" "$w/ent-all.o" | tr -d '\t' | cut -d, -f1 | LC_ALL=C sort | head -1)
  dt=$(LC_ALL=C comm -3 "$w/all.r" "$w/all.o" | wc -l | tr -d ' ')
  echo "$([ -z "$fail" ] && echo PASS || echo "FAIL:$fail"); before $AKR_CUT: $ne entries, $nt closed trips, $nq equity rows compared; $AKR_SYM entered $AKR_ENTRY: dividends_received ${ar:-none} in the rerun (bound < $AKR_DIV_MAX), ${ao:-none} in the original; first differing entry ${fd:--}; $dt trip rows differ in all ($(wc -l < "$w/all.r" | tr -d ' ') rerun, $(wc -l < "$w/all.o" | tr -d ' ') original)"
  rm -rf "$w"; [ -z "$fail" ]
}
# After an arm cell in the session: AKRCHECK against the wave's original. A FAIL makes that cell invalid (PREREG
# addendum) and is logged; the session goes on to the next arm.
qcheck_cell() { # $1 arm, $2 seed
  t=sa-$1-k$2-s0; lf=$ART/$t.akrcheck.log
  [ -s "$lf" ] && { log "SKIP akrcheck $t (done): $(head -1 "$lf")"; return 0; }
  o=$(orig_dir "$2"); r=$(akr_check "$ART/$t-trades.csv" "$ART/$t-equity_curve.csv" "$o/$t-trades.csv" "$o/$t-equity_curve.csv"); rc=$?
  printf '%s\nexit=%s\n' "$r" "$rc" > "$lf"
  if [ "$rc" = 0 ]; then log "AKRCHECK $t: $r"
  else log "AKRCHECK $t: $r -- this cell is INVALID unless the cause is traced (PREREG addendum); going on"; fi
}

# S3, the tripwire, then the arms in the wave's order, each followed by its AKRCHECK; never side by side.
cells() { # $1 seed
  use_stage v13; log "CELLS k$1: $(cells_of "$1") in this order, tripwire after S3 (PAR $(par_n), unused)"
  for c in $(cells_of "$1"); do
    run_cell "sa-$c-k$1-s0" "sa-$c-k$1" "$ART" "$(spec_of "$c" "$1")" "" \
      || die "CELL FAILED sa-$c-k$1-s0 (art/sa-$c-k$1-s0.log); a relaunch re-runs only unfinished cells"
    disk_ok || die "disk < ${DISK_MIN_GB}G"
    if [ "$c" = S3 ]; then tripwire "$1"; else qcheck_cell "$c" "$1"; fi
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
rs_mix() { awk -F'\t' '$4 == "placed" && $5 == "Long" { c[$8]++; n++ } END { for (k in c) printf "%s %.1f%% ", k, 100 * c[k] / n }' "$1"; }
entries_line() { # $1 entries.tsv
  awk -F'\t' '$4 == "placed" { n++; if ($5 == "Long") l++; k[$7]++ } $4 == "skipped" { s++ } END {
      printf "placed %d (long %d) placed_Buffer_fallback %d (%.1f%%) skipped %d", n, l, k["Buffer_fallback"], (n ? 100 * k["Buffer_fallback"] / n : 0), s }' "$1"
}
cascade_line() { # $1 cascade.tsv
  awk -F'\t' 'NR > 1 { n++; if ($4 + 0 < 20) c++; if ($4 + 0 == 0) z++ } END { printf "%d Fridays, long_grade_admitted < 20 on %d, = 0 on %d", n, c, z }' "$1"
}


reads() { # $1 seed: extracts, V6 (each arm vs S3) and LIVE, each skipped once written (as in the wave)
  for c in $(cells_of "$1"); do t=sa-$c-k$1-s0
    [ -s "$ART/$t-entries.tsv" ] || { entries_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-entries.tsv" || die "ENTRIES $t: extract FAILED"; }
    [ -s "$ART/$t-nss.tsv" ] || { nss_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-nss.tsv" || die "NSS $t: extract FAILED"; }
    [ -s "$ART/$t-cascade.tsv" ] || { cascade_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-cascade.tsv" || die "CASCADE $t: extract FAILED"; }
    log "EXTRACT $t: $(entries_line "$ART/$t-entries.tsv") | No_structural_stop skips $(awk -F'\t' 'NR > 1 { s += $2 } END { print s + 0 }' "$ART/$t-nss.tsv") | cascade $(cascade_line "$ART/$t-cascade.tsv") | rs_trend of placed longs: $(rs_mix "$ART/$t-entries.tsv")"
  done
  for a in $(arms_of "$1"); do c=$(ctrl_of "$a"); ct=sa-$c-k$1-s0; at=sa-$a-k$1-s0; v=$ART/$at.v6diff-$c.log
    [ -s "$v" ] || dk "./_build/default/trading/backtest/validation/bin/validator_diff.exe -check V6 -report pair=$(cpath "$ART")/$ct-validator.sexp.sexp -report arm=$(cpath "$ART")/$at-validator.sexp.sexp > $(cpath "$v") 2>&1; echo exit=\$? >> $(cpath "$v")"
    same=differ; cmp -s "$ART/$ct-trades.csv" "$ART/$at-trades.csv" && same=IDENTICAL
    log "PAIR k$1 $a vs $c: trades.csv $same; V6 $(tail -1 "$v")"
    dl=$(diff_longs "$ART/$ct-entries.tsv" "$ART/$at-entries.tsv"); so=${dl% *}; fo=${dl#* }
    lv=$(awk -v a="$so" -v b="$fo" 'BEGIN { print (a + b >= 30) ? "live" : "NOT live" }')
    log "LIVE k$1 $a: $(( so + fo )) placed long entries differ from S3 ($so S3-only, $fo $a-only; $lv; PREREG: live when >= 30)"
  done
}

# ------------------------------------------------------------------------------------------------ review-pack inputs
# As in the model: per cell, the trade_audit_report (.md and .html) and the audit gzipped, all PRIVATE. A failure here
# is logged and does not stop the session.
packprep() { # $1 seed
  log "PACKPREP k$1: build trade_audit_report_bin"; nobin=
  dk "dune build trading/backtest/bin/trade_audit_report_bin.exe > $(cpath "$WORK")/build-pack.log 2>&1" \
    || { log "PACKPREP WARN k$1: trade_audit_report_bin build failed (work/build-pack.log); no reports"; nobin=1; }
  for c in $(cells_of "$1"); do t=sa-$c-k$1-s0; [ -f "$ART/$t.packprep.ok" ] && { log "SKIP packprep $t (done)"; continue; }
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


# On the dispatcher's machine, after both sessions' publish: one pack per arm over k0..k4 from the trading-results
# checkout at TR, this kit's cells where it reran them (S3 k3 / k4 = the wave's, byte for byte, by the tripwire) and the
# wave's otherwise. Host-only (--no-container). DATA = a bar store whose SPY covers 1999- (default $REPO/data).
reran() { case "$1:$2" in S3:3|S3:4|T2:3|T2:4|T4:4) return 0 ;; *) return 1 ;; esac; }   # $1 arm, $2 seed
pack() { # $1 arm
  case "${1:-}" in S3|T4|T2) ;; *) echo "usage: sh $0 pack S3|T4|T2" >&2; exit 2 ;; esac
  runs=; for k in 0 1 2 3 4; do t=sa-$1-k$k-s0; src=$TR/$WAVE/results/k$k; reran "$1" "$k" && src=$TR/$EXP/results/k$k
    [ -s "$src/$t-trades.csv" ] || { log "PACK $1: no k$k in $src (not published yet?)"; continue; }
    d=$OUT/pack/$1/k$k; rm -rf "$d"; mkdir -p "$d"
    for f in "$src/$t"-*; do b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; done
    [ -s "$d/trade_audit.sexp.gz" ] && gunzip -f "$d/trade_audit.sexp.gz"
    runs="$runs k$k=$d/"; done
  [ -n "$runs" ] || die "pack $1: no published seed under $TR"
  # shellcheck disable=SC2086
  sh "$REPO/dev/scripts/review_pack.sh" --out "$OUT/review-$1" --no-container --run-kind seed --data-dir "${DATA:-$REPO/data}" \
    --title "Scoring axes $1 (top-3000 minus BASFY; AKR cells rerun on #$FIX_PR)" $runs || die "review_pack.sh failed for $1"
  log "PACK $1: $OUT/review-$1/site (render: sh dev/scripts/review_pack_render.sh --site $OUT/review-$1/site)"
}

# Public files of LONG_LINES lines or more (entries.tsv, cascade.tsv, macro_trend.sexp) stay in the private half only;
# results/kK/private-manifest.md5 in the public half lists each one's md5, line count and repo path (as in the wave).
collect() { # $1 seed
  k=$1; pub=$OUT/results/k$k/public/$EXP/results/k$k; prv=$OUT/results/k$k/private/$EXP/results/k$k
  rm -rf "$OUT/results/k$k"; mkdir -p "$pub" "$prv"
  for f in "$ART"/sa-*-k"$k"-s0[.-]* "$ART"/sa-*-k"$k"-absent.txt; do [ -f "$f" ] || continue; b=${f##*/}; c=$(classify "$b")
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
# pushed to the branch results/scoring-axes-akr-kK (the wave's results/scoring-axes-kK convention). The dispatcher
# opens the results PR from that branch.
publish() { # $1 seed
  k=$1; src=$OUT/results/k$k/private; pubsrc=$OUT/results/k$k/public
  [ -d "$src/$EXP" ] && [ -d "$pubsrc/$EXP" ] || die "nothing collected for k$k (sh chain.sh collect $k)"
  [ -d "$TR/.git" ] && git -C "$TR" remote get-url origin 2>/dev/null | grep -q trading-results || die "no dayfine/trading-results checkout at TR=$TR"
  { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && git -C "$TR" merge -q --ff-only origin/main; } \
    || die "trading-results at $TR does not fast-forward to origin/main"
  cp -R "$src"/. "$TR/"; git -C "$TR" add "$EXP"
  git -C "$TR" diff --cached --quiet || G "$TR" commit -q -m "scoring-axes AKR rerun k$k: price-bearing and long files" || die "trading-results commit"
  i=0; until git -C "$TR" push -q origin HEAD:main 2>/dev/null; do i=$((i + 1))
    [ "$i" -le 3 ] && G "$TR" pull -q --rebase origin main || die "push trading-results main"; done
  trh=$(git -C "$TR" rev-parse --short=9 HEAD)
  log "PUBLISH k$k private: dayfine/trading-results main at $trh"
  br=results/scoring-axes-akr-k$k; wt=$OUT/pubwt-k$k
  git -C "$REPO" worktree remove --force "$wt" 2>/dev/null; rm -rf "$wt"; git -C "$REPO" worktree prune
  git -C "$REPO" worktree add -q --detach "$wt" HEAD || die "git worktree add $wt"
  cp -R "$pubsrc"/. "$wt/"; git -C "$wt" add "$EXP/results/k$k"
  G "$wt" commit -q -m "scoring-axes AKR rerun k$k: public results ($(cells_of "$k"))

Private half: dayfine/trading-results $trh." || die "public commit"
  git -C "$wt" push -q origin "HEAD:refs/heads/$br" || die "push $br (exists already? the dispatcher decides; never forced)"
  log "PUBLISH k$k public: branch $br at $(git -C "$wt" rev-parse --short=9 HEAD)"
  git -C "$REPO" worktree remove --force "$wt"
}

dry_run() { # [$1 seed]
  seeds=${1:-3 4}
  echo "scoring-axes AKR rerun dry run: no guards, no container, no network; writes only the derived lists under $(echo "$QL" | sed "s#^$REPO/##"). PAR=$(par_n) (cells run one after the other regardless)"
  for k in $seeds; do seed_ok "$k" || { echo "usage: sh $0 dry-run [3|4]" >&2; exit 2; }; done
  list_checks
  use_stage v13
  for k in $seeds; do
    echo "== session k$k (SC_SHA=<sha> sh $EXP/chain.sh run $k)"
    spec_checks "$k"
    echo "  0. image: docker pull $IMG on a first launch (PULL=0 skips; not pinned by digest: the build changed); IMAGE_PIN after the first successful build"
    echo "  0. guards: SC_SHA on origin/main, NEED (incl. the wave's $WAVE_SHA), B1-B4 and dividend_max_price_fraction declared on HEAD; source guard: only #$FIX_PR touches trading/ since $WAVE_SHA"
    echo "  0. originals: the wave's $(grep -c "/k$k/" "$REPO/$EXP/orig.md5.txt") files of k$k in TR=$TR match orig.md5.txt"
    echo "  1. stage v13 ($WH_NAME, $CA_NAME, $BARS_NAME; mmap handles $MMAP_HANDLES), then the list checks and qlists again"
    echo "  2. preflight to 2000-03-31: $(for c in $(cells_of "$k"); do printf 'sa-%s-k%s ' "$c" "$k"; done)(ABSENT = $EXPECT_ABSENT; arm lines in the arms only)"
    echo "  3. cells in order: $(for c in $(cells_of "$k"); do printf 'sa-%s-k%s-s0 ' "$c" "$k"; done)"
    echo "     tripwire after sa-S3-k$k-s0: trades.csv md5 must equal $(trip_md5 "$k") (the wave's sa-S3-k$k); mismatch = stop"
    for c in $(cells_of "$k"); do s=$WAVE/specs/sa-$c-k$k.sexp; cc=$(ctrl_of "$c"); pr=-
      [ "$cc" = - ] || pr="V6 vs sa-$cc-k$k-s0; AKRCHECK vs the wave's sa-$c-k$k-s0 (identical before $AKR_CUT, $AKR_SYM dividends < $AKR_DIV_MAX)"
      al=$(arm_lines "$c"); [ -n "$al" ] || al="none"
      printf '     cell sa-%s-k%s-s0  spec %s (md5 %s)  union %s, loads %s  arm line: %s | %s\n' \
        "$c" "$k" "$s" "$(md5_of "$REPO/$s")" "$(universe_n "$REPO/$s")" "$(loaded_n "$REPO/$s")" "$al" "$pr"; done
    echo "  4. extracts (entries, nss, cascade), V6 each arm vs S3, LIVE per arm (>= 30 placed long entries differ) -> review-pack inputs"
    echo "     -> collect: public -> $EXP/results/k$k/ (long tables in private-manifest.md5); private -> trading-results $EXP/results/k$k/; end line SCORING-AXES-AKR k$k DONE"
    echo "     -> publish $k: trading-results main + branch results/scoring-axes-akr-k$k"
  done
}

cmd_run() { # $1 seed
  seed_ok "${1:-}" || { echo "usage: sh $0 run K   (K in 3, 4)" >&2; exit 2; }
  exec 9>"$OUT/chain.lock"; flock -n 9 || die "another chain.sh run holds $OUT/chain.lock"
  rm -rf "$OUT/tmp"/r2_bars.* "$OUT"/v13/warehouse.partial.*   # a restart mid-pull's leftovers, safe under the lock
  log "scoring-axes AKR rerun k$1; SC_SHA=${SC_SHA:-unset} CELL_TIMEOUT=${CELL_TIMEOUT}s"
  pull_image
  guards; disk_ok || die "disk < ${DISK_MIN_GB}G"
  originals "$1"
  list_checks
  spec_checks "$1"
  build
  pin_image
  stage v13
  list_checks
  preflight "$1"
  cells "$1"
  reads "$1"
  packprep "$1"
  collect "$1"
  log "SCORING-AXES-AKR k$1 DONE. Next: sh $EXP/chain.sh publish $1 (trading-results main + branch results/scoring-axes-akr-k$1)."
}

qcheck_cmd() { # $1 arm, $2 seed, [$3 trades.csv $4 equity_curve.csv] (default: this run's art/)
  case "${1:-}" in T4|T2) ;; *) echo "usage: sh $0 qcheck T2|T4 K [TRADES EQUITY]" >&2; exit 2 ;; esac
  seed_ok "${2:-}" && reran "$1" "$2" || { echo "qcheck: sa-$1-k${2:-?} is not a rerun cell" >&2; exit 2; }
  orig_ok "$2" || die "the wave's k$2 cells in TR=$TR do not match orig.md5.txt (sh $0 originals $2)"
  t=sa-$1-k$2-s0; o=$(orig_dir "$2")
  akr_check "${3:-$ART/$t-trades.csv}" "${4:-$ART/$t-equity_curve.csv}" "$o/$t-trades.csv" "$o/$t-equity_curve.csv"
}

case "$CMD" in
  dry-run) dry_run "${1:-}" ;;
  run) cmd_run "${1:-}" ;;
  stage) case "${1:-}" in v13) guards; stage "$1" ;; *) echo "usage: sh $0 stage v13" >&2; exit 2 ;; esac ;;
  check) seed_ok "${1:-}" || { echo "usage: sh $0 check K   (K in 3, 4)" >&2; exit 2; }; list_checks; spec_checks "$1" ;;
  lists) list_checks ;;
  qlists) qlists ;;
  originals) seed_ok "${1:-}" || { echo "usage: sh $0 originals K" >&2; exit 2; }; originals "$1" ;;
  qcheck) qcheck_cmd "$@" ;;
  pack) pack "${1:-}" ;;
  collect) seed_ok "${1:-}" || { echo "usage: sh $0 collect K" >&2; exit 2; }; collect "$1" ;;
  publish) seed_ok "${1:-}" || { echo "usage: sh $0 publish K" >&2; exit 2; }; publish "$1" ;;
  entries) entries_extract "${1:?usage: sh $0 entries AUDIT}" ;;
  nss) nss_extract "${1:?usage: sh $0 nss AUDIT}" ;;
  cascade) cascade_extract "${1:?usage: sh $0 cascade AUDIT}" ;;
  *) echo "usage: sh $0 {dry-run [K]|run K|check K|lists|qlists|originals K|qcheck ARM K [TRADES EQUITY]|stage v13|collect K|publish K|pack ARM|entries AUDIT|nss AUDIT|cascade AUDIT}" >&2; exit 2 ;;
esac
