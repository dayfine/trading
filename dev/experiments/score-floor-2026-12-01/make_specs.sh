#!/bin/sh
# make_specs.sh -- writes the 15 cells of score-floor-2026-12-01 (arms S3, F95 and F96 x seeds 0-4), as PREREG.md
# "Arms" fixes them. It overwrites specs/.
#   S3   ../universe-depth-rerun-2026-11-26/specs/udr-S3-kK.sexp below its header, name and description changed
#        (the control, re-run at this build; its trades.csv md5 must equal udr-S3-kK's, as gbc-S3-kK's did)
#   F95  S3 plus ((screening_config ((min_score_override (95))))) after the last override line (the live-size hold floor)
#   F96  S3 plus ((screening_config ((min_score_override (96))))) at the same place
# The override spelling: min_score_override is an `int option` with [@sexp.default None] (screener.mli), so Some n is
# written (n); the same line form is pinned by test_override_screening_min_score_override
# (trading/trading/backtest/test/test_runner_hypothesis_overrides.ml) and used by trading/test_data/888-quicklook/.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/score-floor-2026-12-01
UDR=dev/experiments/universe-depth-rerun-2026-11-26/specs
LAST='((liquidity_config ((min_hold_dollar_adv 50000.0))))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/sf-*.sexp
for k in 0 1 2 3 4; do
  src=$UDR/udr-S3-k$k.sexp
  [ "$(grep -cF "$LAST" "$src")" = 1 ] || { echo "make_specs: $src must hold the live-size hold line once" >&2; exit 1; }
  for arm in S3 F95 F96; do
    n=${arm#F}
    line="((screening_config ((min_score_override ($n)))))"
    {
      echo ";; score-floor-2026-12-01 sf-$arm-k$k: ../universe-depth-rerun-2026-11-26/specs/udr-S3-k$k.sexp below this header"
      [ "$arm" = S3 ] || echo ";; plus $line after the last override."
      echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
      awk -v a="$arm" -v k="$k" -v last="$LAST" -v line="$line" -v n="$n" '
        /^;;/ { next }
        /^\(\(name "/ { print "((name \"sf-" a "-k" k "\")"; next }
        /^ \(description "/ {
          d = (a == "S3") ? ", control" : ", buy only score >= " n " (screening_config min_score_override " n ")"
          print " (description \"score-floor arm " a ": universe-depth-rerun S3 (record at live size, repaired pit-v13 top-3000, Seeded tie order seed " k ", 26y)" d "\")"; next }
        { print }
        a != "S3" && index($0, last) { print "   " line }' "$src"
    } > "$EXP/specs/sf-$arm-k$k.sexp"
  done
done
ls "$EXP/specs" | wc -l
