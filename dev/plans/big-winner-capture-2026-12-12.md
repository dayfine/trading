# Big-winner capture on the profile card (2026-12-12)

## Why

The strategy's result is carried by a handful of trades that double or better (profile card, #3808; memory
`project_strategy_profile_card`). Every recent experiment arm had the same payoff shape and differed only in
*which* of those trades it held, so a 26-year end value moved 0.2–0.5 log on what was really a redraw of the
tail. Reading that took a manual per-trade dissection each time.

This adds a measure of the tail itself: against a fixed, run-independent list of big winners, how many did a
run catch, how much of each did it keep, and — across arms — whether an arm caught *different* winners or
*more* of them. With it, "arm X only redraws the tail" is a table row, not an afternoon.

## The reference set (fixed per universe and window)

- Source: `monster_scan` breakout mode (#2519) over the same snapshot warehouse and window as the runs, book
  volume rule (4 weeks × 2.0), 52-week forward horizon. Rows with `fwd_run_pct >= 100` are big-winner
  **episodes**. One episode per symbol per up-leg: a later breakout of the same symbol whose `week_date` falls
  inside an earlier kept episode's window is dropped.
- Episode window: `[week_date, week_date + 7 × weeks_to_max]` (breakout week to the forward peak).
- The list is per-ticker and price-derived, so it lives in the private results repo, never in this repo.
  The card reads it by path.
- It is deliberately wider than what the strategy can buy (no macro, sector, RS, cap or cash filters), so the
  catch rate is a share of the market's big winners, not of the strategy's own candidates. Absolute levels are
  low by design; the card is for comparing arms on one list.

## Per-cell metrics (aspect G on the card)

A trade **matches** an episode when the symbols are equal and the holding period `[entry_date, exit_date]`
overlaps the episode window. (Renamed tickers do not match; accepted and stated on the card.)

| metric | definition |
|---|---|
| G1 catch rate | % of episodes with at least one matching trade |
| G2 held-through rate | % of episodes where matching trades cover ≥ 50 % of the episode window's days |
| G3 kept share | median over caught episodes of `ln(1 + trade pnl %) / ln(1 + fwd_run %)`, summing matching trades' log returns |
| G4 pnl from list | share of the cell's realized pnl from trades that match an episode |
| G5 off-list winners | count of trades ≥ +100 % that match no episode (winners the scan's breakout rule does not see) |

## Across arms and seeds (the redraw test)

- **Seed baseline:** for each arm, the mean pairwise Jaccard of caught-episode sets across its seeds. This is
  how much the caught set changes from path noise alone.
- **Arm vs reference:** per seed, Jaccard of the arm's caught set with the reference arm's, plus the counts
  caught only by the arm and only by the reference. Mean over paired seeds.
- **Reading rule printed on the card:** a paired test on caught counts. Over the seeds present in both the arm
  and the reference, `d_i = caught(arm) - caught(reference)`; the arm *changes capture* when there are at least
  3 pairs and `|mean d| / (sd d / sqrt n) >= 2.0` (both configurable; with `sd d = 0`, any non-zero mean).
  Otherwise it *redraws* when its Jaccard vs the reference is no lower than the lower of the two seed baselines,
  and picks *different winners* when it is lower. Below 3 pairs the reading is undetermined. Neither is a verdict on its own — it tells the analyst where the
  end-value gap came from.

## Shape of the change

- New `profile_capture.ml(.mli)` in `trading/trading/backtest/strategy_profile/lib/`: episode loading
  (CSV → dedupe → windows), matching, per-cell G1–G5, and the cross-arm and cross-seed Jaccard. Pure functions
  over `trade list` and `episode list`.
- A separate `capture` record and section in the card. `cell_profile` already has ten fields, so capture
  does not go inside it.
- `strategy_profile_bin`: an optional `--monsters FILE` flag. Without it the card is byte-identical to today.
  With `--no-tickers`, the section prints counts and rates only.
- Tests: matching edges (touching windows, a trade spanning two episodes, the same symbol in two
  episodes), dedupe, G3 summing split trades, Jaccard with empty sets, and the without-flag card unchanged.

## Validation before anyone reads it as evidence

Run it on the six scoring-axes arms × 5 seeds already on disk (private repo,
`scoring-axes-2026-12-07/profile-card/`), with S3 as reference. Expected, from the manual dissection: every
arm reads as a redraw (G1 within seed noise; Jaccard vs S3 near the seed baseline). If the card instead calls
a real capture change on those arms, or if the seed baseline is so low (< 0.3) that nothing can be told apart,
the metric is not fit for purpose and is revised before use.

Revised 2026-12-13 after the first smoke run on the scoring arms (6,144 episodes): the card now shows caught
counts (a 1-decimal rate read 0.4 % for every arm), and the unpaired "G1 differs by more than one seed-SD" rule,
which flagged T2 on a 2.8 difference whose per-seed diffs were +7 +5 +6 -5 +1 (t about 1.4), became the
paired-seed test above.

## Out of scope

No strategy or simulator change. No new backtests. The monster list is generated once per universe and window
by the existing tool.
