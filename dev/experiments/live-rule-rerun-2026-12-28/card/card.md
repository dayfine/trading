# Strategy profile card

Window 2000-01-03 .. 2026-06-25; 10 cell(s); arm columns are medians across seeds.

| metric | OLD | NEW |
|---|---:|---:|
| log end value (ln end/start) | +1.938 | +1.840 |
| end / start | 6.95 | 6.30 |

## A. Trade payoff shape

| metric | OLD | NEW |
|---|---:|---:|
| trades | 607 | 610 |
| win rate | 37.7% | 38.4% |
| avg win | 22.3% | 21.4% |
| avg loss | -8.5% | -8.5% |
| avg win / avg loss | 2.61 | 2.53 |
| skew of R | 6.54 | 6.79 |
| worst trade (R) | -9.86 | -9.86 |
| mean days held, winners | 153 | 151 |
| mean days held, losers | 39 | 39 |
| trades without risk (skipped from R) | 0 | 0 |

## B. Market convexity (weekly, vs index)

| metric | OLD | NEW |
|---|---:|---:|
| paired weeks | 1381 | 1381 |
| gamma (quadratic coef, pct units) | -0.0048 | -0.0044 |
| bucket asymmetry (Q1+Q5)/(Q2..Q4) | -0.02 | 0.00 |
| up capture | 0.51 | 0.50 |
| down capture | 0.41 | 0.40 |
| beta | 0.36 | 0.35 |
| 2000-02 dot-com: strategy | -13.6% | -8.5% |
| 2000-02 dot-com: index | -49.1% | -49.1% |
| 2007-09 GFC: strategy | -7.5% | -6.5% |
| 2007-09 GFC: index | -56.8% | -56.8% |
| 2020 COVID: strategy | -15.1% | -15.1% |
| 2020 COVID: index | -33.9% | -33.9% |
| 2022 bear: strategy | -22.4% | -22.4% |
| 2022 bear: index | -25.4% | -25.4% |

## C. Tail dependence

| metric | OLD | NEW |
|---|---:|---:|
| top-1 trade share of pnl | 34.0% | 44.6% |
| top-5 trade share of pnl | 105.8% | 111.6% |
| ln(end without top 1 / end), upper bound | -0.223 | -0.265 |
| ln(end without top 3 / end), upper bound | -0.635 | -0.545 |
| ln(end without top 5 / end), upper bound | -0.952 | -0.867 |
| trades >= +100% | 9 | 8 |
| trades >= +400% | 0 | 0 |

Removal is arithmetic (no path replay): an upper bound on dependence.

## D. Path fragility (across seeds)

| arm | cells | SD ln(end/start) | reference | pairs | mean log diff | SD log diff |
|---|---:|---:|---|---:|---:|---:|
| OLD | 5 | 0.11 | - | 0 | n/a | n/a |
| NEW | 5 | 0.09 | OLD | 5 | -0.099 | 0.07 |

## E. Pain (from summary.sexp)

| metric | OLD | NEW |
|---|---:|---:|
| max drawdown | 29.6% | 31.8% |
| Ulcer index | 11.76 | 12.50 |
| time below prior peak | 91.4% | 91.5% |
| longest drawdown (days) | 1569 | 1641 |

## F. Deployment by macro state

| metric | OLD | NEW |
|---|---:|---:|
| % invested (at cost) | 45.8% | 45.8% |
| % invested (marked) | 54.2% | 53.7% |
| trades marked at cost (no bars) | 0 | 0 |
| Bullish: weeks | 976 | 879 |
| Bullish: chained log return | +1.929 | +1.204 |
| Bullish: % invested (at cost) | 52.8% | 52.3% |
| Bullish: % invested (marked) | 62.9% | 61.6% |
| Neutral: weeks | 188 | 276 |
| Neutral: chained log return | -0.018 | +0.608 |
| Neutral: % invested (at cost) | 42.2% | 47.8% |
| Neutral: % invested (marked) | 48.3% | 55.3% |
| Bearish: weeks | 217 | 226 |
| Bearish: chained log return | +0.084 | -0.003 |
| Bearish: % invested (at cost) | 18.2% | 18.0% |
| Bearish: % invested (marked) | 21.3% | 21.1% |

## G. Big-winner capture

| metric | OLD | NEW |
|---|---:|---:|
| episodes caught | 35 | 34 |
| G1 catch rate (%) | 0.57 | 0.55 |
| G2 held-through rate | 0.1% | 0.1% |
| G3 kept share of the run (log, median) | 0.11 | 0.10 |
| G4 pnl from list trades | 126.0% | 118.8% |
| G5 off-list winners | 2 | 2 |

| arm | seeds | mean caught | caught seed SD | G1 % | seed Jaccard | reference | pairs | mean caught diff | paired t | Jaccard vs ref | only arm | only ref | reading |
|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---|
| OLD | 5 | 34.0 | 2.3 | 0.55 | 0.62 | - | - | n/a | n/a | n/a | n/a | n/a | - |
| NEW | 5 | 33.8 | 1.9 | 0.55 | 0.61 | OLD | 5 | -0.2 | -0.53 | 0.94 | 1.00 | 1.20 | Redraw |

Reference set: 6144 episodes (breakout rows with forward run >= 100%, one per symbol per up-leg). A trade matches an episode when the symbol is equal and its holding period overlaps [breakout, peak]; renamed tickers do not match. The set ignores the strategy's filters, so levels are low by design: compare arms on one list.

G2: matching trades cover >= 50% of the window's days. G3: summed ln(1 + trade %) of matching trades over ln(1 + run %). G5: trades >= +100% matching no episode.

Reading (not a verdict), over seeds in both arm and reference with d = caught(arm) - caught(reference): Changes_capture when there are >= 3 pairs and |mean d| / (SD d / sqrt pairs) >= 2.0 (SD 0: any non-zero mean); otherwise Redraw when Jaccard vs reference is no lower than the lower seed Jaccard, else Different_winners. Undetermined below 3 pairs.
