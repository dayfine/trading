# Symbol changes: hold the company, not the ticker (#3957)

When a company changes its ticker, the vendor's file for the old ticker repeats one close at zero volume. The
simulator reads those rows as trading, so a held position freezes and is later sold at the stale price. VTIQ, which
became NKLA on 2020-06-04, is the case found in the live-rule baseline: 27 of its 83 held bars are placeholders.

## What the data shows

The scan command of step 2 read all 16,203 files of the price store. It found 26,418 runs of ten or more zero-volume rows
at one close; for 21,903 no second ticker has the same prices. In 65 of them a second ticker carries the same company: 33 ticker
changes with full cover, 8 with partial cover, and 24 pairs of lines that trade on side by side. These figures count
distinct changes under the amended rule below. They replace the 134 pairs of the first rough scan, which counted some
tickers more than once.

- **The new ticker's file usually holds the old ticker's whole history.** For 33 of the 41 ticker changes
  it has at least 98 % of the old ticker's traded days with closes within 1 %. The closes are not
  always identical: NKLA has every VTIQ day, 97 % of them within 0.5 % and 99 % within 1 %.
- **The old ticker is often reused.** VTIQ carries another company's prices from 2021-03-03.
- **The existing twin rule removes one of two names only on months where both are listed.** VTIQ was listed alone in
  2018-09, 2018-10, 2020-01 and 2020-02, with NKLA in 2020-03 to 2020-05 (VTIQ dropped), and again in 2020-06 and
  2020-07 on placeholder rows.
- **The whole-series twin check cannot see it.** The placeholder rows and the later company pull the VTIQ/NKLA match
  down to 0.28.

## The rule

A **placeholder run** is ten or more consecutive rows with zero volume and one constant close. That close may differ
from the last traded one. A different close ends the run and may start another. Rows with no price are skipped, and rows
before the first traded day are never placeholders. The **change date** is the run's first row.

The change's **history** is the old ticker's traded days after the previous placeholder run, or from the start of the
file. Its first day is `history_from`. Two runs with no traded day between them share the history before the first of
them. A second ticker is the **successor** when all of these hold:

1. It has real volume on at least half of the placeholder run's dates.
2. Within the history, both files move together. Only days on which either raw close moved by 1 % or more count.
   At least 10 such days are needed, and on at least half of them the two returns must agree within 0.0025.
3. After the change date the two do not trade on together. If the old ticker trades again and at least half of its
   later moving days match, the pair is two lines of one company, and the twin rule keeps handling it.

If several tickers qualify, the best match wins, then the one whose real trading runs latest, then the first by name.
Fewer than 10 moving days in the history is reported as `short_history` and nothing is changed.

**Why the pass line is one half.** The first draft used 0.90, and VTIQ/NKLA scored 0.857, because the two
files sometimes record different closing prices for the same day. So the line was moved after seeing the case it has to catch. What
supports the new line is the control: of 5,577 pairs built from the wrong partner, 12 scored above 0.12, and all 12 are
really the same company. Nothing in the control lies between 0.12 and 0.83. The line sits in that gap and was not
tuned to any result.

**Two parts of this rule were changed after the first real-store scan**, so they were fitted to what it showed:

- *The run may freeze at a new close.* The first rule asked for repeats of the last traded close. It missed BSTI, which
  became BEST and whose old file freezes at another price, and nine more changes of the rough scan.
- *Only the history counts.* The first rule compared all days before the change, an earlier company's included. That
  turned a full successor into partial cover (BLVD, CPAA in 2020) and let days from before an earlier change vouch for a
  second freeze (LCA in 2019, one traded day after the first).

No threshold of the rule was changed.

## The fix: list the new ticker from the start

For a confirmed change whose successor file has at least 98 % of the traded days in the change's history, each
with a raw close within 1 %:

- every list dated from `history_from` until the change date that names the old ticker names the **successor** instead (once, if both are
  there). Earlier lists keep the old ticker, because it may have been another company then;
