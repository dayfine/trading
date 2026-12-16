#!/bin/sh
# make_specs.sh -- writes the 10 cells of momentum-index-period-2026-12-15, as PREREG.md "Cells" fixes them. It
# overwrites specs/.
#   mi-REF-kK    ../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp below its header, with only the name and description
#                changed: the scoring-axes wave's S3 control (the record config at live size, pit-v13 top-3000 minus
#                BASFY, Seeded tie order seed K, 26y), K = 0..4. Its schedule lists stay where the wave's spec names
#                them (../../../.sweep-output/scoring-axes/qlists/composition/, derived by chain.sh qlists).
#   mi-MI40-kK   mi-REF-kK plus one override line after the last override (the live-size hold floor), K = 0..4:
#                  ((macro_config ((indicator_thresholds ((momentum_period 40))))))
#                The partial record deep-merges through Overlay_validator.apply_overrides (#1051 unknown-key check):
#                only indicator_thresholds.momentum_period changes; every other macro field, and the earlier
#                ((macro_config ((breadth_direction ((enabled true)))))) line, keep their values.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/momentum-index-period-2026-12-15
WAVE=dev/experiments/scoring-axes-2026-12-07/specs
LAST='((liquidity_config ((min_hold_dollar_adv 50000.0))))'
LINE='((macro_config ((indicator_thresholds ((momentum_period 40))))))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/mi-*.sexp
write() { # $1 arm (REF|MI40), $2 seed
  src=$WAVE/sa-S3-k$2.sexp; nm=mi-$1-k$2
  [ "$(grep -cF "$LAST" "$src")" = 1 ] || { echo "make_specs: $src must hold the live-size hold line once" >&2; exit 1; }
  ! grep -q momentum_period "$src" || { echo "make_specs: $src already sets momentum_period" >&2; exit 1; }
  case $1 in
    REF) line=; d="the scoring-axes S3 control unchanged (as-built momentum_period 200 weekly A-D bars)"
         h="unchanged below its header (name and description only)." ;;
    MI40) line=$LINE; d="REF plus momentum_period 40 (weekly A-D bars, about the book's 200 trading days, #3831)"
          h="plus $LINE after the last override." ;;
  esac
  {
    echo ";; momentum-index-period-2026-12-15 $nm: ../scoring-axes-2026-12-07/specs/sa-S3-k$2.sexp below this header"
    echo ";; $h"
    echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
    awk -v nm="$nm" -v k="$2" -v last="$LAST" -v line="$line" -v d="$d" '
      /^;;/ { next }
      /^\(\(name "/ { print "((name \"" nm "\")"; next }
      /^ \(description "/ {
        print " (description \"momentum-index-period " nm ": scoring-axes S3 (record at live size, pit-v13 top-3000 minus BASFY (#3775), Seeded tie order seed " k ", 26y), " d "\")"; next }
      { print }
      line != "" && index($0, last) { print "   " line }' "$src"
  } > "$EXP/specs/$nm.sexp"
}
for k in 0 1 2 3 4; do for arm in REF MI40; do write "$arm" "$k"; done; done
ls "$EXP/specs" | wc -l
