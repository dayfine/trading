# Base length (#3883, N1): does our flat-average measure of base length pick bigger winners?

**No build.** Measured as weeks the 30-week average has been flat, base length does not earn a place in the score, the order or
the size. Among names our stop rule lets us buy, the longest flat runs doubled least often. The result belongs to this measure:
the sign of the return gap depends on where the flat run is measured from, so it says little about base length as the book means it.

The plan (`PREREG.md`, 461b7c828) was committed before any outcome was split by base length. This is a read-only screen: it does not
measure portfolio return, and it cannot reject the book's rule. `by_volatility.tsv`, `measure_point.tsv` and `misfiled.tsv` were
added after the outcomes were seen and are exploratory. Rebuild with `sh screen.sh <inputs> <bars> <work>` (about a minute).

**Data.** Every listed long of the record's seed 0, 2000-01 to 2026-06, top-3000 point-in-time: 1,137 buyable first listings and
14,155 refused ones. 71 buyable rows have under 52 weeks of outcome and are left out (`coverage.tsv`). Trades are the closed longs
of five seeds (2,970, of which 886 are unique; three fall in two groups below, placed on different Fridays in different seeds).

## The plan's test

Base length is the number of weeks the 30-week average had stayed within 10 % of its present value. Long is 52 weeks or more,
short is under 20.

| Clause | Needed | 2000-12 | 2013-26 | Met |
|---|---|---|---|---|
| 1. Mean ride, long minus short, same quarter | at least +2 pp in both | −7.1 (SE 5.5) | −3.1 (SE 3.7) | no |
| 2. Doubler rate, long against short | at least 1.3x in both | 0 % against 12.7 % | 4.2 % against 15.8 % | no |
| 3. Pooled gap, volatility and distance held fixed | at least +2 pp, any year left out | −4.9 (SE 3.3), −6.3 to −3.4 | | no |
| 4. Trades: long beats short | at least 4 of 5 seeds | 0 of 5 (−3.0 to −8.2 pp) | | no |
| 5. Rows per group per half | at least 100 | 59 long | 71 long | no |

(`gap.tsv`, `groups.tsv`, `trades_by_seed.tsv`.) Clause 5 alone means the screen could not have escalated.

- **Planned repeat without short histories** (132 buyable rows have under 186 clean weeks): −7.1 pp (SE 3.5) pooled, −10.1 (6.2)
  and −5.1 (3.9) by half, −7.7 (4.1) with volatility and distance held fixed.
- **Dates in clause 4.** Trades are measured at the Friday the order was placed, joined by `position_id`, which is the plan's date.
  Two earlier versions of this file did not: one used the close of the fill week (gaps −1.3 to −8.3 pp), one the last week before the
  fill (−0.4 to −3.7). By the review's count orders wait a median of 10 days to fill, so the date matters. The clause fails 0 of 5 on all three. The seeds
  share most of their trades, so 0 of 5 is not five independent results.
- Volatility here is computed without the clean-history guard of `why.sh`. In review this touched 1 buyable and 30 refused rows.

## Distributions

*Ride* is the return to the first weekly close below the 30-week average, or 52 weeks. Percent.

| Buyable listings | under 20 | 20 to 51 | 52 and more |
|---|---|---|---|
| 2000-12: rows | 134 | 252 | 59 |
| mean / median | 10.6 / −3.4 | 4.4 / −2.7 | 3.3 / 0.1 |
| 10th / 90th percentile | −22 / 58 | −14 / 24 | −13 / 27 |
| 2013-26: rows | 171 | 376 | 71 |
| mean / median | 4.8 / −6.1 | 4.6 / −3.0 | 3.3 / −2.4 |
| 10th / 90th percentile | −24 / 34 | −14 / 30 | −11 / 17 |
| **Our closed trades, unique** | 255 | 522 | 111 |
| mean / median | 7.8 / −4.0 | 2.3 / −3.3 | 2.2 / −1.5 |
| mean without the five largest of the group | 1.8 | | −0.1 |

(`groups.tsv`, `trades_unique.tsv`, `misfiled.tsv`.) Long bases lose a little less in the typical case and win less in the rare one.
The gap in means is the right tail: with rides capped at ±60 % the pooled gap goes from −4.8 (SE 3.2) to +0.8 (SE 2.3), and
without the five largest winners of each group the gap in the trades falls from 5.5 to 1.9 pp.

**Names the stop rule refuses** (never pooled with the above) agree on doublers: 9.5 and 14.8 % for short bases, 2.3 and 1.5 % for
long ones. Their mean ride gap is −0.6 pp (SE 1.6). With rides capped at ±60 % long bases
do better, by +3.6 pp (SE 0.7), and that falls to +0.1 (SE 0.8) with volatility and distance held fixed.

**The other two measures** show the shape only, by the plan.

- *Weeks since the price was last this high.* **In the trades this one favours long bases, in all five seeds (+2.1 to +5.5 pp)**, and
  the review found the same with returns capped at 60 % (+1.0 to +3.0). With the last row of the measuring-point
  table below, it is what points the book's way on return. The listings, compared within the quarter, do not show it: −0.5 pp
  (SE 3.5) for buyable names and +0.2 (SE 0.7) for refused ones.