- a list dated inside the placeholder run drops the old ticker;
- a list dated after the old ticker trades again keeps it, since that is another company.

A renamed entry takes the successor's own sector: a run uses the sector of the first list that names a ticker, so the old
ticker's label (usually blank) would otherwise stay with the successor for the whole run.

A position is then opened in the successor's file, and at the change nothing has to move: not the position, its stop or
its share count. **Volume is the open point.** The successor's file has the old closes but not the old volumes. NKLA's
carries under 1 % of VTIQ's, mostly because of a later 1-for-30 reverse split, and the baseline does not use true-dollar
volume. A held NKLA position would fall below the 50,000-dollar hold floor on 2020-04-17 and be sold seven weeks before
the change, and the 10 % participation cap could block its entry. The rerun's pre-registration must settle this first
(true-dollar volume on, or another answer).

The strategy cannot hold the same company twice under two names. The simulator, the snapshot builder and the stop code
do not change.

This replaces the first idea in #3957, moving a held position from one ticker to the other during the run. That needs a
new event in the simulator, a price-basis conversion for the stop (NKLA's adjusted prices are 30 times its raw ones),
and a guard against buying the new ticker while holding the old one.

The new ticker is used before it existed. Only the label is early: the prices on each date are the ones the old ticker
had, so no future information reaches the strategy. Tie draws are seeded by ticker, so a renamed stock can draw a
different place among equal scores. The rerun is read against the seed band for that reason.

**Partial cover** (five listed changes: ACIIQ, CYRN, EXXI, LBRDK, ROCC) is reported and not substituted, because the successor file is
missing most of the history that the moving average needs. The old ticker is still dropped inside its placeholder run.

## What it touches

A change counts as listed when a month-end list dated between `history_from` and the last placeholder names the old
ticker. Of the listed changes, 19 are substituted, 5 are partial, 8 stay with the twin rule as two lines of one company,
30 have too little history, 393 fail the match, 281 have a second ticker that is not trading either, and 823 have no
second ticker with the same prices. The last three groups are left as they are.

The 1 % close condition was also set after seeing VTIQ. In the rough scan it cost one pair, on no list (JW-B, WLYB).

## Steps

1. **Detector.** A pure OCaml module with the rule above, every threshold in its config, and tests for: a plain
   change, a reused ticker, two lines of one company, a wrong partner, too little history, two candidate successors,
   partial cover, a freeze at a new close, and a second change judged on its own history.
2. **Scan command.** Reads the price store and writes one table: old ticker, `history_from`, change date, successor, last
   placeholder date, match, cover, class. A ticker is judged as a successor when it has the same close on at least 6 of
   the last 12 traded days of the history. The first value, 10, lost three
   changes that the rule accepts, two of them listed (ABY, GLF).
3. **List rule.** `live_lists.sh` applies the table after the twin step, with a test on a small fixture. After, not before:
   where both tickers are listed on the same last bar, the twin step may keep the old one, and the rename then puts the
   new one in. The 26-year lists get the same step through `rename_lists.sh`. Their refused file is the junk, foreign and
   standing drops; the pair drops stay out of it, or GLF would be dropped instead of renamed. A list dated inside any frozen run
   drops the old ticker, even when a later run shares the same history (SBSA). The findings
   registry gets its row.
4. **Rebuild and rerun.** The volume point above is settled and written down first. All month-end lists and the warehouse are rebuilt, then five seeds run under a rule written
   beforehand. The corrected run becomes the baseline whether its return is higher or lower, provided the bad-price
   check passes at the same 5 % line.

## Not covered

- A trading halt that freezes both files is not a ticker change (LK and LKNCY, WCRX1 and WCRX, IBA and IBAAY). The second
  ticker trades on few or none of the run's dates, so the class is `successor_not_trading` and nothing is substituted.
- A stock whose file freezes with no successor, such as a cash takeover, still sits at its last price until the
  existing delisting guards close it.
- Changes with fewer than ten placeholder rows are not detected.
- The yearly lists of the control track are left as they are.
