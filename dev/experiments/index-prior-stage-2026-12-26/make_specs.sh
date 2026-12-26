#!/bin/sh
# make_specs.sh -- writes the 10 cells of index-prior-stage-2026-12-26, as PREREG.md "Cells" fixes them. It overwrites
# specs/.
#   ips-REF-kK  ../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp below its header, with only the name and description
#               changed: the scoring-axes wave's S3 control (the record config at live size, pit-v13 top-3000 minus
#               BASFY, Seeded tie order seed K, 26y), K = 0..4, at the current defaults (momentum_period 40 since
#               #3874; index_prior_stage_from_bars off). Its schedule lists stay where the wave's spec names them
#               (../../../.sweep-output/scoring-axes/qlists/composition/, derived by chain.sh qlists).
#   ips-IP-kK   ips-REF-kK plus one override line after the last override (the live-size hold floor), K = 0..4:
#                 ((index_prior_stage_from_bars true))
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/index-prior-stage-2026-12-26
WAVE=dev/experiments/scoring-axes-2026-12-07/specs
LAST='((liquidity_config ((min_hold_dollar_adv 50000.0))))'
LINE='((index_prior_stage_from_bars true))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/ips-*.sexp
write() { # $1 arm (REF|IP), $2 seed
  src=$WAVE/sa-S3-k$2.sexp; nm=ips-$1-k$2
  [ "$(grep -cF "$LAST" "$src")" = 1 ] || { echo "make_specs: $src must hold the live-size hold line once" >&2; exit 1; }
  ! grep -q 'momentum_period\|index_prior_stage_from_bars\|ad_splice_rescale' "$src" \
    || { echo "make_specs: $src already sets momentum_period, index_prior_stage_from_bars or ad_splice_rescale" >&2; exit 1; }
  case $1 in
    REF) line=; d="the scoring-axes S3 control at the current defaults (momentum_period 40, primary index without a previous stage)"
         h="unchanged below its header (name and description only)." ;;
    IP) line=$LINE; d="REF plus index_prior_stage_from_bars (the macro read gets the primary index's previous stage, #3883, #3894)"
        h="plus $LINE after the last override." ;;
  esac
  {
    echo ";; index-prior-stage-2026-12-26 $nm: ../scoring-axes-2026-12-07/specs/sa-S3-k$2.sexp below this header"
    echo ";; $h"
    echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
    awk -v nm="$nm" -v k="$2" -v last="$LAST" -v line="$line" -v d="$d" '
      /^;;/ { next }
      /^\(\(name "/ { print "((name \"" nm "\")"; next }
      /^ \(description "/ {
        print " (description \"index-prior-stage " nm ": scoring-axes S3 (record at live size, pit-v13 top-3000 minus BASFY (#3775), Seeded tie order seed " k ", 26y), " d "\")"; next }
      { print }
      line != "" && index($0, last) { print "   " line }' "$src"
  } > "$EXP/specs/$nm.sexp"
}
for k in 0 1 2 3 4; do for arm in REF IP; do write "$arm" "$k"; done; done
find "$EXP/specs" -name 'ips-*.sexp' | wc -l
