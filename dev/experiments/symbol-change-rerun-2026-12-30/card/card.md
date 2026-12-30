# Strategy profile card

Window 2000-01-03 .. 2026-06-25; 15 cell(s); arm columns are medians across seeds.

| metric | OLD | REN | VOL |
|---|---:|---:|---:|
| log end value (ln end/start) | +1.840 | +1.646 | +1.900 |
| end / start | 6.30 | 5.18 | 6.69 |

## A. Trade payoff shape

| metric | OLD | REN | VOL |
|---|---:|---:|---:|
| trades | 610 | 610 | 616 |
| win rate | 38.4% | 38.0% | 38.2% |
| avg win | 21.4% | 20.6% | 21.1% |
| avg loss | -8.5% | -8.4% | -8.5% |
| avg win / avg loss | 2.53 | 2.45 | 2.50 |
| skew of R | 6.79 | 5.00 | 6.55 |
| worst trade (R) | -9.86 | -3.56 | -3.56 |
| mean days held, winners | 151 | 151 | 151 |
| mean days held, losers | 39 | 39 | 39 |
| trades without risk (skipped from R) | 0 | 0 | 0 |

## B. Market convexity (weekly, vs index)

| metric | OLD | REN | VOL |
|---|---:|---:|---:|
| paired weeks | 1381 | 1381 | 1381 |
| gamma (quadratic coef, pct units) | -0.0044 | -0.0050 | -0.0029 |
| bucket asymmetry (Q1+Q5)/(Q2..Q4) | 0.00 | -0.10 | 0.14 |
| up capture | 0.50 | 0.49 | 0.51 |
| down capture | 0.40 | 0.41 | 0.41 |
| beta | 0.35 | 0.35 | 0.34 |
| 2000-02 dot-com: strategy | -8.5% | -8.5% | -8.5% |
| 2000-02 dot-com: index | -49.1% | -49.1% | -49.1% |
| 2007-09 GFC: strategy | -6.5% | -6.5% | -6.5% |
| 2007-09 GFC: index | -56.8% | -56.8% | -56.8% |
| 2020 COVID: strategy | -15.1% | -15.1% | -14.2% |
| 2020 COVID: index | -33.9% | -33.9% | -33.9% |
| 2022 bear: strategy | -22.4% | -23.0% | -22.4% |
| 2022 bear: index | -25.4% | -25.4% | -25.4% |

## C. Tail dependence

| metric | OLD | REN | VOL |
|---|---:|---:|---:|
| top-1 trade share of pnl | 44.6% | 21.3% | 36.7% |
| top-5 trade share of pnl | 111.6% | 99.3% | 102.1% |
| ln(end without top 1 / end), upper bound | -0.265 | -0.108 | -0.221 |
| ln(end without top 3 / end), upper bound | -0.545 | -0.356 | -0.498 |
| ln(end without top 5 / end), upper bound | -0.867 | -0.648 | -0.800 |
| trades >= +100% | 8 | 7 | 8 |
| trades >= +400% | 0 | 0 | 0 |

Removal is arithmetic (no path replay): an upper bound on dependence.

## D. Path fragility (across seeds)

| arm | cells | SD ln(end/start) | reference | pairs | mean log diff | SD log diff |
|---|---:|---:|---|---:|---:|---:|
| OLD | 5 | 0.09 | - | 0 | n/a | n/a |
| REN | 5 | 0.09 | OLD | 5 | -0.212 | 0.04 |
| VOL | 5 | 0.12 | OLD | 5 | +0.027 | 0.04 |

## E. Pain (from summary.sexp)

| metric | OLD | REN | VOL |
|---|---:|---:|---:|
| max drawdown | 31.8% | 32.5% | 34.7% |
| Ulcer index | 12.50 | 13.23 | 13.32 |
| time below prior peak | 91.5% | 91.8% | 92.1% |
| longest drawdown (days) | 1641 | 1850 | 2207 |

## F. Deployment by macro state

| metric | OLD | REN | VOL |
|---|---:|---:|---:|
| % invested (at cost) | 45.8% | 45.9% | 45.9% |
| % invested (marked) | 53.7% | 53.8% | 54.2% |
| trades marked at cost (no bars) | 0 | 0 | 0 |
| Bullish: weeks | 879 | 879 | 879 |
| Bullish: chained log return | +1.204 | +1.260 | +1.215 |
| Bullish: % invested (at cost) | 52.3% | 52.6% | 52.5% |
| Bullish: % invested (marked) | 61.6% | 61.8% | 62.3% |
| Neutral: weeks | 276 | 276 | 276 |
| Neutral: chained log return | +0.608 | +0.377 | +0.607 |
| Neutral: % invested (at cost) | 47.8% | 47.6% | 48.1% |
| Neutral: % invested (marked) | 55.3% | 54.9% | 55.6% |
| Bearish: weeks | 226 | 226 | 226 |
| Bearish: chained log return | -0.003 | -0.005 | -0.009 |
| Bearish: % invested (at cost) | 18.0% | 18.0% | 18.0% |
| Bearish: % invested (marked) | 21.1% | 21.2% | 21.2% |

## G. Big-winner capture

| metric | OLD | REN | VOL |
|---|---:|---:|---:|
| episodes caught | 34 | 33 | 34 |
| G1 catch rate (%) | 0.55 | 0.54 | 0.55 |
| G2 held-through rate | 0.1% | 0.1% | 0.1% |
| G3 kept share of the run (log, median) | 0.10 | 0.10 | 0.10 |
| G4 pnl from list trades | 118.8% | 101.6% | 119.9% |
| G5 off-list winners | 2 | 2 | 2 |

| arm | seeds | mean caught | caught seed SD | G1 % | seed Jaccard | reference | pairs | mean caught diff | paired t | Jaccard vs ref | only arm | only ref | reading |
|---|---:|---:|---:|---:|---:|---|---:|---:|---:|---:|---:|---:|---|
| OLD | 5 | 33.8 | 1.9 | 0.55 | 0.61 | - | - | n/a | n/a | n/a | n/a | n/a | - |
| REN | 5 | 32.6 | 1.7 | 0.53 | 0.57 | OLD | 5 | -1.2 | -3.21 | 0.93 | 0.60 | 1.80 | Changes_capture |
| VOL | 5 | 34.0 | 3.2 | 0.55 | 0.57 | OLD | 5 | +0.2 | 0.34 | 0.84 | 3.00 | 2.80 | Redraw |

Reference set: 6144 episodes (breakout rows with forward run >= 100%, one per symbol per up-leg). A trade matches an episode when the symbol is equal and its holding period overlaps [breakout, peak]; renamed tickers do not match. The set ignores the strategy's filters, so levels are low by design: compare arms on one list.

G2: matching trades cover >= 50% of the window's days. G3: summed ln(1 + trade %) of matching trades over ln(1 + run %). G5: trades >= +100% matching no episode.

Reading (not a verdict), over seeds in both arm and reference with d = caught(arm) - caught(reference): Changes_capture when there are >= 3 pairs and |mean d| / (SD d / sqrt pairs) >= 2.0 (SD 0: any non-zero mean); otherwise Redraw when Jaccard vs reference is no lower than the lower seed Jaccard, else Different_winners. Undetermined below 3 pairs.
