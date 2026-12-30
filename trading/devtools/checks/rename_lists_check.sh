#!/bin/sh
# rename_lists_check.sh -- pins the renamed-ticker rule on the month-end lists (#3957):
# dev/experiments/forward-track-2026-12-13/rename_lists.sh with lists/renames.awk and apply-clean.awk, and the step that
# calls it, apply_lists.sh, on a fixture shaped like VTIQ -> NKLA. A list dated before the change names the new ticker,
# so a position bought from it is opened in the new ticker; no list inside the frozen stretch names the old ticker. How
# a run then trades the new ticker's bars, its volume above all, is not checked here.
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
list() { # date sym...
  d=$1; shift; n=$#; i=0
  { echo "((date $d) (method_ Composition_from_individuals) (size $n)"; echo " (entries"
    for s in "$@"; do i=$((i + 1)); [ $i = 1 ] && o="  (" || o="   "; [ $i = "$n" ] && c="))" || c=""
      printf '%s((symbol %s) (weight 0.9) (sector %s)\n    (synthetic false) (avg_dollar_volume 1.5))%s\n' "$o" "$s" "${SEC:-"\"\""}" "$c"; done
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
  echo ONE,2015-01-02,2020-06-04,2021-03-02,187,SHARED,substitute # two old tickers, one new
  echo ALSO,2015-01-02,2020-06-04,2021-03-02,187,SHARED,substitute
  for k in no_candidate no_match short_history successor_not_trading; do echo "X$k,2015-01-02,2020-06-04,2021-03-02,187,Y$k,$k"; done
  echo SB,2015-01-02,2019-06-03,2019-09-30,80,SBNEW,substitute; } > "$W/changes.csv"
printf '%s\n' symbol,sector "OLD,Energy" "NEW,Health Care" "SHARED,Materials" "AAA,Energy" > "$W/sectors.csv"
X="Xno_candidate Xno_match Xshort_history Xsuccessor_not_trading"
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
list 2018-06-10 OLD AAA          # the day before the history starts
list 2018-06-11 OLD AAA          # its first day
list 2020-02-28 ONE ALSO AAA
list 2020-04-30 BADQ AAA         # FOREIGN is refused on another list only
list 2020-05-31 $X AAA           # classes that change nothing, before and inside the frozen stretch
list 2020-12-31 $X AAA
SEC=Energy list 2020-03-31 AAA OLD
echo "live-2019-01-31 FOREIGN placeholder" > "$W/refused.txt"
run() { sh "$KIT/rename_lists.sh" "$@"; }
run "$W/changes.csv" "$W/refused.txt" "$W/sectors.csv" "$W/out" "$W"/in/live-*.sexp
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
expect_eq "the day before the history starts keeps the ticker" "OLD AAA" "$(names 2018-06-10)"
expect_eq "the first day of the history names the new ticker" "NEW AAA" "$(names 2018-06-11)"
expect_eq "two old tickers with one new leave it once" "SHARED AAA" "$(names 2020-02-28)"
expect_eq "a refusal holds for its own list only" "FOREIGN AAA" "$(names 2020-04-30)"
expect_eq "other classes keep the ticker before the change" "$X AAA" "$(names 2020-05-31)"
expect_eq "other classes keep the ticker inside the frozen stretch" "$X AAA" "$(names 2020-12-31)"
cat > "$W/want.sexp" <<'END'
((date 2020-03-31) (method_ Composition_from_individuals) (size 2)
 (entries
  (((symbol AAA) (weight 0.5) (sector Energy)
    (synthetic false) (avg_dollar_volume 1.5))
   ((symbol NEW) (weight 0.5) (sector "Health Care")
    (synthetic false) (avg_dollar_volume 1.5))))
 (aggregate_period_return 0))
