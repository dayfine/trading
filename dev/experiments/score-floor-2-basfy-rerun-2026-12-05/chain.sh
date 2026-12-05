#!/bin/sh
# score-floor-2-basfy-rerun-2026-12-05: the PREREG bar-walk rerun of score-floor-2 (../score-floor-2-2026-12-01/, PREREG
# at e74bc1681) on seeds k3 and k4, with BASFY quarantined (issue #3775: a one-bar 0.25x print on 2017-10-06 that
# fake-stops S3's BASFY position out at -74 %). One seed's three arms per Claude cloud session
# (docs/howtos/claude_cloud_sessions.md); two sessions, run side by side. Pre-registration addendum: PREREG.md beside
# this file; run notes: README.md. NOT run by its author.
#
#   sf2q-S3-kK    sf2-S3-kK (the record control) with every schedule list minus BASFY
#   sf2q-F85-kK   sf2-F85-kK the same way                                                      V6 vs sf2q-S3-kK
#   sf2q-F86-kK   sf2-F86-kK the same way                                                      V6 vs sf2q-S3-kK
# Specs are written by make_specs.sh; every relation is re-checked here (sh chain.sh check K) before anything runs.
#
# The quarantine is a membership edit only. chain.sh qlists derives the 27 schedule lists from the committed
# pit-v13/composition lists by deleting BASFY's one entry (20 lists hold it; the other 7 are copied unchanged), under
# .sweep-output/score-floor-2-basfy/qlists/composition/ (gitignored), and checks every derived file against qlists.md5.txt.
# BASFY is then never in the union the runner loads, never a screening candidate, never bought and never held, as the
# four pit-v13/quarantine.txt names are never tradeable.
#
# Derived from ../score-floor-2-2026-12-01/chain.sh. What changed, and nothing else (README "What differs"):
#   - three arms (S3, F85, F86), seeds 3 and 4 only; names sf2q-*; outputs under .sweep-output/score-floor-2-basfy/;
#   - the derived lists (qlists) and their checks; S3's expected counts drop by BASFY (union 9,582, loads 9,597);
#   - the udr md5 tripwire cannot hold (the control changes by design). It is replaced by three things:
#       (1) a source guard: HEAD's trading/ tree equals e74bc1681's (the original run's build source);
#       (2) the image pinned by digest to the original run's (sha256:11be20ea9dd4); IMAGE_WAIVE to run another;
#       (3) QCHECK, the PREREG addendum's check, per arm against that arm's original cell (from trading-results, md5s
#           in orig.md5.txt): NAV path and trades identical up to the first Friday on which the placed set differs, and
#           that Friday is one on which BASFY sat in the original's top-N list, or on or after the original's BASFY
#           decision. QCHECK on S3 is a hard gate before the F cells (QCHECK_WAIVE as TRIPWIRE_WAIVE was);
#   - long tables (>= 1000 lines: entries.tsv, cascade.tsv, macro_trend.sexp) go to trading-results only; collect writes
#     results/kK/private-manifest.md5 (md5, line count, path) for them in the public half (the b08689bc2 convention).
# Kept: the SC_SHA guard, the lock, PAR (memory report), the image pin, the v13 stage with the R2 retry, the pit-v13
# list checks, preflight (floor line a hard gate), run_cell, the entries / nss / cascade extracts, V6, liveness,
# packprep, collect and publish.
#
# One data stage: warehouse v13pit-12710 (12,710 manifest entries, #3712), corpact-2026-11-23, bars data-20261123.
#
# Runs on the session host (POSIX sh) from the session's checkout at SC_SHA (named in the launch brief). Every OCaml step
# runs in $IMG with the checkout mounted at /w. Everything is written under .sweep-output/score-floor-2-basfy/
# (gitignored, inside the mount); TMPDIR points there too. Launch (a session's background task is killed at 2 h, so
# detach):
#   SC_SHA=<sha> setsid nohup sh dev/experiments/score-floor-2-basfy-rerun-2026-12-05/chain.sh run K \
#     >> .sweep-output/score-floor-2-basfy/run.out 2>&1 < /dev/null &
#
# Subcommands:
#   sh chain.sh dry-run [K]     derive the lists (qlists, under .sweep-output/ only) and print every cell of seed K (3, 4,
#                               or both): spec path, lists, V6 pair, QCHECK inputs, run order and the publish split; runs
#                               the spec checks and the list checks. No guards, no container, no network.
#   sh chain.sh run K           lock -> image pull (first launch) -> guards -> originals (TR, orig.md5.txt) -> qlists -> spec
#                               checks -> list checks -> build -> IMAGE_PIN -> v13 stage -> list checks again ->
#                               preflight of the three arms -> S3's cell -> QCHECK S3 (hard gate) -> F85, F86's cells ->
#                               QCHECK F85, F86 -> extracts -> V6 x2 -> liveness x2 -> review-pack inputs -> collect
#   sh chain.sh stage v13       only the stage's R2 pulls (each retried) and data dir (each step leaves a .done marker)
#   sh chain.sh check K         qlists, the spec checks and list checks of seed K (no guards, no container)
#   sh chain.sh lists           qlists and the list checks (no guards, no container)
#   sh chain.sh qlists          only derive and verify the BASFY-free lists
#   sh chain.sh originals K     only fetch and verify seed K's original cells from the trading-results checkout at TR
#   sh chain.sh qcheck ARM K    only QCHECK one finished cell (after run, or on the dispatcher's machine with ART set)
#   sh chain.sh pack ARM        on the dispatcher's machine after publish: the review pack of arm S3, F85 or F86 over
#                               seeds 3 and 4 in the trading-results checkout at TR (review_pack.sh --no-container)
#   sh chain.sh collect K       split seed K's files into results/kK/public (mark-free: commit to this repo under
#                               $EXP/results/kK/) and results/kK/private (price-bearing and long: dayfine/trading-results)
#   sh chain.sh publish K       commit and push results/kK/private into the trading-results checkout at TR (default
#                               ../trading-results). The public half is committed by the dispatcher in a results PR.
#   sh chain.sh entries AUDIT | nss AUDIT | cascade AUDIT    the extracts of one trade_audit.sexp (no guards)
#   sh chain.sh decisions AUDIT [DROP] [all|placed]          the per-Friday decision signatures QCHECK compares
#
# QCHECK_WAIVE="<reason>" continues past a failed S3 QCHECK and logs it (PREREG addendum: a failure means stop; waive
# only on the user's word; a waived seed is invalid unless the cause is traced first). IMAGE_WAIVE="<reason>" runs on an
# image other than the pinned digest (logged); the QCHECK prefix identity is then the only build check.
#
# Resume: re-running `run K` skips each preflight whose PREFLIGHT_OK is logged, each cell with an .ok marker, a logged
# QCHECK result, each extract and V6 log once written. A failed cell keeps only its .log and .rss, so the relaunch
# re-runs it. The lock is an flock on a descriptor, so a killed run leaves no stale lock. A relaunch is pinned to the
# first launch's HEAD and image.
#
# Cell guard: CELL_TIMEOUT 28,000 s and CELL_GB 7 as in the model. Walls of these six cells in the original run (RESULT
# lines of its chain-k3.log / chain-k4.log): S3 7,452 / 7,708 s, F85 7,318 / 7,581 s, F86 6,362 / 6,175 s, all at
# 6.0-6.1 GB peak RSS; the largest is 28 % of CELL_TIMEOUT. A session: stage ~0.15 h (more if R2 retries), build, three
# preflights ~0.2-0.3 h, three cells ~5.6-5.9 h in all, QCHECKs, review-pack inputs and collect a few minutes: about
# 6-6.5 h, 7 h with a slow stage.
# R2 credentials (R2_*) come from the environment and are never printed (dev/scripts/r2_bars.sh header).
set -u

