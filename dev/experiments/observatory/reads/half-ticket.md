# half-ticket at e2778c7cf: no flag; ends 32 % lower, draws down 7.8 points less, about like S with a quarter of the account in T-bills

## Summary

- **Reading under the rules: "lower end value, not flagged by the lane rule".** D, the log ratio of end values, is -0.38 at the median seed (-0.38, -0.52, -0.31, -0.25, -0.48). The arm is closed as a route to more return.
- **Cost.** End wealth is 22 to 41 % lower, or 1.0 to 2.1 points a year. All five seeds lose.
- **Gain.** Max drawdown is 5.6 to 12.3 points shallower, 7.8 at the median. All five seeds gain, and the gain does not come from one episode.
- **Why.** Half-ticket has about 28 % less money in stocks, and that is enough to explain the loss. The freed cash bought 221 to 252 more trades per seed. They made money, and gave back 35 to 54 % of what the smaller positions lost.
- **The comparison that decides it.** Keep about 72 % of the account in S and the rest in T-bills, and the result is about the same. At equal average exposure half-ticket ends 0.07 higher in log terms at the median, with a drawdown 0.3 points deeper. The sign of both changes from seed to seed. This run cannot tell the two apart.
- **Against SPY with dividends.** S ends above it in four of five seeds. Half-ticket ends below it in all five.
- **A data fault, disclosed.** Half-ticket's seed k3 took a false loss from a known bad price bar in BASFY (#3775). It costs that seed 0.03 of its D. No reading changes.
- **What follows.** Half size does lower the risk, but no better than holding part of the account out of S. Nothing here points to a new experiment.

**Arm.** Risk per trade 1 % -> 0.5 % (`risk_per_trade_pct` 0.005) and the long position ceiling 14 % -> 7 % (`max_position_pct_long` 0.07), together. Everything else is the lane's baseline S: top-3000 point-in-time v12, 2000-01-01 to 2026-06-26, long only, dividends credited, the 3-month T-bill rate less 10 bp paid on cash. Five tie seeds, k0 to k4. Each is paired with the same seed of S on the same build.

**Pre-registration.** Issue #3906, comments 8133860543 and 8133932631. Both were posted about three and a half hours before the lane started, and neither has been edited since. The flag rule is in `dev/experiments/observatory/README.md`.

**Who read it.** The results-analyst, from the artifacts below. The README asks for a reading only when a row carries a flag, and this row carries none. It is read because the second comment asks for D with its per-seed values in exactly this case, and because a decision depends on it.

**Files.**

- Public, commit `e9a1acee5` (branch `observatory/lane-results`), under `dev/experiments/observatory/`: `surface.tsv`, `drift.tsv`, `events.tsv`, `lane-logs/e2778c7cf-half-ticket.log`, `runs/e2778c7cf/{S,half-ticket}/`.
- Private, `trading-results` commit `6f400c8`, same folder: `reads/half-ticket@e2778c7cf/`, `drift/e2778c7cf-vs-d7697dec5/`, `runs/e2778c7cf/{S,half-ticket}/` and `runs/d7697dec5/S/` (trades, equity curves, open positions, splits, validator reports).
- Scripts: `half-ticket-scripts/` beside this file. `run.sh` rebuilds every derived number below from those files in under two minutes and writes `derived.txt`. "derived: X" below means the section of that file whose title starts with X. `inputs.md5` lists the md5 of the 81 private lane files and of the SPY bars, and one md5 over the other bar files it reads.

D is ln(half-ticket end value / S end value). Seeds are always listed k0 to k4. "Points" are percentage points. "The split" is S on part of the account with the rest in T-bills.

## 1. Validity, checked before the read

| check | result | source |
|---|---|---|
| Pairing gate V6 | `agree`, exit 0, on 5 of 5 pairs | `runs/e2778c7cf/half-ticket/*.v6diff-*.log`; lane log, `V6 OK` |
| Same build | all ten runs at e2778c7cf, all run fresh | `*-params.sexp`; lane log |
| Same settings | the two size lines are the only difference between the arms; 9,185 symbols in all ten | `*-params.sexp` |
| Same macro verdicts | one identical file in all ten runs | `*-macro_trend.sexp` |
| Same days | one calendar of 6,895 days in all ten | private `equity_curve.csv` |
| The arm is live | trades differ from S on 5 of 5 seeds; the same trade enters at 0.50 of S's weight | lane log, `LIVE`; derived: "entry weight of the same trade" |
| Baseline | S changed since the previous build; the pair is not affected (section 6) | `events.tsv` |
| Account rebuild used in section 4 | reproduces each max drawdown to three decimals, interest within 0.1 %, dividends within 0.8 %; log contributions add up to ln(1+R) | derived: "reconstruction check" |
| Validator | V1-V6, V8, V11, V12, V15, V17, V19 and V20 pass in all ten; the others fire in both arms (section 9) | `*.validator.log` |
| Bad prices | one: half-ticket k3 holds BASFY over the bad bar of 2017-10-06 (section 2.1). No other one-bar error in the 1,073 distinct trades, and no two names held at once are the same company | derived: "one-bar price errors", "two names held at once" |

## 2. The rules, in order

### 2.1 The lane flag

HARM needs three things: a median D of -0.20 or less, at least four seeds in which 60 % of the years are negative, and a median largest step share under 0.5.

| seed | D | end wealth against S | CAGR, S -> half | negative years | largest step share |
|---|---|---|---|---|---|
| k0 | -0.3819 | -31.7 % | 9.05 -> 7.49 | 18 of 27 | 0.160 |
| k1 | -0.5195 | -40.5 % | 8.91 -> 6.80 | 16 of 27 | 0.116 |
| k2 | -0.3083 | -26.5 % | 8.32 -> 7.07 | 18 of 27 | 0.155 |
| k3 | -0.2485 | -22.0 % | 7.06 -> 6.06 | 16 of 27 | 0.260 |
| k4 | -0.4756 | -37.8 % | 8.92 -> 6.98 | 18 of 27 | 0.092 |
| median | **-0.3819** | **-31.7 %** | 8.91 -> 6.98 | 3 seeds, 4 needed | 0.155 |

