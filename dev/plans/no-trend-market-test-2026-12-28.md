# No-trend market test (plan and pre-registration, 2026-12-28)

User approval: 2026-12-28 ("yes and yes"). Written before any market was generated or any backtest run on one.

## Question

Does the backtest earn money where none can be earned? In a market whose prices are fair games, no rule that uses
only past data has a positive expected gain. If the strategy gains there on average, the simulator, the fill model or
the data path uses future information or fills orders too kindly, and every backtest built on it is suspect.

It cannot say whether the strategy works in real markets.

## Why not shuffle real returns

Shuffling each stock's own returns removes the order but keeps its full-sample average, so a stock that rose 100-fold
still rises 100-fold: a momentum rule would rightly profit, and the test would have no known answer. Generated prices
give every stock the same expected return by construction. `synth_v3` does not fit either: its market has persistent
bull and bear regimes, its volume is constant (the breakout rule needs volume), and its intraday range is a fixed
0.5 % around the close.

## The market

New module beside the existing ones in `trading/analysis/data/synthetic/`. Per market seed:

- **Prices.** 500 stocks and one index. Log return of a stock = beta x market + sector + own shock, each normal given
  that day's volatility, with the exact `- variance / 2` correction, so the expected gross return of every step is
  exactly 1 (drift 0). Volatility may cluster over time (GARCH, known at the open); direction never does.
  Stationary own volatility differs by stock, about 20-70 % a year; market about 16 %. Starting prices spread from
  about $8 to $150.
- **Bars.** An overnight step plus at least 78 intraday steps of the same process. Open, high, low and close are read
  off that path, so highs, lows and gaps are what a fair game produces. Prices carry four decimals.
- **Volume.** Lognormal around a per-stock level, higher on days with a large absolute move, blind to its sign.
- **Index, sectors, breadth.** The index is the market factor. Sectors are assigned at random. Advance-decline counts
  are computed from the generated stocks.
- **No** dividends, splits, delistings or list changes. The stock list is fixed at the start, so it holds no hindsight.
- 13 years on a weekday calendar: 3 years of history, then 10 traded.
- **Trend switch**, off for the test: each stock's drift follows its own slow up / flat / down regime. It is used only
  for the positive control.

Output uses the bar-store layout, so `build_snapshots` and `scenario_runner` run unmodified.

## The run

The live-rule baseline config, with three changes: the fixed list, `cash_yield` off and dividends off. Cash then earns
nothing and the expected end value of a fair simulation equals the starting value, less any trading costs charged.
40 no-trend markets (market seeds 0-39), tie-break seed = market seed; 10 trend markets (seeds 0-9) as the control.

## Rule, fixed now

`G` = mean over the 40 no-trend markets of (end value / start value - 1), with charged trading costs added back.
Interval: 95 % bootstrap over markets, 10,000 resamples.

| Result | Reading |
|---|---|
| interval entirely above 0 | **FAIL**: gains from nothing. Stop quoting backtests until the cause is found |
| interval contains 0, half-width at most 0.20 (about 2 % a year) | **PASS** |
| interval contains 0, half-width above 0.20 | run seeds 40-79 once, then read again; still wide = **INCONCLUSIVE** |
| interval entirely below 0 | no free gains, but the simulator charges more than it should: find where, report the size |

The control must have a higher mean gain than the no-trend markets, with an interval entirely above 0. If not, a PASS
says little, because the strategy could not profit from trends that were there.

Void, not a result: fewer than 40 trades in the median no-trend market (was 100, amendment 2), or too many generator self-check
failures (amendment 1, item 4).

**Generator self-checks** (before any backtest): across stocks the mean of end price / start price is within 3 standard
errors of 1; autocorrelation of daily and weekly returns is within 3 standard errors of 0; volume is uncorrelated with
the sign of the return.

**Also reported, not decisive:** the same mean per trade; the fill price against that day's open, high, low and close,
split into entries and stop exits, which locates a kind fill; the spread across markets, which shows how much of a
10-year result can be luck alone.

## Amendment 1 (2026-12-28, before any test market was generated or read)

Building the generator (#3934) showed four places where the text above would misjudge an honest engine. The reading rule for `G` is
unchanged. One development backtest had run by then, on market seed 1000 over 2013-2014, to check the plumbing. Its
result sets nothing here, and that seed is not in the test.

1. **Continuous highs and lows.** The run uses `-continuous-extremes`: each bar's high and low are drawn from the
   continuous path between the simulated steps. With 78 discrete steps the path jumps past a stop level, so a fill
   exactly at the stop gains about 0.18 % by itself (0.0016 %, not significant, with the switch). That gain would come
   from the generator, not from the simulator under test.
2. **Self-check errors allow for shared moves.** Stocks share the market's and their sector's moves, so an error that
   treats them as independent rejected 31 of 60 fair markets. The check uses an error that allows for this, plus a
   second drift check with the index's move removed.
3. **Signs are measured around the fair-game mean.** Log returns of a fair game average slightly below zero, so the raw
   sign is biased.
4. **When a self-check failure voids the test.** Five checks at 3 standard errors fail about one fair market in 75 by chance,
   or 0.5 of 40. So no market is dropped or replaced, since that would select markets, and the test is void only if
   **4 or more of the 40** (6 or more of 80) fail. A failed market is named in the result, and `G` is also given without it.
   Trend markets are expected to fail the drift or autocorrelation check. One that passes means the trend switch did
   nothing.

The generator also writes sector ETFs, foreign indices and breadth files, built from the same fair process, so the
sector and market gates have input.

## Amendment 2 (2026-12-28, before any test market was generated or read)

Fifteen practice backtests over the full window, on market seeds 1000-1004, showed two numbers above to be wrong. No practice seed
is in the test, and the reading rule for `G` is unchanged.

1. **Trade minimum: 40, was 100.** The five no-trend practice markets made 52, 61, 61, 66 and 144 trades in ten years, so
   the old line would have voided the test whatever `G` was. The strategy trades little here because the macro check
   reads Bearish in 48 to 73 % of weeks: the index has no drift, and in a fair game most stocks fall in log terms while a few rise a lot.
   The result must say so, because it limits how much trading the test covers. The test is void below a median of 40.
2. **Planted trends: 0.8 a year with a mean regime of 500 days, was 0.5 and 120 days.** The control exists to show that the
   strategy can profit from trends that are there. A 120-day regime is shorter than the 30-week average it trades on.

| drift a year, mean days | gain by practice seed, costs added back |
|---|---|
| 0.5, 120 (before) | 1000: +4 %, 1001: -21 % |
| 0.5, 500 | 1000: +95 %, 1001: -11 % |
| 0.8, 300 | 1000: -3 %, 1001: +135 % |
| **0.8, 500 (now)** | 1000: +154 %, 1001: +129 %, 1002: +1,773 %, 1003: +58 % |

The setting was chosen because it pays, which is right for a positive control and for nothing else: the size of the control's gain
is not evidence about the strategy. The weaker rows are a finding of their own. Trends of 50 % a year were not reliably caught.

The no-trend practice gains were -8, -11, +12, -26 and -17 %, mean -10 %. They are disclosed because they were seen before
the test. They set the trade minimum, not the rule.

## Order of work

1. Generator, self-checks and tests (`feat-data`), PR with full review.
2. Run kit under `dev/experiments/`: generate, self-check, build snapshots, run, collect. It runs on the Mac.
3. Run, read against the table above, results PR.
4. Later and separately: planted big winners, to measure how many the strategy catches and which rule drops the rest.