CMD=${1:-}; [ $# -gt 0 ] && shift
REPO=${REPO:-$(cd "$(dirname "$0")/../../.." && pwd)}   # the checkout this script sits in
EXP=dev/experiments/score-floor-2-basfy-rerun-2026-12-05
SF2=dev/experiments/score-floor-2-2026-12-01            # the original run: specs, and (in trading-results) its cells
UDR=dev/experiments/universe-depth-rerun-2026-11-26     # the model run: S3 specs and the original tripwire md5s
SRC_SHA=e74bc1681                                       # the original run's SC_SHA: HEAD's trading/ must equal it
PIT=trading/test_data/backtest_scenarios/pit-v13
TWIN_CHECK=trading/devtools/checks/pit_twin_cooccur_check.sh
COMP_MD5=140ae53e42ab75d812ebbe4350fd5688   # md5 of $PIT/composition.md5 as #3734 (0890f9eb9) left it; 58 lists
COMP_N=58
QSYM=BASFY                                  # the quarantined name (#3775)
QL=$REPO/.sweep-output/score-floor-2-basfy/qlists   # fixed: the specs name it (make_specs.sh QREL)
QREL=../../../.sweep-output/score-floor-2-basfy/qlists/composition
QN_WITH=20                                  # schedule lists that hold BASFY (2001-13, 2015-20, 2022)
# S3's counts on the derived lists: the original's union 9,583 and loads 9,598 (the model's README "Counts") less BASFY;
# the names the v13pit-12710 manifest lacks are unchanged (pit-v13/quarantine.txt).
EXPECT_UNION=9582
EXPECT_LOADED=9597
EXPECT_ABSENT="DNGFF HLAN MDFI SYNI"
floor_line() { echo "((screening_config ((min_score_override (${1#F})))))"; }   # $1 F85|F86 -> its one extra line
PACK_GZ_MAX_MB=95                               # a gzipped audit above this is not kept (GitHub's 100 MB file limit)
LONG_LINES=1000                                 # a public file at or above this many lines goes private + manifest
OUT=${OUT:-$REPO/.sweep-output/score-floor-2-basfy}
TR=${TR:-$REPO/../trading-results}                    # the session's checkout of dayfine/trading-results
# The original run's image, by digest (every one of its IMAGE_PIN lines): the same image builds the same source.
IMG_DIGEST=ghcr.io/dayfine/trading-ci@sha256:11be20ea9dd447c8c10f47bb5da5dabb4665faeb7483c165ba2a3dd5f3669213
IMG_ID=sha256:11be20ea9dd4
IMG=${IMG:-$IMG_DIGEST}
PULL=${PULL:-1}             # 1: a first launch (no IMAGE_PIN yet) pulls $IMG; 0: use the local image as is
RUNNER=${RUNNER:-run}       # run: docker run $IMG, checkout at /w (cloud). exec: docker exec into $CTR (local smoke)
CTR=${CTR:-trading-1-dev}
if [ "$RUNNER" = exec ]; then CROOT=${CROOT:-/workspaces/trading-1}; else CROOT=/w; fi
ART=${ART:-$OUT/art}; WORK=$OUT/work; LOG=$OUT/chain.log
CELL_TIMEOUT=${CELL_TIMEOUT:-28000}
CELL_GB=7; MEM_RESERVE_GB=3
DISK_MIN_GB=${DISK_MIN_GB:-8}
# The original kit's NEED plus SRC_SHA (the original run's build; the source guard compares trading/ against it).
NEED="20824663d 8ee1ed797 e8e047ff9 c649c6dbf 6a6f89de8 96b4eb2b6 0890f9eb9 7671cf519 5fd37382a 52fa6b4f3 d0083593d 1033bbf10 e74bc1681"
ARMS="S3 F85 F86"
FARMS="F85 F86"
# final_prices.csv is private: the trade_audit_report HTML marks open positions with it (review-pack input).
# equity_curve.csv is private too: Delta_BW and QCHECK read the NAV paths from it.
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
case "$CMD" in run|stage|collect|publish|pack|originals|qcheck) mkdir -p "$OUT" "$ART" "$WORK" "$OUT/tmp"; export TMPDIR=$OUT/tmp ;; esac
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
  else git -c user.name=score-floor-2-basfy-chain -c user.email=noreply@anthropic.com -C "$gd" "$@"; fi; }
spec_of() { echo "$REPO/$EXP/specs/sf2q-$1-k$2.sexp"; }   # $1 arm, $2 seed
orig_spec_of() { echo "$REPO/$SF2/specs/sf2-$1-k$2.sexp"; }
ctrl_of() { case $1 in F[0-9]*) echo S3 ;; *) echo - ;; esac; }   # the PREREG paired read
img_id() { docker image inspect -f '{{.Id}}' "$IMG" 2>/dev/null | cut -c1-19; }
pinned_id() { sed -n 's/.*\] IMAGE_PIN .* \(sha256:[0-9a-f]*\)$/\1/p' "$LOG" 2>/dev/null | head -1; }
# PREREG "Run plan": price-bearing files to trading-results only; mark-free ones also to this repo (long ones are moved
# to trading-results by collect, with a manifest line here).
classify() {
  case $1 in
    *-trade_audit.sexp) echo skip ;;   # ~0.3 GB raw; kept only as the gzipped pack input below
    *-trade_audit.sexp.gz|*-trade_audit_report.md|*-trade_audit_report.html|*.packprep.log) echo private ;;   # pack inputs
    *-actual.sexp|*-summary.sexp|*-params.sexp|*-macro_trend.sexp|*-entries.tsv|*-nss.tsv|*-cascade.tsv|*-absent.txt|*.rss|*.validator.log|*.v6diff-*.log|*-trades.md5.txt|*.qcheck.log) echo public ;;
    *) echo private ;;   # trades, equity curve, open positions, splits, liquidations, validator reports, cell log
  esac
}

