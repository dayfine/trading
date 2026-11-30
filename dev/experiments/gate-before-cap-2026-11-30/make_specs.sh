#!/bin/sh
# make_specs.sh -- writes the 10 cells of gate-before-cap-2026-11-30 (arms S3 and C3 x seeds 0-4), as PREREG.md
# "Arms" fixes them. It overwrites specs/.
#   S3  ../universe-depth-rerun-2026-11-26/specs/udr-S3-kK.sexp below its header, name and description changed
#       (the control, re-run at this build; its trades.csv md5 must equal udr-S3-kK's)
#   C3  S3 plus ((cap_longs_after_stop_gate true)) after the last override line (the live-size hold floor)
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/gate-before-cap-2026-11-30
UDR=dev/experiments/universe-depth-rerun-2026-11-26/specs
LAST='((liquidity_config ((min_hold_dollar_adv 50000.0))))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/gbc-*.sexp
for k in 0 1 2 3 4; do
  src=$UDR/udr-S3-k$k.sexp
  [ "$(grep -cF "$LAST" "$src")" = 1 ] || { echo "make_specs: $src must hold the live-size hold line once" >&2; exit 1; }
  for arm in S3 C3; do
    {
      echo ";; gate-before-cap-2026-11-30 gbc-$arm-k$k: ../universe-depth-rerun-2026-11-26/specs/udr-S3-k$k.sexp below this header"
      [ "$arm" = C3 ] && echo ";; plus ((cap_longs_after_stop_gate true)) after the last override."
      echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
      awk -v a="$arm" -v k="$k" -v last="$LAST" '
        /^;;/ { next }
        /^\(\(name "/ { print "((name \"gbc-" a "-k" k "\")"; next }
        /^ \(description "/ {
          d = (a == "C3") ? ", long cap applied after the stop gate (cap_longs_after_stop_gate true)" : ", control"
          print " (description \"gate-before-cap arm " a ": universe-depth-rerun S3 (record at live size, repaired pit-v13 top-3000, Seeded tie order seed " k ", 26y)" d "\")"; next }
        { print }
        a == "C3" && index($0, last) { print "   ((cap_longs_after_stop_gate true))" }' "$src"
    } > "$EXP/specs/gbc-$arm-k$k.sexp"
  done
done
ls "$EXP/specs" | wc -l
