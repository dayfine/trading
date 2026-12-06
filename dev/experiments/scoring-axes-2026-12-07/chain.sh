#!/bin/sh
# scoring-axes-2026-12-07: one tie seed's cells of the scoring-axes wave (plan dev/plans/scoring-axes-2026-12-06.md §2-§3:
# E1 = RC, RG, RL13; E2 = T4, T2; one shared control S3; E0 on seed 0) with the build tripwire first, in a Claude cloud
# session (docs/howtos/claude_cloud_sessions.md). Five sessions, one per seed, run side by side. Pre-registration and
# decision rules: PREREG.md beside this file; run notes: README.md. NOT run by its author.
#
#   sa-E0-k0     udr-S3-k0 unchanged (BASFY in) + --emit-candidates: E0, and seed 0's tripwire (md5 = udr-S3-k0)
#   sa-S3u-kK    udr-S3-kK unchanged (BASFY in), K = 1, 2: the tripwire of seeds 1 and 2 (md5 = udr-S3-kK)
#   sa-S3-kK     udr-S3-kK with every schedule list minus BASFY (#3775): the control. On K = 3, 4 it is the tripwire
#                itself (md5 = the committed sf2q-S3-kK of ../score-floor-2-basfy-rerun-2026-12-05/)
#   sa-RC-kK     S3 + ((screening_config ((weights ((w_positive_rs_flat (20)))))))            V6 vs S3
#   sa-RG-kK     S3 + the RC line + ((enable_rs_positive_declining true))                    V6 vs S3
#   sa-RL13-kK   S3 + ((rs_trend_lookback (13)))                                              V6 vs S3
#   sa-T4-kK     S3 + ((screening_config ((score_tier_edges (85 95 105)))))                   V6 vs S3
#   sa-T2-kK     S3 + ((screening_config ((score_tier_edges (95)))))                          V6 vs S3
# Specs are written by make_specs.sh; every relation is re-checked here (sh chain.sh check K) before anything runs.
#
# Derived from ../score-floor-2-2026-12-01/chain.sh, with the BASFY-free lists (qlists) of
# ../score-floor-2-basfy-rerun-2026-12-05/chain.sh. What changed, and nothing else (README "What differs"):
#   - cells: the tripwire cell first (E0 on k0, S3u on k1 / k2, S3 itself on k3 / k4), then S3, then five arms in the
#     order RC, RG, RL13, T4, T2; five V6 pairs (each arm vs S3); names sa-*, output under .sweep-output/scoring-axes/;
#   - the control and the arms read the BASFY-free lists (qlists, derived at run time and checked against the basfy
#     kit's committed qlists.md5.txt); the tripwire cells read the pit-v13 lists unchanged;
#   - the arm lines are checked in the specs and in each preflight's params.sexp (absent from S3's);
#   - E0: --emit-candidates on that one cell, its preflight included; the parts check (every Admitted and
#     Dropped_at_top_n row carries parts that sum to its score: PREREG E0 liveness, a hard gate on the cell); the top-N
#     extract (topn.tsv); candidates.sexp kept gzipped, private;
#   - liveness adds the RG gate proxy (cascade.tsv vs RC) and the RL13 label check (rs_trend column in entries.tsv);
#   - collect sends public files of 1,000 lines or more to the private half with a private-manifest.md5 line (the
#     b08689bc2 convention, as the basfy kit);
#   - guards: NEED adds e74bc1681 (#3773), 2983bfa89 (#3780, the basfy kit), aa53870a1 (#3783, the plan), and HEAD must
#     declare the four new fields (B1-B4).
# Kept as in the model: the SC_SHA guard, the lock, PAR (memory report), the image pull and IMAGE_PIN, the v13 stage
# and its R2 retry, the pit-v13 list guards, preflight, run_cell, CELL_TIMEOUT, TRIPWIRE_WAIVE, the entries / nss /
# cascade extracts, V6, liveness (>= 30 placed long entries differ), packprep, publish.
#
# One data stage: warehouse v13pit-12710 (12,710 manifest entries, #3712), corpact-2026-11-23, bars data-20261123.
#
# Runs on the session host (POSIX sh) from the session's checkout at SC_SHA, the one main SHA all five sessions use
# (the main commit at launch, which contains this kit and #3786 and #3787; named in the launch brief). Every OCaml step runs in $IMG (default ghcr.io/dayfine/trading-ci:latest) with the
# checkout mounted at /w. Everything is written under .sweep-output/scoring-axes/ (gitignored, inside the mount); TMPDIR
# points there too. Launch (a session's background task is killed at 2 h, so detach):
#   SC_SHA=<sha> setsid nohup sh dev/experiments/scoring-axes-2026-12-07/chain.sh run K \
#     >> .sweep-output/scoring-axes/run.out 2>&1 < /dev/null &
#
# Subcommands:
#   sh chain.sh dry-run [K]     derive the lists (qlists, under .sweep-output/ only) and print every cell of seed K (all
#                               seeds without K): spec, universe, V6 pair, tripwire; runs the spec and list checks. No
#                               guards, no container, no network.
#   sh chain.sh run K           lock -> image pull (first launch) -> guards -> list checks + qlists -> spec checks ->
#                               build -> IMAGE_PIN -> v13 stage -> list checks again -> preflight of every cell -> the
#                               tripwire cell -> TRIPWIRE (hard gate) -> S3 -> RC, RG, RL13, T4, T2 -> extracts -> V6 x5
#                               -> liveness -> E0 parts + top-N extract (k0) -> review-pack inputs -> collect
#   sh chain.sh stage v13       only the stage's R2 pulls (each retried) and data dir (each step leaves a .done marker)
#   sh chain.sh check K         qlists, the spec checks and list checks of seed K (no guards, no container)
#   sh chain.sh lists           qlists and the list checks (no guards, no container)
#   sh chain.sh qlists          only derive and verify the BASFY-free lists
#   sh chain.sh pack ARM        on the dispatcher's machine after publish: the review pack of arm S3, RC, RG, RL13, T4 or
#                               T2 over the seeds in the trading-results checkout at TR (review_pack.sh --no-container)
#   sh chain.sh collect K       split seed K's files into results/kK/public (mark-free, < 1,000 lines: commit to this repo
#                               under $EXP/results/kK/) and results/kK/private (price-bearing or long: trading-results)
#   sh chain.sh publish K       commit and push results/kK/private into the trading-results checkout at TR (default
#                               ../trading-results). The public half is committed by the dispatcher in a results PR.
#   sh chain.sh entries AUDIT   the placed/skipped extract of one trade_audit.sexp (no guards)
#   sh chain.sh nss AUDIT       No_structural_stop skips per year from the audit's weekly decision record (no guards)
#   sh chain.sh cascade AUDIT   the per-Friday cascade counts of one trade_audit.sexp (no guards)
#   sh chain.sh parts CANDS     the E0 parts check of one candidates.sexp (no guards)
#   sh chain.sh topn CANDS      the E0 top-N extract of one candidates.sexp (no guards)
#
# TRIPWIRE_WAIVE="<reason>" continues past a mismatch and logs it (PREREG: a mismatch means stop; waive only on the
# user's word; a waived seed is invalid unless the cause is traced first). On k0 a mismatch of E0 also means the
# logging change moved a trade (PREREG E0). The mark-free evidence is the tripwire cell's own trades.md5.txt.
#
# Resume: re-running `run K` skips each preflight whose PREFLIGHT_OK is logged, each cell with an .ok marker, a logged
# TRIPWIRE MATCH / WAIVED, each extract and V6 log once written. A failed cell keeps only its .log and .rss, so the
# relaunch re-runs it. The lock is an flock on a descriptor, so a killed run leaves no stale lock. A relaunch is pinned
# to the first launch's HEAD and to the image of the first successful build (guards).
#
# Cell guard: CELL_TIMEOUT 28,000 s and CELL_GB 7 as in the model. the first score-floor run's S3 cells took 6,309-8,304 s at
# 5.97-6.06 GB peak RSS (score-floor-2's sf2-S3: 6,518-7,826 s); the arms here keep the cap of 20 and the walk, so take S3's walls for them. E0 also writes the
# candidate log (plan: about 2-2.5 h on cloud). A session runs its cells one after the other (the tripwire gates the
# rest): k0, k1, k2 seven cells (about 12-16 h), k3, k4 six (about 10.5-14 h), plus the stage, the build, the
# preflights (~0.5 h) and the review-pack inputs. There is no session-wide time limit in this script.
# R2 credentials (R2_*) come from the environment and are never printed (dev/scripts/r2_bars.sh header).
set -u