# ------------------------------------------------------------------------------------------------------------ image
# A first launch (no IMAGE_PIN in chain.log) pulls $IMG (by default the original run's digest). The pin is written after
# the first successful build; a relaunch must run the pinned Id whatever IMG is called.
pull_image() {
  [ -z "$(pinned_id)" ] || { log "IMAGE pinned at $(pinned_id); no pull"; return 0; }
  case "$PULL:$IMG" in
    1:*/*) log "PULL image $IMG"; docker pull -q "$IMG" > /dev/null 2>&1 || die "docker pull $IMG failed (README \"Image\")" ;;
    *) log "no pull: using the local $IMG (PULL=$PULL; a name without a registry path is a local image)" ;;
  esac
}
pin_image() {
  [ -n "$(pinned_id)" ] && return 0
  log "IMAGE_PIN $IMG $(docker image inspect -f '{{index .RepoDigests 0}}' "$IMG" 2>/dev/null || echo no-digest) $(img_id)"
}

# ------------------------------------------------------------------------------------------------------------ guards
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
  # the source guard: the original run's tripwire proved e74bc1681's trading/ on this image reproduces the control
  git diff --quiet "$SRC_SHA" HEAD -- trading/ || die "HEAD's trading/ differs from $SRC_SHA's (the original run's build): $(git diff --stat "$SRC_SHA" HEAD -- trading/ | tail -1)"
  m=$(mem_gb); iid=$(img_id); pid=$(pinned_id)
  [ -n "$iid" ] || die "docker image inspect $IMG gave no Id"
  # a relaunch skips finished cells, so it must run the image they ran (by Id, any name)
  [ -z "$pid" ] || [ "$pid" = "$iid" ] || die "image $IMG is $iid, but this chain.log's IMAGE_PIN is $pid"
  if [ "$iid" != "$IMG_ID" ]; then
    [ -n "${IMAGE_WAIVE:-}" ] || die "image $IMG is $iid, not the original run's $IMG_ID (IMAGE_WAIVE only on the user's word)"
    logged "IMAGE WAIVED" || log "IMAGE WAIVED: $iid instead of $IMG_ID: $IMAGE_WAIVE"
  fi
  log "HEAD=$(git rev-parse --short=9 HEAD) image=$IMG $iid mem=${m:-?}G par=$(par_n); trading/ = $SRC_SHA's"
  [ "${m:-0}" -ge $((CELL_GB + MEM_RESERVE_GB)) ] || die "MemTotal ${m:-?} GB < $((CELL_GB + MEM_RESERVE_GB)) (an S3 cell peaks near 6.1 GB)"
}

# ------------------------------------------------------------------------------------------------------- originals
# QCHECK compares each cell with the same arm's original cell (../score-floor-2-2026-12-01, private half in
# dayfine/trading-results): trade_audit.sexp.gz, trades.csv and equity_curve.csv, each pinned by orig.md5.txt beside this
# file. They are copied (the audit unzipped) into work/orig/, so later trading-results operations cannot move them.
originals() { # $1 seed
  [ -d "$TR/.git" ] && git -C "$TR" remote get-url origin 2>/dev/null | grep -q trading-results || die "no dayfine/trading-results checkout at TR=$TR (QCHECK needs the original cells)"
  od=$WORK/orig; mkdir -p "$od"
  if logged "ORIGINALS OK k$1 "; then log "SKIP originals k$1 (done)"; return 0; fi
  { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && git -C "$TR" merge -q --ff-only origin/main; } \
    || die "trading-results at $TR does not fast-forward to origin/main"
  for arm in $ARMS; do for kind in trade_audit.sexp.gz trades.csv equity_curve.csv; do
    rel=$SF2/results/k$1/sf2-$arm-k$1-s0-$kind; f=$TR/$rel
    want=$(awk -v p="$rel" '$2 == p { print $1 }' "$REPO/$EXP/orig.md5.txt")
    [ -n "$want" ] || die "orig.md5.txt has no line for $rel"
    [ -s "$f" ] || die "missing $f (trading-results main)"
    [ "$(md5_of "$f")" = "$want" ] || die "$rel md5 $(md5_of "$f"), expected $want (orig.md5.txt)"
    cp "$f" "$od/"; done
    gzip -dc "$od/sf2-$arm-k$1-s0-trade_audit.sexp.gz" > "$od/sf2-$arm-k$1-s0-trade_audit.sexp" || die "gunzip the original $arm k$1 audit"
  done
  log "ORIGINALS OK k$1 (trading-results $(git -C "$TR" rev-parse --short=9 HEAD); 9 files match orig.md5.txt)"
}

# ---------------------------------------------------------------------------------------------------------- R2 pulls
# Unchanged from the original kit (its README "R2 pulls"): each stage pull is retried whole, up to R2_TRIES attempts,
# with a pause of attempt x R2_PAUSE seconds and fewer parallel downloads each time; every attempt is all-or-nothing.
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
stage() { # $1 v13: the data stage, parametrised by use_stage (unchanged)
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
    || die "build failed (work/build.log)"
  log "BUILD_DONE"
}

# ----------------------------------------------------------------------------------------------------------- qlists
# The 27 lists the schedule names, each the committed pit-v13 list with BASFY's one entry deleted. An entry is
# "   ((symbol X) ...)" spanning lines until its parentheses balance; the delete refuses an entry that is the first or
# the last of its list (it would carry the list's own brackets). Lists without BASFY are copied byte for byte. The
# result must match qlists.md5.txt beside this file, hold no BASFY, and differ from its source in BASFY's lines only.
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
    want=$(awk -v p="$f" '$2 == p { print $1 }' "$REPO/$EXP/qlists.md5.txt")
    [ "$(md5_of "$dst")" = "$want" ] || die "qlists: $f md5 $(md5_of "$dst"), expected ${want:-none} (qlists.md5.txt)"
  done
  [ "$nw" = "$QN_WITH" ] || die "qlists: $nw source lists hold $QSYM, expected $QN_WITH"
  log "QLISTS OK: 27 lists under $(echo "$qd" | sed "s#^$REPO/##") match qlists.md5.txt ($nw had $QSYM, deleted; $((27 - nw)) copied)"
}

# ------------------------------------------------------------------------------------------------------- spec checks
# Normalised content: comments, the name and description lines and all whitespace dropped.
norm() { sed -e 's/;;.*$//' -e '/^((name "/d' -e '/^ (description "/d' ${1:+"$1"} | tr -d ' \t\n'; }   # $1 file, or stdin
sched_lists() { sed -n 's#^  ([0-9-]* "\([^"]*/top-[0-9]*-[0-9]*\.sexp\)")$#\1#p' "$1"; }
spec_checks() { # $1 seed
  udr=$REPO/$UDR/specs/udr-S3-k$1.sexp; [ -s "$udr" ] || die "missing $udr"
  for arm in $ARMS; do s=$(spec_of "$arm" "$1"); o=$(orig_spec_of "$arm" "$1")
    [ -s "$s" ] || die "missing $s"; [ -s "$o" ] || die "missing $o"
    grep -q "^((name \"sf2q-$arm-k$1\")" "$s" || die "$s: name is not sf2q-$arm-k$1"
    # sf2q-ARM-kK is the original sf2-ARM-kK with only the schedule's list directory changed
    want=$(sed "s#^\(  ([0-9-]* \"\)pit-v13/composition/\(top-3000-[0-9]*\.sexp\")\)\$#\1$QREL/\2#" "$o" | norm)
    [ "$(norm "$s")" = "$want" ] || die "$s is not $o with the schedule lists moved to $QREL (make_specs.sh)"
    [ "$(sched_lists "$s" | grep -c "^$QREL/top-3000-")" = 27 ] || die "$s: expected 27 schedule lines under $QREL"
    [ "$(sched_lists "$s" | grep -vc "^$QREL/")" = 0 ] || die "$s: a schedule line outside $QREL"
    for l in $(sched_lists "$s"); do [ -s "$REPO/trading/test_data/backtest_scenarios/$l" ] || die "$s: $l not derived (sh chain.sh qlists)"; done
    case "$(norm "$s")" in *'((require_structural_stoptrue))'*) ;; *) die "$s lacks ((require_structural_stop true))" ;; esac
    case "$(norm "$s")" in *"((screening_config((tiebreak_seed$1))))"*) ;; *) die "$s lacks tiebreak_seed $1" ;; esac
    nf=$(norm "$s" | grep -o min_score_override | wc -l | tr -d ' ')
    case $arm in
      S3) [ "$nf" = 0 ] || die "$s: the control must not set min_score_override" ;;
      *) [ "$nf" = 1 ] && [ "$(grep -v '^;;' "$s" | grep -cF "$(floor_line "$arm")")" = 1 ] || die "$s: the line $(floor_line "$arm") must be there once" ;;
    esac
    un=$(universe_n "$s"); ln=$(loaded_n "$s")
    [ "$un" = "$EXPECT_UNION" ] && [ "$ln" = "$EXPECT_LOADED" ] || die "$s: schedule union $un / loads $ln, expected $EXPECT_UNION / $EXPECT_LOADED"
    ! list_syms "$s" | grep -qx "$QSYM" || die "$s: $QSYM is in a schedule list"
  done
  # the originals the specs derive from are still the record control and its floors (as the original kit checked)
  so=$(orig_spec_of S3 "$1")
  [ "$(norm "$so")" = "$(norm "$udr")" ] || die "$so body differs from $udr"
  log "SPEC CHECKS OK k$1 (sf2q-ARM-k$1 = sf2-ARM-k$1 with the 27 lists under $QREL, ARM in $ARMS; sf2-S3-k$1 body = udr-S3-k$1; union $EXPECT_UNION, loads $EXPECT_LOADED, no $QSYM)"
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
runner() { # $1 spec dir, $2 log, $3 prefix (time and timeout); the stage set by use_stage
  dk "TRADING_DATA_DIR=$(cpath "$TD") TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 SNAPSHOT_MAX_MMAP_HANDLES=$MMAP_HANDLES $3 ./_build/default/trading/backtest/scenarios/scenario_runner.exe --dir $(cpath "$1") --fixtures-root $CROOT/trading/test_data/backtest_scenarios --snapshot-dir $(cpath "$WH") --no-emit-all-eligible --progress-every 26 --parallel 1 > $(cpath "$2") 2>&1; echo exit=\$? >> $(cpath "$2")"
}
out_of() { hpath "$(grep 'Output root' "$1" | tail -1 | sed 's/.*: //')"; }   # $1 runner log -> the output root
rm_root() { case $1 in */dev/backtest/scenarios-*) rm -rf "$1" ;; esac; }   # never anything but a runner's own root