**The flag, as written: none.** The median and the step share meet HARM. The year count does not. k1 and k3 have 16 negative years of 27, or 59 %. One more negative year in either seed would have raised the flag. So "none" is a near miss. It does not mean that nothing was lost.

**One seed carries a known data fault.** On 2017-10-06 the bar store shows BASFY at a quarter of its price for one day (#3775, still open). Half-ticket k3 held it and was stopped out at -74.0 %. No other run bought it. S k3 had the ticket too, but could not pay for it. The false loss is -0.0275 of k3's D. Without it:

- k3 would be at about -0.22. The median D, the missing flag and the clause in 2.2 stay as they are.
- k3's 2017 would still be negative, so its count stays at 16 of 27.
- half-ticket's seed SD (2.4) would be about 0.12 instead of 0.13.

This leaves out what the run would have bought with the money.

### 2.2 A loss without a flag

The second comment fixed this case before launch:

> If D is at or below -0.20 with no HARM flag, the reading is "lower end value, not flagged by the lane rule": the arm is still closed as a route to more return, and D is reported with its per-seed values.

The median is -0.38 and every seed is below -0.20. The clause applies.

### 2.3 Predictions

| prediction | range | measured | result |
|---|---|---|---|
| D, revised | -1.2 to -0.3 | -0.38 at the median; k3, at -0.25, is above the range | hit |
| flag, revised (expected, but "not part of the test of the mechanism") | HARM | none | miss |
| names held, revised | +1.5 to +3.5 | +1.97 (1.84 to 2.02) | hit |
| max drawdown, paired | -3 points or lower | -7.79 (-5.59 to -12.29) | hit in every seed |
| D, original (superseded) | -0.30 to +0.05, no flag | -0.38, no flag | miss on D |
| names held, original (superseded) | +3 to +5 | +1.97 | miss |

None of the three "if" clauses fires.

- Names held is not under +1.5. The book is short of cash, not only of candidates. But the count rose by 38 %, not twofold.
- The drawdown fell by more than 3 points, so the setting keeps a case as a lower-risk option.
- D is not above -0.30, so SC's result carries over by the letter of the rule. Section 7 has a caveat.

### 2.4 Seed spread

| | median ln(1+R) | sample SD (n - 1) | SD / median |
|---|---|---|---|
| S | 2.2610 | 0.2030 | 0.0898 |
| half-ticket | 1.7877 | 0.1298 | 0.0726 |

The rule asks for this to be described, not judged. The SD falls to 0.64 of S's. Most of that is smaller stakes: S on 72 % of the account has an SD of 0.147 and a ratio of 0.081. The two arms' seeds rise and fall together (correlation +0.86). The seeds in which S did best lost most (correlation of D with S's ln(1+R) is -0.81). The five half-ticket runs are also more alike than the five S runs. Trades held in all five seeds make up 78 % of a run's list, against 60 % for S.

### 2.5 Where the loss falls

| part of D | k0 | k1 | k2 | k3 | k4 | median |
|---|---|---|---|---|---|---|
| Bullish weeks | -0.238 | -0.518 | -0.162 | -0.236 | -0.391 | **-0.238** |
| Neutral weeks | -0.153 | -0.068 | -0.209 | -0.181 | -0.078 | **-0.153** |
| Bearish weeks | +0.008 | +0.067 | +0.063 | +0.168 | -0.007 | **+0.063** |
| SPY up years (19) | -0.528 | -0.833 | -0.552 | -0.537 | -0.522 | **-0.537** |
| SPY down years (8) | +0.146 | +0.313 | +0.244 | +0.288 | +0.047 | **+0.244** |

The loss falls in up years and Bullish weeks. Down years give a little under half of it back. The lane sorts years by SPY's price change, without dividends. That puts 2015 among the down years.

By calendar, the whole loss was made in 2003-17: -0.61 at the median, in all five seeds. In 2000-02 half-ticket was ahead (+0.08, five of five). In 2018-26 it was ahead too (+0.09, four of five). S itself earned little in those years. These blocks were chosen after seeing the data. Dropping any single year leaves the median D between -0.26 and -0.48.

### 2.6 Drawdown

The rule uses the paired figure. It is **-7.79 points** (-7.79, -12.29, -7.03, -11.87, -5.59). The two arms' median drawdowns are 30.9 % and 20.6 %, a gap of 10.3 points. The rule does not use that one.

## 3. Verdict, and what this design can claim

**Lower end value, not flagged by the lane rule. Closed as a route to more return.** Classification: keep-as-axis. Both dials stay in config at today's defaults, and half size is not re-run as a route to more return.

**As a lower-risk setting it works, but it is not better than the plain alternative.** The drawdown fell in every seed, by more than the 3 points the rule asked for. S on part of the account gives about the same return for about the same drawdown, with fewer trades and no config change. This is a decision not to build a half-size setting on this evidence. It is not proof that half size is worse.

The eight checks of `mechanism-validation-rigor.md`:

1. **Right quantity.** The rule's paired D and paired drawdown come from full portfolio runs. For the decision, the fair comparison is S on part of the account, not S at full size. Section 4.4 measures it.
2. **Distribution.** Per-seed values throughout, and trade-level results in section 4.2.
3. **Economic scale.** 1.0 to 2.1 points a year. 22 to 41 % of end wealth.
4. **Selection.** The added trades are mostly ones S had no room for. They are compared with the shared trades inside the same book. The traced winners were picked because they were large.
5. **Surface.** This is one size point. It says nothing about sizes in between.
6. **Pairing.** By seed, and by trade on symbol and entry date.
7. **Uncertainty.** A block bootstrap over dates (2,000 draws, blocks of 126 days on average) puts D between -0.85 and +0.09 (5 to 95 %), and at or below -0.20 in 73 % of draws. The drawdown difference runs from -18.3 to -4.3 points, and is -3 or lower in 98 % of draws. So the drawdown gain is better established than the size of the cost.
8. **V6** agrees on all five pairs.

## 4. Why

### 4.1 Same trades, added trades, cash

Each holding's daily gain is divided by the previous day's account value and converted to log terms so that the parts add up to D exactly. A trade is "the same" when symbol, entry date and exit date agree in both arms.

| part of D | k0 | k1 | k2 | k3 | k4 | median |
|---|---|---|---|---|---|---|
| same trades, winners at half size | -2.351 | -2.320 | -2.278 | -2.160 | -2.347 | -2.320 |
| same trades, losers at half size | +1.329 | +1.359 | +1.344 | +1.414 | +1.369 | +1.359 |
| same trades, net | -1.022 | -0.961 | -0.934 | -0.746 | -0.977 | **-0.961** |
| added trades | +0.488 | +0.332 | +0.491 | +0.401 | +0.418 | **+0.418** |
| trades only S took | +0.046 | +0.007 | +0.011 | -0.023 | -0.020 | +0.007 |
| same name, other entry or exit date | +0.017 | +0.016 | +0.030 | +0.034 | +0.015 | +0.017 |
| interest on the extra cash | +0.074 | +0.073 | +0.079 | +0.073 | +0.076 | +0.074 |
| commission | +0.014 | +0.014 | +0.014 | +0.013 | +0.012 | +0.014 |
| **D** | **-0.382** | **-0.520** | **-0.308** | **-0.249** | **-0.476** | **-0.382** |

Half-ticket kept nearly all of S's book. 559 to 572 trades per seed are the same in both arms, and only 2 to 13 of S's trades are missing. Those shared trades entered at half the weight and earned 0.53 to 0.55 of what they earned in S. That is the loss. The added trades and the interest on idle cash make up part of it.

### 4.2 The added trades

- **They made money.** 221 to 252 per seed, worth +0.33 to +0.49. Without the false BASFY loss k3's +0.40 would be about +0.43.
- **A few winners made it.** Without the ten best, about 4 % of them, the added trades are worth between -0.12 and +0.00. S is no different. Without its own best 4 % (23 or 24 trades) its positions are worth between -0.46 and +0.01.
- **They look a little poorer than the shared trades, and the difference is not established.** Over distinct trades across seeds, the 481 added ones average +2.95 % (5 to 95 % band +0.7 to +5.6) and win 38.3 % of the time. The 835 shared ones average +4.27 % (+1.8 to +7.0) and win 40.4 %. Without BASFY the added average is about +3.1 %.
- **S was full when they came.** On the day before an added entry S was 89 % invested at the median, and 70 % or more in 86 % of cases. Before a shared entry it was 62 % invested at the median, and 70 % or more in 36 % of cases.
- **S also ran out of cash at the fill.** It had 31 to 46 buys per seed refused for lack of cash. Half-ticket had 2 to 5. Half-ticket bought 29 to 46 of the ones S could not pay for. Together those were worth only -0.03 to +0.02 per seed, so the added profit came from the other added trades. (The log gives no date, so they are matched on symbol and fill price.)
- **In thin years nothing was added.** In 2000-02, 2009, 2012, 2016 and 2023 the five seeds together added three trades. Half-ticket then simply held half as much.

### 4.3 Exposure

Average share of the account invested, median of five seeds:

| macro state | days | S | half-ticket | ratio |
|---|---|---|---|---|
| Bullish | 4,385 | 62 % | 45 % | 0.73 |
| Neutral | 1,384 | 54 % | 37 % | 0.69 |
| Bearish | 1,126 | 21 % | 16 % | 0.72 |
| all | 6,895 | 54 % | 39 % | 0.72 |

Halving both limits cut exposure by about 28 %, not by half, because the freed cash bought more names. Names held rose from about 5.2 to 7.2. The yearly ratio runs from 0.50 in 2000-02, 2009 and 2023 to 0.97 in 2018.

What that does to D, medians:

| | all | Bullish | Neutral | Bearish |
|---|---|---|---|---|
| less money invested, at S's return on it | -0.577 | -0.457 | -0.191 | +0.051 |
| what the invested money earned, against S's | +0.117 | +0.093 | +0.039 | +0.012 |

Per seed the first line is -0.652, -0.582, -0.423, -0.577, -0.485, and the second +0.271, +0.064, +0.117, +0.330, +0.010. Taking the two steps in the other order gives -0.647 and +0.220. Either way, less money invested explains all of the loss and more. The wider book gives a little back.

By market regime and period. UP is SPY above a rising 30-week average, DOWN is below a falling one, MIXED is the rest, each applied to the following week. Cells are medians over seeds, so rows do not add up exactly. Invested is S / half-ticket. Return is ln, S / half-ticket / SPY with dividends.

| period | UP days | invested % | return | MIXED days | invested % | return | DOWN days | invested % | return |
|---|---|---|---|---|---|---|---|---|---|
| 2000-02 | 166 | 24 / 12 | +0.014 / +0.025 / -0.287 | 151 | 29 / 14 | +0.044 / +0.032 / +0.106 | 465 | 28 / 14 | -0.101 / -0.022 / -0.290 |
| 2003-07 | 987 | 66 / 45 | +0.513 / +0.428 / +0.362 | 221 | 58 / 42 | -0.046 / -0.019 / +0.061 | 95 | 29 / 21 | +0.045 / +0.038 / +0.171 |
| 2008-09 | 149 | 16 / 8 | +0.039 / +0.020 / +0.196 | 51 | 7 / 5 | -0.001 / -0.015 / -0.017 | 321 | 13 / 12 | -0.021 / -0.051 / -0.403 |
| 2010-13 | 794 | 75 / 54 | +0.684 / +0.449 / +0.347 | 136 | 71 / 57 | +0.088 / +0.011 / -0.030 | 111 | 72 / 64 | +0.110 / +0.111 / +0.271 |
| 2014-17 | 886 | 70 / 49 | +0.460 / +0.301 / +0.313 | 70 | 36 / 24 | +0.005 / -0.001 / -0.013 | 84 | 25 / 18 | +0.053 / +0.047 / +0.148 |
| 2018-19 | 390 | 63 / 52 | +0.023 / +0.005 / +0.044 | 85 | 43 / 27 | -0.011 / +0.020 / +0.112 | 45 | 5 / 3 | -0.004 / -0.006 / +0.069 |
| 2020-21 | 441 | 66 / 49 | +0.450 / +0.264 / +0.310 | 30 | 53 / 38 | -0.111 / -0.076 / -0.174 | 50 | 57 / 34 | +0.091 / +0.071 / +0.285 |
| 2022-23 | 225 | 35 / 18 | -0.062 / -0.025 / +0.015 | 130 | 30 / 21 | -0.039 / -0.011 / -0.082 | 165 | 10 / 8 | -0.035 / -0.009 / +0.099 |
| 2024-26 | 571 | 74 / 56 | +0.058 / +0.163 / +0.428 | 46 | 45 / 40 | +0.040 / -0.005 / -0.125 | 30 | 21 / 14 | +0.021 / +0.030 / +0.162 |
| **2000-26** | 4,609 | **64 / 46** | +2.090 / +1.640 / +1.728 | 920 | **45 / 32** | -0.076 / -0.041 / -0.162 | 1,366 | **27 / 18** | +0.113 / +0.208 / +0.511 |

Half-ticket loses 0.40 on UP days at the median and gains 0.07 on DOWN days. The UP-day loss comes from 2003-07, 2010-13, 2014-17 and 2020-21 (-0.10, -0.20, -0.17, -0.10). In the other periods UP days were close to even, except in 2024-26, where half-ticket was ahead by 0.13.

Account value over SPY with dividends at each year end, both starting at 1, median seed:

| year | S | half | year | S | half | year | S | half |
|---|---|---|---|---|---|---|---|---|
| 2000 | 1.23 | 1.20 | 2009 | 1.75 | 1.67 | 2018 | 2.36 | 1.54 |
| 2001 | 1.30 | 1.34 | 2010 | 2.28 | 1.85 | 2019 | 1.99 | 1.26 |
| 2002 | 1.52 | 1.65 | 2011 | 2.18 | 1.88 | 2020 | 2.32 | 1.30 |
| 2003 | 1.42 | 1.44 | 2012 | 2.07 | 1.72 | 2021 | 1.92 | 1.08 |
| 2004 | 1.37 | 1.36 | 2013 | 2.19 | 1.63 | 2022 | 1.93 | 1.18 |
| 2005 | 1.27 | 1.33 | 2014 | 2.41 | 1.61 | 2023 | 1.65 | 1.00 |
| 2006 | 1.27 | 1.33 | 2015 | 2.61 | 1.69 | 2024 | 1.75 | 0.99 |
| 2007 | 1.37 | 1.39 | 2016 | 2.53 | 1.56 | 2025 | 1.34 | 0.81 |
| 2008 | 2.12 | 2.06 | 2017 | 2.50 | 1.52 | 2026 | 1.20 | 0.75 |

Half-ticket's lead over SPY peaked in 2008, S's in 2015. Both have shrunk since.

### 4.4 Is it just S with less money in it?

**In what it holds, no. In what it delivers, yes, as far as this run can tell.**

The alternative is the split: a fixed share w of the account in S, the rest in T-bills.

Assumptions:

- The split's daily return is w times S's daily return plus (1 - w) times the cash rate. It is rebalanced every day, free of cost and tax.
- Cash earns the 3-month T-bill rate less 10 bp, never below zero. That is what the simulator pays on cash in both arms. It came to 1.87 % a year over the window.
- S's percentage returns are assumed to be the same on a smaller account.
- w is fitted per seed after the fact. Nobody could have known it in advance.
- At the exposure-matched w, the split and half-ticket hold the same average cash, about 61 % of the account. So the level of the rate nearly cancels out.

End value is ln(1+R). Drawdown is in %.

| seed | S: end, drawdown | half-ticket: end, drawdown | split at equal exposure: w, end, drawdown | split at equal drawdown: w, end |
|---|---|---|---|---|
| k0 | 2.295, 39.0 | 1.913, 31.2 | 0.720, 1.847, 28.3 | 0.792, 1.967 |
| k1 | 2.261, 34.0 | 1.741, 21.7 | 0.716, 1.814, 24.2 | 0.646, 1.699 |
| k2 | 2.117, 27.4 | 1.808, 20.4 | 0.721, 1.713, 20.0 | 0.734, 1.733 |
| k3 | 1.807, 30.9 | 1.558, 19.0 | 0.706, 1.475, 21.3 | 0.639, 1.394 |
| k4 | 2.263, 26.2 | 1.788, 20.6 | 0.716, 1.812, 19.3 | 0.767, 1.897 |

Half-ticket minus the split:

| matched on | end value, log | median | max drawdown, points | median |
|---|---|---|---|---|
| exposure | +0.066, -0.073, +0.095, +0.084, -0.024 | **+0.066** | +2.9, -2.5, +0.3, -2.3, +1.3 | **+0.3** |
| max drawdown | -0.054, +0.042, +0.075, +0.165, -0.109 | **+0.042** | 0 by construction | 0 |

- **Same price per point.** Half-ticket gives up 0.18 points of yearly return for each point of drawdown removed, at the median (0.08 to 0.35). The split gives up 0.19 (0.14 to 0.27).
- **No better per unit of risk.** Median Sharpe is 0.509 for half-ticket and 0.525 for S. The paired difference is +0.002, up in three seeds and down in two. The simulator measures Sharpe over the cash rate, so any split has S's Sharpe.
- **Not the same book.** About 70 % of half-ticket's invested money is in names S also held that day. That part is about half of S's book. The other 30 %, about 11 % of the account, is in names S did not hold.
- **Why it comes out the same anyway.** Those extra names lifted half-ticket 0.35 above a book that is simply half of S. Putting the same extra exposure into more of S would have added 0.37.

How far to trust "about the same":

- The bootstrap band for the end-value gap at equal exposure is -0.22 to +0.32. Half-ticket has the lower drawdown in 56 % of draws. An edge of less than about 0.3 cannot be seen with this run.
- Across all 25 pairings of a half-ticket seed with an S seed, half-ticket ends ahead in 12. The median gap is -0.005.
- Dropping any one year leaves the median gap between -0.01 and +0.12. Dropping any one seed leaves it between +0.02 and +0.08.
- Which one was better depended on the period. Half-ticket trailed the split in 2003-17 (-0.14, five of five seeds, or four without the false BASFY loss) and led it in 2018-26 (+0.10, five of five). These blocks were chosen after seeing the data.
- With cash at 35 bp below the bill rate the gaps are +0.08 and +0.06. With no interest on the split's cash the exposure-matched gap is +0.20, but that is not like for like, because the cash inside S and half-ticket still earns.
- Rebalancing once a year gives +0.06, with half-ticket's drawdown 0.4 points shallower. Never rebalancing gives -0.12 and 6.1 points, because the split then drifts towards S.
- With one fixed w for every seed the end-value gap is +0.091 at 0.70, +0.065 at 0.72, +0.015 at 0.75 and -0.067 at 0.80. The two are closest at 0.75. There half-ticket's drawdown is 0.4 points shallower.
- Without the false BASFY loss k3's two gaps would be about +0.11 and +0.19 instead of +0.084 and +0.165. Both medians stay the same.

Where they do differ, half-ticket against the exposure-matched split:

| measure | half-ticket | split | better |
|---|---|---|---|
| worst calendar year (2022 in every run) | -9.2 to -11.6 % | -12.4 to -13.8 % | half-ticket, 5 of 5 |
| losing years of 27 | 6 | 7 to 9 | half-ticket, 5 of 5 |
| worst loss from one name in a day, % of account | -3.4 to -6.0 | -3.9 to -7.3 | half-ticket, 5 of 5 |
| times one name cost over 2 % of the account in a day | 6 to 10 | 8 to 17 | half-ticket, 5 of 5 |
| worst day | -6.1 to -6.7 % | -4.2 to -7.3 % | split, 4 of 5 |
| average of the worst 5 % of days | -1.59 to -1.69 % | -1.47 to -1.55 % | split, 5 of 5 |
| closed trades | 796 to 821 | 563 to 586 (S's own) | split, 5 of 5 |

### 4.5 Where the drawdown gain comes from

Max drawdown, peak to trough, and the day the peak was regained:

| seed | S | half-ticket |
|---|---|---|
| k0 | 39.0 %, 2021-02-09 to 2023-09-08, not regained by 2026-06-25 | 31.2 %, 2021-02-09 to 2022-07-14, regained 2024-11-06 |
| k1 | 34.0 %, 2021-04-12 to 2023-10-25, regained 2024-09-23 | 21.7 %, 2011-07-19 to 2011-10-04, regained 2013-05-17 |
| k2 | 27.4 %, 2021-06-01 to 2023-09-08, regained 2024-07-16 | 20.4 %, 2011-07-19 to 2011-10-03, regained 2013-04-25 |
| k3 | 30.9 %, 2021-04-12 to 2023-10-25, regained 2024-08-16 | 19.0 %, 2011-07-19 to 2011-10-04, regained 2013-05-07 |
| k4 | 26.2 %, 2011-07-19 to 2011-11-25, regained 2013-05-07 | 20.6 %, 2021-03-17 to 2022-07-14, regained 2024-07-16 |

**The gain is broad.** The table below resets the peak at the start of each window and compares the deepest drawdown inside it.

| window | half-ticket minus S, points | median |
|---|---|---|
| 2000-01 to 2003-12 | -9.1, -11.2, -8.1, -7.9, -11.6 | -9.1 |
| 2004-01 to 2006-12 | -2.4, -2.9, -4.0, -1.0, -2.3 | -2.4 |
| 2007-01 to 2009-12 | -4.2, -0.4, -1.0, -4.5, -3.5 | -3.5 |
| 2010 | -8.8, -4.9, -7.4, -7.5, -4.3 | -7.4 |
| 2011-01 to 2013-06 | +0.4, -6.0, -6.6, -3.5, -5.9 | -5.9 |
| 2013-07 to 2017-12 | -2.3, -3.9, -3.9, -4.6, -2.6 | -3.9 |
| 2018-01 to 2020-10 | -8.8, -5.2, -7.7, -8.6, -8.2 | -8.2 |
| 2020-11 to 2024-10 | -7.8, -15.4, -9.2, -12.9, -4.6 | -9.2 |
| 2024-11 to 2026-06 | -8.2, -7.4, -6.2, -7.9, -6.1 | -7.4 |

Half-ticket is shallower in 44 of 45 cases. Four of S's five max drawdowns fall in the 2020-11 to 2024-10 window. Without that window the worst remaining drawdown is still 4.7 to 6.6 points shallower. S has 7 or 8 episodes of 12 % or more per seed. Half-ticket has 3 or 4.

**The weak spot is August 2011.** On the evening of 3 August half-ticket was as full as S: 86 to 96 % invested, against 74 to 94 %. Small tickets give no shelter once enough of them have filled. By the evening of 5 August stops had taken it down to 56 to 65 %, and S to 55 to 76 %. On 8 August half-ticket still lost about as much as S: -6.1 to -6.7 % against -5.8 to -7.5 %. About 1.9 points of that came from two or three names it had bought that same day (VHC, ICUI and AUY). Three of its five max drawdowns are that episode.

### 4.6 Trades traced end to end

The added winners were picked because they were the largest. They show how the mechanism works, not its average. Weights are shares of the account at entry. "Worth" is the trade's part of the run's log growth.

- **ADMA@2023-12-19** (+300.0 %, out 2024-12-23, laggard rotation). Both arms, all seeds. S held 9.9 to 10.0 %, worth +0.27 to +0.28. Half-ticket held 5.2 %, worth +0.14 to +0.15. This is the plain case of the loss: the same winner at half the size.
- **APPS@2020-06-15** (+525.6 %, out 2021-05-17, laggard rotation). Half-ticket bought it in all five seeds at 3.6 %, worth +0.16 to +0.17. S bought it only in k1 and k3, at 7.2 %, worth +0.31. In k2 and k4 S was 98 % invested the day before. Four days earlier it had put 15 % into one name, FLWS, which was stopped out at -5.3 %. In k0 S had 15 % cash and did not buy APPS. Half-ticket spread about the same money over FLWS, APPS and DECK. This one trade decides 2020. The year went against half-ticket in k1 and k3 (-0.20 and -0.16), where APPS alone is -0.14. It went for half-ticket in k2 and k4 (+0.05 and +0.06), where APPS is +0.16.
- **CRS@2024-04-22** (+130.5 %, out 2025-04-14, laggard rotation). Half-ticket only, all five seeds, 7.1 %, worth +0.08 each. The day before, half-ticket was 44 to 48 % invested and S 74 to 80 %. In those two weeks S bought APPF at 15 % and WPM at 10 %, and in k3 and k4 also AGI at 14 % on the same day as CRS. Half-ticket bought all four names at half those weights. So its AGI and CRS together cost what S's one AGI ticket did.
- **INVX@2005-10-12** (+93.3 %, out 2006-09-11, laggard rotation). Half-ticket only, all five seeds, 6.4 to 6.5 %, worth +0.05 to +0.06. Half-ticket was 39 to 47 % invested the day before, S 68 to 87 %. S had 13 to 32 % cash, and the ticket would have cost it about 13 %.
- **SMSC@2007-04-23** (-9.3 %, stopped 2007-05-01). Half-ticket only, all five seeds, 7.1 %, worth -0.007 each. It is the largest added loser that all five seeds share. S was 88.5 to 99.9 % invested and bought nothing from 2007-04-16 to 2007-04-27.
- **MSTR@2020-10-12** (+303.2 %, out 2021-05-03). k0 only, both arms, 11.1 % and 5.5 %, worth +0.26 and +0.14. On 2021-02-09 it was 43.5 % of S's account. The next day it cost S 10.2 % of the account. That is where k0's 39 % drawdown starts. In half-ticket the same two figures are 25.6 % and 6.0 %.

### 4.7 Measured and inferred

Measured: everything in the tables above.

Inferred:

- S skipped most of the added trades for lack of cash. For 184 of the 1,242 added entries (15 %) this is measured: the runner log shows that S had the ticket and could not pay at the fill. (An entry counts as added when S did not buy that name on that day. That includes 36 cases where S held the name from another date, which section 4.1 lists apart.) For the rest it is inferred. The entry code funds candidates in rank order on Friday until the cash is gone (`check_cash_and_deduct` in `entry_audit_capture.mli`), and S was 70 % or more invested before 86 % of the added entries. No audit file was kept, so the skip reason cannot be read for those names.
- Three traced cases are not explained by the cash of the day before, and none of them is in the log. S had 20 to 26 % cash before CRS, a ticket of about 14 %, and in k0 to k2 it bought neither AGI nor CRS that Monday. It had 13 to 32 % before INVX, a ticket of about 13 %. In k0 it had 15 % before APPS, a ticket of about 7 %. A likely reason is that Friday's cash had gone to higher-ranked tickets that then did not trigger. That cannot be checked here.
- The half-ticket seeds are more alike because fewer choices are settled by a lack of cash.

## 5. Against SPY with dividends

SPY with dividends returned **+697.9 %** from the last close of 1999 to 2026-06-25, or 8.2 % a year, with a max drawdown of 55.2 %. The source is the adjusted close in the local bar store, on the run's own days. Counted from the close of the first trading day of 2000 it is +705.8 %, which matches the +706 % in `dev/experiments/spy-benchmark-26y-2026-10-04/README.md`.

| seed | S | half-ticket | S against SPY, log | half-ticket against SPY, log |
|---|---|---|---|---|
| k0 | +892 % | +577 % | +0.22 | -0.16 |
| k1 | +859 % | +471 % | +0.18 | -0.34 |
| k2 | +730 % | +510 % | +0.04 | -0.27 |
| k3 | +509 % | +375 % | -0.27 | -0.52 |
| k4 | +861 % | +498 % | +0.19 | -0.29 |

S ends above SPY in four of five seeds. Half-ticket ends below it in all five. Its drawdown is far smaller, 19 to 31 % against 55 %. For scale, SPY mixed with T-bills at 30 to 40 % SPY has a drawdown of 18.5 to 24.7 % and ends at +192 to +247 %.

## 6. The baseline drift

`events.tsv` reports that S changed between the previous lane build and this one. S at e2778c7cf ends below S at d7697dec5 in every seed: -0.251, -0.270, -0.215, -0.263, -0.218, median **-0.25** (`drift.tsv`).

**What separates the builds.** Two default changes alter the run:

- #3874: the Momentum Index averages 40 weekly bars instead of 200.
- #3917: the macro reads the index's previous stage from the index's own bars. The code came with #3894.

The others do not reach this run: #3835 is off by default, #3903 only acts when `stage_config` is set and no run sets it, #3910 is a universe builder, #3864 is the weekly package update, and the rest are weekly-picks, harness, docs and experiment changes.

**What the evidence shows.**

- The macro verdict differs on 211 of 1,335 Fridays. Take the old build's verdicts, apply the 95 changes published with the #3874 experiment and the 123 published with the #3917 one, and the result equals the new build's verdict on all 1,335. So no other change moved a macro verdict.
- 523 to 549 trades per seed are in both builds. None of them exits differently.
- The loss sits in 2001-02 (-0.13 at the median) and 2023-25 (-0.18). All other years together are +0.07.
- MMYT@2023-10-26 (+154.8 %) is in all five old runs and in none of the new ones. NEM@2002-03-06 (-18.0 %), CHRS1@2002-02-27 (-13.2 %) and BKUNA@2002-05-14 (-1.9 %) are the reverse.
- Those are the places where the two experiments found their own losses.

**What is not established.** How the -0.25 divides between the two changes. No run on this universe has only one of them. Their own medians, -0.113 and -0.105, come from another universe vintage and account size.

**The pair is not affected.** Both arms were run fresh at e2778c7cf on the same inputs. V6 agrees, and all ten runs share one macro file. Every lane row is read against its own S. Rows from older builds were read against a stronger S.

## 7. How it fits what we know

**Confirms**

- `project_record_gap_is_concentration`: on trades both arms take, profit follows size. Entry weights are 0.50 of S's and the shared trades earned 0.53 to 0.55.
- `project_path_stability_seeded_noise` on arm SC: "tails pay ~half, names don't double". Same here: +38 % names.
- `project_edge_is_the_fat_tail`: a few trades make the return, in both books (section 4.2).
- `project_envelope_knobs_dead`: the 70 % exposure limit and the 30 % cash floor in the spec do not bind.

**Refines**

- `project_edge_is_the_fat_tail` also says a 7 % cap "cut return ~6x for ~5pp MaxDD". Here it is about a third of end wealth for 7.8 points.
- Ledger `2026-06-25-capacity-concentration-BROAD`: raising the ceiling from 14 to 30 % added 3 points a year for 1.8 points of drawdown. Going down costs 1.6 points a year for 7.8 points. The designs differ, so only the direction compares.
- Ledger `2026-07-06-cash-reserve-surface`: a cash reserve inside the strategy was rejected, because it changes which trades get funded. The split in section 4.4 is not that. It runs S unchanged on a smaller account.
- Ledger `2026-06-27-barbell-floor-sweep`: another way to trade return for drawdown at a flat Sharpe. Same shape as here.

**Does not fit**

- SC (ledger `2026-10-24-path-stability`) lost 0.35 in 2019-24. In those same years half-ticket loses 0.02 at the median (-0.02, -0.17, +0.02, -0.13, -0.02). The 26-year loss comes from 2003-17 instead. So the size of SC's loss is matched, but not in SC's own years. S made less in 2019-24 here than in SC's experiment (ln 0.63 against 1.03), so there was less to give up. Untested reasons: a different build, a book already running at the start of 2019, a cut to the ceiling only in SC, other tail trades.

## 8. What follows, and what this cannot say

**Options, for the maintainer to choose from**

1. **Stop here. Best supported.** Record the arm as closed for return. If a lower-risk setting is wanted, describe it as "run S on about three quarters of the account and keep the rest in T-bills". The matched share is 69 to 76 % at the median seed, depending on what is matched. It gives the same trade-off with no config change and about 230 fewer trades.
2. **Offer half size anyway, if smaller single-name bets are the aim.** That is what it has over the split: a milder worst year, a milder worst day from any one name, and fewer such days. The price is about 40 % more trades than S and slightly worse ordinary bad days.

Twice before, on 2026-06-24 and 2026-06-27, the maintainer chose full return over less drawdown. That may settle it.

**No new experiment is pointed to.** The ledger already covers ticket size (06-25, 09-14, SC, and the half-size entries of 07-03), the cash reserve (07-06) and the barbell (06-27). Telling half-ticket from the split would need an edge larger than this 26-year record can show. The one repair the evidence points to is the BASFY bar (#3775). It would not change this reading.

**What this cannot say**

- Whether another size, or halving only one of the two limits, does better.
- How it would do in another history. The five seeds share one market history and most of their trades. They are not five independent tests.
- Which of half-ticket and the split is better, beyond a band of about -0.2 to +0.3.
- What tax and rebalancing would cost the split.
- Why S skipped a particular name. No audit was kept.
- Anything about shorts, or about market impact on a larger account.

## 9. Defects and oddities

1. **No review pack** for this arm (section 10).
2. **No trade audit** in either repo. The README keeps `trade_audit.sexp` and `candidates.sexp` on the host only. This lane ran on a cloud host, and the machine this was read on has no copy. That is why the CRS, INVX and APPS traces end in an inference.
3. **BASFY bad bar (#3775, open).** On 2017-10-06 the bar is at 0.25 of the close before it. The next trading day is back up by x3.99. The 4-for-1 split is recorded for 2017-10-17. Half-ticket k3 bought it on 2017-09-08 and was stopped out at -74.0 %, the only loss over 30 % in the ten runs. The validator does not name it. No S run held it, so here the fault counts against half-ticket (section 2.1).
4. **GC is not the stock.** The bars filed under `GC` are a gold future (`dev/experiments/live-rule-universe-2026-12-27/PREREG.md`). All ten runs held it from 2020-04-06 to 2020-06-29, at +8.6 %. It is worth -0.003 of D in each seed.
5. **NLC stale exit.** Bought 2011-08-11, closed 2011-12-06 by `stale_force_exit` at +18.3 %, in all ten runs. There is no bar for the exit day. It is the one V16 hit in each `validator.log` and the `stale_held_symbols` entry in each `summary.sexp`.
6. **V7 and V13 fire in every run.** Both are invariant checks, and both counts grow with the trade list.
   - V7 flags a new-high label with fewer than 520 weekly bars behind it, for example WING@2017-08-08 with 113. It fires 24 to 29 times in S and 35 to 38 times in half-ticket.
   - V13 flags a fill outside that day's bar. It fires 3 to 5 times in S and 6 to 7 times in half-ticket, and here it is a false alarm. One hit per run is NLC. The others are six names held through a split (FLO, GGG, NEOG, OKE, PH, WTRG), because `trades.csv` gives the entry price after the split. With the split undone, each fill is inside its day's bar. The same was found for CVH in `dev/experiments/gate-before-cap-2026-11-30/RESULTS.md`.
7. **Limits that do not limit.** `max_long_exposure_pct 0.70` and `min_cash_pct 0.30` are in every `params.sexp`. S is above 70 % invested on 36 to 39 % of days, and above 95 % on 6 to 7 %.
8. **Tickets the account could not pay for.** 42, 31, 40, 35 and 46 buys in S were refused at the fill for lack of cash (runner logs). Half-ticket had 5, 5, 5, 5 and 2. This is known behaviour: a resting ticket holds no cash unless `reserve_cash_for_resting_tickets` is on (`weinstein_strategy_config.mli`). It is off by default, and the spec does not set it.
9. **45 weeks have no macro record**, for example 2000-04-21, 2001-04-13, 2001-09-14 and 2002-03-29. Those Fridays were holidays or closures. Same in both arms. This is known too (`screen_holiday_friday_weeks` in the same file).
10. **Last day.** The equity curves end on 2026-06-25. The spec's end date is 2026-06-26.
11. **Both arms end in an open drawdown.** S k1 to k4 are 22 to 24 % below their November 2024 peaks at the worst, half-ticket about 16 %. S k0 never regained its 2021 peak.
12. **Slow cells.** 9,508 to 12,106 seconds for half-ticket and 7,552 to 9,231 for S, against 7,161 to 8,058 in the README.
13. **Price basis.** For some holds, such as RGR@2010-05-20 and VTR@2011-04-28, the local bar store is on another price basis than the run's warehouse. The rebuild rescales them to the trade's own fills. This touches only the rebuild. Its largest unexplained day is 2001-11-26, 0.70 % of the account in S k3. The totals still match.

## 10. Review-pack look

None. No pack was built for this arm, so there were no images to check, and RV1 of `backtest-result-review.md` is not met. The profile card's section G was not run either.

## 11. Sources

`run.sh` below means `TR=<trading-results> REPO=<this repo> BARS=<bar store> sh half-ticket-scripts/run.sh <empty dir>`. It needs gawk. The named section is in the `derived.txt` it writes.

| headline number | source file | command |
|---|---|---|
| D -0.3819 and per seed; flag none; 3 seeds negative; step share 0.155; D by macro state and SPY year; `d_maxdd_pp` -7.79; `d_pos_held` +1.97 | `surface.tsv`, row half-ticket | `git show e9a1acee5:dev/experiments/observatory/surface.tsv \| grep half-ticket` |
| negative years 18, 16, 18, 16, 18; per-seed splits | private `reads/half-ticket@e2778c7cf/seeds.tsv` | `run.sh`, "the lane's per-seed row" |
| end wealth -22 to -41 %; CAGR; drawdowns; trades; Sharpe; SD 0.2030 and 0.1298; correlations | `runs/e2778c7cf/{S,half-ticket}/*-actual.sexp` | `run.sh`, "headline" |
| V6 agree, 5 of 5; live on 5 of 5 | lane log | `git show e9a1acee5:dev/experiments/observatory/lane-logs/e2778c7cf-half-ticket.log \| grep -E 'V6\|LIVE'` |
| split of D: -2.320, +1.359, +0.418, +0.074 | private `trades.csv`, `open_positions.csv`, `splits.csv`, `equity_curve.csv`, both arms; bar store | `run.sh`, "D split into parts" |
| added against shared trades: +2.95 % and +4.27 % | same | `run.sh`, "added trades against shared trades" |
| S 89 % invested before an added entry | same | `run.sh`, "how full S was" |
| exposure by macro state; -0.577 and +0.117 | same, and `*-macro_trend.sexp` | `run.sh`, "exposure against mix" |
| exposure and return by regime and period; year-end ratio to SPY | same, and SPY bars | `run.sh`, "exposure and return by SPY regime" |
| half-ticket against the split: +0.066 and +0.3; +0.042 | private `equity_curve.csv`; `trading/test_data/macro/tbill_3m_dtb3.csv` | `run.sh`, "S / half-ticket / constant" |
| 0.18 and 0.19 points a year per point of drawdown | same | `run.sh`, "what a point of max drawdown costs" |
| 12 of 25 pairings; fixed w; rebalancing | same | `run.sh`, "rebalancing, fixed weights" |
| bootstrap bands for D and for the gap | same | `run.sh`, "monthly regression and block bootstrap" |
| worst year, worst day, worst 5 % of days | same | `run.sh`, "worst periods" |
| one-name losses; 43.5 % in MSTR | private `trades.csv`; bar store | `run.sh`, "single-name risk" |
| 70 % of invested money in S's names | same | `run.sh`, "is it the same book" |
| max drawdown dates; 44 of 45 windows | private `equity_curve.csv` | `run.sh`, "max drawdown dates", "paired window differences" |
| 2003-17 -0.61, 2018-26 +0.09; SC's years -0.02 | same | `run.sh`, "growth by calendar block" |
| traced trades | private `trades.csv`; bar store | `run.sh`, "traced trades", "every entry each run made" |
| BASFY -74.0 % and -0.0275; GC +8.6 %; no other one-bar error in 1,073 trades | private `trades.csv`, `splits.csv`; bar store | `run.sh`, "traced trades", "one-bar price errors", "two names held at once" |
| 184 of 1,242 added entries refused in S, worth -0.03 to +0.02 | private runner logs `obs-S-k*-s0.log`, `trades.csv`, `splits.csv` | `run.sh`, "buys S had a ticket for" |
| APPS's part of 2020: -0.14 and +0.16 | private `trades.csv`; bar store | `run.sh`, "D in 2020 by name" |
| August 2011: share invested, loss on 8 August | same | `run.sh`, "8 August 2011 up close" |
| V7 and V13 counts; six names held through a split | private `*-validator.sexp.md`, `splits.csv` | `run.sh`, "validator V7 and V13 counts" |
| SPY +697.9 %, drawdown 55.2 % | bar store SPY file, md5 in `inputs.md5` | `run.sh`, "SPY with dividends" |
| drift -0.2509 and per seed | `drift.tsv`, row `drift@d7697dec5` | `git show e9a1acee5:dev/experiments/observatory/drift.tsv \| grep d7697dec5` |
| 211 Fridays, 0 mismatches | `*-macro_trend.sexp` of both builds; the k0 `macrodiff.tsv` of `momentum-index-period-2026-12-15` and `index-prior-stage-2026-12-26` | `run.sh`, "baseline drift: macro verdicts" |
| drift by period; MMYT, NEM, CHRS1, BKUNA | private `drift/e2778c7cf-vs-d7697dec5/years-kK.tsv`; `trades.csv` of both builds | `run.sh`, "baseline drift by period" |

Worked out by hand from printed values:

- 35 to 54 % given back: added trades over same trades, net.
- The logs against SPY: ln(1+R) less 2.0768.
- "About 230 fewer trades".
- The k3 figures without BASFY: each is the printed value plus 0.0275. The added-trade mean is (481 x 2.95 + 73.99) / 480. The seed SD is recomputed with k3's ln(1+R) at 1.5859.
