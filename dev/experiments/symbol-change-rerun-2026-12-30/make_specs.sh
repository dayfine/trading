#!/bin/sh
# make_specs.sh -- writes the 10 cells of symbol-change-rerun-2026-12-30 and the md5s of their sources. It overwrites
# specs/ and specs.md5.txt.
#   scr-REN-kK   ../live-rule-rerun-2026-12-28/specs/lrr-LR-kK.sexp with a new name and description. The schedule names the
#                same files; their content (the renamed lists) is what differs.
#   scr-VOL-kK   scr-REN-kK plus one last override, true_dollar_volume true.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/symbol-change-rerun-2026-12-30
OLD=dev/experiments/live-rule-rerun-2026-12-28
HOLD='   ((liquidity_config ((min_hold_dollar_adv 50000.0))))'
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/scr-*.sexp "$EXP/specs.md5.txt"
for k in 0 1 2 3 4; do
  src=$OLD/specs/lrr-LR-k$k.sexp
  [ "$(grep -cxF "$HOLD" "$src")" = 1 ] || { echo "$src: hold line not found once" >&2; exit 1; }
  for arm in REN VOL; do
    nm=scr-$arm-k$k; vol=; what='volume as stored'
    [ "$arm" = VOL ] && { vol='   ((liquidity_config ((true_dollar_volume true))))'; what='volume corrected for later splits'; }
    {
      echo ";; symbol-change-rerun-2026-12-30 $nm: ../live-rule-rerun-2026-12-28/specs/lrr-LR-k$k.sexp below its header,"
      echo ";; name and description${vol:+, plus the last override true_dollar_volume true}. The lists it names carry the renamed symbols (#3957)."
      echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
      awk -v nm="$nm" -v k="$k" -v vol="$vol" -v hold="$HOLD" -v what="$what" '
        /^;;/ { next }
        /^\(\(name "/ { print "((name \"" nm "\")"; next }
        /^ \(description "/ { print " (description \"symbol-change-rerun " nm ": the baseline config, Seeded tie order seed " k ", 26y, the month-end lists with changed symbols renamed, " what "\")"; next }
        { print }
        $0 == hold && vol != "" { print vol }' "$src"
    } > "$EXP/specs/$nm.sexp"
  done
  h=$({ md5sum "$src" 2>/dev/null || md5 -q "$src"; } | cut -c1-32)
  echo "$h  $src" >> "$EXP/specs.md5.txt"
done
find "$EXP/specs" -name 'scr-*.sexp' | wc -l
