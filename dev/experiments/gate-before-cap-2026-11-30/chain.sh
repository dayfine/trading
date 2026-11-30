#!/bin/sh
# gate-before-cap-2026-11-30: one tie seed's two arms (S3 control, C3 = S3 + cap_longs_after_stop_gate) with the build
# tripwire between them, in a Claude cloud session (docs/howtos/claude_cloud_sessions.md). Five sessions, one per seed,
# run side by side. Pre-registration and decision rule: PREREG.md beside this file; run notes: README.md. NOT run by
# its author.
#
#   gbc-S3-kK  the universe-depth-rerun S3 cell (record at live size, repaired pit-v13 top-3000, tiebreak_seed K), re-run
#              at this build; its trades.csv md5 must equal udr-S3-kK's (the tripwire)
#   gbc-C3-kK  S3 plus ((cap_longs_after_stop_gate true)) appended last         V6 vs S3
# Specs are written by make_specs.sh; every relation is re-checked here (sh chain.sh check K) before anything runs.
#
# Derived from ../universe-depth-rerun-2026-11-26/chain.sh. What changed, and nothing else (README "What differs"):
#   - arms S3 and C3, both top-3000; one V6 pair (C3 vs S3); the U4 band-depth extract, the 3001-4000 liveness and the
#     top-4000 nesting check are gone;
#   - the tripwire is PREREG's: after S3's cell, its trades.csv md5 must equal the committed
#     ../universe-depth-rerun-2026-11-26/results/kK/udr-S3-kK-s0-trades.md5.txt (a mismatch is a hard stop;
#     TRIPWIRE_WAIVE keeps the original's escape). S3 runs first, the check, then C3. The NAV-scale v12 stage and its
#     tripwire cell are gone: there is one data stage (v13) and no `trip` subcommand;
#   - spec checks: gbc-S3-kK body == udr-S3-kK body; gbc-C3-kK == gbc-S3-kK plus exactly the one flag line;
#   - liveness: C3 is live on a seed when it places >= 30 long entries S3 does not (symbol, decision date; the LIVE line).
# Kept as in the model: the SC_SHA and image-Id guards, the lock, PAR (memory guard), the v13 stage, the pit-v13 list
# guards and the S3 expected counts, preflight, run_cell, the entries and nss extracts, V6, review-pack inputs
# (packprep, README "Review pack"), collect (public / private split, equity curves private) and publish.
#
# One data stage: warehouse v13pit-12710 (12,710 manifest entries, #3712), corpact-2026-11-23, bars data-20261123.
#
# Runs on the session host (POSIX sh) from the session's checkout at SC_SHA, the one main SHA all five sessions use
# (named in the launch brief). Every OCaml step runs in ghcr.io/dayfine/trading-ci:latest with the checkout mounted at
# /w. Everything is written under .sweep-output/gate-before-cap/ (gitignored, inside the mount); TMPDIR points there too.
# Launch (a session's background task is killed at 2 h, so detach):
#   SC_SHA=<sha> setsid nohup sh dev/experiments/gate-before-cap-2026-11-30/chain.sh run K \
#     >> .sweep-output/gate-before-cap/run.out 2>&1 < /dev/null &
#
# Subcommands:
#   sh chain.sh dry-run [K]     print every cell of seed K (all seeds without K): spec path, universe, V6 pair, tripwire
#                               file, run order and the publish split; runs the spec checks and the list checks. No
#                               guards, no container, no network, writes nothing.
#   sh chain.sh run K           lock -> guards -> spec checks -> list checks -> build -> v13 stage -> list checks again
#                               -> preflight of the two arms -> S3's cell -> TRIPWIRE (md5 against udr-S3-kK: hard
#                               gate) -> C3's cell -> extracts -> V6 -> liveness -> review-pack inputs -> collect
#   sh chain.sh stage v13       only the stage's R2 pulls and data dir (resumable; each step leaves a .done marker)
#   sh chain.sh check K         only the spec checks and list checks of seed K (no guards, no container)
#   sh chain.sh lists           only the list checks (composition.md5 and the twin check; no guards, no container)
#   sh chain.sh pack ARM        on the dispatcher's machine after publish: build the review pack of arm S3 or C3 over
#                               the seeds present in the trading-results checkout at TR (review_pack.sh --no-container)
#   sh chain.sh collect K       split seed K's files into results/kK/public (mark-free: commit to this repo under
#                               $EXP/results/kK/) and results/kK/private (price-bearing: dayfine/trading-results)
#   sh chain.sh publish K       commit and push results/kK/private into the trading-results checkout at TR (default
#                               ../trading-results). The public half is committed by the dispatcher in a results PR.
#   sh chain.sh entries AUDIT   the placed/skipped extract of one trade_audit.sexp (no guards)
#   sh chain.sh nss AUDIT       No_structural_stop skips per year from the audit's weekly decision record (no guards)
#
# TRIPWIRE_WAIVE="<reason>" continues past a mismatch and logs it (PREREG: a mismatch means stop; waive only on the
# user's word; a waived seed is invalid unless the cause is traced first). The mark-free tripwire evidence is the S3 cell's own trades.md5.txt beside the committed one.
#
# Resume: re-running `run K` skips each preflight whose PREFLIGHT_OK is logged, each cell with an .ok marker, a logged
# TRIPWIRE MATCH / WAIVED, each extract and V6 log once written. A failed cell keeps only its .log and .rss, so the
# relaunch re-runs it. The lock is an flock on a descriptor, so a killed run leaves no stale lock. A relaunch is pinned
# to the first launch's HEAD and image Id (guards), so a rebuild is the same build the tripwire checked.
#
# Cell guard: CELL_TIMEOUT 28,000 s and CELL_GB 7 as in the model (the rerun's S3 took 6,267-8,095 s; C3 is unmeasured).
# PAR = (MemTotal - 3) / 7 is reported and bounds memory; the two cells run one after the other because the tripwire
# gates C3, so PAR does not parallelise them. A session: stage ~0.3 h, build, preflights ~0.2 h, two cells ~2-2.8 h
# each plus the review-pack inputs ~0.2 h: about 5-6 h.
# R2 credentials (R2_*) come from the environment and are never printed (dev/scripts/r2_bars.sh header).
set -u

