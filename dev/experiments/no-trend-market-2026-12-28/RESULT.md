# No-trend market test: PASS (2026-12-29)

Plan and rule: `dev/plans/no-trend-market-test-2026-12-28.md`, fixed before any test market existed. Run at `62ce2e096`, one build
for all 50 markets.

**The backtest does not earn money where none can be earned.** Over 40 fair markets of ten traded years, the mean gain with
commission added back is -5.9 %, 95 % interval -12.3 % to +1.6 %. The control works: with trends planted, the same strategy
gained in 10 of 10 markets, mean +354 %.

| rule item | needed | found |
|---|---|---|
| interval of the mean gain, 40 no-trend markets | contains 0, half-width at most 0.20 | -0.123 to +0.016, half-width 0.070 |
| control mean, 10 trend markets | above the no-trend mean, interval above 0 | +3.54, interval +1.61 to +5.99 |
| median trades per no-trend market | at least 40 (amendment 2) | 86.5 (the original minimum was 100, see Disclosures) |
| no-trend markets failing the self-check | fewer than 4 | 0 of 40 |

## What it does and does not cover

- **Size of bias ruled out.** The interval's upper end is +1.6 % over ten years, about 0.16 % a year. A free gain larger than that
  in these markets would be surprising.
- **Covered:** entries, stops, fills, sizing, the screener and the market filter reading future bars, or filling too kindly.
- **Not covered:** anything that lives in the real data. That includes stock lists built with hindsight, restated or wrong prices,
  splits, dividends, delistings and cash interest. Shorting is off, as in the record.
- **The market filter was Bearish in 60 % of weeks** in the median no-trend market (range 32 to 75 %), so the strategy traded less than
  it would in a rising market. Rules that act mainly in long bull markets had less exercise here.
- It says nothing about whether the strategy makes money in real markets.

## Where the -5.9 % comes from

Written after the result was read (`decompose.sh`); it explains the number and decides nothing.

| part, share of starting capital | mean | standard error |
|---|---:|---:|
| closed trades | -8.8 % | 3.2 % |
| positions still open on the last day, and rounding | +2.9 % | 1.1 % |
| **gain** | **-5.9 %** | **3.6 %** |
| of which stop exits filled below a fair fill | -2.2 % | 0.2 % |
| gain with stop exits filled fairly | -3.8 % | 3.7 % |

- **Stop exits are charged slightly too much.** A fair fill is the stop level, or the open when the day opens below it. The 2,689 stop
  exits filled 0.31 % below that on average. The simulator fills at the first point of its intraday path past the stop
  (`fill_rules.ml`), so this is by design and errs against the strategy. The generator itself gives stop fills no gain or loss
  (+0.0005 %, z +0.75).
- **The rest, -3.8 %, is about one standard error from zero.** That is what chance alone would give.
- **The loss per closed trade (-0.84 %, z -2.80) is not a second finding.** It leaves out positions still held at the end, which are
  mostly winners: they add back 2.9 points.

## Luck alone

Ten-year gains of the 40 no-trend markets, where the strategy has no edge by construction: worst -34 %, median -11 %, best +77 %, standard
deviation 23 points. After commission, 7 of 40 ended above where they started. A single ten-year backtest can therefore show
+60 to +77 % from luck; two of these forty did.

## Disclosures

- **Practice runs came first**, on seeds outside the test: five no-trend markets (1000-1004, mean -9.9 %) and trend markets to set the
  control's strength. They led to amendment 2, which lowered the trade minimum from 100 to 40 and strengthened the planted trends. The
  reading rule for the gain never changed. **Under the original minimum of 100 trades this test would have been void.**
- **Drift checks:** 40 further markets (1100-1139) were generated and self-checked without a backtest. They hinted at a weekly
  autocorrelation of -0.0008 and a small gain per stop fill. Neither repeats in the 40 test markets (z -0.03 and +0.75).
- `report.sh` was committed (`4ef289fd5`) before the run; `decompose.sh` after it.
- No ledger row: the test compares no strategy variants.

## Next

1. Quote backtests as before, with the limits above. Data faults stay the main open risk.
2. Later and separately, as planned: plant big winners and count which rule drops the ones the strategy misses.

## Files

`results/table.csv`, `read.txt` (the reading), `report.txt`, `decompose.txt`, `run.log`, and per market in `results/art/`: trades,
fills, self-check and weekly market state. All three outputs reproduce from the committed files.
