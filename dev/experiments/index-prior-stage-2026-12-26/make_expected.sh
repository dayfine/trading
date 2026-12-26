#!/bin/sh
# make_expected.sh -- writes expected_macrodiff.tsv: the Fridays on which the macro trend or breadth_state differs
# between ips-REF-k0 and ips-IP-k0, from two macro_dump runs (no portfolio, no prices). The macro reads no seed, so one
# pair serves all five. chain.sh's IPWIRED check compares each seed's real MACRODIFF with this file.
#   DATA=<bar store with GSPC.INDX and the global indices> sh make_expected.sh [OUT_FILE]
# macro_dump.exe must be built (sh dev/lib/run-in-env.sh dune build trading/backtest/macro_dump/bin/macro_dump.exe).
# The end date is dropped: the runner writes no macro row for its last day.
set -eu
cd "$(dirname "$0")/../../.."; R=$(pwd)
EXP=dev/experiments/index-prior-stage-2026-12-26
DATA=${DATA:-$R/data}; out=${1:-$EXP/expected_macrodiff.tsv}
case $out in /*) ;; *) out=$R/$out ;; esac
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
for a in REF IP; do
  sh dev/lib/run-in-env.sh ./_build/default/trading/backtest/macro_dump/bin/macro_dump.exe --spec "$R/$EXP/specs/ips-$a-k0.sexp" \
    --data-dir "$DATA" --breadth-data-dir "$R/trading/test_data" --out "$w/$a.tsv" > "$w/$a.log" 2>&1 || { cat "$w/$a.log" >&2; exit 1; }
done
{ printf 'date\tref_trend\tip_trend\tref_breadth\tip_breadth\n'
  awk -F'\t' 'FNR == 1 { f++; next } f == 1 { t[$1] = $2; b[$1] = $3; next }
    $1 < "2026-06-26" && ($1 in t) && (t[$1] != $2 || b[$1] != $3) { print $1 "\t" t[$1] "\t" $2 "\t" b[$1] "\t" $3 }' "$w/REF.tsv" "$w/IP.tsv"
} > "$out"
wc -l < "$out"