END
expect_eq "a renamed entry takes the new ticker's sector, the rest is untouched" "$(cat "$W/want.sexp")" "$(cat "$W/out/live-2020-03-31.sexp")"
expect_eq "a new ticker without a sector gets a blank one" '(sector "")' "$(grep -A1 'symbol SBNEW' "$W/out/live-2019-02-28.sexp" | grep -o '(sector [^)]*)')"
expect_eq "weights are equal and follow the size" "2 (weight 0.5)" "$(grep -o '(weight [^)]*)' "$W/out/live-2020-05-29.sexp" | sort | uniq -c | sed 's/^ *//')"
expect_eq "brackets balance after the last entry is dropped" "$(tr -cd '(' < "$W/out/live-2021-03-02.sexp" | wc -c)" "$(tr -cd ')' < "$W/out/live-2021-03-02.sexp" | wc -c)"
expect_eq "a drop is recorded without a new name" "live-2021-03-02 OLD" "$(grep 2021-03-02 "$W/out/renames.txt")"
expect_eq "size follows the entries" "(size 2)" "$(grep -o '(size [0-9]*)' "$W/out/live-2020-05-29.sexp")"
expect_eq "changes are recorded" "live-2020-01-31 OLD NEW" "$(grep 2020-01-31 "$W/out/renames.txt")"
echo "$H" > "$W/none.csv"; run "$W/none.csv" - "$W/sectors.csv" "$W/out2" "$W/in/live-2020-01-31.sexp"
expect_eq "no change leaves the names" "AAA OLD" "$(grep -o '(symbol [^)]*)' "$W/out2/live-2020-01-31.sexp" | sed 's/(symbol //; s/)//' | tr '\n' ' ' | sed 's/ $//')"
one=$W/in/live-2020-01-31.sexp
expect_msg() { # label text command...: fails, and says why
  l=$1; t=$2; shift 2; if "$@" > /dev/null 2> "$W/err"; then expect_eq "$l" "a failure" "success"
  elif grep -q "$t" "$W/err"; then PASS=$((PASS + 1)); else expect_eq "$l" "$t" "$(cat "$W/err")"; fi
}
{ cat "$W/changes.csv"; echo NEW,2021-01-04,2022-01-03,2022-06-30,99,NEWER,substitute; } > "$W/chain.csv"
expect_msg "a new ticker that is itself replaced stops the build" "itself replaced" run "$W/chain.csv" - "$W/sectors.csv" "$W/out3" "$one"
{ cat "$W/changes.csv"; echo OLD,2018-06-11,2020-06-04,2021-03-02,187,OTHER,substitute; } > "$W/two.csv"
expect_msg "an entry with two new names stops the build" "two new names" run "$W/two.csv" - "$W/sectors.csv" "$W/out3" "$one"
for c in old_symbol history_from change_date last_placeholder_date successor class; do
  sed "1s/$c/gone/" "$W/changes.csv" > "$W/cols.csv"
  expect_msg "a table without $c stops the build" "lacks a column" run "$W/cols.csv" - "$W/sectors.csv" "$W/out4" "$one"
done
: > "$W/empty.csv"
expect_msg "an empty table stops the build" "no table" run "$W/empty.csv" - "$W/sectors.csv" "$W/out5" "$one"
expect_msg "a missing sector table stops the build" "no sector table" run "$W/changes.csv" - "$W/absent.csv" "$W/out5" "$one"
expect_msg "a missing list stops the build" "list .* missing" run "$W/changes.csv" - "$W/sectors.csv" "$W/out5" "$one" "$W/in/live-1999-01-01.sexp"
expect_msg "writing over the input lists is refused" "holds the input" run "$W/changes.csv" - "$W/sectors.csv" "$W/in" "$one"

# apply_lists.sh: the drops first, then the renames on what is left
mkdir "$W/raw" "$W/work"; cp "$W/in/live-2019-01-31.sexp" "$W/in/live-2020-05-29.sexp" "$W/raw"
echo "live-2019-01-31 AAA gap" > "$W/work/drops-rule.txt"; echo FOREIGN > "$W/work/standing.txt"
echo "live-2019-01-31 PART standing" > "$W/work/drops-standing.txt"; echo "live-2020-05-29 NEW OLD" > "$W/work/drops-twin.txt"
apply() { sh "$KIT/apply_lists.sh" "$W/work" "$W/changes.csv" "$W/sectors.csv" "$W/clean" "$W"/raw/live-*.sexp; }
clean() { grep -o '(symbol [^)]*)' "$W/clean/live-$1.sexp" | sed 's/(symbol //; s/)//' | tr '\n' ' ' | sed 's/ $//'; }
apply
expect_eq "a drop stays off, and a standing drop missing from the raw list does not come in" "TWO" "$(clean 2019-01-31)"
expect_eq "a rename brings in the ticker the twin step dropped" "NEW AAA" "$(clean 2020-05-29)"
echo "live-2020-05-29 NEW placeholder" >> "$W/work/drops-rule.txt"; apply
expect_eq "a rename does not bring back a rule drop" "AAA" "$(clean 2020-05-29)"

# live_lists.sh: hands its lists to that step, and does not start without the table
expect_eq "live_lists.sh applies the drops and the renames" 1 \
  "$(grep -cFx 'sh "$HERE/apply_lists.sh" "$T" "$CHANGES" "$DATA/sectors.csv" "$OUT/clean" $raws' "$KIT/live_lists.sh")"
mkdir -p "$W/hist/twin2"
for f in members-td.txt segments2.txt fy.txt drops-standing.txt twin2/js.txt twin2/pairs-all.txt; do echo x > "$W/hist/$f"; done
expect_msg "live_lists.sh stops without the table" "no rename table" \
  env HIST="$W/hist" CHANGES="$W/absent.csv" sh "$KIT/live_lists.sh" "$W/ll" 2020-01-31
[ "$FAILED" = 0 ] || exit 1
echo "OK: rename_lists_check: $PASS assertions"