CMD=${1:-}; [ $# -gt 0 ] && shift
REPO=${REPO:-$(cd "$(dirname "$0")/../../.." && pwd)}   # the checkout this script sits in
EXP=dev/experiments/scoring-axes-2026-12-07
UDR=dev/experiments/universe-depth-rerun-2026-11-26     # the model run: S3 specs and the tripwire md5s (k0-k2)
SF2Q=dev/experiments/score-floor-2-basfy-rerun-2026-12-05   # the BASFY-free S3 on k3 / k4 (tripwire) and qlists.md5.txt
PIT=trading/test_data/backtest_scenarios/pit-v13
TWIN_CHECK=trading/devtools/checks/pit_twin_cooccur_check.sh
COMP_MD5=140ae53e42ab75d812ebbe4350fd5688   # md5 of $PIT/composition.md5 as #3734 (0890f9eb9) left it; 58 lists
COMP_N=58
QSYM=BASFY                                  # the quarantined name (#3775, open at this kit's writing)
QL=$REPO/.sweep-output/scoring-axes/qlists  # fixed: the specs name it (make_specs.sh QREL)
QREL=../../../.sweep-output/scoring-axes/qlists/composition
QN_WITH=20                                  # schedule lists that hold BASFY (2001-13, 2015-20, 2022)
# Counts (the model's README "Counts"): the schedule's union (= params universe_size), the cache's n_symbols (union + the
# 15 warehouse extras), and the names the v13pit-12710 manifest lacks (pit-v13/quarantine.txt). The BASFY-free lists
# lose one name from each count; the absent names are the same.
EXPECT_UNION_U=9583; EXPECT_LOADED_U=9598   # tripwire cells (E0, S3u): the pit-v13 lists unchanged
EXPECT_UNION_Q=9582; EXPECT_LOADED_Q=9597   # S3 and the arms: the lists minus BASFY
EXPECT_ABSENT="DNGFF HLAN MDFI SYNI"
HOLD_LINE='((liquidity_config ((min_hold_dollar_adv 50000.0))))'   # the last S3 override; an arm's lines go after it
RC_LINE='((screening_config ((weights ((w_positive_rs_flat (20)))))))'
RG_LINE='((enable_rs_positive_declining true))'
arm_lines() { # $1 arm -> its override lines, one per line (none for S3, E0, S3u)
  case $1 in
    RC) echo "$RC_LINE" ;;
    RG) echo "$RC_LINE"; echo "$RG_LINE" ;;
    RL13) echo '((rs_trend_lookback (13)))' ;;
    T4) echo '((screening_config ((score_tier_edges (85 95 105)))))' ;;
    T2) echo '((screening_config ((score_tier_edges (95)))))' ;;
  esac
}
# The override fields an arm may set; the control and the tripwire cells set none of them.
ARM_FIELDS="w_positive_rs_flat enable_rs_positive_declining rs_trend_lookback score_tier_edges"
PACK_GZ_MAX_MB=95                               # a gzipped file above this is split into parts (GitHub's 100 MB limit)
LONG_LINES=1000                                 # a public file at or above this many lines goes private + manifest
OUT=${OUT:-$REPO/.sweep-output/scoring-axes}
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
# The model's NEED (#3510 shards, #3547 relocatable warehouse, #3695 participation gate, #3697 initial_cash, #3712,
# #3727 the twin repair, #3734 the re-nest, 7671cf519 #3749 docs floor, 5fd37382a #3754, 52fa6b4f3 #892, d0083593d #3755,
# 1033bbf10 #3769) + e74bc1681 (#3773, the score-floor-2 kit: its S3 matched the udr md5s on all five seeds) + 2983bfa89
# (#3780, the basfy kit: its qlists.md5.txt and its sf2q-S3 k3 / k4 md5s) + aa53870a1 (#3783, the plan). The four flag
# PRs (#3784, #3785, #3786, #3787) are checked by their declarations in guards, since their merge SHAs are not known here.
NEED="20824663d 8ee1ed797 e8e047ff9 c649c6dbf 6a6f89de8 96b4eb2b6 0890f9eb9 7671cf519 5fd37382a 52fa6b4f3 d0083593d 1033bbf10 e74bc1681 2983bfa89 aa53870a1"
ARMS="RC RG RL13 T4 T2"
# final_prices.csv is private: the trade_audit_report HTML marks open positions with it (review-pack input).
# equity_curve.csv is private too: PREREG measure 4 (Delta_BW) and the per-period split read the NAV paths from it.
# candidates.sexp is written by E0 only (--emit-candidates); kept gzipped, private.
KINDS="actual.sexp trades.csv splits.csv params.sexp summary.sexp trade_audit.sexp open_positions.csv force_liquidations.sexp equity_curve.csv macro_trend.sexp final_prices.csv candidates.sexp"

