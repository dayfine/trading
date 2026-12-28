# Next-session priorities, 2026-12-28

Supersedes `next-session-priorities-2026-12-27.md`.

## Next

1. **Move the baseline to the live-rule lists.** The run is read (#3919): the data checks pass, narrowly, so the new lists
   become the baseline under the user's rule. The cells ran with `index_prior_stage_from_bars` off and all hold MMYT
   2023-10-06, so they cannot pin main as it stands. See the decision below.
2. **Read the half-size run (#3906)**, launched 12-27 19:36 PT at `e2778c7cf`, due about 07:30 PT on 12-28 on
   `observatory/lane-results` (tip before the run: `fd1ae3bda`). Dispatch `results-analyst`, then a results PR with
   `Verifies #3906`. The closing rule is in the issue's 12-27 comments: a median end value about 18 % or more below full
   size closes it as a return lever; drawdown is judged separately.
3. **No-trend fake-market test.** Recommended, not approved. The generator in `trading/analysis/data/synthetic/` has flat
   volume and no planted trends, and no backtest has used it.

## Decisions waiting (deferred to 11:00 PT)

- **Baseline route.** (a) Rerun the new lists on today's defaults, about 5 h of cloud time, and repeat the bad-price check:
  recommended. (b) Fix the list rules first (symbol changes, foreign edge years, wrong price scales, funds), pre-register,
  rerun: slower, but the narrow pass argues for it. (c) Pin the index flag to false and use the cells as they are.
- **Weekly picks clean-up.** Each run leaves a price snapshot of about 300 MB, 0.9 GB a week. Delete it after publishing
  and let the shorts run reuse the main one? The user was asked on 12-27 and has not answered.
- **No-trend test:** go or not.

## Done since the last note

- Index previous-stage flag ON by the user's decision (#3917). Pin it `false` to reproduce older runs. The Stage 3 = Bearish
  index vote is unchanged; the book calls Stage 3 caution. No issue is filed for it.
- Cloud runs attach `trading-results` at launch, so they no longer wait on the user (#3916).
- The S&P 5-year CI job now fails when a backtest fails (#3918).
- Tracker page for the strategy's gaps: https://claude.ai/artifact/LJN5VJgvk8jjVfHcZTMF5g (private; its appearance is unchecked).
- Eight weekly-pick price snapshots deleted with the user's OK (about 2.4 GB).

## Know before touching

- All five new-list seeds end below SPY's total return (+706 %), and so do three of five on the yearly lists.
- `chain.sh` of the live-rule kit checks for the old flag default: further cells need `8eb345220` or an updated script.
- Creating cloud tasks is refused while the session is on Remote Control. Turning it back on needs Claude in front on the Mac.
- More than 30 issues are open against a cap of 20. New vendor-data defects go into #3239, which now holds a 20-item checklist from #3919.
- The bad-price pass is thin: 3.76 to 4.07 % against 5 %. With the second read's doubts plus the groups it called clean, four
  of five seeds would cross. Repeat the walk on any rerun.