CMD=${1:-}; [ $# -gt 0 ] && shift
REPO=${REPO:-$(cd "$(dirname "$0")/../../.." && pwd)}   # the checkout this script sits in
EXP=dev/experiments/gate-before-cap-2026-11-30
UDR=dev/experiments/universe-depth-rerun-2026-11-26     # the model run: S3 specs and the tripwire md5s
PIT=trading/test_data/backtest_scenarios/pit-v13
TWIN_CHECK=trading/devtools/checks/pit_twin_cooccur_check.sh
COMP_MD5=140ae53e42ab75d812ebbe4350fd5688   # md5 of $PIT/composition.md5 as #3734 (0890f9eb9) left it; 58 lists
COMP_N=58
# S3's counts on the repaired lists (the model's README "Counts"): the schedule's union (= params universe_size), the
# cache's n_symbols (union + the 15 warehouse extras), and the names the v13pit-12710 manifest lacks (pit-v13/quarantine.txt).
EXPECT_UNION=9583
EXPECT_LOADED=9598
EXPECT_ABSENT="DNGFF HLAN MDFI SYNI"
FLAG_LINE='((cap_longs_after_stop_gate true))'
PACK_GZ_MAX_MB=95                               # a gzipped audit above this is not kept (GitHub's 100 MB file limit)
OUT=${OUT:-$REPO/.sweep-output/gate-before-cap}
TR=${TR:-$REPO/../trading-results}                    # the session's checkout of dayfine/trading-results
IMG=${IMG:-ghcr.io/dayfine/trading-ci:latest}
RUNNER=${RUNNER:-run}       # run: docker run $IMG, checkout at /w (cloud). exec: docker exec into $CTR (local smoke)
CTR=${CTR:-trading-1-dev}
if [ "$RUNNER" = exec ]; then CROOT=${CROOT:-/workspaces/trading-1}; else CROOT=/w; fi
ART=$OUT/art; WORK=$OUT/work; LOG=$OUT/chain.log
CELL_TIMEOUT=${CELL_TIMEOUT:-28000}
CELL_GB=7; MEM_RESERVE_GB=3
DISK_MIN_GB=${DISK_MIN_GB:-8}
# The model's NEED (#3510 shards, #3547 relocatable warehouse, #3695 participation gate, #3697 initial_cash, #3712,
# #3727 the twin repair, #3734 the re-nest) + 7671cf519 (#3749, docs; kept as a floor, 5fd37382a descends from it)
# + 5fd37382a (#3754, the flag). The tripwire md5s were produced at e7412f20c (see tripwire() below).
NEED="20824663d 8ee1ed797 e8e047ff9 c649c6dbf 6a6f89de8 96b4eb2b6 0890f9eb9 7671cf519 5fd37382a"
ARMS="S3 C3"
# final_prices.csv is private: the trade_audit_report HTML marks open positions with it (review-pack input).
# equity_curve.csv is private too: PREREG measures 4 (Delta_BW) and the per-period split read the NAV paths from it.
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
seed_ok() { case "${1:-}" in 0|1|2|3|4) return 0 ;; *) return 1 ;; esac; }
md5_of() { { md5sum "$1" 2>/dev/null || md5 -q "$1" 2>/dev/null; } | cut -c1-32; }
logged() { grep -q "$1" "$LOG" 2>/dev/null; }
mem_gb() { awk '/^MemTotal/ { printf "%d", $2 / 1048576 }' /proc/meminfo 2>/dev/null; }
par_n() { m=$(mem_gb); p=$(( (${m:-0} - MEM_RESERVE_GB) / CELL_GB )); [ "$p" -ge 1 ] || p=1; echo "${PAR:-$p}"; }
G() { gd=$1; shift   # git in a checkout, with a fallback identity for a session that has none
  if git -C "$gd" config user.email > /dev/null; then git -C "$gd" "$@"
  else git -c user.name=gate-before-cap-chain -c user.email=noreply@anthropic.com -C "$gd" "$@"; fi; }
spec_of() { echo "$REPO/$EXP/specs/gbc-$1-k$2.sexp"; }   # $1 arm, $2 seed
nss_of() { echo true; }   # both arms keep the record gate
ctrl_of() { case $1 in C3) echo S3 ;; *) echo - ;; esac; }   # the PREREG paired read
# PREREG "Run plan": price-bearing files to trading-results only; mark-free ones also to this repo.
classify() {
  case $1 in
    *-trade_audit.sexp) echo skip ;;   # ~0.3 GB raw; kept only as the gzipped pack input below
    *-trade_audit.sexp.gz|*-trade_audit_report.md|*-trade_audit_report.html|*.packprep.log) echo private ;;   # pack inputs
    *-actual.sexp|*-summary.sexp|*-params.sexp|*-macro_trend.sexp|*-entries.tsv|*-nss.tsv|*-absent.txt|*.rss|*.validator.log|*.v6diff-*.log|*-trades.md5.txt) echo public ;;
    *) echo private ;;   # trades, equity curve, open positions, splits, liquidations, validator reports, cell log
  esac
}