# The cells of seed $1 in run order: the tripwire cell, then the control, then the arms (on k3 / k4 S3 is both).
trip_cell_of() { case $1 in 0) echo E0 ;; 1|2) echo S3u ;; *) echo S3 ;; esac; }
cells_of() { t=$(trip_cell_of "$1"); if [ "$t" = S3 ]; then echo "S3 $ARMS"; else echo "$t S3 $ARMS"; fi; }
quar_of() { case $1 in E0|S3u) echo u ;; *) echo q ;; esac; }   # u: the pit-v13 lists; q: the lists minus BASFY
emit_of() { [ "$1" = E0 ] && echo "--emit-candidates"; }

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
seed_ok() { case "${1:-}" in 0|1|2|3|4) return 0 ;; *) return 1 ;; esac; }
md5_of() { { md5sum "$1" 2>/dev/null || md5 -q "$1" 2>/dev/null; } | cut -c1-32; }
logged() { grep -q "$1" "$LOG" 2>/dev/null; }
mem_gb() { awk '/^MemTotal/ { printf "%d", $2 / 1048576 }' /proc/meminfo 2>/dev/null; }
par_n() { m=$(mem_gb); p=$(( (${m:-0} - MEM_RESERVE_GB) / CELL_GB )); [ "$p" -ge 1 ] || p=1; echo "${PAR:-$p}"; }
G() { gd=$1; shift   # git in a checkout, with a fallback identity for a session that has none
  if git -C "$gd" config user.email > /dev/null; then git -C "$gd" "$@"
  else git -c user.name=scoring-axes-chain -c user.email=noreply@anthropic.com -C "$gd" "$@"; fi; }
spec_of() { echo "$REPO/$EXP/specs/sa-$1-k$2.sexp"; }   # $1 cell (arm, E0 or S3u), $2 seed
ctrl_of() { case $1 in RC|RG|RL13|T4|T2) echo S3 ;; *) echo - ;; esac; }   # the PREREG paired read
img_id() { docker image inspect -f '{{.Id}}' "$IMG" 2>/dev/null | cut -c1-19; }
pinned_id() { sed -n 's/.*\] IMAGE_PIN .* \(sha256:[0-9a-f]*\)$/\1/p' "$LOG" 2>/dev/null | head -1; }
# PREREG "Run plan": price-bearing files to trading-results only; mark-free ones also to this repo (long ones: manifest).
classify() {
  case $1 in
    *-trade_audit.sexp|*-candidates.sexp) echo skip ;;   # raw, large; kept only gzipped below
    *-trade_audit.sexp.gz|*-candidates.sexp.gz*|*-trade_audit_report.md|*-trade_audit_report.html|*.packprep.log|*-topn.tsv) echo private ;;
    *-actual.sexp|*-summary.sexp|*-params.sexp|*-macro_trend.sexp|*-entries.tsv|*-nss.tsv|*-cascade.tsv|*-absent.txt|*.rss|*.validator.log|*.v6diff-*.log|*-trades.md5.txt|*.parts.log) echo public ;;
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
# HEAD must carry the four builds of plan §4 (B1-B4). Their merge SHAs are not known when this kit is written, so each is
# checked by its declaration on HEAD.
flag_guards() {
  g() { git grep -q "$1" HEAD -- "$2" || die "HEAD lacks '$1' in $2 ($3 not merged?)"; }
  g 'w_positive_rs_flat : int option' trading/analysis/weinstein/screener/lib/screener_scoring.mli 'B2 #3784'
  g 'score_tier_edges : int list' trading/analysis/weinstein/screener/lib/screener.mli 'B4 #3785'
  g 'score_components : (string \* int) list' trading/trading/backtest/lib/candidate_log.mli 'B1 #3786'
  [ -n "$(git ls-tree HEAD trading/trading/backtest/lib/score_parts.mli)" ] || die "HEAD lacks backtest/lib/score_parts.mli (B1 #3786 not merged?)"
  g 'rs_trend_lookback : int option' trading/trading/weinstein/strategy/lib/weinstein_strategy_config.mli 'B3 #3787'
  g 'enable_rs_positive_declining : bool' trading/trading/weinstein/strategy/lib/weinstein_strategy_config.mli '#2556'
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
  log "HEAD=$(git rev-parse --short=9 HEAD) image=$IMG $iid mem=${m:-?}G par=$(par_n); B1-B4 declared"
  [ "${m:-0}" -ge $((CELL_GB + MEM_RESERVE_GB)) ] || die "MemTotal ${m:-?} GB < $((CELL_GB + MEM_RESERVE_GB)) (an S3 cell peaks near 6.1 GB)"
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
# The tripwire md5 of seed $1: udr-S3-kK's for the BASFY-in tripwire cells (k0-k2), sf2q-S3-kK's for k3 / k4.
trip_file() { case $1 in 3|4) echo "$REPO/$SF2Q/results/k$1/sf2q-S3-k$1-s0-trades.md5.txt" ;;
  *) echo "$REPO/$UDR/results/k$1/udr-S3-k$1-s0-trades.md5.txt" ;; esac; }
