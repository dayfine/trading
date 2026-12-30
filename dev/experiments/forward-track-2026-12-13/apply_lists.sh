#!/bin/sh
# apply_lists.sh -- the last step of live_lists.sh: takes the dropped names off the raw lists, then applies the
# renamed-ticker rule (rename_lists.sh) to what is left. Kept apart so rename_lists_check.sh can run it on a fixture.
#
# usage: sh apply_lists.sh <work-dir> <changes.csv> <sectors.csv> <clean-dir> <raw/live-DATE.sexp> [...]
#   work-dir   holds drops-rule.txt, drops-standing.txt, drops-twin.txt ("LIST SYM ...") and standing.txt (one ticker
#              per line, dropped on every date); gets drops.txt, refused.txt, renames.txt and deduped/
# A rename never brings back a rule or standing drop. It does bring in a ticker the twin step dropped: that step may
# have kept the old one of the two.
set -eu
[ $# -ge 5 ] || { sed -n '2,10p' "$0"; exit 2; }
T=$1; CHANGES=$2; SECTORS=$3; CLEAN=$4; shift 4
HERE=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$T/deduped" "$CLEAN"
cat "$T/drops-rule.txt" "$T/drops-standing.txt" "$T/drops-twin.txt" | cut -d' ' -f1,2 > "$T/drops.txt"
awk -v OUT="$T/deduped" -f "$HERE/lists/apply-clean.awk" "$T/drops.txt" "$@"
{ cut -d' ' -f1,2 "$T/drops-rule.txt"
  for f in "$@"; do awk -v l="$(basename "$f" .sexp)" '{ print l, $1 }' "$T/standing.txt"; done; } > "$T/refused.txt"
n=$#; for f in "$@"; do set -- "$@" "$T/deduped/$(basename "$f")"; done; shift "$n"
sh "$HERE/rename_lists.sh" "$CHANGES" "$T/refused.txt" "$SECTORS" "$CLEAN" "$@"
mv "$CLEAN/renames.txt" "$T/renames.txt"
