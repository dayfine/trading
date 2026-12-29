# Next-session priorities, 2026-12-28 (end of day)

Supersedes `next-session-priorities-2026-12-28.md`.

## Where the baseline stands

The record baseline is now the month-end live-rule lists: `dev/experiments/record-live-rule-2026-12-28/` (#3930), after the
rerun's data checks passed (#3929, `dev/experiments/live-rule-rerun-2026-12-28/RESULT.md`). Trades on bad prices hold 3.81 to
4.30 % of summed gains and losses against the 5 % line. Return 431 to 574 %, maximum drawdown 30 to 35 %, all five seeds below
SPY's total return (+701 %). Do not compare these with the old record's +859 %: the account size, floors, lists and data differ.

## Next

1. **Capture-section reference list.** Section G of the profile card still uses the old record's list of big winners. Rebuild it
   from warehouse `live-rule-13158` and the month-end lists before the next arm is read.
2. **Mark the record in the observatory tables.** `surface.tsv` and `drift.tsv` (branch `observatory/lane-results`) hold seven arm
   rows and two drift rows measured against the old record, with nothing on the row to say so. Add a record column or a divider
   before the next arm lands.
3. **Known list faults:** the checklist in #3239, each fixed by a rule on every list, then a new pre-registration and rerun.

## Decisions waiting (raise after 11:00 PT, once, together)

- **Forward track.** The weekly picks' forward tracking still follows the old record. Recommended: start a new track on the new
  baseline and keep `record-484ae7c99` as the control.
- **Weekly picks clean-up.** Each run leaves a price snapshot of about 300 MB, 0.9 GB a week. Recommended: delete it after
  publishing and let the shorts run reuse the main one. Asked on 12-27, not answered.
- **No-trend fake-market test.** Recommended, not answered. The generator in `trading/analysis/data/synthetic/` has flat volume
  and no planted trends, and no backtest has used it.

## Know before touching

- The lane now runs one cell at a time on the 15 GB cloud machine: about 23 h for one arm with its baseline seeds. The changed
  lane has passed its check script but has not done a full cloud run. No test covers its warehouse md5 and absent-symbol guards;
  review ran both by hand and they abort on bad input.
- The bad-price pass is thin. The largest single profit in every seed is a defective trade (`VTIQ`, 2020). Repeat the walk on any
  rerun.
- Two sources in the bar walk (`MRUS`, `OGZPY`) were read only through a fetch tool that quotes the page, not as raw text. The
  deciding share uses neither quote.
- Creating cloud tasks is refused while the session is on Remote Control; turning it back on needs Claude in front on the Mac.
- More than 30 issues are open against a cap of 20, so the items above are listed here instead of filed.
