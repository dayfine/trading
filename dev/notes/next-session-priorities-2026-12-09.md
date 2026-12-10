# Next-session priorities, 2026-12-09

Supersedes `next-session-priorities-2026-11-30.md`. Written 12-09 ~05:15Z. Main green at d3e67f410 (#3807).

## In flight

- **Marked-to-market % invested on the profile card** (feat-backtest agent, branch
  `feat/profile-card-marked-exposure`): the card's aspect F reads % invested at cost basis, which understates
  exposure once winners grow. Then gate loop (CI, qc-structural, qc-behavioral), merge, and re-run the
  scoring-axes card in the private repo to read marked exposure by macro state.

## Done since 11-30

- Scoring-axes wave closed (#3801, RG k2 rerun waived by the user): RC / RL13 / T4 / T2 HARM, RG INCONCLUSIVE.
  Reordering the tied top-20 cut redraws the tail; T2's lower drawdown is missing give-back, not a better shape.
- Strategy profile card: plan #3806, benchmark wiring #3807 (ConcavityCoef / beta / alpha were 0 in every run
  before it), tool #3808 (`strategy_profile_bin.exe`). Main-red trade_dividends test race fixed by #3805.
- Card on the six scoring arms × 5 seeds (private repo): every arm has the same shape (win rate ~40 %,
  avg win/loss 2.5–2.7, beta ~0.36, weekly convexity ~0, ~92 % of days below a prior peak); arms differ only in
  which few tail trades they hold. Per-trade convex, market-defensive, not market-antifragile.

## Directions read from the card

- **Ruled out:** more ranking tweaks at the tie cut; market antifragility with current tools (shorts and the
  index hedge are NO-BUILD); fixing time-under-water from inside the strategy (the passive-sleeve barbell stays
  declined unless the user reopens it).
- **A, find big winners lost before the cut: already done.** Breakout sub-reasons are logged since #2550; #3602
  found cheap-monster loss at the breakout phase is `Stage_setup` at lift ≤ 1 (breadth, not anti-selection), and
  the stop-base, $1M liquidity-floor and top-N levers were each screened closed. Do not re-propose.
- **B, let winners run: read-only screen says no-build.** Ten of the twelve distinct +100 % baseline trades
  exit on `laggard_rotation`, not the stop. After those exits the stocks' next 12 months against the S&P 500 is
  a coin flip (median +0.01 log; the +100 % winners −0.02); one name (CLS) is the only big miss. Exempting winners
  from the laggard exit would be a one-name lottery. Caveat: fixed 12-month counterfactual, one config, small n.
  Per-ticker detail in the private repo (`scoring-axes-2026-12-07/profile-card/winner-exit-screen/`).
- **C, measure big-winner capture instead of end NAV:** still open; worth building before the next experiment
  so arms that only redraw the tail are read as such cheaply.
- **D, marked exposure:** in flight (above).

## Open issues

- #3809 BucketAsymmetry sign-cancels (simulator metric and strategy_profile).
- #3803 SPY bar refresh and the date-only-PR workflow.

## Decisions waiting

None.
