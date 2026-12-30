#!/bin/sh
# rename_lists.sh -- apply the renamed-ticker rule (lists/renames.awk) to finished month-end lists.
#
# usage: sh rename_lists.sh <changes.csv> <refused.txt|-> <out-dir> <live-DATE.sexp> [...]
#   changes.csv   the table symbol_change_scan wrote on today's bars (dev/plans/symbol-change-2026-12-30.md)
#   refused.txt   "LIST SYM" entries a quality rule removed: a rename never brings one back, the old ticker goes instead
# Writes every list to <out-dir>, and the changes made to <out-dir>/renames.txt ("LIST OLD NEW" or, dropped, "LIST OLD").
# It runs after the duplicate-ticker step: where that step kept the old one of two tickers, this one puts the new in.
set -eu
[ $# -ge 4 ] || { sed -n '2,9p' "$0"; exit 2; }
TABLE=$1; REFUSED=$2; OUT=$3; shift 3
A=$(cd "$(dirname "$0")" && pwd)/lists; LC_ALL=C; export LC_ALL
[ -s "$TABLE" ] || { echo "rename_lists: no table $TABLE (run symbol_change_scan)" >&2; exit 2; }
[ "$REFUSED" != - ] || REFUSED=/dev/null
for f in "$@"; do
  [ -s "$f" ] || { echo "rename_lists: list $f missing" >&2; exit 2; }
  [ "$(cd "$(dirname "$f")" && pwd)" != "$(mkdir -p "$OUT" && cd "$OUT" && pwd)" ] || { echo "rename_lists: $OUT holds the input lists" >&2; exit 2; }
done
grep -o '(symbol [^)]*)' /dev/null "$@" | sed 's#.*/##; s/\.sexp:(symbol / /; s/)$//' > "$OUT/members.tmp"
awk -f "$A/renames.awk" "$TABLE" "$OUT/members.tmp" > "$OUT/renames.tmp"
awk 'FILENAME == ARGV[1] { no[$1, $2] = 1; next } NF == 3 && (($1, $3) in no) { print $1, $2; next } { print }' \
  "$REFUSED" "$OUT/renames.tmp" > "$OUT/renames.txt"
rm -f "$OUT/members.tmp" "$OUT/renames.tmp"
awk -v OUT="$OUT" -f "$A/apply-clean.awk" "$OUT/renames.txt" "$@"