# Three months of each arm (2000-01-03 .. 2000-03-31), as in the original kit, with the derived lists' counts.
preflight() { # $1 seed
  for arm in $ARMS; do name=sf2q-$arm-k$1; pd=$WORK/preflight-$name; s=$(spec_of "$arm" "$1")
    if logged "PREFLIGHT_OK $name "; then log "SKIP preflight $name (done)"; continue; fi
    rm -rf "$pd"; mkdir -p "$pd"
    sed "s/(end_date 2026-06-26)/(end_date 2000-03-31)/" "$s" > "$pd/$name.sexp"
    grep -q "(end_date 2000-03-31)" "$pd/$name.sexp" || die "preflight $name: end_date not rewritten"
    log "PREFLIGHT $name (to 2000-03-31)"; t0=$(date +%s); runner "$pd" "$pd.log" "timeout 3600"
    po=$(out_of "$pd.log")
    [ -s "$po/$name/actual.sexp" ] || die "preflight $name wrote no actual.sexp (see $pd.log)"
    p=$(tr -d ' \t\n' < "$po/$name/params.sexp")
    ic=$(echo "$p" | sed -n 's/.*(initial_cash\([0-9.]*\)).*/\1/p')
    awk -v a="$ic" 'BEGIN { exit !(a + 0 == 100000) }' || die "preflight $name: params.sexp initial_cash '$ic', expected 100000"
    case "$p" in *'(max_entry_adv_participation(0.10))'*'(min_entry_dollar_adv100000.0)'*'(min_hold_dollar_adv50000.0)'*) ;;
      *) die "preflight $name: params.sexp lacks the live-size lines in order" ;; esac
    case "$p" in *require_structural_stopfalse*) die "preflight $name: params carries require_structural_stop false (all arms keep the gate)" ;; esac
    case "$arm:$p" in
      S3:*min_score_override*) die "preflight $name: the control's params carry min_score_override" ;;
      S3:*) ;;
      F*:*"$(floor_line "$arm" | tr -d ' ')"*) log "FLOOR $name: params.sexp carries $(floor_line "$arm")" ;;
      *) die "preflight $name: params.sexp does not carry $(floor_line "$arm")" ;;
    esac
    us=$(echo "$p" | sed -n 's/.*(universe_size\([0-9]*\)).*/\1/p'); ue=$(universe_n "$s")
    [ "$us" = "$ue" ] && [ "$us" = "$EXPECT_UNION" ] || die "preflight $name: params universe_size $us, expected the schedule's union $ue (= $EXPECT_UNION)"
    cache=$(grep -h 'Panel_runner: snapshot cache hits' "$pd.log" | tail -1)
    nsy=$(echo "$cache" | sed -n 's/.* n_symbols=\([0-9]*\) .*/\1/p'); na=$(echo "$cache" | sed -n 's/.*n_symbols_absent=\([0-9]*\).*/\1/p')
    le=$(loaded_n "$s")
    t=sf2q-$arm-k$1; absent_syms "$s" > "$ART/$t-absent.txt"; ab=$(wc -l < "$ART/$t-absent.txt" | tr -d ' ')
    log "ABSENT $name: $ab of $le loadable names not in the $WH_NAME manifest (art/$t-absent.txt; quarantine: $(grep -v '^#' "$REPO/$PIT/quarantine.txt" | cut -d' ' -f1 | tr '\n' ' ')+ $QSYM by list)"
    [ "$nsy" = "$le" ] && [ -n "$na" ] && [ "$na" -le "$ab" ] \
      || die "preflight $name: n_symbols=$nsy n_symbols_absent=$na (expected $le and at most the $ab names of art/$t-absent.txt)"
    [ "$le" = "$EXPECT_LOADED" ] || die "preflight $name: loads $le, expected $EXPECT_LOADED"
    [ "$(tr '\n' ' ' < "$ART/$t-absent.txt" | sed 's/ $//')" = "$EXPECT_ABSENT" ] \
      || die "preflight $name: absent names '$(tr '\n' ' ' < "$ART/$t-absent.txt")', expected '$EXPECT_ABSENT'"
    rm_root "$po"; log "PREFLIGHT_OK $name ($(( $(date +%s) - t0 ))s, initial_cash=$ic, universe_size=$us, n_symbols=$nsy absent=$na)"
  done
}

