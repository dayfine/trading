#!/bin/sh
# Pins dev/weekly-picks/parity.sh on made-up records: what counts as a
# shortlist, which weeks are totalled, and that no ticker or price is printed.
set -eu
. "$(dirname "$0")/_check_lib.sh"

SCRIPT="$(repo_root)/dev/weekly-picks/parity.sh"
[ -f "$SCRIPT" ] || die "weekly_picks_parity_test: $SCRIPT not found"
T=$(mktemp -d "${TMPDIR:-/tmp}/parity_test.XXXXXX")
trap 'rm -rf "$T"' EXIT
mkdir "$T/picks" "$T/late"

# 01-02: AAA and EEE are listed (the backtest has only AAA), BBB would be skipped (field split over lines), SHO is a
# short and XXX a held name: neither is in the long shortlist.
cat > "$T/picks/2026-01-02.sexp" <<'S'
((date 2026-01-02) (macro ((regime Bullish) (score 1)))
 (long_candidates (((symbol AAA) (score 80) (entry 98.76)) ((symbol EEE) (score 70))))
 (short_candidates (((symbol SHO))))
 (record_would_skip
  (((symbol BBB)
    (side long) (entry 12.34)) ((symbol SHO) (side short) (entry 5))))
 (held_positions (((symbol XXX)))))
S
# 01-09: the picks list a name, the backtest admits no longs: not totalled.
cat > "$T/picks/2026-01-09.sexp" <<'S'
((date 2026-01-09) (macro ((regime Neutral) (score 0.5)))
 (long_candidates (((symbol AAA)))) (short_candidates ()) (record_would_skip ()))
S
# 01-30: the picks have no longs, the backtest does: not totalled either.
cat > "$T/picks/2026-01-30.sexp" <<'S'
((date 2026-01-30) (macro ((regime Bearish) (score 0.1)))
 (long_candidates ()) (short_candidates (((symbol SHO)))) (record_would_skip ()))
S
# 01-16 is not in the audit: ignored.
sed 's/2026-01-09/2026-01-16/' "$T/picks/2026-01-09.sexp" > "$T/picks/2026-01-16.sexp"
cp "$T/picks/2026-01-16.sexp" "$T/late/"

# The trades block sits outside cascade_summaries, so its TRD must not count. 01-23 is a week the picks lack.
cat > "$T/k0.sexp" <<'S'
((trades (((date 2026-01-02) (symbol TRD) (side Long))))
 (cascade_summaries
  (((date 2026-01-02) (macro_trend Bullish)
    (decisions (((symbol AAA) (side Long) (outcome Placed)) ((symbol BBB) (side Long) (outcome Placed))
      ((symbol CCC)
       (side Long) (outcome (Skipped X))) ((symbol SHO) (side Short) (outcome Placed)))))
   ((date 2026-01-09) (macro_trend Bearish) (decisions ()))
   ((date 2026-01-23) (macro_trend Bullish) (decisions (((symbol FFF) (side Long) (outcome Placed)))))
   ((date 2026-01-30) (macro_trend Bearish) (decisions (((symbol GGG) (side Long) (outcome Placed))))))))
S
sed 's/symbol CCC/symbol DDD/' "$T/k0.sexp" > "$T/k1.sexp"

expect() { # <label> <fixed text the output must hold>
  grep -qF -- "$2" "$T/out" || { cat "$T/out"; die "weekly_picks_parity_test: $1: missing '$2'"; }
}
sh "$SCRIPT" "$T/picks" "$T/k0.sexp" "$T/k1.sexp" > "$T/out"
expect "a week's row" "2026-01-02       3         3       2  same"
expect "a week whose picks have no longs" "2026-01-30       0         1       0  same"
expect "a week with no longs on one side is left out" "picks shortlist: 2 of 3 names shared (67 %) over 1 weeks"
expect "market state on every shared week" "picks market state: same in 2 of 3 weeks"
expect "the differing state is named" "Neutral vs Bearish"
# Only the picks' three weeks count, so 01-23 is out; the seeds differ in CCC/DDD alone.
expect "yardstick" "seed shortlist: 3 of 4 names shared (75 %) over 2 weeks"
expect "yardstick market state" "seed market state: same in 3 of 3 weeks"
if grep -qE 'AAA|BBB|CCC|DDD|EEE|FFF|GGG|TRD|SHO|XXX|98\.76|12\.34|2026-01-16' "$T/out"; then
  cat "$T/out"; die "weekly_picks_parity_test: a ticker, a price or an unshared week was printed"
fi
if sh "$SCRIPT" "$T/late" "$T/k0.sexp" > "$T/out" 2>&1; then
  die "weekly_picks_parity_test: no shared week must fail"
fi
expect "no shared week" "no week is in both"
echo "OK: weekly_picks_parity_test -- 10 assertions passed."
