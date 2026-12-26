# Entry distance (#3883, N2): should we avoid names far above their 30-week average?

**No build under the plan's rule.** Names listed 20 % or more above the average doubled over four times as often as names within
15 %, and their mean return was not dependably lower. A limit would drop many of the listed doublers. **One result points the book's
way and stays open:** in trades we took, near names beat far ones in 4 of 5 seeds, and far names' extra doublers mostly did not
reach us.

The plan (`PREREG.md`, e2a7b2e8e) was committed before this split was run, but earlier looks at distance had been seen and are listed
there. This is a read-only screen: it does not measure portfolio return and cannot reject the book's rule. `trades_robust.tsv`,
`trades_gap.tsv` and `tail.tsv` were added after the outcomes were seen and are exploratory. Rebuild with
`sh screen.sh <inputs> <bars> <work>` (about a minute).

**Data.** Every listed long of the record's seed 0, 2000-01 to 2026-06, top-3000 point-in-time: 1,137 buyable first listings and
14,155 refused ones; 71 buyable rows have under 52 weeks of outcome and are left out (`coverage.tsv`). Trades are the closed longs of
five seeds, 2,970, measured at the Friday the order was placed. The seeds share most of them: 885 unique ones have a distance.

## The plan's test

*Near* is under 15 % above the 30-week average, *far* is 20 % or more. Gaps are near minus far, within the same quarter.

| Clause | Needed | 2000-12 | 2013-26 | Met |
|---|---|---|---|---|
| 1. Mean ride | at least +2 pp in both | −2.5 (SE 6.3) | +1.5 (SE 5.3) | no |
| 2. Mean 26-week return | at least +2 pp in both | +3.9 (SE 4.5) | −5.9 (SE 7.0) | no |
| 3. Pooled, volatility held fixed: ride | at least +2 pp, any year left out | +0.2 (SE 4.7), −2.6 to +3.1 | | no |
| 3. The same: 26 weeks | at least +2 pp, any year left out | +3.5 (SE 3.7), +1.2 to +5.3 | | no |
| 4. Doublers | far not above near, pooled | far 17.1 %, near 3.7 % | | no |
| 5. Trades: near beats far | at least 4 of 5 seeds | 4 of 5 (−0.6, +4.0, +6.1, +0.2, +5.8 pp) | | **yes** |
| 6. Rows per group per half | at least 100 | near 284, far 115 | near 385, far 165 | yes |

(`gap.tsv`, `doublers.tsv`, `trades_by_seed.tsv`, `groups.tsv`. The plan counted 283 near rows in 2000-12; it is 284.)

## Distributions

*Ride* is the return to the first weekly close below the average, or 52 weeks. Percent.

| Buyable listings | under 10 | 10 to 15 | 15 to 20 | 20 to 30 | 30 to 50 | 50 and more |
|---|---|---|---|---|---|---|
| rows | 482 | 187 | 114 | 150 | 84 | 46 |
| ride, mean / median | 2.4 / −2.5 | 9.2 / −1.8 | 5.3 / −1.0 | 10.1 / −4.0 | −2.5 / −10.7 | 15.6 / −22.2 |
| ride, 10th / 90th percentile | −9 / 19 | −14 / 37 | −16 / 35 | −18 / 50 | −29 / 23 | −48 / 69 |
| 26 weeks, mean / median | 4.9 / 5.0 | 10.8 / 8.8 | 6.8 / 4.9 | 13.2 / 4.2 | 1.8 / −6.3 | 43.7 / −8.7 |
| doubled within 52 weeks | 2.3 | 7.5 | 6.1 | 14.0 | 11.9 | 37.0 |
| **Our trades, unique** | 432 | 186 | 97 | 106 | 51 | 22 |
| mean / median | 2.2 / −1.5 | 7.7 / −2.1 | 4.2 / −4.6 | 4.6 / −5.8 | −4.2 / −8.0 | 15.0 / −11.4 |