# One 26y cell. Its files land in $3 as <tag>-<kind>; the .ok marker is written last.
run_cell() { # $1 tag, $2 scenario name, $3 artifact dir, $4 spec file
  tag=$1; name=$2; a=$3; d=$WORK/cell-$tag
  [ -f "$a/$tag.ok" ] && { log "SKIP $tag (done)"; return 0; }
  rm -rf "$d"; mkdir -p "$d"; rm -f "$a/$tag"-* "$a/$tag".*; cp "$4" "$d/" || return 1
  log "RUN $tag (stage $STAGE)"; t0=$(date +%s)
  runner "$d" "$a/$tag.log" "/usr/bin/time -f 'peak_rss_kb=%M' -o $(cpath "$a")/$tag.rss timeout $CELL_TIMEOUT"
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

# ------------------------------------------------------------------------------------------------------------ QCHECK
# PREREG addendum "The check that replaces the tripwire". Per screening Friday, the cascade's decision list (every top-N
# candidate and its outcome, cascade_summaries, #3139) as one signature: "SYMBOL=P" for a placed entry, "SYMBOL=<skip
# reason>" otherwise, in list order. DROP removes one symbol from the original's lists; mode placed keeps only the
# placed entries (the decisions that change the book).
decisions_extract() { # $1 trade_audit.sexp, $2 symbol to drop ("" none), $3 all|placed -> stdout "date<TAB> sig", sorted
  tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks /, "\n&"); gsub(/\(cascade_summaries /, "\n&"); print }' |
    awk -v drop="${2:-}" -v mode="${3:-all}" '
      index($0, "(cascade_summaries ") == 1 { on = 1; next }
      on && /^\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks / { d = substr($0, 8, 10); s = $0; sig = ""
        while (match(s, /\(symbol [^ )]+\) \(side [A-Za-z]+\) \(outcome (Placed|\(Skipped [A-Za-z_]+\))/)) {
          r = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
          split(r, t, /[() ]+/)          # t[3] symbol, t[7] Placed | Skipped, t[8] the skip reason
          if (t[3] == drop) continue
          if (t[7] == "Placed") sig = sig " " t[3] "=P"; else if (mode == "all") sig = sig " " t[3] "=" t[8] }
        print d "\t" sig }' | LC_ALL=C sort
}
before() { awk -v a="$1" -v b="$2" 'BEGIN { exit !(a < b) }'; }   # ISO date $1 earlier than $2 (string order)
first_diff() { LC_ALL=C comm -3 "$1" "$2" | sed 's/^[[:space:]]*//' | cut -c1-10 | LC_ALL=C sort | head -1; }   # earliest differing date
# Rows of a CSV (header dropped) whose column $2 is before date $3, sorted; $4 optional column list to keep.
NOID="1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 21 22 23 24 25"   # trades.csv columns less position_id (20)
rows_before() { awk -F, -v c="$2" -v e="$3" -v k="${4:-}" 'FNR > 1 && $c < e { if (k == "") print; else { n = split(k, ks, " "); o = ""; for (i = 1; i <= n; i++) o = o (i > 1 ? "," : "") $(ks[i]); print o } }' "$1" | LC_ALL=C sort; }

qcheck() { # $1 arm, $2 seed: this cell against the same arm's original cell. Logs QCHECK PASS|FAIL, returns 0|1
  arm=$1; k=$2; t=sf2q-$arm-k$k-s0; o=$WORK/orig/sf2-$arm-k$k-s0; qd=$WORK/qcheck-$t; ql=$ART/$t.qcheck.log
  rm -rf "$qd"; mkdir -p "$qd"; : > "$ql"
  for f in "$ART/$t-trade_audit.sexp" "$ART/$t-trades.csv" "$ART/$t-equity_curve.csv" "$o-trade_audit.sexp" "$o-trades.csv" "$o-equity_curve.csv"; do
    [ -s "$f" ] || { log "QCHECK FAIL $t: missing $f"; return 1; }; done
  why=
  # (a) the quarantine held: no BASFY anywhere in this cell's decisions, trades or open book
  nq=$(grep -o "(symbol $QSYM)" "$ART/$t-trade_audit.sexp" | wc -l | tr -d ' ')
  nt=$(grep -c "^$QSYM," "$ART/$t-trades.csv"); no=$(grep -c "$QSYM" "$ART/$t-open_positions.csv" 2>/dev/null)
  [ "$nq" = 0 ] && [ "$nt" = 0 ] && [ "${no:-0}" = 0 ] || why="$why; $QSYM leaked (audit $nq, trades $nt, open ${no:-0})"
  # (b) where the original met BASFY: B = Fridays on which BASFY sat in its top-N list, Bp = the first it was placed,
  # Ef = the original's BASFY fill (entry_date)
  decisions_extract "$o-trade_audit.sexp" "" all > "$qd/orig-all.tsv"
  B=$(awk -F'\t' -v s=" $QSYM=" 'index($2 " ", s) { print $1 }' "$qd/orig-all.tsv" | tr '\n' ' ' | sed 's/ $//')
  Bp=$(awk -F'\t' -v s=" $QSYM=P" 'index($2 " ", s " ") { print $1; exit }' "$qd/orig-all.tsv")
  Ef=$(awk -F, -v s="$QSYM" 'NR > 1 && $1 == s { print $3 }' "$o-trades.csv" | LC_ALL=C sort | head -1)
  # (c) the first Friday on which the placed decisions differ (the original's with BASFY dropped), and the first on which
  # any decision differs (description)
  decisions_extract "$o-trade_audit.sexp" "$QSYM" placed > "$qd/orig-p.tsv"; decisions_extract "$ART/$t-trade_audit.sexp" "" placed > "$qd/q-p.tsv"
  decisions_extract "$o-trade_audit.sexp" "$QSYM" all > "$qd/orig-a.tsv"; decisions_extract "$ART/$t-trade_audit.sexp" "" all > "$qd/q-a.tsv"
  Fm=$(first_diff "$qd/orig-p.tsv" "$qd/q-p.tsv"); Fa=$(first_diff "$qd/orig-a.tsv" "$qd/q-a.tsv")
  # (d) Fm must be caused by BASFY: a B Friday, or on or after the original's BASFY decision (the book differs from then)
  cause=none
  if [ -n "$Fm" ]; then
    case " $B " in *" $Fm "*) cause="a $QSYM Friday" ;; esac
    [ "$cause" = none ] && [ -n "$Bp" ] && ! before "$Fm" "$Bp" && cause="on or after the $QSYM decision $Bp"
    [ "$cause" != none ] || why="$why; first placed-set difference $Fm is not a $QSYM Friday and precedes any $QSYM decision"
  fi
  # (e) identical up to E0 = the earlier of Fm and Ef: every equity_curve row before E0, every round trip closed before
  # E0, and the entry of every position opened before E0 (symbol, side, entry date and price, quantity)
  # position_id (column 20) is left out: its counter is global and also advances on candidates that are skipped, so it
  # shifts when a top-N list changes even when no trade does (seen on the original cells: same trips, other ids).
  rows_before "$o-trades.csv" 3 9999 "$NOID" > "$qd/ot"; rows_before "$ART/$t-trades.csv" 3 9999 "$NOID" > "$qd/qt"   # all trips, less ids
  E0=$Fm; [ -n "$Ef" ] && { [ -z "$E0" ] || before "$Ef" "$E0"; } && E0=$Ef
  if [ -z "$E0" ]; then   # nothing placed differs and the original never held BASFY: the cell must equal the original
    cmp -s "$qd/ot" "$qd/qt" && cmp -s "$ART/$t-equity_curve.csv" "$o-equity_curve.csv" \
      || why="$why; no placed-set difference and no $QSYM position, yet the round trips or equity_curve.csv differ"
    span="whole run (every round trip less position_id, and equity_curve.csv byte-identical)"
  else
    rows_before "$o-equity_curve.csv" 1 "$E0" > "$qd/oe"; rows_before "$ART/$t-equity_curve.csv" 1 "$E0" > "$qd/qe"
    rows_before "$o-trades.csv" 4 "$E0" "$NOID" > "$qd/oc"; rows_before "$ART/$t-trades.csv" 4 "$E0" "$NOID" > "$qd/qc"
    rows_before "$o-trades.csv" 3 "$E0" "1 2 3 6 8" > "$qd/oo"; rows_before "$ART/$t-trades.csv" 3 "$E0" "1 2 3 6 8" > "$qd/qo"
    ne=$(wc -l < "$qd/oe" | tr -d ' ')
    [ "$ne" -gt 0 ] && cmp -s "$qd/oe" "$qd/qe" || why="$why; equity_curve differs before $E0 (first: $(LC_ALL=C comm -3 "$qd/oe" "$qd/qe" | sed 's/^[[:space:]]*//' | cut -d, -f1 | LC_ALL=C sort | head -1))"
    cmp -s "$qd/oc" "$qd/qc" || why="$why; round trips closed before $E0 differ"
    cmp -s "$qd/oo" "$qd/qo" || why="$why; entries opened before $E0 differ"
    span="before $E0: $ne equity rows, $(wc -l < "$qd/oc" | tr -d ' ') closed trips, $(wc -l < "$qd/oo" | tr -d ' ') entries identical"
  fi
    oo=$(LC_ALL=C comm -23 "$qd/ot" "$qd/qt" | wc -l | tr -d ' '); qo=$(LC_ALL=C comm -13 "$qd/ot" "$qd/qt" | wc -l | tr -d ' ')
  {
    echo "QCHECK $t vs the original sf2-$arm-k$k-s0 (PREREG addendum)"
    echo "B ($QSYM in the original's top-N list): ${B:-none}"
    echo "Bp (first $QSYM placed): ${Bp:-none}; Ef (original $QSYM fill): ${Ef:-none}"
    echo "Fm (first placed-set difference): ${Fm:-none}; cause: $cause"
    echo "Fa (first decision-list difference, description): ${Fa:-none}"
    echo "identical $span"
    echo "round trips only in the original: $oo; only in this cell: $qo"
    echo "result: $([ -z "$why" ] && echo PASS || echo "FAIL${why}")"
  } > "$ql"
  if [ -z "$why" ]; then log "QCHECK PASS $t: Fm=${Fm:-none} ($cause), Ef=${Ef:-none}; identical $span; trips orig-only $oo, here-only $qo"; return 0
  else log "QCHECK FAIL $t:${why#;} (Fm=${Fm:-none}, B=${B:-none}, Ef=${Ef:-none}; $t.qcheck.log)"; return 1; fi
}
qgate() { # $1 seed: QCHECK on S3, a hard gate before the F cells (PREREG addendum: a failure means stop)
  t=sf2q-S3-k$1-s0
  if logged "QCHECK PASS $t\|QCHECK WAIVED for $t:"; then log "SKIP QCHECK $t (done)"; return 0; fi
  qcheck S3 "$1" && return 0
  [ -n "${QCHECK_WAIVE:-}" ] || die "QCHECK: $t is not the original S3 up to $QSYM; stop (PREREG addendum). Diagnose the build, image or stage; no F cell is run."
  log "QCHECK WAIVED for $t: $QCHECK_WAIVE"
}

