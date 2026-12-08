# Next-session priorities — 2026-12-08

Supersedes `next-session-priorities-2026-12-07.md`.

## State

- Merged since 12-07: #3794 (`Entry_stop_check.check_fn` alias, refactor), #3795 (`index_config` moved to the defaults
  module, refactor), #3791 (dividend plausibility cap `dividend_max_price_fraction`, default 0.5, with wiring tests).
- 12-07 decisions (user): #3791 split into refactor PRs (done), P4 stays cancelled, `results/gate-before-cap-k*` branches
  deleted, W20 CLOSE.

## Scoring-axes wave — all cells in, verdict being written

- AKR reruns (cloud, launched 12-08 02:11Z with `SRC_ALLOW` for #3794/#3795) done: branches `results/scoring-axes-akr-k3`
  (47fff3c7) and `-k4` (c4022124); private trading-results a0f62f9 / 929a4de. Both tripwires MATCH.
- **AKRCHECK FAILs on all three reruns, cause traced:** only criterion 2 (AKR trip `dividends_received` >= $100) fails.
  That column comes from `Trade_dividends.received`, which sums raw amounts without the #3791 cap (issue #3799). The
  sim's cash is right: `DividendIncomeTotal` 57k / 36k / 39k vs 10.4M in the original T2-k3; no equity jump at 2005-06-28.
- sa-T2-k3 rerun V6 vs S3 = DIFFER (ELME/ELMES twin, arm only); k4 reruns agree.
- Dispatcher's deltas vs S3 (log NAV, k0..k4), not the formal read:

| arm | k0 | k1 | k2 | k3 | k4 |
|---|---|---|---|---|---|
| RC | −0.62 | −0.47 | −0.34 | +0.01 | −0.03 |
| RG | −0.25 | +0.01 | −0.30 | −0.21 | +0.01 |
| RL13 | −0.65 | −0.61 | −0.23 | −0.45 | −0.01 |
| T4 | −0.23 | −0.58 | −0.23 | +0.20 | −0.43 (rerun) |
| T2 | −0.23 | −0.29 | −0.08 | +0.29 (rerun) | −0.50 (rerun) |

- Review packs T4 / T2 rendered (`~/Projects/wt/trading-1-sa-results/.sweep-output/scoring-axes-akr/review-*`); S3 / RC /
  RG / RL13 under `.sweep-output/scoring-axes/`.
- `results-analyst` dispatched on the whole wave 12-08 ~02:15 PT.

## Next

1. Analyst draft → spot-check numbers → results PR from `results/scoring-axes` (worktree `trading-1-sa-results`, commits
   1c6a6e1e1 + fd28e4e23 on main) with a `Verifies` line → qc-results → merge → ledger rows, memory.
2. #3799: cap the per-trip `dividends_received` column (small fix, unit + wiring test).
3. Remove worktree `trading-1-sa-results` once the results PR merges.

## Queued

- SPY bars stale (last 2026-09-28): refresh.
- #3775 BASFY bar repair + registry row; #3774, #3753, #3736.
- #3776 nits (§4.3 percentile method, NLC wording); `fix` opam bump.
- QC follow-ups: #3785, #3784, #3786, #3787 (see the 12-07 note).
- #3791 follow-ups: note in #3239 that the cap skips some real liquidation payouts (255 rows between 0.5 and 0.75 of
  price); add `skipped_implausible` as a run metric (QC suggestion); tier-4 goldens-broad check for the 369 symbols with a
  skipped row.
- CLAUDE.md on-demand table: add `TRADES-PRIVATE.md` and `experiment_privatize.sh`.
