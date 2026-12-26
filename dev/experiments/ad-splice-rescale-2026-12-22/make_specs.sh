#!/bin/sh
# make_specs.sh -- writes the 10 cells of ad-splice-rescale-2026-12-22, as PREREG.md "Cells" fixes them. It overwrites
# specs/.
#   asr-REF-kK  ../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp below its header, with only the name and description
#               changed: the scoring-axes wave's S3 control (the record config at live size, pit-v13 top-3000 minus
#               BASFY, Seeded tie order seed K, 26y), K = 0..4, at the current defaults (momentum_period 40 since
#               #3874; ad_splice_rescale off). Its schedule lists stay where the wave's spec names them
#               (../../../.sweep-output/scoring-axes/qlists/composition/, derived by chain.sh qlists).
#   asr-RS-kK   asr-REF-kK plus one override line after the last override (the live-size hold floor), K = 0..4:
#                 ((ad_splice_rescale ((enabled true))))
#               The partial record deep-merges through Overlay_validator.apply_overrides (#1051 unknown-key check):
#               only ad_splice_rescale.enabled changes; calibration_days keeps its default 504.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/ad-splice-rescale-2026-12-22
WAVE=dev/experiments/scoring-axes-2026-12-07/specs
LAST='((liquidity_config ((min_hold_dollar_adv 50000.0))))'
LINE='((ad_splice_rescale ((enabled true))))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/asr-*.sexp
write() { # $1 arm (REF|RS), $2 seed
  src=$WAVE/sa-S3-k$2.sexp; nm=asr-$1-k$2
  [ "$(grep -cF "$LAST" "$src")" = 1 ] || { echo "make_specs: $src must hold the live-size hold line once" >&2; exit 1; }
  ! grep -q 'momentum_period\|ad_splice_rescale\|skip_ad_breadth' "$src" \
    || { echo "make_specs: $src already sets momentum_period, ad_splice_rescale or skip_ad_breadth" >&2; exit 1; }
  case $1 in
    REF) line=; d="the scoring-axes S3 control at the current defaults (momentum_period 40, A-D bars composed unscaled)"
         h="unchanged below its header (name and description only)." ;;
    RS) line=$LINE; d="REF plus ad_splice_rescale enabled (synthetic A-D fills scaled to the NYSE net scale, default calibration 504 days, #3834)"
        h="plus $LINE after the last override." ;;
  esac
  {
    echo ";; ad-splice-rescale-2026-12-22 $nm: ../scoring-axes-2026-12-07/specs/sa-S3-k$2.sexp below this header"
    echo ";; $h"
    echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
    awk -v nm="$nm" -v k="$2" -v last="$LAST" -v line="$line" -v d="$d" '
      /^;;/ { next }
      /^\(\(name "/ { print "((name \"" nm "\")"; next }
      /^ \(description "/ {
        print " (description \"ad-splice-rescale " nm ": scoring-axes S3 (record at live size, pit-v13 top-3000 minus BASFY (#3775), Seeded tie order seed " k ", 26y), " d "\")"; next }
      { print }
      line != "" && index($0, last) { print "   " line }' "$src"
  } > "$EXP/specs/$nm.sexp"
}
for k in 0 1 2 3 4; do for arm in REF RS; do write "$arm" "$k"; done; done
ls "$EXP/specs" | wc -l