field_n() { norm "$1" | grep -o "$2" | wc -l | tr -d ' '; }
spec_checks() { # $1 seed
  udr=$REPO/$UDR/specs/udr-S3-k$1.sexp; [ -s "$udr" ] || die "missing $udr"
  tf=$(trip_file "$1"); [ -s "$tf" ] || die "missing the tripwire md5 file $tf"
  case $(cut -c1-32 "$tf") in *[!0-9a-f]*|"") die "$tf does not start with a 32-hex md5" ;; esac
  [ "$(awk 'NR == 1 { print length(substr($0, 1, 32)) }' "$tf")" = 32 ] || die "$tf: md5 is not 32 characters"
  s3=$(spec_of S3 "$1"); [ -s "$s3" ] || die "missing $s3"
  # S3 is the model's S3 cell with only the schedule's list directory changed (to the BASFY-free lists)
  [ "$(norm "$s3")" = "$(to_q "$udr" | norm)" ] || die "$s3 is not $udr with the schedule lists moved to $QREL (make_specs.sh)"
  case $1 in 3|4) sq=$REPO/$SF2Q/specs/sf2q-S3-k$1.sexp; [ -s "$sq" ] || die "missing $sq"
    [ "$(norm "$s3")" = "$(norm "$sq" | sed 's#score-floor-2-basfy/qlists#scoring-axes/qlists#g')" ] || die "$s3 is not $sq with the qlists directory renamed" ;; esac
  ns3=$(grep -v '^;;' "$s3" | wc -l | tr -d ' ')
  for a in $ARMS; do f=$(spec_of "$a" "$1"); [ -s "$f" ] || die "missing $f"
    al=$(arm_lines "$a"); nl=$(echo "$al" | wc -l | tr -d ' ')
    # ARM is S3 plus exactly its lines, after the last override (the live-size hold floor)
    echo "$al" | while IFS= read -r l; do [ "$(grep -v '^;;' "$f" | grep -cF "$l")" = 1 ] || { echo "$f: the line $l must be there once" >&2; exit 1; }; done || die "$f: arm lines"
    nf=$(grep -v '^;;' "$f" | wc -l | tr -d ' ')
    [ "$nf" = $((ns3 + nl)) ] || die "$f has $nf body lines, $s3 has $ns3 (expected exactly $nl more)"
    want=$(norm "$s3" | sed "s#$(printf '%s' "$HOLD_LINE" | tr -d ' ')#&$(echo "$al" | tr -d ' \n')#")
    [ "$(norm "$f")" = "$want" ] || die "$f is not $s3 plus $(echo "$al" | tr '\n' ' ')after the last override (make_specs.sh)"
  done
  t=$(trip_cell_of "$1")
  if [ "$t" != S3 ]; then tc=$(spec_of "$t" "$1"); [ -s "$tc" ] || die "missing $tc"
    [ "$(norm "$tc")" = "$(norm "$udr")" ] || die "$tc body differs from $udr (the tripwire cell is udr-S3-k$1 unchanged)"; fi
  for c in $(cells_of "$1"); do s=$(spec_of "$c" "$1")
    grep -q "^((name \"sa-$c-k$1\")" "$s" || die "$s: name is not sa-$c-k$1"
    ! grep -q 'pit-v12' "$s" || die "$s still names pit-v12"
    case "$(norm "$s")" in *'((require_structural_stoptrue))'*) ;; *) die "$s lacks ((require_structural_stop true))" ;; esac
    case "$(norm "$s")" in *"((screening_config((tiebreak_seed$1))))"*) ;; *) die "$s lacks tiebreak_seed $1" ;; esac
    [ "$(field_n "$s" min_score_override)" = 0 ] || die "$s sets min_score_override"
    case $(ctrl_of "$c") in -) for fd in $ARM_FIELDS; do [ "$(field_n "$s" "$fd")" = 0 ] || die "$s: a control / tripwire cell sets $fd"; done ;; esac
    nl=$(sched_lists "$s" | grep -c 'top-3000-'); [ "$nl" = 27 ] || die "$s: $nl top-3000 schedule lines, expected 27"
    if [ "$(quar_of "$c")" = q ]; then eu=$EXPECT_UNION_Q; el=$EXPECT_LOADED_Q
      [ "$(sched_lists "$s" | grep -c "^$QREL/top-3000-")" = 27 ] || die "$s: expected 27 schedule lines under $QREL"
      ! list_syms "$s" | grep -qx "$QSYM" || die "$s: $QSYM is in a schedule list"
    else eu=$EXPECT_UNION_U; el=$EXPECT_LOADED_U
      [ "$(sched_lists "$s" | grep -c '^pit-v13/composition/top-3000-')" = 27 ] || die "$s: expected the 27 pit-v13 lists"; fi
    for l in $(sched_lists "$s"); do [ -s "$REPO/trading/test_data/backtest_scenarios/$l" ] || die "$s: $l not in the checkout (sh chain.sh qlists)"; done
    un=$(universe_n "$s"); ln=$(loaded_n "$s")
    [ "$un" = "$eu" ] && [ "$ln" = "$el" ] || die "$s: schedule union $un / loads $ln, expected $eu / $el"
  done
  log "SPEC CHECKS OK k$1 (cells $(cells_of "$1"); sa-S3-k$1 = udr-S3-k$1 minus BASFY; each arm = S3 + its lines; tripwire $(trip_cell_of "$1") md5 $(cut -c1-32 "$tf"); union/loads $EXPECT_UNION_Q/$EXPECT_LOADED_Q, tripwire cell $EXPECT_UNION_U/$EXPECT_LOADED_U)"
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

# Three months of each cell (2000-01-03 .. 2000-03-31) on the v13 stage: the spec parses at this build, params.sexp
# carries the cash, the live-size lines, the arm's lines in that arm only and the schedule's union, and the cache loads
# the expected symbol count with exactly the quarantine four absent. E0's preflight also runs with --emit-candidates and
# must pass the parts check on its three months.
preflight() { # $1 seed
  for c in $(cells_of "$1"); do name=sa-$c-k$1; pd=$WORK/preflight-$name; s=$(spec_of "$c" "$1")
    if logged "PREFLIGHT_OK $name "; then log "SKIP preflight $name (done)"; continue; fi
    rm -rf "$pd"; mkdir -p "$pd"
    sed "s/(end_date 2026-06-26)/(end_date 2000-03-31)/" "$s" > "$pd/$name.sexp"
    grep -q "(end_date 2000-03-31)" "$pd/$name.sexp" || die "preflight $name: end_date not rewritten"
    log "PREFLIGHT $name (to 2000-03-31)"; t0=$(date +%s); runner "$pd" "$pd.log" "timeout 3600" "$(emit_of "$c")"
    po=$(out_of "$pd.log")
    [ -s "$po/$name/actual.sexp" ] || die "preflight $name wrote no actual.sexp (see $pd.log)"
    p=$(tr -d ' \t\n' < "$po/$name/params.sexp")
    ic=$(echo "$p" | sed -n 's/.*(initial_cash\([0-9.]*\)).*/\1/p')
    awk -v a="$ic" 'BEGIN { exit !(a + 0 == 100000) }' || die "preflight $name: params.sexp initial_cash '$ic', expected 100000"
    case "$p" in *'(max_entry_adv_participation(0.10))'*'(min_entry_dollar_adv100000.0)'*'(min_hold_dollar_adv50000.0)'*) ;;
      *) die "preflight $name: params.sexp lacks the live-size lines in order" ;; esac
    case "$p" in *require_structural_stopfalse*) die "preflight $name: params carries require_structural_stop false (all cells keep the gate)" ;; esac
    # params.sexp echoes the spec's override list, so the arm check is a hard gate
    hold=$(printf '%s' "$HOLD_LINE" | tr -d ' '); al=$(arm_lines "$c" | tr -d ' \n')
    case "$p" in *"$hold$al)"*) ;; *) die "preflight $name: params.sexp does not end its overrides with the hold line${al:+ then $al}" ;; esac
    if [ "$(ctrl_of "$c")" = - ]; then for fd in $ARM_FIELDS; do case "$p" in *"$fd"*) die "preflight $name: a control / tripwire cell's params carry $fd" ;; esac; done
    else log "ARM $name: params.sexp carries $(arm_lines "$c" | tr '\n' ' ')"; fi
    us=$(echo "$p" | sed -n 's/.*(universe_size\([0-9]*\)).*/\1/p'); ue=$(universe_n "$s")
    [ "$us" = "$ue" ] || die "preflight $name: params universe_size $us, expected the schedule's union $ue"
    cache=$(grep -h 'Panel_runner: snapshot cache hits' "$pd.log" | tail -1)
    nsy=$(echo "$cache" | sed -n 's/.* n_symbols=\([0-9]*\) .*/\1/p'); na=$(echo "$cache" | sed -n 's/.*n_symbols_absent=\([0-9]*\).*/\1/p')
    le=$(loaded_n "$s"); el=$EXPECT_LOADED_Q; [ "$(quar_of "$c")" = u ] && el=$EXPECT_LOADED_U
    t=sa-$c-k$1; absent_syms "$s" > "$ART/$t-absent.txt"; ab=$(wc -l < "$ART/$t-absent.txt" | tr -d ' ')
    log "ABSENT $name: $ab of $le loadable names not in the $WH_NAME manifest (art/$t-absent.txt)"
    [ "$nsy" = "$le" ] && [ -n "$na" ] && [ "$na" -le "$ab" ] \
      || die "preflight $name: n_symbols=$nsy n_symbols_absent=$na (expected $le and at most the $ab names of art/$t-absent.txt)"
    [ "$le" = "$el" ] || die "preflight $name: loads $le, expected $el"
    [ "$(tr '\n' ' ' < "$ART/$t-absent.txt" | sed 's/ $//')" = "$EXPECT_ABSENT" ] \
      || die "preflight $name: absent names '$(tr '\n' ' ' < "$ART/$t-absent.txt")', expected '$EXPECT_ABSENT'"
    if [ "$c" = E0 ]; then [ -s "$po/$name/candidates.sexp" ] || die "preflight $name: --emit-candidates wrote no candidates.sexp"
      # zero parsed rows is fatal too: it is how a parser mismatch with the merged candidates.sexp shape shows
      pc=$(parts_check "$po/$name/candidates.sexp") || die "preflight $name: parts check FAILED: $pc"
      log "PARTS preflight $name: $pc"; fi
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

