#!/bin/sh
# rename_lists.sh -- apply the renamed-ticker rule (lists/renames.awk) to finished month-end lists.
#
# usage: sh rename_lists.sh <changes.csv> <refused.txt|-> <sectors.csv> <out-dir> <live-DATE.sexp> [...]
#   changes.csv   the table symbol_change_scan wrote on today's bars (dev/plans/symbol-change-2026-12-30.md)
#   refused.txt   "LIST SYM" entries a quality rule removed: a rename never brings one back, the old ticker goes instead
#                 (a new ticker missing from the raw list was never judged by those rules; only what is listed here counts)
#   sectors.csv   the sector table the list builder reads: a renamed entry takes the new ticker's own sector
# Writes every list to <out-dir>, and the changes made to <out-dir>/renames.txt ("LIST OLD NEW" or, dropped, "LIST OLD").
# It runs after the duplicate-ticker step: where that step kept the old one of two tickers, this one puts the new in.
set -eu
[ $# -ge 5 ] || { sed -n '2,11p' "$0"; exit 2; }
TABLE=$1; REFUSED=$2; SECTORS=$3; OUT=$4; shift 4
A=$(cd "$(dirname "$0")" && pwd)/lists; LC_ALL=C; export LC_ALL
[ -s "$TABLE" ] || { echo "rename_lists: no table $TABLE (run symbol_change_scan)" >&2; exit 2; }
[ -s "$SECTORS" ] || { echo "rename_lists: no sector table $SECTORS" >&2; exit 2; }
[ "$REFUSED" != - ] || REFUSED=/dev/null
for f in "$@"; do
  [ -s "$f" ] || { echo "rename_lists: list $f missing" >&2; exit 2; }
  [ "$(cd "$(dirname "$f")" && pwd)" != "$(mkdir -p "$OUT" && cd "$OUT" && pwd)" ] || { echo "rename_lists: $OUT holds the input lists" >&2; exit 2; }
done
trap 'rm -f "$OUT/members.tmp" "$OUT/renames.tmp"' EXIT
grep -o '(symbol [^)]*)' /dev/null "$@" | sed 's#.*/##; s/\.sexp:(symbol / /; s/)$//' > "$OUT/members.tmp"
awk -f "$A/renames.awk" "$TABLE" "$OUT/members.tmp" > "$OUT/renames.tmp"
awk 'FILENAME == ARGV[1] { no[$1, $2] = 1; next } NF == 3 && (($1, $3) in no) { print $1, $2; next } { print }' \
  "$REFUSED" "$OUT/renames.tmp" > "$OUT/renames.txt"
awk -v SECTORS="$SECTORS" -v OUT="$OUT" -f "$A/apply-clean.awk" "$OUT/renames.txt" "$@"
