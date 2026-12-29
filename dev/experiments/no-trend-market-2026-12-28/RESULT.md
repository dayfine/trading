# No-trend market test: PASS (2026-12-29)

Plan and rule: `dev/plans/no-trend-market-test-2026-12-28.md`, fixed before any test market existed. Run at `62ce2e096`, one build
for all 50 markets.

**The backtest does not earn money where none can be earned.** Over 40 fair markets of ten traded years, the mean gain with
commission added back is -5.9 %, 95 % interval -12.3 % to +1.6 %. The control works: with trends planted, the same strategy
gained in 10 of 10 markets, mean +354 %. The planted trends were made strong enough to pay, so that figure shows the
strategy can profit from trends, not how much it would.

| rule item | needed | found |
|---|---|---|
| interval of the mean gain, 40 no-trend markets | contains 0, half-width at most 0.20 | -0.123 to +0.016, half-width 0.070 |
| control mean, 10 trend markets | above the no-trend mean, interval above 0 | +3.54, interval +1.61 to +5.99 |
| median trades per no-trend market | at least 40 (amendment 2) | 86.5 (the original minimum was 100, see Disclosures) |
| no-trend markets failing the self-check | fewer than 4 | 0 of 40 |

## What it does and does not cover

- **How large a free gain could still hide.** The +1.6 % upper end bounds the net of kind and unkind errors. Two known charges against the
  strategy (below) would mask a free gain of their size. With both removed the mean is -2.6 %, interval -9.3 % to +5.3 %, so a free gain of up
  to about 5 % of starting capital over ten years cannot be excluded.
- **That bound belongs to a lightly invested account.** Closed trades held 12.5 % of starting capital on average, at cost. A more fully
  invested run could carry a proportionally larger bias, so the figure must not be quoted as a yearly bound for the real backtests.
- **Covered:** entries, stops, fills, sizing, the screener and the market filter reading future bars, or filling too kindly.
- **Not covered:** anything that lives in the real data. That includes stock lists built with hindsight, restated or wrong prices,
  splits, dividends, delistings and cash interest. The code that handles them is untested here too: raw and adjusted prices
  never differ in these markets, so a look-ahead like #3659 or #3664 could not show up. Shorting is off, as in the record.
- **The market filter was Bearish in 59 % of weeks** in the median no-trend market (range 32 to 74 %), so the strategy traded less than
  it would in a rising market. Rules that act mainly in long bull markets had less exercise here.
- It says nothing about whether the strategy makes money in real markets.

## Where the -5.9 % comes from

Written after the result was read (`decompose.sh`); it explains the number and decides nothing.

| part, share of starting capital | mean | standard error |
|---|---:|---:|
| closed trades | -8.8 % | 3.2 % |
| positions still open on the last day | +2.9 % | 1.1 % |
| **gain** | **-5.9 %** | **3.6 %** |
| charge on stop exits | 2.2 % | 0.2 % |
| charge on entries | 1.2 % | 0.5 % |
| gain with both charges removed | -2.6 % | 3.8 % |

- **Stop exits fill slightly too low.** A fair fill is the stop level, or the open when the day opens below it. The 2,689 stop exits filled
  0.31 % below that on average. The simulator fills at the first point of its intraday path past the stop (`fill_rules.ml`), so this is
  by design and errs against the strategy. The generator itself gives stop fills no gain or loss (+0.0005 %, z +0.75).
- **Entries fill slightly too high:** 0.18 % above that day's close (z +3.45), where a fair fill would equal the close on average. The same
  path rule applied to buy stops would do this; that cause was not tested. It also errs against the strategy.
- **What is left, -2.6 %, is within one standard error of zero.** That is what chance alone would give.
- **The loss per closed trade (-0.84 %, z -2.80) is not a separate finding.** It contains both charges and leaves out the positions still
  held at the end, which add back 2.9 points.

## Luck alone

Ten-year gains of the 40 no-trend markets, where the strategy has no edge by construction: worst -34 %, median -11 %, best +77 %, standard
deviation 23 points. After commission, 7 of 40 ended above where they started. A single ten-year backtest can therefore show
+60 to +77 % from luck; two of these forty did.

## Disclosures

- **Practice runs came first**, on seeds outside the test: five no-trend markets (1000-1004, mean -9.9 %) and trend markets to set the
  control's strength. They led to amendment 2, which lowered the trade minimum from 100 to 40 and strengthened the planted trends. The
  reading rule for the gain never changed. **Under the original minimum of 100 trades this test would have been void.**
- **Drift checks:** 40 further markets (1100-1139) were generated and self-checked without a backtest. They hinted at a weekly
  autocorrelation of -0.0008 and a small gain per stop fill. Neither repeats in the 40 test markets (z -0.03 and +0.75). One of
  the 40 further markets (seed 1137) failed its self-check, on volume against the sign of the return (z -3.53). It is outside the
  test, and one failure in 40 is within the 'fewer than 4' the test itself allows.
- `report.sh` was committed (`4ef289fd5`) before the run; `decompose.sh` after it, and extended after the first review.
- No ledger row: the test compares no strategy variants.

## Next

1. Quote backtests as before, with the limits above. Data faults stay the main open risk.
2. Later and separately, as planned: plant big winners and count which rule drops the ones the strategy misses.

## Files

- `results/table.csv`, `read.txt` (the reading), `report.txt`, `decompose.txt`: the three outputs reproduce from the committed files.
- `results/cells.txt`: the commit, exit code and wall time of every cell. `peak-memory.txt` and `run-log.txt`: the run.
- `results/art/`: per market the trades, fills, end values (`actual.sexp`), self-check and weekly market state.
- `results/drift-check/`: self-checks of the 40 further markets, seeds 1100-1139.
- Not committed: the per-cell runner logs, the daily equity curves and the practice runs' artifacts.
