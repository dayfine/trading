#!/bin/sh
# rename_lists_check.sh -- pins the renamed-ticker rule on the month-end lists (#3957):
# dev/experiments/forward-track-2026-12-13/rename_lists.sh with lists/renames.awk and apply-clean.awk, on a fixture
# shaped like VTIQ -> NKLA. A list dated before the change names the new ticker, so a position bought from it is held
# on the new ticker's bars through the change; no list inside the frozen stretch names the old ticker.
# Run:  sh trading/devtools/checks/rename_lists_check.sh
set -eu
. "$(dirname "$0")/_check_lib.sh"
ROOT=$(repo_root); KIT=$ROOT/dev/experiments/forward-track-2026-12-13
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
FAILED=0; PASS=0
expect_eq() { # label expected actual
  if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); else
    printf 'FAIL: rename_lists_check: %s: expected "%s", got "%s"\n' "$1" "$2" "$3" >&2; FAILED=$((FAILED + 1)); fi
}
expect_fail() { # label command...
  l=$1; shift; if "$@" > /dev/null 2>&1; then expect_eq "$l" "a failure" "success"; else PASS=$((PASS + 1)); fi
}
list() { # date sym...
  d=$1; shift; n=$#; i=0
  { echo "((date $d) (method_ Composition_from_individuals) (size $n)"; echo " (entries"
    for s in "$@"; do i=$((i + 1)); [ $i = 1 ] && o="  (" || o="   "; [ $i = "$n" ] && c="))" || c=""
      printf '%s((symbol %s) (weight 0.5) (sector "")\n    (synthetic false) (avg_dollar_volume 1.5))%s\n' "$o" "$s" "$c"; done
    echo " (aggregate_period_return 0))"; } > "$W/in/live-$d.sexp"
}
names() { grep -o '(symbol [^)]*)' "$W/out/live-$1.sexp" | sed 's/(symbol //; s/)//' | tr '\n' ' ' | sed 's/ $//'; }
mkdir "$W/in"
H=old_symbol,history_from,change_date,last_placeholder_date,placeholder_rows,successor,class
{ echo "$H"
  echo OLD,2018-06-11,2020-06-04,2021-03-02,187,NEW,substitute
  echo PART,2015-01-02,2020-06-04,2021-03-02,187,PNEW,partial_cover
  echo TWO,2015-01-02,2020-06-04,2021-03-02,187,TNEW,same_company_two_lines
  echo BADQ,2015-01-02,2020-06-04,2021-03-02,187,FOREIGN,substitute
  echo SB,2015-01-02,2019-03-01,2019-04-15,30,SBNEW,substitute   # two frozen runs that share one history
  echo SB,2015-01-02,2019-06-03,2019-09-30,80,SBNEW,substitute; } > "$W/changes.csv"
list 2018-05-31 OLD AAA          # an earlier company under the same ticker
list 2020-01-31 AAA OLD          # before the change
list 2020-05-29 OLD NEW AAA      # both tickers listed
list 2020-06-04 OLD AAA PART TWO # the change date itself
list 2021-03-02 AAA OLD          # last frozen date
list 2022-09-30 OLD PART AAA     # another company trades under the ticker
list 2019-01-31 PART TWO BADQ AAA
list 2019-02-28 SB AAA
list 2019-03-31 SB AAA           # inside the first run, before the second change
list 2019-05-31 SB AAA
echo "live-2019-01-31 FOREIGN placeholder" > "$W/refused.txt"
run() { sh "$KIT/rename_lists.sh" "$@"; }
run "$W/changes.csv" "$W/refused.txt" "$W/out" "$W"/in/live-*.sexp
expect_eq "an earlier company keeps the ticker" "OLD AAA" "$(names 2018-05-31)"
expect_eq "a list before the change names the new ticker" "AAA NEW" "$(names 2020-01-31)"
expect_eq "both listed leaves one" "NEW AAA" "$(names 2020-05-29)"
expect_eq "the frozen ticker leaves on the change date" "AAA TWO" "$(names 2020-06-04)"
expect_eq "the frozen ticker stays off to its last frozen date" "AAA" "$(names 2021-03-02)"
expect_eq "a later company keeps the ticker" "OLD PART AAA" "$(names 2022-09-30)"
expect_eq "partial cover and duplicate lines are not renamed, a refused new ticker does not return" "PART TWO AAA" "$(names 2019-01-31)"
expect_eq "a list before both of two runs names the new ticker" "SBNEW AAA" "$(names 2019-02-28)"
expect_eq "a list inside the first of two runs drops the old ticker" "AAA" "$(names 2019-03-31)"
expect_eq "a list between two runs names the new ticker" "SBNEW AAA" "$(names 2019-05-31)"
expect_eq "size follows the entries" "(size 2)" "$(grep -o '(size [0-9]*)' "$W/out/live-2020-05-29.sexp")"
expect_eq "changes are recorded" "live-2020-01-31 OLD NEW" "$(grep 2020-01-31 "$W/out/renames.txt")"
echo "$H" > "$W/none.csv"; run "$W/none.csv" - "$W/out2" "$W/in/live-2020-01-31.sexp"
expect_eq "no change leaves the names" "AAA OLD" "$(grep -o '(symbol [^)]*)' "$W/out2/live-2020-01-31.sexp" | sed 's/(symbol //; s/)//' | tr '\n' ' ' | sed 's/ $//')"
{ cat "$W/changes.csv"; echo NEW,2021-01-04,2022-01-03,2022-06-30,99,NEWER,substitute; } > "$W/chain.csv"
expect_fail "a new ticker that is itself replaced stops the build" run "$W/chain.csv" - "$W/out3" "$W/in/live-2020-01-31.sexp"
echo "old_symbol,change_date" > "$W/cols.csv"
expect_fail "a table without the columns stops the build" run "$W/cols.csv" - "$W/out4" "$W/in/live-2020-01-31.sexp"
expect_fail "a missing table stops the build" run "$W/absent.csv" - "$W/out5" "$W/in/live-2020-01-31.sexp"
expect_fail "writing over the input lists is refused" run "$W/changes.csv" - "$W/in" "$W/in/live-2020-01-31.sexp"
expect_eq "live_lists.sh applies the rule" 1 "$(grep -c '^sh "$HERE/rename_lists.sh" "$CHANGES" "$T/refused.txt"' "$KIT/live_lists.sh")"
[ "$FAILED" = 0 ] || exit 1
echo "OK: rename_lists_check: $PASS assertions"
