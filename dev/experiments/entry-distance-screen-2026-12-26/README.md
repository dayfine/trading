# Entry distance (#3883, N2): should we avoid names far above their 30-week average?

**No build under the plan's rule.** Names listed 20 % or more above the average doubled over four times as often as names within
15 %, and their mean return was not dependably lower. A limit would drop many of the listed doublers. **One result points the book's
way and stays open:** in trades we took, near names beat far ones in 4 of 5 seeds. Its weak side is that, counting each trade once,
the two average 3.9 and 3.5 %. The stocks behind our far trades double about as often as the listed ones; we sell most of them early.

The plan (`PREREG.md`, e2a7b2e8e) was committed before this split was run, and lists three earlier looks at distance.
**It misses the closest one**, found in review: H1 of `../entry-timing-screen-2026-11-12/` (see below). This is a read-only
screen: it does not measure portfolio return and cannot reject the book's rule. `trades_robust.tsv`,
`trades_gap.tsv`, `tail.tsv` and `trade_doublers.tsv` were added after the outcomes were seen and are exploratory. Rebuild with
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

(`gap.tsv`, `doublers.tsv`, `trades_by_seed.tsv`, `groups.tsv`.) Clause 5 counts seeds that share most of their trades. Counted once
each, near trades average 3.9 % and far ones 3.5 % (`trades_unique.tsv`). (The plan counted 283 near rows in 2000-12; it is 284.)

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
Fridays.) The response is not a slope. From 20 % up the typical name does worse the further it is from the average, the tail gets fatter, and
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

**Trades: the far names double for us too, and we sell most of them early.** (`trade_doublers.tsv`, unique trades with a year of outcome.)

| | near | far |
|---|---|---|
| Trades | 597 | 164 |
| Stock doubled within 52 weeks of the placing Friday | 21 (3.5 %) | 25 (15.2 %) |
| of those, we closed at a loss | 4 | 12 |
| Up 100 % or more at the simple exit (the ride) | 6 | 6 |
| Up 100 % or more at our exit | 7 | 3 |
| Mean return, simple exit / our exit | 5.1 / 4.1 % | 7.8 / 4.5 % |

- An earlier version of this file said listed far names double and ours do not. That compared a stock touching twice its price with a
  trade closing at twice its price. On one measure, 15.2 % of our far trades and 17.1 % of the far listings doubled.
- The simple exit keeps few doublers as well: 3.9 % of far listings were up 100 % or more when it sold (`tail.tsv`). Giving up most
  doublers comes with selling on weakness, not with our stop alone.
- In review, 17 of the 25 ended on a stop, and far trades' first stops sat 8.0 % under the entry on average against 11.6 % for near
  ones. A tight first stop on a wild stock is a fair suspect, not a finding.

**How firm the trade gap is** (`trades_gap.tsv`, `trades_robust.tsv`). On unique trades, within the quarter, near beats far by 4.0 pp
(SE 3.3), or 4.7 (SE 1.4) capped at ±60 %, and 4.3 (SE 1.9) capped with volatility held fixed. The cap removes the winners our return
comes from, so it cannot settle the question. Seeds 0 and 3 fall to about zero on clause 5 because both held the largest far winner.
Without each seed's best far trade all five gaps are positive (+3.6 to +7.3), and also without the best of each group (+2.9 to +6.6).

## The earlier test of the same rule

H1 of the November screen skipped trades more than 20 % above the average, on an older record. The skipped trades had added 48 to 60 %
of the account, summed over trades, so the rule was worse in all five seeds. The review's same sum on this record is weaker: far trades
added +62.6, +17.4, −6.3, +35.4 and −8.8 % of the account in seeds 0 to 4. Dropping them for cash loses in three seeds and gains a
little in two. Both support the decision, and both sit against the 4 of 5 above, which needs a near name to take each far one's place.

## The rigor checks

| Check | Reading |
|---|---|
| Estimand | Simple exits on listed names, not portfolio return. The trades carry our real exits but not what would replace a dropped one |
| Distribution | Bands, percentiles and means without the top five above. That trim takes more from the far group, which is smaller |
| Magnitude | About 4.7 far entries a year per seed, at 11.4 % of the account each by the review's count: 2 pp a position is about 1.1 % a year, or 0.28 log over 26 years, if a near name replaced each one. For cash instead, see the earlier test above |
| Selection | The information known at the listing Friday, or the placing Friday for trades. Our trades are the listed names that filled |
| Surface | Six bands, two outcomes, capped and not |
| Paired | Within the quarter, not the week |
| Power | SE 4 to 5 pp on the pooled gaps. The screen could see a gap of 8 to 10 pp, not 2 |
| V6 | Not applicable: no arms were run |

## What it means

1. No limit on distance and no score for it. A limit at 20 % would drop 48 of the 80 listed doublers among buyable names.
2. The open question is on the exit side: 12 of 25 far trades whose stock doubled were closed at a loss. A read of far trades by exit
   reason and first-stop width, against what the stock did next, is the cheap next step. Widening stops has its own history here and
   is not suggested by this screen.
3. N5 (#3883) is untouched.

No ledger entry: no arm was run.