# S3 first, then its QCHECK, then F85, F86: the cells never run side by side (PAR is a memory report).
cells() { # $1 seed
  use_stage v13; log "CELLS k$1: S3, QCHECK, F85, F86 in this order (PAR $(par_n), unused: the QCHECK gates the F arms)"
  for arm in $ARMS; do
    run_cell "sf2q-$arm-k$1-s0" "sf2q-$arm-k$1" "$ART" "$(spec_of "$arm" "$1")" \
      || die "CELL FAILED sf2q-$arm-k$1-s0 (art/sf2q-$arm-k$1-s0.log); a relaunch re-runs only unfinished cells"
    disk_ok || die "disk < ${DISK_MIN_GB}G"
    if [ "$arm" = S3 ]; then qgate "$1"
    elif ! logged "QCHECK PASS sf2q-$arm-k$1-s0\|QCHECK FAIL sf2q-$arm-k$1-s0"; then
      qcheck "$arm" "$1" || log "QCHECK $arm k$1 failed: that arm's seed is INVALID for the read (PREREG addendum); the chain continues"
    fi
  done
}

# ---------------------------------------------------------------------------------------------------------- extracts
# Unchanged from the original kit.
audit_records() { tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(entry \(/, "\n&"); print }'; }
entries_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'position_id\tsymbol\tdecision_date\tkind\tside\tskip_reason\tstop_floor_kind\n'
  audit_records "$1" | awk '
    /^\(\(entry \(/ {
      sym = ""; d = ""; id = ""; side = ""; sk = "?"
      if (match($0, /\(symbol [^ )]+\)/)) sym = substr($0, RSTART + 8, RLENGTH - 9)
      if (match($0, /\(entry_date [0-9-]+\)/)) d = substr($0, RSTART + 12, RLENGTH - 13)
      if (match($0, /\(position_id [^ )]+\)/)) id = substr($0, RSTART + 13, RLENGTH - 14)
      if (match($0, /\(side [A-Za-z]+\)/)) side = substr($0, RSTART + 6, RLENGTH - 7)
      if (match($0, /\(stop_floor_kind [A-Za-z_]+\)/)) sk = substr($0, RSTART + 17, RLENGTH - 18)
      print id "\t" sym "\t" d "\tplaced\t" side "\t-\t" sk
      s = $0; i = index(s, "(alternatives_considered"); if (i == 0) next; s = substr(s, i)
      while (match(s, /\(symbol [^ )]+\) \(side [A-Za-z]+\) \(score [^ )]+\) \(grade [A-Za-z_]+\) \(reason_skipped [A-Za-z_]+\)/)) {
        r = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
        split(r, t, /[() ]+/)
        k = d "|" t[3] "|" t[11]
        if (!(k in seen)) { seen[k] = 1; print "-\t" t[3] "\t" d "\tskipped\t" t[5] "\t" t[11] "\t-" } } }' |
    LC_ALL=C sort -t "$(printf '\t')" -k3,3 -k4,4 -k1,1
}
nss_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'year\tno_structural_stop_skips\tscreening_fridays\n'
  tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks /, "\n&"); gsub(/\(cascade_summaries /, "\n&"); print }' | awk '
    index($0, "(cascade_summaries ") == 1 { on = 1; next }
    on && /^\(\(date [0-9]+-/ { y = substr($0, 8, 4); f[y]++; s[y] += gsub(/\(Skipped No_structural_stop\)/, "&") }
    END { for (y in f) printf "%s\t%d\t%d\n", y, s[y] + 0, f[y] }' | LC_ALL=C sort
}
cascade_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'date\tmacro_trend\tlong_breakout_admitted\tlong_grade_admitted\tlong_top_n_admitted\tentered\n'
  tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks /, "\n&"); print }' | awk '
    function f(n,   v) { v = "?"; if (match($0, "\\(" n " [^ )]+\\)")) v = substr($0, RSTART + length(n) + 2, RLENGTH - length(n) - 3); return v }
    /^\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks / {
      print substr($0, 8, 10) "\t" f("macro_trend") "\t" f("long_breakout_admitted") "\t" f("long_grade_admitted") "\t" f("long_top_n_admitted") "\t" f("entered") }' |
    LC_ALL=C sort -u
}
diff_longs() { awk -F'\t' 'FNR == 1 { f++ } $4 == "placed" && $5 == "Long" { k = $2 FS $3; if (f == 1) a[k] = 1; else { b[k] = 1; if (!(k in a)) nb++ } }
    END { for (k in a) if (!(k in b)) na++; print na + 0, nb + 0 }' "$1" "$2"; }
entries_line() { # $1 entries.tsv
  awk -F'\t' '$4 == "placed" { n++; if ($5 == "Long") l++; k[$7]++ } $4 == "skipped" { s++ } END {
      printf "placed %d (long %d) placed_Buffer_fallback %d (%.1f%%) skipped %d", n, l, k["Buffer_fallback"], (n ? 100 * k["Buffer_fallback"] / n : 0), s }' "$1"
}
cascade_line() { # $1 cascade.tsv
  awk -F'\t' 'NR > 1 { n++; if ($4 + 0 < 20) c++; if ($4 + 0 == 0) z++ } END { printf "%d Fridays, long_grade_admitted < 20 on %d, = 0 on %d", n, c, z }' "$1"
}

