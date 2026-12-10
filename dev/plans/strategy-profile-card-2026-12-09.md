# Strategy profile card: describe the strategy's shape, not only its end value

User request, 2026-12-09: evaluate how convex / antifragile the strategy is, and add a small set of
metrics that describe different aspects of it. The fat right tail is how the strategy works, not a
defect, so it should be measured directly.

## Why

Every verdict so far reads one number: the paired median change in 26y log end value, over K=5 seeds.
That number is dominated by a handful of tail trades and has a seed SD of about 0.225 log
(`project_26y_path_noise_floor`, `project_record_kseed_band`). It cannot tell apart an arm that lost
the tail, an arm that became more fragile, and an arm that trades end value for less pain. The
scoring-axes arms (#3801) were all read as HARM on that one axis.

What one baseline cell already shows (sa-E0-k0, 2000–2026): 41 % win rate, average win +25.7 % vs
average loss −8.4 %, winners held 159 days vs losers 40 — convex per trade. Daily returns are not
skewed (skew 0.04, tail ratio 1.01). Max drawdown 43 %, 91 % of days below a prior peak, longest
drawdown 1,234 days.

The simulator already computes `ConcavityCoef` (γ of a quadratic fit of strategy on benchmark returns)
and `BucketAsymmetry`, plus benchmark beta/alpha, but they read 0 in every run: the backtest runner
never passes a benchmark symbol. Step 1 wires it.

## The card: six aspects

| Aspect | Question | Metrics |
|---|---|---|
| A. Trade payoff shape | lose small, win big? | win rate; average win / average loss; skew of per-trade R (pnl over initial risk, `entry_price − entry_stop`); worst trade in R; holding days winners vs losers |
| B. Market convexity | does it gain from market extremes? | γ and bucket asymmetry on **weekly** returns vs GSPC; up / down capture; beta; return in the 2000–02, 2008, 2020 and 2022 drawdowns vs the index |
| C. Tail dependence | how much rides on a few trades? | top-1 and top-5 trade share of total pnl; end value with the top 1 / 3 / 5 trades removed (their pnl subtracted, no path replay); count of trades ≥ +100 % and ≥ +400 % |
| D. Path fragility | is the result one lucky draw? | across-seed SD of log end value; paired-by-seed SD vs a reference arm |
| E. Pain | what does holding it feel like? | max drawdown; Ulcer index; % time below prior peak; longest drawdown (days) — all already in `summary.sexp` |
| F. Deployment | is the cash working, and when? | mean % invested overall and by macro state (bullish / neutral / bearish, from `macro_trend.sexp`); log return by macro state |

Notes:
- B on weekly returns: the daily fit is dominated by noise and by the strategy's own daily
  re-marking. The in-simulator metrics stay daily; the card computes the weekly version itself.
- C removes trades arithmetically. It is an upper bound on dependence (a removed trade's cash would
  have bought something else); state it that way on the card.
- D needs K ≥ 5 seeds; a single cell shows "n/a".
- F's % invested: `equity_curve.csv` has only total value. Step 2 either reconstructs daily invested
  value from `trades.csv` (cost basis, an approximation) or step 1 also writes a cash column to the
  equity curve; pick the latter if it stays byte-neutral on trades.
  Update: the card now also shows % invested marked to market (adjusted closes per traded symbol,
  `--data-dir`), next to the at-cost row; trades without bars fall back to cost and are counted.

## Steps

1. **Wire the benchmark symbol** into the backtest runner (config field, default the index the runner
   already loads), so B's in-simulator metrics fill in on every new run. Trades and NAV must stay
   byte-identical. Code PR, full gates.
2. **Profile tool**: an OCaml exe (no Python) that reads one or more cells' `equity_curve.csv`,
   `trades.csv`, `macro_trend.sexp` and the index bars, and writes `profile.sexp` plus a one-page
   markdown card; with several seeds of one arm it adds D, and with two arms it prints them side by
   side. Code PR, full gates.
3. **Run it on the baseline (all 5 seeds)**, then retroactively on scoring-axes, score-floor and
   price-band from their committed artifacts (private `trading-results` repo). Question to answer:
   is the strategy antifragile against the market, or only convex per trade; and did any HARM arm
   have a better shape (thinner left tail, less pain) at a lower end value.

## Data rules

- Per-trade rows (C's top trades, ticker names) come from EODHD-derived prices: cards that list
  tickers stay in the private `trading-results` repo. The public repo gets only aggregate numbers.
- Never measure on sp500 (`universe-discipline.md`): the card is for top-3000 PIT runs.

## Not in scope

- No verdict rule changes. The card is descriptive. Whether any card metric joins the pre-registered
  decision rule is a later, separate decision for the user.