# PREREG "Tripwire": the tripwire cell's trades.csv md5 must equal the committed one (k0-k2: udr-S3-kK, the pit-v13
# lists; k3 / k4: sf2q-S3-kK, the BASFY-free lists). Hard gate, checked before any other cell of the seed runs. Every
# build of plan §4 touches trading/, so a match is also the proof that the new fields are no-ops at their defaults (and,
# on k0, that --emit-candidates and the B1 logging move no trade).
tripwire() { # $1 seed
  c=$(trip_cell_of "$1"); t=sa-$c-k$1-s0; tf=$(trip_file "$1"); want=$(cut -c1-32 "$tf")
  ref=$(basename "$tf" | sed 's/-s0-trades.md5.txt//')
  if logged "TRIPWIRE MATCH $t \|TRIPWIRE WAIVED for $t:"; then log "SKIP tripwire $t (done)"; return 0; fi
  got=$(cat "$ART/$t-trades.md5.txt")
  if [ "$got" = "$want" ]; then log "TRIPWIRE MATCH $t trades.csv md5 $got = $ref ($(wc -l < "$ART/$t-trades.csv" | tr -d ' ') lines)"
  else
    log "TRIPWIRE MISMATCH $t trades.csv md5 $got, expected $want (${tf#"$REPO"/})"
    [ -n "${TRIPWIRE_WAIVE:-}" ] || die "tripwire: $t does not reproduce $ref; stop (PREREG). Diagnose the build, image or stage; no further cell is run."
    log "TRIPWIRE WAIVED for $t: $TRIPWIRE_WAIVE"
  fi
}