reads() { # $1 seed: extracts, V6 (each F arm vs S3) and liveness, each skipped once written
  for arm in $ARMS; do t=sf2q-$arm-k$1-s0
    [ -s "$ART/$t-entries.tsv" ] || { entries_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-entries.tsv" || die "ENTRIES $t: extract FAILED"; }
    [ -s "$ART/$t-nss.tsv" ] || { nss_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-nss.tsv" || die "NSS $t: extract FAILED"; }
    [ -s "$ART/$t-cascade.tsv" ] || { cascade_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-cascade.tsv" || die "CASCADE $t: extract FAILED"; }
    log "EXTRACT $t: $(entries_line "$ART/$t-entries.tsv") | No_structural_stop skips $(awk -F'\t' 'NR > 1 { s += $2 } END { print s + 0 }' "$ART/$t-nss.tsv") | cascade $(cascade_line "$ART/$t-cascade.tsv")"
  done
  for arm in $FARMS; do c=$(ctrl_of "$arm"); ct=sf2q-$c-k$1-s0; at=sf2q-$arm-k$1-s0; v=$ART/$at.v6diff-$c.log
    [ -s "$v" ] || dk "./_build/default/trading/backtest/validation/bin/validator_diff.exe -check V6 -report pair=$(cpath "$ART")/$ct-validator.sexp.sexp -report arm=$(cpath "$ART")/$at-validator.sexp.sexp > $(cpath "$v") 2>&1; echo exit=\$? >> $(cpath "$v")"
    same=differ; cmp -s "$ART/$ct-trades.csv" "$ART/$at-trades.csv" && same=IDENTICAL
    log "PAIR k$1 $arm vs $c: trades.csv $same; V6 $(tail -1 "$v")"
    dl=$(diff_longs "$ART/$ct-entries.tsv" "$ART/$at-entries.tsv"); so=${dl% *}; fo=${dl#* }
    lv=$(awk -v a="$so" -v b="$fo" 'BEGIN { print (a + b >= 30) ? "live" : "NOT live" }')
    log "LIVE k$1 $arm: $(( so + fo )) placed long entries differ from S3 ($so S3-only, $fo $arm-only; $lv; PREREG: live when >= 30)"
  done
}

# ------------------------------------------------------------------------------------------------ review-pack inputs
packprep() { # $1 seed (unchanged from the original kit)
  log "PACKPREP k$1: build trade_audit_report_bin"; nobin=
  dk "dune build trading/backtest/bin/trade_audit_report_bin.exe > $(cpath "$WORK")/build-pack.log 2>&1" \
    || { log "PACKPREP WARN k$1: trade_audit_report_bin build failed (work/build-pack.log); no reports"; nobin=1; }
  for arm in $ARMS; do t=sf2q-$arm-k$1-s0; [ -f "$ART/$t.packprep.ok" ] && { log "SKIP packprep $t (done)"; continue; }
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

# On the dispatcher's machine, after both sessions' publish: one pack per arm over seeds 3 and 4 in the trading-results
# checkout at TR (labels k3, k4). Host-only (--no-container). DATA = a bar store whose SPY covers 1999- (default $REPO/data).
pack() { # $1 arm
  case "${1:-}" in S3|F85|F86) ;; *) echo "usage: sh $0 pack S3|F85|F86" >&2; exit 2 ;; esac
  runs=; for k in 3 4; do src=$TR/$EXP/results/k$k; t=sf2q-$1-k$k-s0
    [ -s "$src/$t-trades.csv" ] || { log "PACK $1: no k$k in $TR (not published yet?)"; continue; }
    d=$OUT/pack/$1/k$k; rm -rf "$d"; mkdir -p "$d"
    for f in "$src/$t"-*; do b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; done
    pub=$REPO/$EXP/results/k$k; for f in "$pub/$t"-*; do [ -f "$f" ] && { b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; }; done
    [ -s "$d/trade_audit.sexp.gz" ] && gunzip -f "$d/trade_audit.sexp.gz"
    runs="$runs k$k=$d/"; done
  [ -n "$runs" ] || die "pack $1: no published seed under $TR/$EXP/results/"
  # shellcheck disable=SC2086
  sh "$REPO/dev/scripts/review_pack.sh" --out "$OUT/review-$1" --no-container --run-kind seed --data-dir "${DATA:-$REPO/data}" \
    --title "Score floor 2, BASFY quarantined, $1 (top-3000)" $runs || die "review_pack.sh failed for $1"
  log "PACK $1: $OUT/review-$1/site (render: sh dev/scripts/review_pack_render.sh --site $OUT/review-$1/site)"
}

# Public files of LONG_LINES lines or more (entries.tsv, cascade.tsv, macro_trend.sexp) stay in the private half only;
# results/kK/private-manifest.md5 in the public half lists each one's md5, line count and repo path (b08689bc2).
collect() { # $1 seed
  k=$1; pub=$OUT/results/k$k/public/$EXP/results/k$k; prv=$OUT/results/k$k/private/$EXP/results/k$k
  rm -rf "$OUT/results/k$k"; mkdir -p "$pub" "$prv"
  for f in "$ART"/sf2q-*-k"$k"-s0[.-]* "$ART"/sf2q-*-k"$k"-absent.txt; do [ -f "$f" ] || continue; b=${f##*/}; c=$(classify "$b")
    [ "$c" = skip ] && continue; cp "$f" "$prv/"; [ "$c" = private ] || cp "$f" "$pub/"; done
  man=$pub/private-manifest.md5; echo "# Files kept in dayfine/trading-results at the same path (>= $LONG_LINES lines). md5  lines  path" > "$man"
  for f in "$pub"/*; do b=${f##*/}; [ "$b" = private-manifest.md5 ] && continue
    n=$(wc -l < "$f" | tr -d ' '); [ "$n" -ge "$LONG_LINES" ] || continue
    printf '%s  %s  %s\n' "$(md5_of "$f")" "$n" "$EXP/results/k$k/$b" >> "$man"; rm -f "$f"; done
  cp "$LOG" "$pub/chain-k$k.log"; cp "$WORK"/td-ca-extra-*.txt "$pub/" 2>/dev/null
  log "COLLECT k$k: public $(find "$pub" -type f | wc -l | tr -d ' ') files ($(( $(wc -l < "$man") - 1 )) long files in the manifest), private $(find "$prv" -type f | wc -l | tr -d ' ') files ($OUT/results/k$k)"
}

publish() { # $1 seed: the private half into trading-results main
  k=$1; src=$OUT/results/k$k/private
  [ -d "$src/$EXP" ] || die "nothing collected for k$k (sh chain.sh collect $k)"
  [ -d "$TR/.git" ] && git -C "$TR" remote get-url origin 2>/dev/null | grep -q trading-results || die "no dayfine/trading-results checkout at TR=$TR"
  { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && git -C "$TR" merge -q --ff-only origin/main; } \
    || die "trading-results at $TR does not fast-forward to origin/main"
  cp -R "$src"/. "$TR/"; git -C "$TR" add "$EXP"
  git -C "$TR" diff --cached --quiet || G "$TR" commit -q -m "score-floor-2 BASFY rerun k$k: price-bearing cells" || die "trading-results commit"
  i=0; until git -C "$TR" push -q origin HEAD:main 2>/dev/null; do i=$((i + 1))
    [ "$i" -le 3 ] && G "$TR" pull -q --rebase origin main || die "push trading-results main"; done
  log "PUBLISH k$k private: dayfine/trading-results main at $(git -C "$TR" rev-parse --short=9 HEAD)"
}

dry_run() { # [$1 seed]
  seeds=${1:-3 4}
  echo "score-floor-2-basfy dry run: no guards, no container, no network; writes only the derived lists under $(echo "$QL" | sed "s#^$REPO/##")."
  for k in $seeds; do seed_ok "$k" || { echo "usage: sh $0 dry-run [3|4]" >&2; exit 2; }; done
  list_checks
  use_stage v13
  for k in $seeds; do
    echo "== session k$k (SC_SHA=<sha> sh $EXP/chain.sh run $k)"
    spec_checks "$k"
    echo "  0. image: docker pull $IMG on a first launch (Id must be $IMG_ID unless IMAGE_WAIVE); IMAGE_PIN after the first build"
    echo "  0. guards: SC_SHA on origin/main, HEAD's trading/ = $SRC_SHA's; originals from TR=$TR checked against orig.md5.txt"
    echo "  1. stage v13 ($WH_NAME, $CA_NAME, $BARS_NAME; mmap handles $MMAP_HANDLES), then the list checks and qlists again"
    echo "  2. preflight to 2000-03-31: $(for a in $ARMS; do printf 'sf2q-%s-k%s ' "$a" "$k"; done)(universe_size $EXPECT_UNION, n_symbols $EXPECT_LOADED, ABSENT = $EXPECT_ABSENT, floor line in F only)"
    echo "  3. cells in order: sf2q-S3-k$k-s0, QCHECK S3 (hard gate), sf2q-F85-k$k-s0, QCHECK F85, sf2q-F86-k$k-s0, QCHECK F86"
    for a in $ARMS; do s=$EXP/specs/sf2q-$a-k$k.sexp; c=$(ctrl_of "$a"); pr=-; [ "$c" = - ] || pr="V6 vs sf2q-$c-k$k-s0"
      fl=none; [ "$a" = S3 ] || fl=$(floor_line "$a")
      printf '     cell sf2q-%s-k%s-s0  spec %s  union %s, loads %s  floor %s  %s  QCHECK vs %s/results/k%s/sf2-%s-k%s-s0 (TR)\n' \
        "$a" "$k" "$s" "$(universe_n "$REPO/$s")" "$(loaded_n "$REPO/$s")" "$fl" "$pr" "$SF2" "$k" "$a" "$k"; done
    echo "  4. extracts (entries, nss, cascade), V6 each F arm vs S3, LIVE per F arm -> review-pack inputs -> collect"
    echo "     -> public -> $EXP/results/k$k/ (this repo; long tables listed in private-manifest.md5); private -> trading-results $EXP/results/k$k/"
  done
  echo "public kinds: actual.sexp summary.sexp params.sexp nss.tsv absent.txt trades.md5.txt .rss .validator.log .v6diff-*.log .qcheck.log chain log private-manifest.md5"
  echo "private kinds (trading-results only): trades.csv equity_curve.csv open_positions.csv final_prices.csv splits.csv force_liquidations.sexp validator reports cell log, entries.tsv cascade.tsv macro_trend.sexp (long), review-pack inputs"
}

cmd_run() { # $1 seed
  seed_ok "${1:-}" || { echo "usage: sh $0 run K   (K in 3, 4)" >&2; exit 2; }
  exec 9>"$OUT/chain.lock"; flock -n 9 || die "another chain.sh run holds $OUT/chain.lock"
  rm -rf "$OUT/tmp"/r2_bars.* "$OUT"/v13/warehouse.partial.*   # a restart mid-pull's leftovers, safe under the lock
  log "score-floor-2-basfy run k$1; SC_SHA=${SC_SHA:-unset} CELL_TIMEOUT=${CELL_TIMEOUT}s"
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
  log "SCORE-FLOOR-2-BASFY k$1 DONE. Next: sh $EXP/chain.sh publish $1 (trading-results), then commit results/k$1/public into this repo."
}

case "$CMD" in
  dry-run) dry_run "${1:-}" ;;
  run) cmd_run "${1:-}" ;;
  stage) case "${1:-}" in v13) guards; stage "$1" ;; *) echo "usage: sh $0 stage v13" >&2; exit 2 ;; esac ;;
  check) seed_ok "${1:-}" || { echo "usage: sh $0 check 3|4" >&2; exit 2; }; list_checks; spec_checks "$1" ;;
  lists) list_checks ;;
  qlists) qlists ;;
  originals) seed_ok "${1:-}" || { echo "usage: sh $0 originals 3|4" >&2; exit 2; }; originals "$1" ;;
  qcheck) case "${1:-}" in S3|F85|F86) ;; *) echo "usage: sh $0 qcheck S3|F85|F86 K" >&2; exit 2 ;; esac
          seed_ok "${2:-}" || { echo "usage: sh $0 qcheck ARM 3|4" >&2; exit 2; }; qcheck "$1" "$2" ;;
  pack) pack "${1:-}" ;;
  collect) seed_ok "${1:-}" || { echo "usage: sh $0 collect 3|4" >&2; exit 2; }; collect "$1" ;;
  publish) seed_ok "${1:-}" || { echo "usage: sh $0 publish 3|4" >&2; exit 2; }; publish "$1" ;;
  entries) entries_extract "${1:?usage: sh $0 entries AUDIT}" ;;
  nss) nss_extract "${1:?usage: sh $0 nss AUDIT}" ;;
  cascade) cascade_extract "${1:?usage: sh $0 cascade AUDIT}" ;;
  decisions) decisions_extract "${1:?usage: sh $0 decisions AUDIT [DROP] [all|placed]}" "${2:-}" "${3:-all}" ;;
  *) echo "usage: sh $0 {dry-run [K]|run K|stage v13|check K|lists|qlists|originals K|qcheck ARM K|collect K|publish K|pack S3|F85|F86|entries AUDIT|nss AUDIT|cascade AUDIT|decisions AUDIT [DROP] [MODE]}  (K in 3, 4)" >&2; exit 2 ;;
esac