- *Weeks since the last 52-week high.* +1.6 pp (SE 5.1) in the listings, from −2.8 to +3.6 as single years are left out, and
  negative in the trades of all five seeds. It gives long bases more doublers (12.3 against 5.6 %, and 9.5 against 6.0 %), as in the
  November screen, again without a dependable gain in return.

## Why (exploratory)

**Doublers: partly volatility.** Median weekly volatility over the prior year is 6.8 % for short bases, 4.5 % for middle ones and
3.7 % for long ones. Some of that is built in: a wild stock's average leaves a 10 % band sooner.

| Long minus short, same quarter, pp (SE) | No controls | Volatility and distance held fixed |
|---|---|---|
| Doublers, buyable | −13.9 (4.1) | −6.6 (3.7) |
| Doublers, refused | −9.2 (1.1) | −1.9 (0.9) |
| Ride, buyable | −4.8 (3.2) | −4.9 (3.3) |

(`measure_point.tsv`.) Volatility and distance together account for most of the doubler gap among refused names, about half among buyable ones, and none
of the ride gap. What drives the rest is open. By thirds of volatility
(`by_volatility.tsv`):

| Doubler rate, % (rows) | under 20 | 20 to 51 | 52 and more |
|---|---|---|---|
| Buyable, calmest third | 0.0 (43) | 0.8 (237) | 1.4 (73) |
| Buyable, middle third | 11.7 (77) | 4.3 (232) | 0.0 (44) |
| Buyable, wildest third | 19.2 (182) | 13.2 (159) | 15.4 (13) |
| Refused, calmest third | 1.1 (356) | 1.0 (2,785) | 0.4 (1,358) |
| Refused, middle third | 4.7 (1,042) | 3.8 (2,824) | 3.0 (633) |
| Refused, wildest third | 16.7 (2,420) | 10.9 (1,932) | 10.2 (147) |

**Ride: the measure misfiles breakouts from long bases.** A stock that leaves a long base quickly lifts its own average by more than 10 %, and
the measure then counts it as a short base. 57 of the 305 buyable short rows had a flat run of 52 weeks or more at some point in
the prior 26 weeks (in 50 of them the average had risen since, by the review's count), and they rode +15.0 % on average against +7.4 % for all short rows (`misfiled.tsv`). So the answer
depends on where the run is measured:

| Buyable, long minus short, pp (SE) | Ride | Ride, controls | Doublers | Doublers, controls |
|---|---|---|---|---|
| At the listing (the plan) | −4.8 (3.2) | −4.9 (3.3) | −13.9 (4.1) | −6.6 (3.7) |
| 4 weeks before | −9.5 (4.3) | −10.2 (4.1) | −12.4 (3.2) | −5.6 (3.0) |
| 26 weeks before | +0.9 (3.5) | +0.5 (4.2) | −7.0 (2.6) | −1.2 (2.5) |
| Longest run in the prior 26 weeks | +7.8 (4.0) | +11.0 (5.1) | −10.3 (4.2) | −3.6 (4.1) |

The last row favours long bases on ride. It was picked after seeing outcomes, out of seven points read here and in review, and the refused names, with about
fifteen times the rows, do not show it (−0.7, SE 2.0, with controls). It is not evidence for a build. No row favours long bases on
doublers, which is what the book's saying is about.

## Rigor

| Check | Answer |
|---|---|
| 1. Estimand | What listed names returned under a simple exit. Not what a new order would displace |
| 2. Distribution | Percentiles above and in `groups.tsv`; capped and uncapped gaps both given |
| 3. Magnitude | About 2.9 long-base entries a year per seed at 8.7 % of the account each: 2 pp a position is about 0.5 % a year, or 0.13 log over 26 years. Worth having if it were there |
| 4. Selection | Listed names only, scored by our screener, buyable and refused kept apart |
| 5. Surface | Three measures, three groups, four measuring points (seven with the review's); the band (10 %) and the cut-offs (20, 52) were not swept |
| 6. Paired | Within the calendar quarter, not the week: only 291 Fridays have two or more buyable first listings |
| 7. Power | For the plan's measure, pooled, two standard errors reach +1.5 pp, so an edge of 2 pp is outside them. Within either half, and in the capped gap, it is not |
| 8. Validator parity | Not applicable, no backtest arms |

## Strongest reason this could be wrong

The measure is ours, not the book's. Weinstein judges a base by eye: sideways after a decline, with volume drying up. Ours counts
slow steady climbers as long bases and fast breakouts from long bases as short ones, moving the measuring point flips the sign
of the ride gap, and a second measure favours long bases in our trades. A label read from the chart could find something this does not.

## What it means next

- Do not add this measure of base length to the score, the order or the size.
- Reopen only with a base label that ends at the breakout and does not depend on what the average did afterwards, for example from
  the quiz-chart test set, and with the plan fixed before outcomes are read.
- A trait that sorts by volatility should show its doubler rate inside volatility thirds.
- N2 and N5 of #3883 are open.
