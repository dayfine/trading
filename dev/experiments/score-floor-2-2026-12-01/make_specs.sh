#!/bin/sh
# make_specs.sh -- writes the 25 cells of score-floor-2-2026-12-01 (arms S3, F85, F86, F90 and F91 x seeds 0-4), as
# PREREG.md "Arms" fixes them. It overwrites specs/. Derived from ../score-floor-2026-12-01/make_specs.sh: only the arm
# list, the names (sf2-) and the header changed.
#   S3   ../universe-depth-rerun-2026-11-26/specs/udr-S3-kK.sexp below its header, name and description changed
#        (the control, re-run at this build; its trades.csv md5 must equal udr-S3-kK's, as gbc-S3-kK's and sf-S3-kK's did)
#   FN   S3 plus ((screening_config ((min_score_override (N))))) after the last override line (the live-size hold floor),
#        N = 85, 86, 90, 91
# The override spelling: min_score_override is an `int option` with [@sexp.default None] (screener.mli), so Some n is
# written (n); the same line form is pinned by test_override_screening_min_score_override
# (trading/trading/backtest/test/test_runner_hypothesis_overrides.ml) and ran as intended in ../score-floor-2026-12-01/.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/score-floor-2-2026-12-01
UDR=dev/experiments/universe-depth-rerun-2026-11-26/specs
LAST='((liquidity_config ((min_hold_dollar_adv 50000.0))))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/sf2-*.sexp
for k in 0 1 2 3 4; do
  src=$UDR/udr-S3-k$k.sexp
  [ "$(grep -cF "$LAST" "$src")" = 1 ] || { echo "make_specs: $src must hold the live-size hold line once" >&2; exit 1; }
  for arm in S3 F85 F86 F90 F91; do
    n=${arm#F}
    line="((screening_config ((min_score_override ($n)))))"
    {
      echo ";; score-floor-2-2026-12-01 sf2-$arm-k$k: ../universe-depth-rerun-2026-11-26/specs/udr-S3-k$k.sexp below this header"
      [ "$arm" = S3 ] || echo ";; plus $line after the last override."
      echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
      awk -v a="$arm" -v k="$k" -v last="$LAST" -v line="$line" -v n="$n" '
        /^;;/ { next }
        /^\(\(name "/ { print "((name \"sf2-" a "-k" k "\")"; next }
        /^ \(description "/ {
          d = (a == "S3") ? ", control" : ", buy only score >= " n " (screening_config min_score_override " n ")"
          print " (description \"score-floor-2 arm " a ": universe-depth-rerun S3 (record at live size, repaired pit-v13 top-3000, Seeded tie order seed " k ", 26y)" d "\")"; next }
        { print }
        a != "S3" && index($0, last) { print "   " line }' "$src"
    } > "$EXP/specs/sf2-$arm-k$k.sexp"
  done
done
ls "$EXP/specs" | wc -l