# ------------------------------------------------------------------------------------------------------------ guards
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
  git grep -q cap_longs_after_stop_gate HEAD -- trading || die "HEAD has no cap_longs_after_stop_gate (the flag PR is not in this checkout)"
  m=$(mem_gb); iid=$(docker image inspect -f '{{.Id}}' "$IMG" 2>/dev/null | cut -c1-19)
  # a relaunch skips a MATCHed tripwire, so it must run the image the tripwire ran (compared like HEAD above)
  previd=$(sed -n "s#.*\] HEAD=[0-9a-f]* image=$IMG \(sha256:[0-9a-f]*\) .*#\1#p" "$LOG" | head -1)
  [ -n "$iid" ] || die "docker image inspect $IMG gave no Id"
  [ -z "$previd" ] || [ "$previd" = "$iid" ] || die "image $IMG is $iid, but this chain.log's first launch ran $previd"
  log "HEAD=$(git rev-parse --short=9 HEAD) image=$IMG $iid mem=${m:-?}G par=$(par_n)"
  [ "${m:-0}" -ge $((CELL_GB + MEM_RESERVE_GB)) ] || die "MemTotal ${m:-?} GB < $((CELL_GB + MEM_RESERVE_GB)) (an S3 cell peaks near 6.1 GB)"
}

# ------------------------------------------------------------------------------------------------------------- stage
stage() { # $1 v13: the data stage, parametrised by use_stage
  use_stage "$1"; cd "$REPO" || exit 1; R2="sh dev/scripts/r2_bars.sh"
  if [ ! -f "$WH.done" ] || [ ! -f "$CA/.done" ] || [ ! -f "$TD/.done" ]; then
    disk_ok "$DISK_STAGE_GB" || die "disk < ${DISK_STAGE_GB}G before an unfinished $STAGE stage"; fi
  if [ -f "$WH.done" ]; then $R2 verify-dir --dir "$WH" --name "$WH_NAME" >> "$WORK/r2.log" 2>&1 || die "warehouse $WH_NAME verify failed"
  else rm -rf "$WH"; mkdir -p "$SD"
    log "PULL warehouse $WH_NAME"; $R2 pull-dir --dest "$WH" --name "$WH_NAME" >> "$WORK/r2.log" 2>&1 || die "pull-dir $WH_NAME"
    touch "$WH.done"; fi
  n=$(grep -c '(symbol ' "$WH/manifest.sexp"); [ "$n" = "$EXPECT_WH" ] || die "$WH_NAME manifest has $n entries, expected $EXPECT_WH"
  if [ ! -f "$CA/.done" ]; then rm -rf "$CA"
    log "PULL corpact $CA_NAME"; $R2 pull-dir --dest "$CA" --name "$CA_NAME" >> "$WORK/r2.log" 2>&1 || die "pull-dir $CA_NAME"
    touch "$CA/.done"; fi
  ex=$WORK/td-ca-extra-$STAGE.txt
  if [ ! -f "$TD/.done" ]; then
    rm -rf "$BARS" "$TD"
    log "PULL bars $BARS_NAME"; $R2 pull --dest "$BARS" --name "$BARS_NAME" >> "$WORK/r2.log" 2>&1 || die "pull $BARS_NAME"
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
  # v13 has no recorded count yet: after the overwrite-and-drop the TD set IS the corpact list, so check that.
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

# ------------------------------------------------------------------------------------------------------- spec checks
# Normalised content: comments, the name and description lines and all whitespace dropped.
norm() { sed -e 's/;;.*$//' -e '/^((name "/d' -e '/^ (description "/d' "$1" | tr -d ' \t\n'; }
sched_lists() { sed -n 's#^  ([0-9-]* "\(pit-v13/composition/top-[0-9]*-[0-9]*\.sexp\)")$#\1#p' "$1"; }
trip_file() { echo "$REPO/$UDR/results/k$1/udr-S3-k$1-s0-trades.md5.txt"; }   # $1 seed: the control's committed md5
spec_checks() { # $1 seed
  udr=$REPO/$UDR/specs/udr-S3-k$1.sexp; [ -s "$udr" ] || die "missing $udr"
  tf=$(trip_file "$1"); [ -s "$tf" ] || die "missing the tripwire md5 file $tf"
  case $(cut -c1-32 "$tf") in *[!0-9a-f]*|"") die "$tf does not start with a 32-hex md5" ;; esac
  [ "$(awk 'NR == 1 { print length(substr($0, 1, 32)) }' "$tf")" = 32 ] || die "$tf: md5 is not 32 characters"
  s3=$(spec_of S3 "$1"); c3=$(spec_of C3 "$1"); [ -s "$s3" ] && [ -s "$c3" ] || die "missing $s3 or $c3"
  grep -q "^((name \"gbc-S3-k$1\")" "$s3" || die "$s3: name is not gbc-S3-k$1"
  grep -q "^((name \"gbc-C3-k$1\")" "$c3" || die "$c3: name is not gbc-C3-k$1"
  # S3 is the model's S3 cell below its header, name and description (the control, re-run at this build)
  [ "$(norm "$s3")" = "$(norm "$udr")" ] || die "$s3 body differs from $udr (make_specs.sh)"
  # C3 is S3 plus exactly one line: FLAG_LINE, after the last override (the live-size hold floor)
  [ "$(grep -v "^;;" "$s3" | grep -cF "$FLAG_LINE")" = 0 ] && [ "$(grep -v "^;;" "$c3" | grep -cF "$FLAG_LINE")" = 1 ] || die "$c3 / $s3: the flag line must be in C3 once and in S3 never"
  ns3=$(grep -v '^;;' "$s3" | wc -l | tr -d ' '); nc3=$(grep -v '^;;' "$c3" | wc -l | tr -d ' ')
  [ "$nc3" = $((ns3 + 1)) ] || die "$c3 has $nc3 body lines, $s3 has $ns3 (expected exactly one more)"
  fl=$(printf '%s' "$FLAG_LINE" | tr -d ' ')
  want=$(norm "$s3" | sed "s#((liquidity_config((min_hold_dollar_adv50000.0))))#&$fl#")
  [ "$(norm "$c3")" = "$want" ] || die "$c3 is not $s3 plus $FLAG_LINE after the last override (make_specs.sh)"
  for s in "$s3" "$c3"; do
    ! grep -q 'pit-v12' "$s" || die "$s still names pit-v12"
    nl=$(sched_lists "$s" | grep -c 'top-3000-'); [ "$nl" = 27 ] || die "$s: $nl pit-v13 top-3000 schedule lines, expected 27"
    for l in $(sched_lists "$s"); do [ -s "$REPO/trading/test_data/backtest_scenarios/$l" ] || die "$s: $l not in the checkout"; done
    case "$(norm "$s")" in *'((require_structural_stoptrue))'*) ;; *) die "$s lacks ((require_structural_stop true))" ;; esac
    # S3's counts on the repaired lists (the model's README "Counts"); the preflight checks the runner against them
    un=$(universe_n "$s"); ln=$(loaded_n "$s")
    [ "$un" = "$EXPECT_UNION" ] && [ "$ln" = "$EXPECT_LOADED" ] || die "$s: schedule union $un / loads $ln, expected $EXPECT_UNION / $EXPECT_LOADED (the #3727 + #3734 lists)"
  done
  log "SPEC CHECKS OK k$1 (gbc-S3-k$1 body = udr-S3-k$1; gbc-C3-k$1 = S3 + $FLAG_LINE; tripwire md5 $(cut -c1-32 "$tf"); union $EXPECT_UNION, loads $EXPECT_LOADED)"
}