(`groups.tsv`, `doublers.tsv`, `trades_unique.tsv`. Nine unique trades count in two bands, because seeds placed them on different
Fridays.) The response is not a slope. The typical name does worse the further it is from the average, the tail gets fatter, and
the means jump about because a few names decide them: the 50-and-more band's 26-week mean is −13.8 without its five best rows.

With returns capped at ±60 %, near names do better: ride +5.1 pp (SE 2.0), 26 weeks +5.5 (SE 2.4). With volatility also held fixed
the ride gap is +3.5 (SE 2.7) and the 26-week gap +5.9 (SE 3.0).

**Names the stop rule refuses** (never pooled with the above) show the same shape in 11,872 rows: far names double more often (16.0
against 3.3 %), the raw ride gap is −2.3 pp (SE 2.0), and the capped one +3.5 (SE 0.8), falling to +1.5 (SE 0.8) with volatility
held fixed.

**First breakouts against continuations** is unclear. Where the average had risen less than 5 % in 26 weeks the ride gap is −8.3 pp
(SE 9.2), where it had risen more it is +3.3 (SE 3.4). The book is stricter on the first kind, and these rows cannot test that.

## Why (exploratory)

**Listings: distance trades the typical result for the tail.** Far names are wilder (median weekly volatility 7.5 % against 4.0 %).
Volatility explains about half of the doubler gap: −11.9 pp (SE 3.1) falls to −5.7 (SE 2.8) with it held fixed.

**Trades: we pay for the tail and mostly do not collect it.** (`tail.tsv`, `trades_gap.tsv`, `trades_robust.tsv`.)

| | near | far |
|---|---|---|
| Listed, doubled within 52 weeks | 3.7 % | 17.1 % |
| Listed, up 100 % or more at the ride's exit | 1.0 % | 3.9 % |
| Our trades, up 100 % or more at our exit | 1.1 % | 1.7 % |
| Our trades, median return | −1.5 % | −7.1 % |

- Three of the 178 unique far trades doubled. Seeds 0 and 3 fall to about zero on clause 5 because both held the largest of them; without each
  seed's best far trade all five gaps are positive (+3.6 to +7.3), and also without the best of each group (+2.9 to +6.6).
- On unique trades, within the quarter, the gap is +4.0 pp (SE 3.3), or +4.7 (SE 1.4) capped at ±60 %, and +4.3 (SE 1.9) capped
  with volatility held fixed. The cap removes exactly the winners our return comes from, so it cannot settle the question.
- Our first stop sits at most 15 % under the entry, inside the usual swing of a far name, which would explain why the doublers slip away.
  That is a guess: exits by reason were not split by distance here.

## The rigor checks

| Check | Reading |
|---|---|
| Estimand | Simple exits on listed names, not portfolio return. The trades carry our real exits but not what would replace a dropped one |
| Distribution | Bands, percentiles and means without the top five above. That trim takes more from the far group, which is smaller |
| Magnitude | About 4.7 far entries a year per seed at 8.7 % of the account each: 2 pp a position is about 0.8 % a year, or 0.22 log over 26 years, if a near name replaced each one. Far trades made money on average in 3 of 5 seeds, so dropping them for cash gains little or loses |
| Selection | The information known at the listing Friday, or the placing Friday for trades. Our trades are the listed names that filled |
| Surface | Six bands, two outcomes, capped and not |
| Paired | Within the quarter, not the week |
| Power | SE 4 to 5 pp on the pooled gaps. The screen could see a gap of 8 to 10 pp, not 2 |
| V6 | Not applicable: no arms were run |

## What it means

1. No limit on distance and no score for it. A limit at 20 % would drop 48 of the 80 listed doublers among buyable names.
2. The open question is on the exit side: why listed far names double and ours do not. A read of far trades by exit reason, against
   what the stock did next, is the cheap next step. Widening stops has its own history here and is not suggested by this screen.
3. N5 (#3883) is untouched.

No ledger entry: no arm was run.
