# Symbol changes: hold the company, not the ticker (#3957)

When a company changes its ticker, the vendor's file for the old ticker repeats the last close at zero volume. The
simulator reads those rows as trading, so a held position freezes and is later sold at the stale price. VTIQ, which
became NKLA on 2020-06-04, is the case found in the live-rule baseline: 27 of its 83 held bars are placeholders.

## What the data shows

A scan of the price store for ten or more zero-volume repeats of the last close, with a second ticker that takes over
the same prices, gave 134 pairs, 63 of them on at least one month-end list.

- **The new ticker's file usually holds the old ticker's whole history.** For 114 of the 134 pairs it has
  at least 98 % of the old ticker's traded days, and for 101 it also has closes within 1 % on them. The closes are not
  always identical: NKLA has every VTIQ day, 97 % of them within 0.5 % and 99 % within 1 %.
- **The old ticker is often reused.** VTIQ carries another company's prices from 2021-03-03.
- **The existing twin rule removes one of two names only on months where both are listed.** VTIQ was listed alone in
  2018-09, 2018-10, 2020-01 and 2020-02, with NKLA in 2020-03 to 2020-05 (VTIQ dropped), and again in 2020-06 and
  2020-07 on placeholder rows.
- **The whole-series twin check cannot see it.** The placeholder rows and the later company pull the VTIQ/NKLA match
  down to 0.28.

## The rule

A **placeholder run** is ten or more consecutive rows with zero volume and a close equal to the last traded close. The
**change date** is its first row. A second ticker is the **successor** when all of these hold:

1. It has real volume on at least half of the placeholder run's dates.
2. Before the change date, both files move together. Only days on which either raw close moved by 1 % or more count.
   At least 10 such days are needed, and on at least half of them the two returns must agree within 0.0025.
3. After the change date the two do not trade on together. If the old ticker trades again and at least half of its
   later moving days match, the pair is two lines of one company, and the twin rule keeps handling it.

If several tickers qualify, the best match wins, then the one whose real trading runs latest, then the first by name.
Fewer than 10 moving days is reported as `short_history` and nothing is changed.

**Why the pass line is one half.** The first draft used 0.90, and VTIQ/NKLA scored 0.857, because the two
files sometimes record different closing prices for the same day. So the line was moved after seeing the case it has to catch. What
supports the new line is the control: of 5,577 pairs built from the wrong partner, 12 scored above 0.12, and all 12 are
really the same company. Nothing in the control lies between 0.12 and 0.83. The line sits in that gap and was not
tuned to any result.

## The fix: list the new ticker from the start

For a confirmed change whose successor file has at least 98 % of the old ticker's traded days before the change, each
with a raw close within 1 %:

- every list dated before the change date that names the old ticker names the **successor** instead (once, if both are
  there);
- a list dated inside the placeholder run drops the old ticker;
- a list dated after the old ticker trades again keeps it, since that is another company.

A position is then opened in the successor's file and simply carries on, with its stop and its share count untouched.
The strategy cannot hold the same company twice under two names. The simulator, the snapshot builder and the stop code
do not change.

This replaces the first idea in #3957, moving a held position from one ticker to the other during the run. That needs a
new event in the simulator, a price-basis conversion for the stop (NKLA's adjusted prices are 30 times its raw ones),
and a guard against buying the new ticker while holding the old one.

The new ticker is used before it existed. Only the label is early: the prices on each date are the ones the old ticker
had, so no future information reaches the strategy. Tie draws are seeded by ticker, so a renamed stock can draw a
different place among equal scores. The rerun is read against the seed band for that reason.

**Partial cover** (three listed pairs: LK, ROCC, WCRX1) is reported and not substituted, because the successor file is
missing most of the history that the moving average needs. The old ticker is still dropped inside its placeholder run.

## What it touches

Of the pairs that are on a list, 20 are substituted, 3 are partial, 21 stay with the twin rule, 1 fails the match and
36 have too little history. Some old tickers appear in more than one pair. The 1 % close
condition was also set after seeing VTIQ; it costs one pair that is on no list (JW-B, WLYB).

## Steps

1. **Detector.** A pure OCaml module with the rule above, every threshold in its config, and tests for: a plain
   change, a reused ticker, two lines of one company, a wrong partner, too little history, two candidate successors,
   and partial cover.
2. **Scan command.** Reads the price store and writes one table: old ticker, change date, successor, last placeholder
   date, match, cover, class.
3. **List rule.** `live_lists.sh` applies the table after the twin step, with a test on a small fixture. After, not before:
   where both tickers are listed on the same last bar, the twin step may keep the old one, and the rename then puts the
   new one in. The 26-year lists get the same step through `rename_lists.sh`. A list dated inside any frozen run
   drops the old ticker, even when a later run shares the same history (SBSA). The findings
   registry gets its row.
4. **Rebuild and rerun.** All month-end lists and the warehouse are rebuilt, then five seeds run under a rule written
   beforehand. The corrected run becomes the baseline whether its return is higher or lower, provided the bad-price
   check passes at the same 5 % line.

## Not covered

- A stock whose file freezes with no successor, such as a cash takeover, still sits at its last price until the
  existing delisting guards close it.
- Changes with fewer than ten placeholder rows are not detected.
- The yearly lists of the control track are left as they are.
