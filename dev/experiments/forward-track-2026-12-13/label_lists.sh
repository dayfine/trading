#!/bin/sh
# label_lists.sh -- fill the blank sector labels of finished month-end lists (#3964). sectors.csv covers almost only
# companies that still trade, so the sector points of the score favoured survivors.
#
# usage: sh label_lists.sh <labels.tsv> <gone.txt> <out-dir> <live-DATE.sexp> [...]
#   labels.tsv   "ticker<TAB>sector[<TAB>...]", sector names as in sectors.csv; built from SEC industry codes, private
#   gone.txt     tickers that no longer trade, one per line: only used to report coverage for the two groups apart
# One rule for every list: a label already there stays, a blank one is filled when the table has the ticker, and an entry
# filled with "Real Estate" is dropped, because the live rule excludes property companies. It runs last, after renames.
# Writes each list to <out-dir>, the drops to <out-dir>/property.txt, and the labelled share before and after to stdout.
set -eu
[ $# -ge 4 ] || { sed -n '2,11p' "$0"; exit 2; }
TABLE=$1; GONE=$2; OUT=$3; shift 3
A=$(cd "$(dirname "$0")" && pwd)/lists; LC_ALL=C; export LC_ALL
[ -s "$TABLE" ] || { echo "label_lists: no label table $TABLE" >&2; exit 2; }
[ -s "$GONE" ] || { echo "label_lists: no table of tickers that no longer trade $GONE" >&2; exit 2; }
mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
for f in "$@"; do
  [ -s "$f" ] || { echo "label_lists: list $f missing" >&2; exit 2; }
  [ "$(cd "$(dirname "$f")" && pwd)" != "$OUT" ] || { echo "label_lists: $OUT holds the input lists" >&2; exit 2; }
done
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
: > "$OUT/property.txt"
awk -v OUT="$T" -v DROPS="$OUT/property.txt" -f "$A/labels.awk" "$TABLE" "$GONE" "$@"
n=$#; for f in "$@"; do set -- "$@" "$T/$(basename "$f")"; done; shift "$n"
awk -v OUT="$OUT" -f "$A/apply-clean.awk" "$OUT/property.txt" "$@"
