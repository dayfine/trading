#!/bin/sh
# make_specs.sh -- writes the 5 cells of live-rule-rerun-2026-12-28 and the md5s of their sources. It overwrites specs/
# and specs.md5.txt.
#   lrr-LR-kK   ../live-rule-universe-2026-12-27/specs/lru-LR-kK.sexp with only its header comments, name and description
#               changed. The config line that differs from that run is main's own default (index_prior_stage_from_bars).
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/live-rule-rerun-2026-12-28
OLD=dev/experiments/live-rule-universe-2026-12-27
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/lrr-*.sexp "$EXP/specs.md5.txt"
for k in 0 1 2 3 4; do
  src=$OLD/specs/lru-LR-k$k.sexp; nm=lrr-LR-k$k
  {
    echo ";; live-rule-rerun-2026-12-28 $nm: ../live-rule-universe-2026-12-27/specs/lru-LR-k$k.sexp, unchanged below its"
    echo ";; header, name and description. Runs main's default index_prior_stage_from_bars = true (#3917)."
    echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
    awk -v nm="$nm" -v k="$k" '
      /^;;/ { next }
      /^\(\(name "/ { print "((name \"" nm "\")"; next }
      /^ \(description "/ { print " (description \"live-rule-rerun " nm ": record config at live size on current defaults, Seeded tie order seed " k ", 26y, the month-end live-rule lists\")"; next }
      { print }' "$src"
  } > "$EXP/specs/$nm.sexp"
  h=$({ md5sum "$src" 2>/dev/null || md5 -q "$src"; } | cut -c1-32)
  echo "$h  $src" >> "$EXP/specs.md5.txt"
done
find "$EXP/specs" -name 'lrr-*.sexp' | wc -l
