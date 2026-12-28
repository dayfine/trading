# Strategy profile card

Window 2000-01-03 .. 2026-06-25; 10 cell(s); arm columns are medians across seeds.

| metric | REF | MI40 |
|---|---:|---:|
| log end value (ln end/start) | +2.112 | +1.994 |
| end / start | 8.26 | 7.34 |

## A. Trade payoff shape

| metric | REF | MI40 |
|---|---:|---:|
| trades | 572 | 597 |
| win rate | 39.9% | 38.8% |
| avg win | 22.7% | 22.4% |
| avg loss | -8.5% | -8.5% |
| avg win / avg loss | 2.68 | 2.63 |
| skew of R | 5.36 | 5.64 |
| worst trade (R) | -9.86 | -9.86 |
| mean days held, winners | 159 | 158 |
| mean days held, losers | 38 | 38 |
| trades without risk (skipped from R) | 0 | 0 |

## B. Market convexity (weekly, vs index)

| metric | REF | MI40 |
|---|---:|---:|
| paired weeks | 1381 | 1381 |
| gamma (quadratic coef, pct units) | -0.0017 | -0.0035 |
| bucket asymmetry (Q1+Q5)/(Q2..Q4) | 0.00 | -0.04 |
| up capture | 0.53 | 0.53 |
| down capture | 0.41 | 0.42 |
| beta | 0.36 | 0.37 |
| 2000-02 dot-com: strategy | 3.9% | -10.2% |
| 2000-02 dot-com: index | -49.1% | -49.1% |
| 2007-09 GFC: strategy | -7.2% | -7.1% |
| 2007-09 GFC: index | -56.8% | -56.8% |
| 2020 COVID: strategy | -12.8% | -12.8% |
| 2020 COVID: index | -33.9% | -33.9% |
| 2022 bear: strategy | -21.5% | -21.7% |
| 2022 bear: index | -25.4% | -25.4% |

## C. Tail dependence

| metric | REF | MI40 |
|---|---:|---:|
| top-1 trade share of pnl | 29.9% | 31.4% |
| top-5 trade share of pnl | 95.9% | 103.6% |
| ln(end without top 1 / end), upper bound | -0.227 | -0.231 |
| ln(end without top 3 / end), upper bound | -0.708 | -0.629 |
| ln(end without top 5 / end), upper bound | -0.976 | -1.292 |
| trades >= +100% | 8 | 8 |
| trades >= +400% | 0 | 0 |

Removal is arithmetic (no path replay): an upper bound on dependence.

## D. Path fragility (across seeds)

| arm | cells | SD ln(end/start) | reference | pairs | mean log diff | SD log diff |
|---|---:|---:|---|---:|---:|---:|
| REF | 5 | 0.29 | - | 0 | n/a | n/a |
| MI40 | 5 | 0.30 | REF | 5 | -0.091 | 0.06 |

## E. Pain (from summary.sexp)

| metric | REF | MI40 |
|---|---:|---:|
| max drawdown | 32.1% | 31.2% |
| Ulcer index | 12.00 | 12.29 |
| time below prior peak | 91.7% | 91.9% |
| longest drawdown (days) | 1084 | 1096 |

## F. Deployment by macro state

| metric | REF | MI40 |
|---|---:|---:|
| % invested (at cost) | 44.5% | 45.3% |
| % invested (marked) | 52.8% | 53.8% |
| trades marked at cost (no bars) | 0 | 0 |
| Bullish: weeks | 963 | 976 |
| Bullish: chained log return | +1.924 | +1.859 |
| Bullish: % invested (at cost) | 52.9% | 52.1% |
| Bullish: % invested (marked) | 63.5% | 62.7% |
| Neutral: weeks | 175 | 188 |
| Neutral: chained log return | +0.117 | -0.030 |
| Neutral: % invested (at cost) | 37.0% | 39.1% |
| Neutral: % invested (marked) | 42.1% | 44.6% |
| Bearish: weeks | 243 | 217 |
| Bearish: chained log return | +0.105 | +0.123 |
| Bearish: % invested (at cost) | 15.6% | 18.6% |
| Bearish: % invested (marked) | 18.2% | 21.6% |

## G. Big-winner capture

| metric | REF | MI40 |
|---|---:|---:|
| episodes caught | 27 | 27 |
| G1 catch rate (%) | 0.44 | 0.44 |
| G2 held-through rate | 0.2% | 0.2% |
| G3 kept share of the run (log, median) | 0.39 | 0.34 |
| G4 pnl from list trades | 123.5% | 124.8% |
| G5 off-list winners | 2 | 2 |

| arm | seeds | mean caught | caught seed SD | G1 % | seed Jaccard | reference | pairs | mean caught diff | paired t | Jaccard vs ref | only arm | only ref | reading |
|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---|
| REF | 5 | 26.0 | 2.5 | 0.42 | 0.58 | - | - | n/a | n/a | n/a | n/a | n/a | - |
| MI40 | 5 | 26.2 | 2.5 | 0.43 | 0.61 | REF | 5 | +0.2 | 1.00 | 0.96 | 0.60 | 0.40 | Redraw |

Reference set: 6144 episodes (breakout rows with forward run >= 100%, one per symbol per up-leg). A trade matches an episode when the symbol is equal and its holding period overlaps [breakout, peak]; renamed tickers do not match. The set ignores the strategy's filters, so levels are low by design: compare arms on one list.

G2: matching trades cover >= 50% of the window's days. G3: summed ln(1 + trade %) of matching trades over ln(1 + run %). G5: trades >= +100% matching no episode.

Reading (not a verdict), over seeds in both arm and reference with d = caught(arm) - caught(reference): Changes_capture when there are >= 3 pairs and |mean d| / (SD d / sqrt pairs) >= 2.0 (SD 0: any non-zero mean); otherwise Redraw when Jaccard vs reference is no lower than the lower seed Jaccard, else Different_winners. Undetermined below 3 pairs.
