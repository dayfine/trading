# Next-session priorities, 2026-12-28

Supersedes `next-session-priorities-2026-12-27.md`.

## Next

1. **Move the baseline to the live-rule lists.** The run is read (#3919): the data checks pass, narrowly, so the new lists
   become the baseline under the user's rule. The cells ran with `index_prior_stage_from_bars` off and all hold MMYT
   2023-10-06, so they cannot pin main as it stands. See the decision below.
2. **No-trend fake-market test.** Recommended, not approved. The generator in `trading/analysis/data/synthetic/` has flat
   volume and no planted trends, and no backtest has used it.

## Decisions waiting (deferred to 11:00 PT)

- **Baseline route.** (a) Rerun the new lists on today's defaults, about 5 h of cloud time, and repeat the bad-price check:
  recommended. (b) Fix the list rules first (symbol changes, foreign edge years, wrong price scales, funds), pre-register,
  rerun: slower, but the narrow pass argues for it. (c) Pin the index flag to false and use the cells as they are.
- **Weekly picks clean-up.** Each run leaves a price snapshot of about 300 MB, 0.9 GB a week. Delete it after publishing
  and let the shorts run reuse the main one? The user was asked on 12-27 and has not answered.
- **No-trend test:** go or not.

## Done since the last note

- Half-size run read and closed (#3922, #3906): 32 % less end wealth at the median, drawdown 7.8 points shallower, about the same
  as the baseline on 72 % of the account with the rest in T-bills. Keep-as-axis; no half-size setting. Lane results are on main.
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