# The tripwire cell first, then the tripwire, then S3 (on k3 / k4 S3 is the tripwire cell), then the arms in order: the
# cells never run side by side (PAR is a memory report).
cells() { # $1 seed
  use_stage v13; log "CELLS k$1: $(cells_of "$1") in this order, tripwire after $(trip_cell_of "$1") (PAR $(par_n), unused)"
  for c in $(cells_of "$1"); do
    run_cell "sa-$c-k$1-s0" "sa-$c-k$1" "$ART" "$(spec_of "$c" "$1")" "$(emit_of "$c")" \
      || die "CELL FAILED sa-$c-k$1-s0 (art/sa-$c-k$1-s0.log); a relaunch re-runs only unfinished cells"
    disk_ok || die "disk < ${DISK_MIN_GB}G"
    [ "$c" != "$(trip_cell_of "$1")" ] || tripwire "$1"
    [ "$c" != E0 ] || e0_reads "$1"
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
# The first decision date on which the placed longs of $1 and $2 differ ('-' if none).
first_diff_date() { awk -F'\t' 'FNR == 1 { f++ } $4 == "placed" && $5 == "Long" { k = $3 FS $2; if (f == 1) a[k] = 1; else b[k] = 1 }
    END { m = ""; for (k in a) if (!(k in b)) { split(k, t, FS); if (m == "" || t[1] < m) m = t[1] }
          for (k in b) if (!(k in a)) { split(k, t, FS); if (m == "" || t[1] < m) m = t[1] }; print (m == "" ? "-" : m) }' "$1" "$2"; }
# PREREG E1 RG liveness (the audit has no per-gate count, so this is its proxy): RG vs RC, which differ only by the gate.
# Up to and including the first Friday on which their placed longs differ, both books are the same, so a Friday on which
# RG's long_breakout_admitted is below RC's is the gate dropping names. Prints "<Fridays below> <Fridays compared>
# <first differing date> <pooled sum RC - RG over all Fridays>".
rg_gate() { # $1 RC cascade.tsv, $2 RG cascade.tsv, $3 first differing date
  awk -F'\t' -v fd="$3" 'FNR == 1 { f++; next } f == 1 { a[$1] = $3; next }
    ($1 in a) { pooled += a[$1] - $3; if (fd == "-" || $1 <= fd) { n++; if ($3 + 0 < a[$1] + 0) below++ } }
    END { print below + 0, n + 0, fd, pooled + 0 }' "$1" "$2"; }
# PREREG E1 RL13 liveness: placed longs shared with S3 (same symbol and decision date) whose rs_trend label differs.
# Prints "<shared> <label differs>".
rl_label() { awk -F'\t' 'FNR == 1 { f++; next } $4 == "placed" && $5 == "Long" { k = $2 FS $3; if (f == 1) a[k] = $8; else if (k in a) { n++; if (a[k] != $8) d++ } }
    END { print n + 0, d + 0 }' "$1" "$2"; }
rs_mix() { awk -F'\t' '$4 == "placed" && $5 == "Long" { c[$8]++; n++ } END { for (k in c) printf "%s %.1f%% ", k, 100 * c[k] / n }' "$1"; }
entries_line() { # $1 entries.tsv
  awk -F'\t' '$4 == "placed" { n++; if ($5 == "Long") l++; k[$7]++ } $4 == "skipped" { s++ } END {
      printf "placed %d (long %d) placed_Buffer_fallback %d (%.1f%%) skipped %d", n, l, k["Buffer_fallback"], (n ? 100 * k["Buffer_fallback"] / n : 0), s }' "$1"
}
cascade_line() { # $1 cascade.tsv
  awk -F'\t' 'NR > 1 { n++; if ($4 + 0 < 20) c++; if ($4 + 0 == 0) z++ } END { printf "%d Fridays, long_grade_admitted < 20 on %d, = 0 on %d", n, c, z }' "$1"
}

# ----------------------------------------------------------------------------------------------------------- E0 read
# candidates.sexp as one candidate row per line, each prefixed with its Friday: "<date> ((symbol X) ...".
cand_rows() { tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(date [0-9-]+\) \(candidates /, "\n&"); gsub(/\(\(symbol /, "\n&"); print }' | awk '
    /^\(\(date [0-9-]+\) \(candidates / { d = substr($0, 8, 10); next }
    /^\(\(symbol / && d != "" { print d " " $0 }'; }
# The awk that reads one row's score, parts (the (label points) pairs of score_components, in order) and outcome.
# shellcheck disable=SC2016
ROW_AWK='
  function outc(   v) { v = "?"; if (match($0, /\(outcome [A-Za-z_]+\)/)) v = substr($0, RSTART + 9, RLENGTH - 10); return v }
  function score(   v) { v = ""; if (match($0, /\(score -?[0-9]+\)/)) v = substr($0, RSTART + 7, RLENGTH - 8); return v }
  function parts(   s, i, r, p, n) { P = ""; N = 0; S = 0; i = index($0, "(score_components ("); if (i == 0) return
    s = substr($0, i + 19)
    while (match(s, /^ ?\(("[^"]*"|[^ ()"]+) -?[0-9]+\)/)) { r = substr(s, RSTART, RLENGTH); s = substr(s, RSTART + RLENGTH)
      match(r, /-?[0-9]+\)$/); p = substr(r, RSTART, RLENGTH - 1); n = r; sub(/^ ?\(/, "", n); sub(/ -?[0-9]+\)$/, "", n); gsub(/"/, "", n)
      N++; S += p; P = P (P == "" ? "" : ";") n "=" p } }
  function tok(f,   v) { v = "-"; if (match($0, "\\(" f " \\(?[A-Za-z_]+")) { v = substr($0, RSTART + length(f) + 2, RLENGTH - length(f) - 2); sub(/^\(/, "", v) }; return v }
  function walk(   v) { v = "-"; if (match($0, /\(walk \(\(result (\(Skipped [A-Za-z_]+\)|[A-Za-z_]+)/)) { v = substr($0, RSTART + 15, RLENGTH - 15); gsub(/[()]/, "", v); sub(/ /, "_", v) }; return v }
  function shadow(   v) { v = "-"; if (match($0, /\(shadow \(?[A-Za-z_]+/)) { v = substr($0, RSTART + 8, RLENGTH - 8); sub(/^\(/, "", v) }; return v }'
# PREREG E0 liveness: every Admitted and Dropped_at_top_n row carries non-empty parts that sum to its score. Prints a
# summary line; exits 1 when the check fails (no such row, a row without parts, or a sum that differs).
parts_check() { # $1 candidates.sexp
  cand_rows "$1" | awk "$ROW_AWK"'
    { o = outc(); if (o != "Admitted" && o != "Dropped_at_top_n") next
      rows++; sc = score(); parts(); if (N == 0) { empty++; if (fe == "") fe = $1 " " $2 " " $3; next }
      if (sc == "" || S != sc + 0) { bad++; if (fb == "") fb = $1 " " $3 " score " sc " parts " S } else ok++
      if (first == "" || $1 < first) first = $1; if ($1 > last) last = $1 }
    END { printf "%d top-N-view rows (Admitted + Dropped_at_top_n), %d with parts summing to the score, %d without parts%s, %d with a different sum%s; Fridays %s .. %s\n",
            rows, ok, empty, (fe == "" ? "" : " (first " fe ")"), bad, (fb == "" ? "" : " (first " fb ")"), first, last
          exit !(rows > 0 && empty == 0 && bad == 0) }'; }
# The E0 read's input: one row per top-N-view candidate (date, symbol, side, outcome, rank, score, parts, rs_trend,
# resistance_quality, walk result or cap shadow). No prices; long, so it goes private with a manifest line.
topn_extract() { # $1 candidates.sexp -> stdout TSV
  printf 'date\tsymbol\tside\toutcome\trank\tscore\tparts\trs_trend\tresistance_quality\twalk\tshadow\n'
  cand_rows "$1" | awk "$ROW_AWK"'
    { o = outc(); if (o != "Admitted" && o != "Dropped_at_top_n") next
      sym = $3; sub(/\)$/, "", sym); sd = "?"; if (match($0, /\(side [A-Za-z]+\)/)) sd = substr($0, RSTART + 6, RLENGTH - 7)
      rk = "-"; if (match($0, /\(rank [0-9]+\)/)) rk = substr($0, RSTART + 6, RLENGTH - 7)
      parts(); print $1 "\t" sym "\t" sd "\t" o "\t" rk "\t" score() "\t" (P == "" ? "-" : P) "\t" tok("rs_trend") "\t" tok("resistance_quality") "\t" walk() "\t" shadow() }'
}
# After E0's cell: the parts check (a hard gate on the cell), the top-N extract, and the gzipped candidate log (split
# into parts under PACK_GZ_MAX_MB when larger). Each step is skipped once written.
e0_reads() { # $1 seed (0)
  t=sa-E0-k$1-s0; cf=$ART/$t-candidates.sexp
  if [ ! -s "$ART/$t.parts.log" ]; then [ -s "$cf" ] || die "E0: $t wrote no candidates.sexp"
    pc=$(parts_check "$cf"); rc=$?; echo "$pc" > "$ART/$t.parts.log"; echo "exit=$rc" >> "$ART/$t.parts.log"
    [ "$rc" = 0 ] || { rm -f "$ART/$t.parts.log"; die "E0 parts check FAILED ($t): $pc"; }
  fi
  log "PARTS $t: $(head -1 "$ART/$t.parts.log")"
  [ -s "$ART/$t-topn.tsv" ] || topn_extract "$cf" > "$ART/$t-topn.tsv" || die "E0: top-N extract FAILED"
  log "TOPN $t: $(( $(wc -l < "$ART/$t-topn.tsv") - 1 )) rows"
  if [ ! -f "$ART/$t.candgz.ok" ]; then rm -f "$ART/$t-candidates.sexp.gz"*
    gzip -9 -c "$cf" > "$ART/$t-candidates.sexp.gz" || die "E0: gzip candidates.sexp failed"
    mb=$(( $(wc -c < "$ART/$t-candidates.sexp.gz") / 1048576 ))
    if [ "$mb" -gt "$PACK_GZ_MAX_MB" ]; then split -b "${PACK_GZ_MAX_MB}m" "$ART/$t-candidates.sexp.gz" "$ART/$t-candidates.sexp.gz.part-"
      rm -f "$ART/$t-candidates.sexp.gz"; log "CANDS $t: ${mb} MB gzipped, split into $(ls "$ART/$t-candidates.sexp.gz.part-"* | wc -l | tr -d ' ') parts (cat them to rebuild)"
    else log "CANDS $t: ${mb} MB gzipped"; fi
    touch "$ART/$t.candgz.ok"; fi
}

reads() { # $1 seed: extracts, V6 (each arm vs S3) and liveness, each skipped once written
  for c in $(cells_of "$1"); do t=sa-$c-k$1-s0
    [ -s "$ART/$t-entries.tsv" ] || { entries_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-entries.tsv" || die "ENTRIES $t: extract FAILED"; }
    [ -s "$ART/$t-nss.tsv" ] || { nss_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-nss.tsv" || die "NSS $t: extract FAILED"; }
    [ -s "$ART/$t-cascade.tsv" ] || { cascade_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-cascade.tsv" || die "CASCADE $t: extract FAILED"; }
    log "EXTRACT $t: $(entries_line "$ART/$t-entries.tsv") | No_structural_stop skips $(awk -F'\t' 'NR > 1 { s += $2 } END { print s + 0 }' "$ART/$t-nss.tsv") | cascade $(cascade_line "$ART/$t-cascade.tsv") | rs_trend of placed longs: $(rs_mix "$ART/$t-entries.tsv")"
  done
  for a in $ARMS; do c=$(ctrl_of "$a"); ct=sa-$c-k$1-s0; at=sa-$a-k$1-s0; v=$ART/$at.v6diff-$c.log
    [ -s "$v" ] || dk "./_build/default/trading/backtest/validation/bin/validator_diff.exe -check V6 -report pair=$(cpath "$ART")/$ct-validator.sexp.sexp -report arm=$(cpath "$ART")/$at-validator.sexp.sexp > $(cpath "$v") 2>&1; echo exit=\$? >> $(cpath "$v")"
    same=differ; cmp -s "$ART/$ct-trades.csv" "$ART/$at-trades.csv" && same=IDENTICAL
    log "PAIR k$1 $a vs $c: trades.csv $same; V6 $(tail -1 "$v")"
    # PREREG liveness, per seed; applied over the five seeds at read time (live on >= 3 of 5)
    dl=$(diff_longs "$ART/$ct-entries.tsv" "$ART/$at-entries.tsv"); so=${dl% *}; fo=${dl#* }
    lv=$(awk -v a="$so" -v b="$fo" 'BEGIN { print (a + b >= 30) ? "live" : "NOT live" }')
    log "LIVE k$1 $a: $(( so + fo )) placed long entries differ from S3 ($so S3-only, $fo $a-only; $lv; PREREG: live when >= 30)"
  done
  fd=$(first_diff_date "$ART/sa-RC-k$1-s0-entries.tsv" "$ART/sa-RG-k$1-s0-entries.tsv")
  # shellcheck disable=SC2046 # word splitting wanted: the helper prints space-separated counts
  set -- "$1" $(rg_gate "$ART/sa-RC-k$1-s0-cascade.tsv" "$ART/sa-RG-k$1-s0-cascade.tsv" "$fd")
  log "RGGATE k$1: RG long_breakout_admitted below RC's on $2 of $3 Fridays up to the first differing placed long ($4); pooled RC - RG $5 ($( [ "$2" -ge 1 ] && echo live || echo 'NOT live'); PREREG: live when >= 1)"
  # shellcheck disable=SC2046 # word splitting wanted: the helper prints space-separated counts
  set -- "$1" $(rl_label "$ART/sa-S3-k$1-s0-entries.tsv" "$ART/sa-RL13-k$1-s0-entries.tsv")
  log "RLLABEL k$1: $3 of $2 placed longs shared with S3 carry a different rs_trend ($( [ "$3" -ge 1 ] && echo live || echo 'NOT live'); PREREG: live when >= 1)"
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

# On the dispatcher's machine, after every session's publish: one pack per arm over the seeds in the trading-results
# checkout at TR, labels k0..k4. Host-only (--no-container). DATA = a bar store whose SPY covers 1999- (default $REPO/data).
pack() { # $1 arm
  case "${1:-}" in S3|RC|RG|RL13|T4|T2) ;; *) echo "usage: sh $0 pack S3|RC|RG|RL13|T4|T2" >&2; exit 2 ;; esac
  runs=; for k in 0 1 2 3 4; do src=$TR/$EXP/results/k$k; t=sa-$1-k$k-s0
    [ -s "$src/$t-trades.csv" ] || { log "PACK $1: no k$k in $TR (not published yet?)"; continue; }
    d=$OUT/pack/$1/k$k; rm -rf "$d"; mkdir -p "$d"
    for f in "$src/$t"-*; do b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; done
    pub=$REPO/$EXP/results/k$k; for f in "$pub/$t"-*; do [ -f "$f" ] && { b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; }; done
    [ -s "$d/trade_audit.sexp.gz" ] && gunzip -f "$d/trade_audit.sexp.gz"
    runs="$runs k$k=$d/"; done
  [ -n "$runs" ] || die "pack $1: no published seed under $TR/$EXP/results/"
  # shellcheck disable=SC2086
  sh "$REPO/dev/scripts/review_pack.sh" --out "$OUT/review-$1" --no-container --run-kind seed --data-dir "${DATA:-$REPO/data}" \
    --title "Scoring axes $1 (top-3000 minus BASFY)" $runs || die "review_pack.sh failed for $1"
  log "PACK $1: $OUT/review-$1/site (render: sh dev/scripts/review_pack_render.sh --site $OUT/review-$1/site)"
}

# Public files of LONG_LINES lines or more (entries.tsv, cascade.tsv, macro_trend.sexp) stay in the private half only;
# results/kK/private-manifest.md5 in the public half lists each one's md5, line count and repo path (b08689bc2).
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

publish() { # $1 seed: the private half into trading-results main
  k=$1; src=$OUT/results/k$k/private
  [ -d "$src/$EXP" ] || die "nothing collected for k$k (sh chain.sh collect $k)"
  [ -d "$TR/.git" ] && git -C "$TR" remote get-url origin 2>/dev/null | grep -q trading-results || die "no dayfine/trading-results checkout at TR=$TR"
  { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && git -C "$TR" merge -q --ff-only origin/main; } \
    || die "trading-results at $TR does not fast-forward to origin/main"
  cp -R "$src"/. "$TR/"; git -C "$TR" add "$EXP"
  git -C "$TR" diff --cached --quiet || G "$TR" commit -q -m "scoring-axes k$k: price-bearing and long files" || die "trading-results commit"
  i=0; until git -C "$TR" push -q origin HEAD:main 2>/dev/null; do i=$((i + 1))
    [ "$i" -le 3 ] && G "$TR" pull -q --rebase origin main || die "push trading-results main"; done
  log "PUBLISH k$k private: dayfine/trading-results main at $(git -C "$TR" rev-parse --short=9 HEAD)"
}

dry_run() { # [$1 seed]
  seeds=${1:-0 1 2 3 4}
  echo "scoring-axes dry run: no guards, no container, no network; writes only the derived lists under $(echo "$QL" | sed "s#^$REPO/##"). PAR=$(par_n) (cells run one after the other regardless)"
  for k in $seeds; do seed_ok "$k" || { echo "usage: sh $0 dry-run [K]" >&2; exit 2; }; done
  list_checks
  use_stage v13
  for k in $seeds; do
    echo "== session k$k (SC_SHA=<sha> sh $EXP/chain.sh run $k)"
    spec_checks "$k"
    echo "  0. image: docker pull $IMG on a first launch (PULL=0 skips); IMAGE_PIN after the first successful build"
    echo "  0. guards: SC_SHA on origin/main, NEED, B1-B4 declared on HEAD"
    echo "  1. stage v13 ($WH_NAME, $CA_NAME, $BARS_NAME; mmap handles $MMAP_HANDLES), then the list checks and qlists again"
    echo "  2. preflight to 2000-03-31: $(for c in $(cells_of "$k"); do printf 'sa-%s-k%s ' "$c" "$k"; done)(ABSENT = $EXPECT_ABSENT; arm lines in the arms only$( [ "$k" = 0 ] && echo '; E0 with --emit-candidates and the parts check'))"
    tc=$(trip_cell_of "$k")
    echo "  3. cells in order: $(for c in $(cells_of "$k"); do printf 'sa-%s-k%s-s0 ' "$c" "$k"; done)"
    echo "     tripwire after sa-$tc-k$k-s0: trades.csv md5 must equal $(cut -c1-32 "$(trip_file "$k")") ($(trip_file "$k" | sed "s#^$REPO/##")); mismatch = stop"
    for c in $(cells_of "$k"); do s=$EXP/specs/sa-$c-k$k.sexp; cc=$(ctrl_of "$c"); pr=-; [ "$cc" = - ] || pr="V6 vs sa-$cc-k$k-s0"
      al=$(arm_lines "$c" | tr '\n' ' '); [ -n "$al" ] || al="none "
      printf '     cell sa-%s-k%s-s0  spec %s  lists %s (union %s, loads %s)  runner flags [%s]  arm lines: %s| %s\n' \
        "$c" "$k" "$s" "$( [ "$(quar_of "$c")" = q ] && echo 'pit-v13 minus BASFY' || echo 'pit-v13')" "$(universe_n "$REPO/$s")" "$(loaded_n "$REPO/$s")" "$(emit_of "$c")" "$al" "$pr"; done
    echo "  4. extracts (entries with rs_trend, nss, cascade), V6 each arm vs S3, LIVE per arm (>= 30 placed long entries differ), RGGATE, RLLABEL$( [ "$k" = 0 ] && echo ', E0 parts check + top-N extract + candidates.sexp.gz') -> review-pack inputs"
    echo "     -> collect: public -> $EXP/results/k$k/ (long tables listed in private-manifest.md5); private -> trading-results $EXP/results/k$k/; end line SCORING-AXES k$k DONE"
  done
  echo "public kinds: actual.sexp summary.sexp params.sexp nss.tsv absent.txt trades.md5.txt .rss .validator.log .v6diff-*.log .parts.log chain log private-manifest.md5 (entries.tsv, cascade.tsv, macro_trend.sexp too when under $LONG_LINES lines)"
  echo "private kinds (trading-results only): trades.csv equity_curve.csv open_positions.csv final_prices.csv splits.csv force_liquidations.sexp validator reports cell log, long tables, E0 topn.tsv and candidates.sexp.gz, review-pack inputs"
  echo "not kept: trade_audit.sexp and candidates.sexp uncompressed (size)"
}

cmd_run() { # $1 seed
  seed_ok "${1:-}" || { echo "usage: sh $0 run K   (K in 0..4)" >&2; exit 2; }
  exec 9>"$OUT/chain.lock"; flock -n 9 || die "another chain.sh run holds $OUT/chain.lock"
  rm -rf "$OUT/tmp"/r2_bars.* "$OUT"/v13/warehouse.partial.*   # a restart mid-pull's leftovers, safe under the lock
  log "scoring-axes run k$1; SC_SHA=${SC_SHA:-unset} CELL_TIMEOUT=${CELL_TIMEOUT}s"
  pull_image
  guards; disk_ok || die "disk < ${DISK_MIN_GB}G"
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
  log "SCORING-AXES k$1 DONE. Next: sh $EXP/chain.sh publish $1 (trading-results), then commit results/k$1/public into this repo."
}

case "$CMD" in
  dry-run) dry_run "${1:-}" ;;
  run) cmd_run "${1:-}" ;;
  stage) case "${1:-}" in v13) guards; stage "$1" ;; *) echo "usage: sh $0 stage v13" >&2; exit 2 ;; esac ;;
  check) seed_ok "${1:-}" || { echo "usage: sh $0 check K" >&2; exit 2; }; list_checks; spec_checks "$1" ;;
  lists) list_checks ;;
  qlists) qlists ;;
  pack) pack "${1:-}" ;;
  collect) seed_ok "${1:-}" || { echo "usage: sh $0 collect K" >&2; exit 2; }; collect "$1" ;;
  publish) seed_ok "${1:-}" || { echo "usage: sh $0 publish K" >&2; exit 2; }; publish "$1" ;;
  entries) entries_extract "${1:?usage: sh $0 entries AUDIT}" ;;
  nss) nss_extract "${1:?usage: sh $0 nss AUDIT}" ;;
  cascade) cascade_extract "${1:?usage: sh $0 cascade AUDIT}" ;;
  parts) parts_check "${1:?usage: sh $0 parts CANDIDATES}" ;;
  topn) topn_extract "${1:?usage: sh $0 topn CANDIDATES}" ;;
  *) echo "usage: sh $0 {dry-run [K]|run K|stage v13|check K|lists|qlists|collect K|publish K|pack ARM|entries AUDIT|nss AUDIT|cascade AUDIT|parts CANDS|topn CANDS}" >&2; exit 2 ;;
esac
