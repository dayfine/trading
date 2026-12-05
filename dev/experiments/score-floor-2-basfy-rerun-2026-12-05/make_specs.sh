#!/bin/sh
# make_specs.sh -- writes the 6 cells of score-floor-2-basfy-rerun-2026-12-05 (arms S3, F85, F86 x seeds 3, 4), as
# PREREG.md "What changes" fixes them. It overwrites specs/.
#   sf2q-ARM-kK   ../score-floor-2-2026-12-01/specs/sf2-ARM-kK.sexp below its header, with the name and description
#                 changed and each universe_schedule path pit-v13/composition/top-3000-YYYY.sexp replaced by the same
#                 list minus BASFY, derived at run time by chain.sh (qlists) under .sweep-output/ and pinned by
#                 qlists.md5.txt. Nothing else changes: same overrides, same floor line, same seed, same period.
# The schedule paths are resolved against the runner's --fixtures-root (trading/test_data/backtest_scenarios), so the
# derived lists are named relative to it: ../../../.sweep-output/score-floor-2-basfy/qlists/composition/<list>.
# universe_path is left as it is: a spec with a universe_schedule ignores it (scenario_universe.ml), and
# top-3000-1999.sexp holds no BASFY.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/score-floor-2-basfy-rerun-2026-12-05
SF2=dev/experiments/score-floor-2-2026-12-01/specs
QREL=../../../.sweep-output/score-floor-2-basfy/qlists/composition
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/sf2q-*.sexp
for k in 3 4; do
  for arm in S3 F85 F86; do
    src=$SF2/sf2-$arm-k$k.sexp
    n=$(grep -c '^  ([0-9-]* "pit-v13/composition/top-3000-[0-9]*\.sexp")$' "$src")
    [ "$n" = 27 ] || { echo "make_specs: $src has $n pit-v13 top-3000 schedule lines, expected 27" >&2; exit 1; }
    {
      echo ";; score-floor-2-basfy-rerun-2026-12-05 sf2q-$arm-k$k: ../score-floor-2-2026-12-01/specs/sf2-$arm-k$k.sexp below"
      echo ";; this header, with every universe_schedule list replaced by the same list minus BASFY (chain.sh qlists)."
      echo ";; Staging scenario, NOT a golden. Pre-registration addendum: ../PREREG.md. Written by ../make_specs.sh."
      awk -v a="$arm" -v k="$k" -v q="$QREL" '
        /^;;/ { next }
        /^\(\(name "/ { print "((name \"sf2q-" a "-k" k "\")"; next }
        /^ \(description "/ { sub(/"\)$/, ", BASFY quarantined (schedule lists minus BASFY, #3775)\")"); print; next }
        /^  \([0-9-]* "pit-v13\/composition\/top-3000-[0-9]*\.sexp"\)$/ { sub(/"pit-v13\/composition\//, "\"" q "/"); print; next }
        { print }' "$src"
    } > "$EXP/specs/sf2q-$arm-k$k.sexp"
  done
done
ls "$EXP/specs" | wc -l