# ------------------------------------------------------------------------------------------------------- list checks
# The lists the cells read are #3727's twin repair as re-nested by #3734: composition.md5 is #3734's file, every list
# matches its line, and no list holds both legs of a recorded rename twin (the class that made the first universe-depth
# run INVALID on V6). Both arms are top-3000, so the model's top-3000-inside-top-4000 loop is not needed.
# Host-only, read-only.
list_checks() {
  cm=$REPO/$PIT/composition.md5
  [ "$(md5_of "$cm")" = "$COMP_MD5" ] || die "$PIT/composition.md5 md5 $(md5_of "$cm"), expected $COMP_MD5 (#3734)"
  n=$(wc -l < "$cm" | tr -d ' '); [ "$n" = "$COMP_N" ] || die "$PIT/composition.md5 has $n lines, expected $COMP_N"
  nf=$(find "$REPO/$PIT/composition" -name '*.sexp' | wc -l | tr -d ' ')
  [ "$nf" = "$COMP_N" ] || die "$PIT/composition/ holds $nf lists, expected $COMP_N"
  while read -r h f; do
    [ "$(md5_of "$REPO/$PIT/composition/$f")" = "$h" ] || die "$PIT/composition/$f does not match composition.md5"
  done < "$cm"
  # the check finds the pit-vN dirs from the repo root (git rev-parse in its cwd), so it runs from $REPO
  tc=$(cd "$REPO" && sh "$TWIN_CHECK" 2>&1) || { printf '%s\n' "$tc"; die "$TWIN_CHECK FAILED"; }
  printf '%s\n' "$tc" | grep -q '^OK: pit-v13: no pit-v12 twin pair co-occurs' || die "$TWIN_CHECK did not check pit-v13 against pit-v12"
  log "LIST CHECKS OK: composition.md5 $COMP_MD5 ($COMP_N lists match); $(printf '%s\n' "$tc" | tail -1)"
}
# Symbols the runner should load for a spec: its schedule's lists' union (params universe_size), plus the 15
# warehouse extras (the n_symbols of the cache line).
list_syms() { for l in $(sched_lists "$1"); do sed -n 's/.*(symbol \([^)]*\)).*/\1/p' "$REPO/trading/test_data/backtest_scenarios/$l"; done; }
universe_n() { list_syms "$1" | sort -u | wc -l | tr -d ' '; }
loaded_n() { { list_syms "$1"; cat "$REPO/$PIT/warehouse-extras.txt"; } | sort -u | wc -l | tr -d ' '; }
# Names the spec can load that the staged warehouse manifest lacks (pit-v13/quarantine.txt's four at least): the
# warehouse-coverage hole of the arm over all 27 lists, which bounds the preflight's n_symbols_absent from above.
absent_syms() { sed -n 's/.*(symbol *\([^) ]*\)).*/\1/p' "$WH/manifest.sexp" | LC_ALL=C sort -u > "$WORK/manifest-$STAGE.txt"
  { list_syms "$1"; cat "$REPO/$PIT/warehouse-extras.txt"; } | LC_ALL=C sort -u | LC_ALL=C comm -23 - "$WORK/manifest-$STAGE.txt"; }

