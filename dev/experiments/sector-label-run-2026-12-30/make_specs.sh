#!/bin/sh
# make_specs.sh -- writes the 5 cells of sector-label-run-2026-12-30 and the md5s of their sources. It overwrites specs/
# and specs.md5.txt.
#   slr-LAB-kK   ../symbol-change-rerun-2026-12-30/specs/scr-VOL-kK.sexp (the baseline) with a new name and description. The
#                schedule names the same files; their content (the filled sector labels) is what differs.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/sector-label-run-2026-12-30
OLD=dev/experiments/symbol-change-rerun-2026-12-30
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/slr-*.sexp "$EXP/specs.md5.txt"
for k in 0 1 2 3 4; do
  src=$OLD/specs/scr-VOL-k$k.sexp; nm=slr-LAB-k$k
  {
    echo ";; sector-label-run-2026-12-30 $nm: ../symbol-change-rerun-2026-12-30/specs/scr-VOL-k$k.sexp below its header, name and"
    echo ";; description. The lists it names carry the filled sector labels (#3964)."
    echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
    awk -v nm="$nm" -v k="$k" '
      /^;;/ { next }
      /^\(\(name "/ { print "((name \"" nm "\")"; next }
      /^ \(description "/ { print " (description \"sector-label-run " nm ": the baseline config, Seeded tie order seed " k ", 26y, the month-end lists with blank sector labels filled\")"; next }
      { print }' "$src"
  } > "$EXP/specs/$nm.sexp"
  h=$({ md5sum "$src" 2>/dev/null || md5 -q "$src"; } | cut -c1-32)
  echo "$h  $src" >> "$EXP/specs.md5.txt"
done
find "$EXP/specs" -name 'slr-*.sexp' | wc -l
