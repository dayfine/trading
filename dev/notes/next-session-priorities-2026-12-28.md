# Next-session priorities, 2026-12-28

Supersedes `next-session-priorities-2026-12-27.md`.

## Next

1. **Read the rerun, then move the baseline.** The user chose "rerun, then switch" on 12-28. Kit #3924
   (`dev/experiments/live-rule-rerun-2026-12-28/`), five cloud tasks scheduled for 13:25 PT, about 3 h each, publishing to
   `results/live-rule-rerun-k0..k4`. Then: bad-price check (`results-analyst`, blind second reader), results PR,
   `qc-results`, and, if every valid seed is under 5 %, the baseline switch in its own PR. If one fails, fix the cause
   with a rule on every list. A share within about 0.3 points of 5 % must be called out.
   Tasks: k0 `trig_01EURqC6rW2VZFBPYdrj756J`, k1 `trig_01Fzvz88Pn72DsuRoLiv9oz6`, k2 `trig_01EFsZuTw9vJWdm5KAF5Yjt5`,
   k3 `trig_01MSnGChT7e2Ryhc7qd6naxh`, k4 `trig_01UtbUffcmia84ocwvT5gBRF`.
2. **No-trend fake-market test.** Recommended, not approved. The generator in `trading/analysis/data/synthetic/` has flat
   volume and no planted trends, and no backtest has used it.

## Decisions waiting (deferred to 11:00 PT)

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
