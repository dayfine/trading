#!/bin/sh
# make_spec.sh -- one no-trend cell: the live-rule record's config on one generated market.
#
# usage: sh make_spec.sh <name> <tie seed> <start> <end> > <name>.sexp
#
# The config_overrides block is ../record-live-rule-2026-12-28/specs/rl-k0.sexp's, with four lines changed: the tie seed,
# cash_yield off (and its fee line dropped), dividends off. The list is the market's own fixed one, no schedule.
set -eu
[ $# -eq 4 ] || { echo "usage: make_spec.sh <name> <tie seed> <start> <end>" >&2; exit 2; }
HERE=$(cd "$(dirname "$0")" && pwd)
SRC=$HERE/../record-live-rule-2026-12-28/specs/rl-k0.sexp
block=$(awk '/^ \(config_overrides/ { on = 1 } on { print } on && /^  \)\)$/ { exit }' "$SRC")
swap() { # $1 the line's exact text, $2 its replacement ("" drops it); fails unless it occurs once
  n=$(echo "$block" | grep -cF -- "$1" || true)
  [ "$n" = 1 ] || { echo "make_spec: '$1' occurs $n times in $SRC" >&2; exit 1; }
  block=$(echo "$block" | awk -v a="$1" -v b="$2" 'index($0, a) { if (b != "") print "   " b; next } { print }')
}
swap '((screening_config ((tiebreak_seed 0))))' "((screening_config ((tiebreak_seed $2))))"
swap '((cash_yield (Series "macro/tbill_3m_dtb3.csv")))' '((cash_yield No_yield))'
swap '((cash_yield_fee_bp 10.0))' ''
swap '((dividend_crediting true))' '((dividend_crediting false))'
echo ";; no-trend-market-2026-12-28 $1. Written by make_spec.sh; see README.md. NOT a golden."
echo "((name \"$1\")"
echo " (description \"record config on a generated market, tie seed $2, $3 .. $4\")"
echo " (period ((start_date $3) (end_date $4)))"
echo " (universe_path \"universe.sexp\")"
echo " (universe_size 500)"
echo " (initial_cash 100000.0)"
echo "$block"
sed -n '/^ (expected/,$p' "$SRC"
