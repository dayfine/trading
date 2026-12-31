#!/bin/sh
# make_specs.sh -- writes the K = 5 forward-track cells fwd-k0 .. fwd-k4 (README "The cells").
#
# usage: sh make_specs.sh <end-date YYYY-MM-DD> <out-dir>
#
# Each cell is the record config: the config_overrides block of
# ../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp, copied byte for byte (tiebreak_seed K included), on
#   period            ORIGIN (2026-07-03) .. <end-date>
#   universe          the PIT top-3000 list of each year the window touches, from pit-v13/composition
#                     (schedule date YYYY-05-31, as the 26-year cells); a year whose list does not exist yet
#                     is a hard error (README "Next quarter")
#   initial_cash      100000, universe_size 3000, the S3 expected ranges
# CELLS=live-rule (default: yearly) writes a live-rule track's cells instead: the config of
# ../$RECORD/specs/rl-kK.sexp (RECORD: the record directory, required), on the month-end lists lists.md5.txt names
# (schedule date = list date; the first is the last month-end before ORIGIN), read from .sweep-output/forward-lists/ of the tree.
# Nothing else differs from the record cells. The block's identity is checked: the five blocks must be equal
# but for the tiebreak_seed line. FIXREPO (default: this checkout) is the tree the S3 specs and the universe lists are
# read from; run.sh passes its run tree (the worktree at FROZEN), so the cells are the frozen tree's.
set -eu

[ $# -eq 2 ] || { echo "usage: make_specs.sh <end-date> <out-dir>" >&2; exit 2; }
END=$1; OUTD=$2
ORIGIN=${ORIGIN:-2026-07-03}
HERE=$(cd "$(dirname "$0")" && pwd)
REPO=${FIXREPO:-$(cd "$HERE/../../.." && pwd)}
CELLS=${CELLS:-yearly}
case "$CELLS" in
  yearly) SRC=$REPO/dev/experiments/scoring-axes-2026-12-07/specs/sa-S3; WHAT="S3 config, PIT top-3000 by year" ;;
  live-rule) SRC=$REPO/dev/experiments/${RECORD:?make_specs: CELLS=live-rule needs RECORD}/specs/rl; WHAT="config, month-end live-rule lists" ;;
  *) echo "make_specs: bad CELLS $CELLS" >&2; exit 2 ;;
esac
LDIR=../../../.sweep-output/forward-lists
FIX=trading/test_data/backtest_scenarios
COMP=pit-v13/composition

echo "$END" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' || { echo "make_specs: bad end date $END" >&2; exit 2; }
[ "$END" \> "$ORIGIN" ] || { echo "make_specs: end $END is not after origin $ORIGIN" >&2; exit 2; }

# The override block of one S3 spec: from the "(config_overrides" line to the first "  ))" after it.
block_of() { awk '/^ \(config_overrides/ { on = 1 } on { print } on && /^  \)\)$/ { exit }' "$1"; }

# The schedule: one entry per year from the origin's to the end's, dated YYYY-05-31 and not after END.
month_before() { date -j -v-1m -f %Y-%m-%d "$1-15" +%Y-%m 2> /dev/null || date -d "$1-15 -1 month" +%Y-%m; }
live_schedule() {
  ds=$(sed -n 's/.* live-\([0-9-]*\)\.sexp$/\1/p' "$HERE/lists.md5.txt" | LC_ALL=C sort)
  for m in $(month_before "$(echo "$ORIGIN" | cut -c1-7)") $(month_before "$(echo "$END" | cut -c1-7)"); do
    echo "$ds" | grep -q "^$m" || { echo "make_specs: no $m list in lists.md5.txt (live_lists.sh)" >&2; exit 1; }
  done
  for d in $ds; do
    [ ! "$d" \> "$END" ] || continue
    [ -s "$REPO/$FIX/$LDIR/live-$d.sexp" ] || { echo "make_specs: live-$d.sexp missing (run.sh lists)" >&2; exit 1; }
    echo "  ($d \"$LDIR/live-$d.sexp\")"
  done
}

schedule() {
  [ "$CELLS" = yearly ] || { live_schedule; return; }
  y=$(echo "$ORIGIN" | cut -c1-4); ye=$(echo "$END" | cut -c1-4)
  while [ "$y" -le "$ye" ]; do
    d=$y-05-31
    if [ "$y" = "$(echo "$ORIGIN" | cut -c1-4)" ] || [ ! "$d" \> "$END" ]; then
      [ -s "$REPO/$FIX/$COMP/top-3000-$y.sexp" ] || { echo "make_specs: $COMP/top-3000-$y.sexp missing" >&2; exit 1; }
      echo "  ($d \"$COMP/top-3000-$y.sexp\")"
    fi
    y=$((y + 1))
  done
}

mkdir -p "$OUTD"
sched=$(schedule)
first=$(echo "$sched" | sed -n '1s/.*"\(.*\)").*/\1/p')
ref=$(block_of "$SRC-k0.sexp" | grep -v tiebreak_seed)
for k in 0 1 2 3 4; do
  s=$SRC-k$k.sexp
  [ -s "$s" ] || { echo "make_specs: $s missing" >&2; exit 1; }
  b=$(block_of "$s")
  [ "$(echo "$b" | grep -v tiebreak_seed)" = "$ref" ] || { echo "make_specs: $s block differs from k0's beyond the seed" >&2; exit 1; }
  echo "$b" | grep -q "((screening_config ((tiebreak_seed $k))))" || { echo "make_specs: $s lacks tiebreak_seed $k" >&2; exit 1; }
  exp=$(sed -n '/^ (expected/,$p' "$s")
  [ -n "$exp" ] || { echo "make_specs: $s has no expected block" >&2; exit 1; }
  {
    echo ";; forward-track-2026-12-13 fwd-k$k: the record config ($(basename "$s" .sexp)'s config_overrides, verbatim) on the"
    echo ";; forward window. Staging scenario, NOT a golden. Written by ../make_specs.sh; see ../README.md."
    echo "((name \"fwd-k$k\")"
    echo " (description \"forward track: record $WHAT, tie seed $k, $ORIGIN .. $END\")"
    echo " (period ((start_date $ORIGIN) (end_date $END)))"
    echo " (universe_path \"$first\")"
    echo " (universe_schedule ("
    echo "$sched"
    echo "  ))"
    echo " (universe_size 3000)"
    echo " (initial_cash 100000.0)"
    echo "$b"
    echo "$exp"
  } > "$OUTD/fwd-k$k.sexp"
done
echo "make_specs: wrote fwd-k0..fwd-k4 to $OUTD ($ORIGIN .. $END)"
