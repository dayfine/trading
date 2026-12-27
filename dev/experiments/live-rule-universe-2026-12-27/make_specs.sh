#!/bin/sh
# make_specs.sh -- writes the 10 cells of live-rule-universe-2026-12-27, as PREREG.md "Cells" fixes them. It overwrites
# specs/.
#   lru-REF-kK  ../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp below its header, with only the name and description
#               changed: the record config at live size on the record's yearly top-3000 lists (pit-v13 minus BASFY).
#   lru-LR-kK   lru-REF-kK with universe_path and universe_schedule replaced by the month-end live-rule lists that
#               lists.md5.txt names. Every other line is REF's.
set -eu
cd "$(dirname "$0")/../../.."   # the repo root
EXP=dev/experiments/live-rule-universe-2026-12-27
WAVE=dev/experiments/scoring-axes-2026-12-07/specs
LREL=../../../.sweep-output/live-rule-ab/lists
mkdir -p "$EXP/specs"
rm -f "$EXP/specs"/lru-*.sexp
write() { # $1 arm (REF|LR), $2 seed
  src=$WAVE/sa-S3-k$2.sexp; nm=lru-$1-k$2
  [ "$(grep -c '^ (universe_path ' "$src")" = 1 ] && [ "$(grep -c '^ (universe_schedule' "$src")" = 1 ] \
    || { echo "make_specs: $src must hold one universe_path and one universe_schedule line" >&2; exit 1; }
  case $1 in
    REF) d="the record's yearly top-3000 lists (pit-v13 minus BASFY)"; h="unchanged below its header (name and description only)." ;;
    LR) d="the month-end live-rule lists (close >= 5 dollars, true average dollar volume >= 1M, no top-N)"; h="with only the universe replaced." ;;
  esac
  {
    echo ";; live-rule-universe-2026-12-27 $nm: ../scoring-axes-2026-12-07/specs/sa-S3-k$2.sexp below this header"
    echo ";; $h"
    echo ";; Staging scenario, NOT a golden. Pre-registration: ../PREREG.md. Written by ../make_specs.sh."
    awk -v nm="$nm" -v k="$2" -v d="$d" -v arm="$1" -v rel="$LREL" -v md5s="$EXP/lists.md5.txt" '
      BEGIN { while ((getline l < md5s) > 0) { split(l, p, /  */); f[++n] = p[2] } }
      /^;;/ { next }
      /^\(\(name "/ { print "((name \"" nm "\")"; next }
      /^ \(description "/ { print " (description \"live-rule-universe " nm ": record config at live size, Seeded tie order seed " k ", 26y, " d "\")"; next }
      arm == "LR" && /^ \(universe_path / { print " (universe_path \"" rel "/" f[1] "\")"; next }
      arm == "LR" && /^ \(universe_schedule/ { print; skip = 1
        for (i = 1; i <= n; i++) { dt = f[i]; sub(/^live-/, "", dt); sub(/\.sexp$/, "", dt); print "  (" dt " \"" rel "/" f[i] "\")" }
        next }
      skip && /^  \([0-9]/ { next }
      { skip = 0; print }' "$src"
  } > "$EXP/specs/$nm.sexp"
}
for k in 0 1 2 3 4; do for arm in REF LR; do write "$arm" "$k"; done; done
find "$EXP/specs" -name 'lru-*.sexp' | wc -l
