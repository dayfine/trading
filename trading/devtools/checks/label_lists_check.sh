#!/bin/sh
# label_lists_check.sh -- pins the sector-label rule on the month-end lists (#3964):
# dev/experiments/forward-track-2026-12-13/label_lists.sh with lists/labels.awk, on small fixture lists. Blank labels are
# filled for companies that no longer trade as for those that do, existing labels stay, property companies leave, and the
# labelled share of both groups is reported. Whether the labels themselves are right is not checked here.
# Run:  sh trading/devtools/checks/label_lists_check.sh
set -eu
. "$(dirname "$0")/_check_lib.sh"
ROOT=$(repo_root); KIT=$ROOT/dev/experiments/forward-track-2026-12-13
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
FAILED=0; PASS=0
expect_eq() { # label expected actual
  if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else
    printf 'FAIL: label_lists_check: %s: expected "%s", got "%s"\n' "$1" "$2" "$3" >&2; FAILED=$((FAILED + 1)); fi
}
expect_msg() { # label text command...: fails, and says why
  l=$1; t=$2; shift 2; if "$@" > /dev/null 2> "$W/err"; then expect_eq "$l" "a failure" "success"
  elif grep -q "$t" "$W/err"; then PASS=$((PASS + 1)); else expect_eq "$l" "$t" "$(cat "$W/err")"; fi
}
mkdir "$W/in"
cat > "$W/in/live-2020-01-31.sexp" <<'END'
((date 2020-01-31) (method_ Composition_from_individuals) (size 5)
 (entries
  (((symbol DEAD) (weight 0.2) (sector "")
    (synthetic false) (avg_dollar_volume 1.5))
   ((symbol HELD) (weight 0.2) (sector Energy)
    (synthetic false) (avg_dollar_volume 2.5))
   ((symbol LONGNAME) (weight 0.2)
    (sector "") (synthetic false) (avg_dollar_volume 3.5))
   ((symbol NONE) (weight 0.2) (sector "")
    (synthetic false) (avg_dollar_volume 4.5))
   ((symbol REIT) (weight 0.2) (sector "")
    (synthetic false) (avg_dollar_volume 5.5))))
 (aggregate_period_return 0))
END
cat > "$W/in/live-2020-02-28.sexp" <<'END'
((date 2020-02-28) (method_ Composition_from_individuals) (size 2)
 (entries
  (((symbol REIT) (weight 0.5) (sector "")
    (synthetic false) (avg_dollar_volume 5.5))
   ((symbol DEAD) (weight 0.5) (sector "")
    (synthetic false) (avg_dollar_volume 1.5))))
 (aggregate_period_return 0))
END
printf 'DEAD\tHealth Care\t2834\nHELD\tMaterials\t1000\nLONGNAME\tEnergy\nREIT\tReal Estate\t6798\n' > "$W/labels.tsv"
printf 'DEAD\nREIT\n' > "$W/gone.txt"
run() { sh "$KIT/label_lists.sh" "$@"; }
run "$W/labels.tsv" "$W/gone.txt" "$W/out" "$W"/in/live-*.sexp > "$W/report.txt"
cat > "$W/want.sexp" <<'END'
((date 2020-01-31) (method_ Composition_from_individuals) (size 4)
 (entries
  (((symbol DEAD) (weight 0.25) (sector "Health Care")
    (synthetic false) (avg_dollar_volume 1.5))
   ((symbol HELD) (weight 0.25) (sector Energy)
    (synthetic false) (avg_dollar_volume 2.5))
   ((symbol LONGNAME) (weight 0.25)
    (sector Energy) (synthetic false) (avg_dollar_volume 3.5))
   ((symbol NONE) (weight 0.25) (sector "")
    (synthetic false) (avg_dollar_volume 4.5))))
 (aggregate_period_return 0))
END
expect_eq "blanks are filled, a label stays, a property company leaves" "$(cat "$W/want.sexp")" "$(cat "$W/out/live-2020-01-31.sexp")"
expect_eq "the rule holds on every list" '((symbol DEAD) (weight 1) (sector "Health Care")' \
  "$(grep '(symbol' "$W/out/live-2020-02-28.sexp" | sed 's/^ *(//')"
expect_eq "drops are recorded" "live-2020-01-31 REIT live-2020-02-28 REIT" "$(tr '\n' ' ' < "$W/out/property.txt" | sed 's/ $//')"
expect_eq "coverage is reported per list, trading and gone apart" \
  "LABELS live-2020-01-31 trading before 1/3 33.3% after 2/3 66.7% gone before 0/2 0.0% after 1/1 100.0% filled 2 property 1" \
  "$(sed -n 1p "$W/report.txt")"
expect_eq "coverage is reported over all lists" \
  "LABELS all trading before 1/3 33.3% after 2/3 66.7% gone before 0/4 0.0% after 2/2 100.0% filled 3 property 2" \
  "$(tail -1 "$W/report.txt")"
one=$W/in/live-2020-01-31.sexp; : > "$W/empty"
expect_msg "an empty label table stops the build" "no label table" run "$W/empty" "$W/gone.txt" "$W/o2" "$one"
expect_msg "an empty table of gone tickers stops the build" "no table of tickers" run "$W/labels.tsv" "$W/empty" "$W/o2" "$one"
expect_msg "a missing list stops the build" "list .* missing" run "$W/labels.tsv" "$W/gone.txt" "$W/o2" "$one" "$W/in/live-1999-01-01.sexp"
expect_msg "writing over the input lists is refused" "holds the input" run "$W/labels.tsv" "$W/gone.txt" "$W/in" "$one"
{ cat "$W/labels.tsv"; printf 'DEAD\tEnergy\n'; } > "$W/two.tsv"
expect_msg "a ticker with two labels stops the build" "two labels for DEAD" run "$W/two.tsv" "$W/gone.txt" "$W/o2" "$one"
echo "DEAD,Health Care" > "$W/csv.tsv"
expect_msg "a line without a sector stops the build" "bad label line 1" run "$W/csv.tsv" "$W/gone.txt" "$W/o2" "$one"
sed 's/ (sector Energy)//' "$one" > "$W/in/live-2020-03-31.sexp"
expect_msg "an entry without a sector field stops the build" "no sector field for HELD" run "$W/labels.tsv" "$W/gone.txt" "$W/o2" "$W/in/live-2020-03-31.sexp"

# live_lists.sh: the step is off by default, and does not start with half its tables
mkdir -p "$W/hist/twin2"; echo x > "$W/changes.csv"
for f in members-td.txt segments2.txt fy.txt drops-standing.txt twin2/js.txt twin2/pairs-all.txt; do echo x > "$W/hist/$f"; done
expect_eq "live_lists.sh labels only when a table is given" 1 "$(grep -cFx 'if [ -n "$LABELS" ]; then' "$KIT/live_lists.sh")"
expect_msg "live_lists.sh stops without the gone tickers" "LABELS needs a sector table and GONE" \
  env HIST="$W/hist" CHANGES="$W/changes.csv" LABELS="$W/labels.tsv" sh "$KIT/live_lists.sh" "$W/ll" 2020-01-31
[ "$FAILED" = 0 ] || exit 1
echo "OK: label_lists_check: $PASS assertions"