# ------------------------------------------------------------------------------------------------------------- cells
runner() { # $1 spec dir, $2 log, $3 prefix (time and timeout); the stage set by use_stage
  dk "TRADING_DATA_DIR=$(cpath "$TD") TRADING_PATH_SEED_SALT=0 SNAPSHOT_CACHE_MB=1024 SNAPSHOT_MAX_MMAP_HANDLES=$MMAP_HANDLES $3 ./_build/default/trading/backtest/scenarios/scenario_runner.exe --dir $(cpath "$1") --fixtures-root $CROOT/trading/test_data/backtest_scenarios --snapshot-dir $(cpath "$WH") --no-emit-all-eligible --progress-every 26 --parallel 1 > $(cpath "$2") 2>&1; echo exit=\$? >> $(cpath "$2")"
}
out_of() { hpath "$(grep 'Output root' "$1" | tail -1 | sed 's/.*: //')"; }   # $1 runner log -> the output root
rm_root() { case $1 in */dev/backtest/scenarios-*) rm -rf "$1" ;; esac; }   # never anything but a runner's own root

# Three months of each arm (2000-01-03 .. 2000-03-31) on the v13 stage: the spec parses at this build, params.sexp
# carries the cash, the live-size lines, the stop gate's value last and the schedule's union, and the cache loads the
# expected symbol count; the names it may find absent are at most the arm's manifest hole (absent_syms), which is
# logged per arm and kept as public evidence (gbc-<arm>-kK-absent.txt) because a list name the warehouse lacks cannot trade.
preflight() { # $1 seed
  for arm in $ARMS; do name=gbc-$arm-k$1; pd=$WORK/preflight-$name; s=$(spec_of "$arm" "$1")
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
    case "$p" in *require_structural_stopfalse*) die "preflight $name: params carries require_structural_stop false (both arms keep the gate)" ;; esac
    # the flag's own line: params shows it as (cap_longs_after_stop_gate true) if it is a printed config field; a
    # logged line either way (the LIVE check on the placed counts is the real test that C3 differs from S3)
    case "$arm:$p" in
      C3:*'(cap_longs_after_stop_gatetrue)'*) log "FLAG $name: params.sexp carries cap_longs_after_stop_gate true" ;;
      S3:*'(cap_longs_after_stop_gatetrue)'*) die "preflight $name: the control carries cap_longs_after_stop_gate true" ;;
      C3:*) log "FLAG WARN $name: params.sexp does not show cap_longs_after_stop_gate true (check the LIVE line)" ;;
    esac
    us=$(echo "$p" | sed -n 's/.*(universe_size\([0-9]*\)).*/\1/p'); ue=$(universe_n "$s")
    [ "$us" = "$ue" ] || die "preflight $name: params universe_size $us, expected the schedule's union $ue"
    cache=$(grep -h 'Panel_runner: snapshot cache hits' "$pd.log" | tail -1)
    nsy=$(echo "$cache" | sed -n 's/.* n_symbols=\([0-9]*\) .*/\1/p'); na=$(echo "$cache" | sed -n 's/.*n_symbols_absent=\([0-9]*\).*/\1/p')
    le=$(loaded_n "$s")
    t=gbc-$arm-k$1; absent_syms "$s" > "$ART/$t-absent.txt"; ab=$(wc -l < "$ART/$t-absent.txt" | tr -d ' ')
    log "ABSENT $name: $ab of $le loadable names not in the $WH_NAME manifest (art/$t-absent.txt; quarantine: $(grep -v '^#' "$REPO/$PIT/quarantine.txt" | cut -d' ' -f1 | tr '\n' ' '))"
    [ "$nsy" = "$le" ] && [ -n "$na" ] && [ "$na" -le "$ab" ] \
      || die "preflight $name: n_symbols=$nsy n_symbols_absent=$na (expected $le and at most the $ab names of art/$t-absent.txt)"
    # the repaired lists only lost names, so the hole is the first run's: exactly the quarantine four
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
cell_ok() { [ -f "$ART/gbc-$1-k$2-s0.ok" ]; }

# PREREG "Tripwire and validity": gbc-S3-kK's trades.csv md5 must equal the committed udr-S3-kK's. Hard gate, checked
# between S3's cell and C3's. The md5s were produced at e7412f20c; since then #3746 (42ef1a77e) and #3754 (5fd37382a)
# touched the strategy, so a mismatch means one of them (or the stage) moved the control.
tripwire() { # $1 seed
  t=gbc-S3-k$1-s0; tf=$(trip_file "$1"); want=$(cut -c1-32 "$tf")
  if logged "TRIPWIRE MATCH $t \|TRIPWIRE WAIVED for $t:"; then log "SKIP tripwire $t (done)"; return 0; fi
  got=$(cat "$ART/$t-trades.md5.txt")
  if [ "$got" = "$want" ]; then log "TRIPWIRE MATCH $t trades.csv md5 $got = udr-S3-k$1 ($(wc -l < "$ART/$t-trades.csv" | tr -d ' ') lines)"
  else
    log "TRIPWIRE MISMATCH $t trades.csv md5 $got, expected $want ($UDR/results/k$1/udr-S3-k$1-s0-trades.md5.txt)"
    [ -n "${TRIPWIRE_WAIVE:-}" ] || die "tripwire: $t does not reproduce udr-S3-k$1; stop (PREREG). Diagnose the build, image or stage; C3 is not run."
    log "TRIPWIRE WAIVED for $t: $TRIPWIRE_WAIVE"
  fi
}

