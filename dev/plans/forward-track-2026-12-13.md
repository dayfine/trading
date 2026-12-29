# Forward track and the improvement lane (2026-12-13)

User decision 2026-12-13: the record config is fine to trade, and we keep improving it. This plan sets up
the two halves of that: a forward track that tests the record on data no experiment has seen, and a gated
lane for improvements.

## Why

Every backtest number so far is in-sample: the record config was chosen on data that ends 2026-06-26 (the
26-year runs' `end_date`). The profile card (#3808, #3814) also showed that most rule changes only redraw
which few big winners a run holds. More 26-year A/B runs therefore buy little. Out-of-sample evidence and a
cheap filter for new ideas buy more.

## 1. The forward track

**What is frozen.**
- The record config: `dev/weekly-picks/record-config-overrides.sexp` on the defaults at the frozen code SHA.
- That SHA, written into the track's README.
- The universe rule: PIT top-3000 for the current year.

A code change that does not change behaviour on the 26-year goldens does not restart the track. A change
that does (a promotion, §2) starts a new track; the old one keeps running as the control.

**Origin.** 2026-07-03, the first Friday after the last day any experiment has read. Nothing after that date
informed a config choice, so the whole forward window is out-of-sample from day one. That gives about
five months of history at the first run.

**The run.** Once a quarter, and on demand, a backtest at the frozen SHA and config from the origin to the
latest Friday, on freshly fetched bars:
- K = 5 seeds;
- the same runner and artifacts as the 26-year cells, plus card sections A–G against the S&P 500.

Everything price-bearing goes to the private results repo under `forward-track/<track-id>/`; only aggregates
go to this repo.

**What it is compared with.** A band built from the 26-year record (S3 config, 5 seeds), cut into the same
calendar shape:
- **Quarterly log return minus the S&P 500's**, matched by the quarter's dominant macro state. That gives
  separate bands for bullish, neutral and bearish quarters.
- **% invested (marked) by macro state** (card F).
- **Big winners caught per year** on that window's monster list (card G). Expect roughly 1 per year, since
  the record catches ~26 in 26 years.
- **Drawdown from the track's peak.**

**Reading rule** (written now, before any forward number exists):
- **In line:** every metric inside the p10–p90 band of its matched historical quarters.
- **Watch:** one metric outside the band for one quarter. Record it; no action.
- **Review:** either of these triggers a dissection (trade by trade, as in the 26-year work) before the next
  quarter. It does not trigger an automatic config change.
  - Two consecutive quarters below p10 on excess return in matched regimes.
  - Any drawdown deeper than the 26-year record's worst.

**Live/sim parity.** Each week, compare the Saturday picks list (`dev/weekly-picks/weekly.sh`, record
profile) with the forward run's candidate set for the same Friday. A drop in overlap means the live pipeline
and the simulator have drifted, which is a bug to fix, not a strategy signal.

## 2. The improvement lane

An idea reaches a 26-year K = 5 run only after:

1. **A cheap read-only screen**, with its rule written first, suggests it catches *more* big winners or
   keeps more of them. That means card G's paired test vs the record, or a pool-level proxy for it. "Different
   winners" alone is not a reason to run it.
2. **A spine check** (`.claude/rules/weinstein-faithful-core.md`) and **a ledger check** (has it, or its
   mechanism, been closed before?).

Promotion, unchanged from `dev/rules/promotion-confirmation.md`, plus two conditions:
- card G must not read `Changes_capture` downward;
- the candidate must not do worse than the record on the forward window so far. That is a one-window sanity
  check, not a test.

A promoted config starts a new forward track (§1).

## 3. Cadence

| when | what | where |
|---|---|---|
| each Saturday | weekly picks (existing slot) | local session |
| each quarter end | forward run, parity count, band comparison, card | local or cloud; results private |
| per idea | screen → (maybe) 26-year run → promotion gate | as today |

## First steps

1. Build the historical band from the existing 26-year record cells: a quarterly table by macro state, with
   p10/p50/p90 per metric. It is per-quarter returns, so it goes to the private repo with aggregates here.
2. Fetch bars through the latest Friday, build the monster list and warehouse for the forward window, and run
   the first forward cell set (origin 2026-07-03).
3. Add the parity check: the overlap count only, so it is price-free. Built as the forward run's `parity` step
   (`dev/weekly-picks/parity.sh`), not in the weekly runner: on a Saturday no backtest covers that Friday yet,
   so each forward run counts every week since the origin.

## Out of scope

No real-money execution or broker integration; live trading stays manual from the weekly picks. No change
to the record config.
