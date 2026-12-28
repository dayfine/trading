# Strategy profile card

Window 2000-01-03 .. 2026-06-25; 10 cell(s); arm columns are medians across seeds.

| metric | REF | LR |
|---|---:|---:|
| log end value (ln end/start) | +1.905 | +1.938 |
| end / start | 6.72 | 6.95 |

## A. Trade payoff shape

| metric | REF | LR |
|---|---:|---:|
| trades | 595 | 607 |
| win rate | 38.5% | 37.7% |
| avg win | 22.9% | 22.3% |
| avg loss | -8.5% | -8.5% |
| avg win / avg loss | 2.69 | 2.61 |
| skew of R | 5.64 | 6.54 |
| worst trade (R) | -9.86 | -9.86 |
| mean days held, winners | 158 | 153 |
| mean days held, losers | 39 | 39 |
| trades without risk (skipped from R) | 0 | 0 |

## B. Market convexity (weekly, vs index)

| metric | REF | LR |
|---|---:|---:|
| paired weeks | 1381 | 1381 |
| gamma (quadratic coef, pct units) | -0.0038 | -0.0048 |
| bucket asymmetry (Q1+Q5)/(Q2..Q4) | -0.03 | -0.02 |
| up capture | 0.52 | 0.51 |
| down capture | 0.42 | 0.41 |
| beta | 0.37 | 0.36 |
| 2000-02 dot-com: strategy | -10.2% | -13.6% |
| 2000-02 dot-com: index | -49.1% | -49.1% |
| 2007-09 GFC: strategy | -5.3% | -7.5% |
| 2007-09 GFC: index | -56.8% | -56.8% |
| 2020 COVID: strategy | -13.7% | -15.1% |
| 2020 COVID: index | -33.9% | -33.9% |
| 2022 bear: strategy | -21.5% | -22.4% |
| 2022 bear: index | -25.4% | -25.4% |

## C. Tail dependence

| metric | REF | LR |
|---|---:|---:|
| top-1 trade share of pnl | 30.9% | 34.0% |
| top-5 trade share of pnl | 93.7% | 105.8% |
| ln(end without top 1 / end), upper bound | -0.229 | -0.223 |
| ln(end without top 3 / end), upper bound | -0.645 | -0.635 |
| ln(end without top 5 / end), upper bound | -1.050 | -0.952 |
| trades >= +100% | 9 | 9 |
| trades >= +400% | 0 | 0 |

Removal is arithmetic (no path replay): an upper bound on dependence.

## D. Path fragility (across seeds)

| arm | cells | SD ln(end/start) | reference | pairs | mean log diff | SD log diff |
|---|---:|---:|---|---:|---:|---:|
| REF | 5 | 0.26 | - | 0 | n/a | n/a |
| LR | 5 | 0.11 | REF | 5 | -0.143 | 0.22 |

## E. Pain (from summary.sexp)

| metric | REF | LR |
|---|---:|---:|
| max drawdown | 29.1% | 29.6% |
| Ulcer index | 12.21 | 11.76 |
| time below prior peak | 91.8% | 91.4% |
| longest drawdown (days) | 1138 | 1569 |

## F. Deployment by macro state

| metric | REF | LR |
|---|---:|---:|
| % invested (at cost) | 44.9% | 45.8% |
| % invested (marked) | 53.4% | 54.2% |
| trades marked at cost (no bars) | 0 | 0 |
| Bullish: weeks | 976 | 976 |
| Bullish: chained log return | +1.884 | +1.929 |
| Bullish: % invested (at cost) | 52.0% | 52.8% |
| Bullish: % invested (marked) | 62.6% | 62.9% |
| Neutral: weeks | 188 | 188 |
| Neutral: chained log return | +0.001 | -0.018 |
| Neutral: % invested (at cost) | 39.1% | 42.2% |
| Neutral: % invested (marked) | 44.5% | 48.3% |
| Bearish: weeks | 217 | 217 |
| Bearish: chained log return | +0.111 | +0.084 |
| Bearish: % invested (at cost) | 18.4% | 18.2% |
| Bearish: % invested (marked) | 21.1% | 21.3% |

## G. Big-winner capture

| metric | REF | LR |
|---|---:|---:|
| episodes caught | 28 | 35 |
| G1 catch rate (%) | 0.46 | 0.57 |
| G2 held-through rate | 0.2% | 0.1% |
| G3 kept share of the run (log, median) | 0.34 | 0.11 |
| G4 pnl from list trades | 115.9% | 126.0% |
| G5 off-list winners | 2 | 2 |

| arm | seeds | mean caught | caught seed SD | G1 % | seed Jaccard | reference | pairs | mean caught diff | paired t | Jaccard vs ref | only arm | only ref | reading |
|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---|
| REF | 5 | 26.6 | 2.2 | 0.43 | 0.59 | - | - | n/a | n/a | n/a | n/a | n/a | - |
| LR | 5 | 34.0 | 2.3 | 0.55 | 0.62 | REF | 5 | +7.4 | 4.30 | 0.35 | 18.20 | 10.80 | Changes_capture |

Reference set: 6144 episodes (breakout rows with forward run >= 100%, one per symbol per up-leg). A trade matches an episode when the symbol is equal and its holding period overlaps [breakout, peak]; renamed tickers do not match. The set ignores the strategy's filters, so levels are low by design: compare arms on one list.

G2: matching trades cover >= 50% of the window's days. G3: summed ln(1 + trade %) of matching trades over ln(1 + run %). G5: trades >= +100% matching no episode.

Reading (not a verdict), over seeds in both arm and reference with d = caught(arm) - caught(reference): Changes_capture when there are >= 3 pairs and |mean d| / (SD d / sqrt pairs) >= 2.0 (SD 0: any non-zero mean); otherwise Redraw when Jaccard vs reference is no lower than the lower seed Jaccard, else Different_winners. Undetermined below 3 pairs.