# S3 first, then the tripwire on its md5, then C3: the two cells never run side by side (PAR is a memory report only).
cells() { # $1 seed: seed K's two cells on the v13 stage
  use_stage v13; log "CELLS k$1: S3, tripwire, C3 in this order (PAR $(par_n), unused: the tripwire gates C3)"
  for arm in $ARMS; do
    run_cell "gbc-$arm-k$1-s0" "gbc-$arm-k$1" "$ART" "$(spec_of "$arm" "$1")" \
      || die "CELL FAILED gbc-$arm-k$1-s0 (art/gbc-$arm-k$1-s0.log); a relaunch re-runs only unfinished cells"
    disk_ok || die "disk < ${DISK_MIN_GB}G"
    [ "$arm" != S3 ] || tripwire "$1"
  done
}

# ---------------------------------------------------------------------------------------------------------- extracts
# The audit as one record per line (NAV-scale's, unchanged).
audit_records() { tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(entry \(/, "\n&"); print }'; }
# NAV-scale's placed/skipped extract, plus column 7: the placed entry's initial-stop kind (the entry record's
# stop_floor_kind; alternatives carry none, so the record's first match is the entry's own).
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
# Metric 6: No_structural_stop skips per year, from the weekly decision record (cascade_summaries, #3139), which
# lists every top-N candidate of every screening Friday, not only Fridays with a buy.
nss_extract() { # $1 trade_audit.sexp -> stdout TSV
  printf 'year\tno_structural_stop_skips\tscreening_fridays\n'
  tr -s '\n\t ' '   ' < "$1" | awk '{ gsub(/\(\(date [0-9]+-[0-9]+-[0-9]+\) \(total_stocks /, "\n&"); gsub(/\(cascade_summaries /, "\n&"); print }' | awk '
    index($0, "(cascade_summaries ") == 1 { on = 1; next }
    on && /^\(\(date [0-9]+-/ { y = substr($0, 8, 4); f[y]++; s[y] += gsub(/\(Skipped No_structural_stop\)/, "&") }
    END { for (y in f) printf "%s\t%d\t%d\n", y, s[y] + 0, f[y] }' | LC_ALL=C sort
}
# Placed long entries of arm C3 ($2) that arm S3 ($1) did not place, joined on symbol and decision date (PREREG liveness).
arm_only_longs() { awk -F'\t' 'FNR == 1 { f++ } $4 == "placed" && $5 == "Long" { k = $2 FS $3; if (f == 1) a[k] = 1; else if (!(k in a)) n++ } END { print n + 0 }' "$1" "$2"; }
entries_line() { # $1 entries.tsv
  awk -F'\t' '$4 == "placed" { n++; if ($5 == "Long") l++; k[$7]++ } $4 == "skipped" { s++ } END {
      printf "placed %d (long %d) placed_Buffer_fallback %d (%.1f%%) skipped %d", n, l, k["Buffer_fallback"], (n ? 100 * k["Buffer_fallback"] / n : 0), s }' "$1"
}

reads() { # $1 seed: extracts, V6 (C3 vs S3) and C3 liveness, each skipped once written
  for arm in $ARMS; do t=gbc-$arm-k$1-s0
    [ -s "$ART/$t-entries.tsv" ] || { entries_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-entries.tsv" || die "ENTRIES $t: extract FAILED"; }
    [ -s "$ART/$t-nss.tsv" ] || { nss_extract "$ART/$t-trade_audit.sexp" > "$ART/$t-nss.tsv" || die "NSS $t: extract FAILED"; }
    log "EXTRACT $t: $(entries_line "$ART/$t-entries.tsv") | No_structural_stop skips $(awk -F'\t' 'NR > 1 { s += $2 } END { print s + 0 }' "$ART/$t-nss.tsv")"
  done
  for arm in C3; do c=$(ctrl_of "$arm"); ct=gbc-$c-k$1-s0; at=gbc-$arm-k$1-s0; v=$ART/$at.v6diff-$c.log
    [ -s "$v" ] || dk "./_build/default/trading/backtest/validation/bin/validator_diff.exe -check V6 -report pair=$(cpath "$ART")/$ct-validator.sexp.sexp -report arm=$(cpath "$ART")/$at-validator.sexp.sexp > $(cpath "$v") 2>&1; echo exit=\$? >> $(cpath "$v")"
    same=differ; cmp -s "$ART/$ct-trades.csv" "$ART/$at-trades.csv" && same=IDENTICAL
    log "PAIR k$1 $arm vs $c: trades.csv $same; V6 $(tail -1 "$v")"
  done
  # PREREG liveness, per seed; applied over the five seeds at read time (live on >= 3 of 5)
  ao=$(arm_only_longs "$ART/gbc-S3-k$1-s0-entries.tsv" "$ART/gbc-C3-k$1-s0-entries.tsv")
  lv=$(awk -v a="$ao" 'BEGIN { print (a >= 30) ? "live" : "NOT live" }')
  log "LIVE k$1 C3: $ao placed long entries S3 did not place ($lv; PREREG: live when >= 30)"
}

# ------------------------------------------------------------------------------------------------ review-pack inputs
# RV1 (dev/rules/backtest-result-review.md; first run RESULTS.md "Review-pack look" and Appendix A): the pack needs
# trades.csv and equity_curve.csv (already private), the trade audit (stop kinds, entry geometry, cash rejections,
# missed winners) and the trade_audit_report (conformance rows, audit cards), which needs the warehouse the run used.
# So, per cell, while the v13 stage is still here: the report (.md and .html) and the audit gzipped, all PRIVATE
# (prices). A failure here is logged and does not stop the session: the verdict's inputs are already written.
packprep() { # $1 seed
  log "PACKPREP k$1: build trade_audit_report_bin"; nobin=
  dk "dune build trading/backtest/bin/trade_audit_report_bin.exe > $(cpath "$WORK")/build-pack.log 2>&1" \
    || { log "PACKPREP WARN k$1: trade_audit_report_bin build failed (work/build-pack.log); no reports"; nobin=1; }
  for arm in $ARMS; do t=gbc-$arm-k$1-s0; [ -f "$ART/$t.packprep.ok" ] && { log "SKIP packprep $t (done)"; continue; }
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
# checkout at TR, labels k0..k4 (review_pack.sh reads them as tie-order seeds). Host-only (--no-container); the report
# made in-session stands in for the container step. DATA = a bar store whose SPY covers 1999- (default $REPO/data).
pack() { # $1 arm
  case "${1:-}" in S3|C3) ;; *) echo "usage: sh $0 pack S3|C3" >&2; exit 2 ;; esac
  runs=; for k in 0 1 2 3 4; do src=$TR/$EXP/results/k$k; t=gbc-$1-k$k-s0
    [ -s "$src/$t-trades.csv" ] || { log "PACK $1: no k$k in $TR (not published yet?)"; continue; }
    d=$OUT/pack/$1/k$k; rm -rf "$d"; mkdir -p "$d"
    for f in "$src/$t"-*; do b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; done
    pub=$REPO/$EXP/results/k$k; for f in "$pub/$t"-*; do [ -f "$f" ] && { b=${f##*/}; cp "$f" "$d/${b#"$t"-}"; }; done
    [ -s "$d/trade_audit.sexp.gz" ] && gunzip -f "$d/trade_audit.sexp.gz"
    runs="$runs k$k=$d/"; done
  [ -n "$runs" ] || die "pack $1: no published seed under $TR/$EXP/results/"
  # shellcheck disable=SC2086
  sh "$REPO/dev/scripts/review_pack.sh" --out "$OUT/review-$1" --no-container --run-kind seed --data-dir "${DATA:-$REPO/data}" \
    --title "Gate-before-cap $1 (top-3000)" $runs || die "review_pack.sh failed for $1"
  log "PACK $1: $OUT/review-$1/site (render: sh dev/scripts/review_pack_render.sh --site $OUT/review-$1/site)"
}

collect() { # $1 seed
  k=$1; pub=$OUT/results/k$k/public/$EXP/results/k$k; prv=$OUT/results/k$k/private/$EXP/results/k$k
  rm -rf "$OUT/results/k$k"; mkdir -p "$pub" "$prv"
  # each cell's equity_curve.csv lands in the private half (classify's default): PREREG measure 4 reads the NAV paths
  for f in "$ART"/gbc-*-k"$k"-s0[.-]* "$ART"/gbc-*-k"$k"-absent.txt; do [ -f "$f" ] || continue; b=${f##*/}; c=$(classify "$b")
    [ "$c" = skip ] && continue; cp "$f" "$prv/"; [ "$c" = private ] || cp "$f" "$pub/"; done
  cp "$LOG" "$pub/chain-k$k.log"; cp "$WORK"/td-ca-extra-*.txt "$pub/" 2>/dev/null
  log "COLLECT k$k: public $(find "$pub" -type f | wc -l | tr -d ' ') files, private $(find "$prv" -type f | wc -l | tr -d ' ') files ($OUT/results/k$k)"
}

publish() { # $1 seed: the private half into trading-results main
  k=$1; src=$OUT/results/k$k/private
  [ -d "$src/$EXP" ] || die "nothing collected for k$k (sh chain.sh collect $k)"
  [ -d "$TR/.git" ] && git -C "$TR" remote get-url origin 2>/dev/null | grep -q trading-results || die "no dayfine/trading-results checkout at TR=$TR"
  { git -C "$TR" fetch -q origin main && git -C "$TR" checkout -q main && git -C "$TR" merge -q --ff-only origin/main; } \
    || die "trading-results at $TR does not fast-forward to origin/main"
  cp -R "$src"/. "$TR/"; git -C "$TR" add "$EXP"
  git -C "$TR" diff --cached --quiet || G "$TR" commit -q -m "gate-before-cap k$k: price-bearing cells" || die "trading-results commit"
  i=0; until git -C "$TR" push -q origin HEAD:main 2>/dev/null; do i=$((i + 1))
    [ "$i" -le 3 ] && G "$TR" pull -q --rebase origin main || die "push trading-results main"; done
  log "PUBLISH k$k private: dayfine/trading-results main at $(git -C "$TR" rev-parse --short=9 HEAD)"
}

dry_run() { # [$1 seed]
  seeds=${1:-0 1 2 3 4}
  echo "gate-before-cap dry run: no guards, no container, no network, nothing written. PAR=$(par_n) (cloud: (MemTotal - 3) / $CELL_GB; the cells run S3 then C3 regardless)"
  for k in $seeds; do seed_ok "$k" || { echo "usage: sh $0 dry-run [K]" >&2; exit 2; }; done
  list_checks
  use_stage v13
  for k in $seeds; do
    echo "== session k$k (SC_SHA=<sha> sh $EXP/chain.sh run $k)"
    spec_checks "$k"
    echo "  1. stage v13 ($WH_NAME, $CA_NAME, $BARS_NAME; mmap handles $MMAP_HANDLES), then the list checks again"
    echo "  2. preflight to 2000-03-31: $(for a in $ARMS; do printf 'gbc-%s-k%s ' "$a" "$k"; done)(universe_size = union, n_symbols = loads, ABSENT = $EXPECT_ABSENT)"
    echo "  3. cells in order: gbc-S3-k$k-s0, then the TRIPWIRE, then gbc-C3-k$k-s0"
    echo "     tripwire: gbc-S3-k$k-s0 trades.csv md5 must equal $(cut -c1-32 "$(trip_file "$k")") ($UDR/results/k$k/udr-S3-k$k-s0-trades.md5.txt); mismatch = stop (TRIPWIRE_WAIVE only on the user's word)"
    for a in $ARMS; do s=$EXP/specs/gbc-$a-k$k.sexp; c=$(ctrl_of "$a"); pr=-; [ "$c" = - ] || pr="V6 vs gbc-$c-k$k-s0"
      printf '     cell gbc-%s-k%s-s0  spec %s  pit-v13 top-3000 (union %s, loads %s)  require_structural_stop %s  %s\n' \
        "$a" "$k" "$s" "$(universe_n "$REPO/$s")" "$(loaded_n "$REPO/$s")" "$(nss_of "$a")" "$pr"; done
    echo "  4. extracts (entries, nss), V6 C3 vs S3, LIVE C3 (>= 30 long entries S3 did not place) -> review-pack inputs (trade_audit_report on $WH_NAME, audit.gz)"
    echo "     -> collect: public -> $EXP/results/k$k/ (this repo); private -> trading-results $EXP/results/k$k/"
  done
  echo "public kinds: actual.sexp summary.sexp params.sexp macro_trend.sexp entries.tsv nss.tsv absent.txt trades.md5.txt .rss .validator.log .v6diff-*.log chain log"
  echo "private kinds (trading-results only): trades.csv equity_curve.csv (NAV paths, PREREG measure 4) open_positions.csv final_prices.csv splits.csv force_liquidations.sexp validator reports cell log"
  echo "private review-pack inputs: trade_audit_report.md/.html, trade_audit.sexp.gz (<= $PACK_GZ_MAX_MB MB), packprep log; pack: sh $EXP/chain.sh pack S3|C3"
  echo "not kept: trade_audit.sexp uncompressed (size)"
}

cmd_run() { # $1 seed
  seed_ok "${1:-}" || { echo "usage: sh $0 run K   (K in 0..4)" >&2; exit 2; }
  exec 9>"$OUT/chain.lock"; flock -n 9 || die "another chain.sh run holds $OUT/chain.lock"
  rm -rf "$OUT/tmp"/r2_bars.* "$OUT"/v13/warehouse.partial.*   # a restart mid-pull's leftovers, safe under the lock
  log "gate-before-cap run k$1; SC_SHA=${SC_SHA:-unset} CELL_TIMEOUT=${CELL_TIMEOUT}s"
  guards; disk_ok || die "disk < ${DISK_MIN_GB}G"
  spec_checks "$1"
  list_checks
  build
  stage v13
  list_checks
  preflight "$1"
  cells "$1"
  reads "$1"
  packprep "$1"
  collect "$1"
  log "GATE-BEFORE-CAP k$1 DONE. Next: sh $EXP/chain.sh publish $1 (trading-results), then commit results/k$1/public into this repo."
}

case "$CMD" in
  dry-run) dry_run "${1:-}" ;;
  run) cmd_run "${1:-}" ;;
  stage) case "${1:-}" in v13) guards; stage "$1" ;; *) echo "usage: sh $0 stage v13" >&2; exit 2 ;; esac ;;
  check) seed_ok "${1:-}" || { echo "usage: sh $0 check K" >&2; exit 2; }; spec_checks "$1"; list_checks ;;
  lists) list_checks ;;
  pack) pack "${1:-}" ;;
  collect) seed_ok "${1:-}" || { echo "usage: sh $0 collect K" >&2; exit 2; }; collect "$1" ;;
  publish) seed_ok "${1:-}" || { echo "usage: sh $0 publish K" >&2; exit 2; }; publish "$1" ;;
  entries) entries_extract "${1:?usage: sh $0 entries AUDIT}" ;;
  nss) nss_extract "${1:?usage: sh $0 nss AUDIT}" ;;
  *) echo "usage: sh $0 {dry-run [K]|run K|stage v13|check K|lists|collect K|publish K|pack S3|C3|entries AUDIT|nss AUDIT}" >&2; exit 2 ;;
esac
