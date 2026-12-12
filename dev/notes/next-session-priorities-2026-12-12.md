# Next-session priorities, 2026-12-12

Supersedes `next-session-priorities-2026-12-09.md`. Written 12-12 ~09:40Z. Main green at 2eb9b6491 (#3811).
No open PRs from the last session; container stopped.

## Done since 12-09

- **D, marked exposure on the card: merged (#3811).** The card now shows % invested at cost and marked to
  market, plus a count of trades marked at cost for lack of bars. Record arm S3, median of 5 seeds:
  bullish weeks 52.9 % at cost / 63.5 % marked, neutral 37.0 / 42.1, bearish 15.6 / 18.2. In bullish weeks
  the weekly median is 72 % (p90 95 %), but the first 13 bullish weeks after any non-bullish week average
  51 % (39 % of them under 40 %); weeks 27+ average 74 %.
- **Margin in bull markets to reach 100 %: not recommended.** The low-exposure weeks are the post-bear ramp,
  where the limit is candidates with a usable stop, not cash. Unconditional leverage (M4) and bull-conditional
  leverage (leverage-dawn) are both rejected on record.
- **Ramp-only stop under the 30-week MA: CLOSE (read-only screen, rule written first).** In ramp weeks,
  candidates skipped for `No_structural_stop` that an MA-based stop would admit inside the 15 % gate double
  3.8 % of the time vs 6.5 % for funded trades (0.58x; rule closes below 0.8x), the same as in mature bulls.
  The ramp's high doubling rate sits in names 25–40 %+ above the MA, which no structural stop admits inside
  15 %. Ramp conditioning does not rescue the MA stop. Details in the private results repo
  (`ramp-ma-fallback-screen-2026-12-12/`).

## Open

- **C, measure big-winner capture instead of end NAV:** still open; build before the next experiment so arms
  that only redraw the tail are read as such cheaply.
- #3809 BucketAsymmetry sign-cancels (simulator metric and strategy_profile).
- #3803 SPY bar refresh and the date-only-PR workflow.
- Older queue: #3775, #3774, #3753, #3736; QC nits from #3776 and #3784–#3787; `skipped_implausible` as a
  run metric; Tier-4 goldens-broad check.

## Decisions waiting

None.
