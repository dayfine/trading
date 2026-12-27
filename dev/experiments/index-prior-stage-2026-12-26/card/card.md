# Strategy profile card

Window 2000-01-03 .. 2026-06-25; 10 cell(s); arm columns are medians across seeds.

| metric | REF | IP |
|---|---:|---:|
| log end value (ln end/start) | +1.994 | +1.872 |
| end / start | 7.34 | 6.50 |

## A. Trade payoff shape

| metric | REF | IP |
|---|---:|---:|
| trades | 597 | 596 |
| win rate | 38.8% | 39.3% |
| avg win | 22.4% | 21.8% |
| avg loss | -8.5% | -8.5% |
| avg win / avg loss | 2.63 | 2.54 |
| skew of R | 5.64 | 5.74 |
| worst trade (R) | -9.86 | -9.86 |
| mean days held, winners | 158 | 156 |
| mean days held, losers | 38 | 39 |
| trades without risk (skipped from R) | 0 | 0 |

## B. Market convexity (weekly, vs index)

| metric | REF | IP |
|---|---:|---:|
| paired weeks | 1381 | 1381 |
| gamma (quadratic coef, pct units) | -0.0035 | -0.0026 |
| bucket asymmetry (Q1+Q5)/(Q2..Q4) | -0.04 | -0.02 |
| up capture | 0.53 | 0.51 |
| down capture | 0.42 | 0.41 |
| beta | 0.37 | 0.36 |
| 2000-02 dot-com: strategy | -10.2% | -8.8% |
| 2000-02 dot-com: index | -49.1% | -49.1% |
| 2007-09 GFC: strategy | -7.1% | -7.1% |
| 2007-09 GFC: index | -56.8% | -56.8% |
| 2020 COVID: strategy | -12.8% | -12.8% |
| 2020 COVID: index | -33.9% | -33.9% |
| 2022 bear: strategy | -21.7% | -21.9% |
| 2022 bear: index | -25.4% | -25.4% |

## C. Tail dependence

| metric | REF | IP |
|---|---:|---:|
| top-1 trade share of pnl | 31.4% | 36.9% |
| top-5 trade share of pnl | 103.6% | 104.3% |
| ln(end without top 1 / end), upper bound | -0.231 | -0.274 |
| ln(end without top 3 / end), upper bound | -0.629 | -0.831 |
| ln(end without top 5 / end), upper bound | -1.292 | -1.110 |
| trades >= +100% | 8 | 8 |
| trades >= +400% | 0 | 0 |

Removal is arithmetic (no path replay): an upper bound on dependence.

## D. Path fragility (across seeds)

| arm | cells | SD ln(end/start) | reference | pairs | mean log diff | SD log diff |
|---|---:|---:|---|---:|---:|---:|
| REF | 5 | 0.30 | - | 0 | n/a | n/a |
| IP | 5 | 0.30 | REF | 5 | -0.096 | 0.04 |

## E. Pain (from summary.sexp)

| metric | REF | IP |
|---|---:|---:|
| max drawdown | 31.2% | 30.2% |
| Ulcer index | 12.29 | 12.13 |
| time below prior peak | 91.9% | 92.0% |
| longest drawdown (days) | 1096 | 1175 |

## F. Deployment by macro state

| metric | REF | IP |
|---|---:|---:|
| % invested (at cost) | 45.3% | 45.3% |
| % invested (marked) | 53.8% | 53.2% |
| trades marked at cost (no bars) | 0 | 0 |
| Bullish: weeks | 976 | 879 |
| Bullish: chained log return | +1.859 | +1.347 |
| Bullish: % invested (at cost) | 52.1% | 51.3% |
| Bullish: % invested (marked) | 62.7% | 61.2% |
| Neutral: weeks | 188 | 276 |
| Neutral: chained log return | -0.030 | +0.484 |
| Neutral: % invested (at cost) | 39.1% | 47.1% |
| Neutral: % invested (marked) | 44.6% | 53.8% |
| Bearish: weeks | 217 | 226 |
| Bearish: chained log return | +0.123 | +0.091 |
| Bearish: % invested (at cost) | 18.6% | 19.0% |
| Bearish: % invested (marked) | 21.6% | 22.3% |

## G. Big-winner capture

| metric | REF | IP |
|---|---:|---:|
| episodes caught | 27 | 26 |
| G1 catch rate (%) | 0.44 | 0.42 |
| G2 held-through rate | 0.2% | 0.1% |
| G3 kept share of the run (log, median) | 0.34 | 0.29 |
| G4 pnl from list trades | 124.8% | 131.1% |
| G5 off-list winners | 2 | 2 |

| arm | seeds | mean caught | caught seed SD | G1 % | seed Jaccard | reference | pairs | mean caught diff | paired t | Jaccard vs ref | only arm | only ref | reading |
|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---|
| REF | 5 | 26.2 | 2.5 | 0.43 | 0.61 | - | - | n/a | n/a | n/a | n/a | n/a | - |
| IP | 5 | 25.2 | 2.6 | 0.41 | 0.60 | REF | 5 | -1.0 | -3.16 | 0.90 | 0.80 | 1.80 | Changes_capture |

Reference set: 6144 episodes (breakout rows with forward run >= 100%, one per symbol per up-leg). A trade matches an episode when the symbol is equal and its holding period overlaps [breakout, peak]; renamed tickers do not match. The set ignores the strategy's filters, so levels are low by design: compare arms on one list.

G2: matching trades cover >= 50% of the window's days. G3: summed ln(1 + trade %) of matching trades over ln(1 + run %). G5: trades >= +100% matching no episode.

Reading (not a verdict), over seeds in both arm and reference with d = caught(arm) - caught(reference): Changes_capture when there are >= 3 pairs and |mean d| / (SD d / sqrt pairs) >= 2.0 (SD 0: any non-zero mean); otherwise Redraw when Jaccard vs reference is no lower than the lower seed Jaccard, else Different_winners. Undetermined below 3 pairs.
