# Base length (#3883, N1): do longer bases make bigger winners for us?

**No build.** Ranking or sizing by base length is not worth an A/B. Among names our stop rule lets us buy, those with the
longest flat average doubled least often, not most.

The plan (`PREREG.md`, 461b7c828) was committed before any outcome was split by base length. This is a read-only screen: it does not
measure portfolio return, and it cannot reject the book's rule. `summary/by_volatility.tsv` and the section "Why" were added
after the outcomes were seen and are exploratory. Rebuild with `sh screen.sh <inputs> <bars> <work>` (about a minute).

## The plan's test

Base length is the number of weeks the 30-week average had stayed within 10 % of its present value. Long is 52 weeks or more,
short is under 20. Rows are the first buyable listing of each episode.

| Clause | Needed | 2000-12 | 2013-26 | Met |
|---|---|---|---|---|
| 1. Mean ride, long minus short, same quarter | at least +2 pp in both | −7.1 (SE 5.5) | −3.1 (SE 3.7) | no |
| 2. Doubler rate, long against short | at least 1.3x in both | 0 % against 12.7 % | 4.2 % against 15.8 % | no |
| 3. Pooled gap, volatility and distance held fixed | at least +2 pp, any year left out | −4.9 (SE 3.3), −6.3 to −3.4 | | no |
| 4. Trades: long beats short | at least 4 of 5 seeds | 0 of 5 (−1.3 to −8.3 pp) | | no |
| 5. Rows per group per half | at least 100 | 59 long | 71 long | no |

(`gap.tsv`, `groups.tsv`, `trades_by_seed.tsv`.) Clause 5 alone means the screen could not have escalated. It could still
have pointed the book's way, and it did not: no point estimate in the table favours long bases.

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
| **Our closed trades, unique** | 290 | 469 | 127 |
| mean / median | 6.7 / −4.2 | 2.7 / −3.3 | 1.6 / −1.5 |

(`groups.tsv`, `trades_unique.tsv`.) Long bases lose a little less in the typical case and win much less in the rare one. The gap in
means is the right tail: with rides capped at ±60 % the pooled gap goes from −4.8 (SE 3.2) to +0.8 (SE 2.3). The largest
buyable ride, +594 %, comes from a short base. The eight largest rides of both samples were read in the price files; none
shows a break or a reused ticker.

**Names the stop rule refuses** (never pooled with the above) say the same about doublers: 9.5 and 14.8 % for short bases, 2.3 and
1.5 % for long ones. Their mean gap is −0.6 pp (SE 1.6). Capped it is +3.6 (SE 0.7), and +0.1 (SE 0.8) once volatility and
distance are held fixed.

**The other two measures** do not rescue it. By weeks since the price was last this high, long minus short is −0.5 pp
(SE 3.5); by weeks since the last 52-week high, +1.6 (SE 5.1), from −2.8 to +3.6 as single years are left out. In the trades both are
negative in all five seeds. The second gives long bases more doublers (12.3 against 5.6 %, and 9.5 against 6.0 %), as in the
November screen, again without a dependable gain in average return.

## Why (exploratory)

**Base length mostly sorts stocks by how wild they are.** Weekly volatility over the prior year has a median of 6.8 % for
short bases, 4.5 % for middle ones and 3.7 % for long ones. Inside thirds of volatility most of the doubler gap goes:

| Doubler rate, % (rows) | under 20 | 20 to 51 | 52 and more |
|---|---|---|---|
| Buyable, all | 14.6 (302) | 5.3 (628) | 2.3 (130) |
| Buyable, wildest third | 19.2 (182) | 13.2 (159) | 15.4 (13) |
| Refused, all | 11.9 (3,818) | 4.6 (7,541) | 1.8 (2,138) |
| Refused, calmest third | 1.1 (356) | 1.0 (2,785) | 0.4 (1,358) |
| Refused, wildest third | 16.7 (2,420) | 10.9 (1,932) | 10.2 (147) |

(`by_volatility.tsv`.) Part of this is built into the primary measure: a wild stock's average leaves a 10 % band sooner. The
ceiling measure has no such link, and its doubler rates show no steady order either (4.5, 8.9, 8.0 % buyable; 6.1, 7.1, 4.9 %
refused).

This is what `dev/notes/scoring-review-2026-12-06.md` 3a expected, and it matches the November screen and the volume screen
(`../volume-rule-screen-2026-12-26/`): a chart trait that seems to pick big winners is picking volatility, which widens both tails.

## Rigor

| Check | Answer |
|---|---|
| 1. Estimand | What listed names returned under a simple exit. Not what a new order would displace |
| 2. Distribution | Percentiles above and in `groups.tsv`; capped and uncapped gaps both given |
| 3. Magnitude | The long group is about 14 % of our trades. Even the plan's bar of 2 pp a position on that slice is small |
| 4. Selection | Listed names only, scored by our screener, buyable and refused kept apart |
| 5. Surface | Three measures, three groups; the band (10 %) and the cut-offs (20, 52) were not swept |
| 6. Paired | Within the calendar quarter, not the week: only 290 Fridays have two or more buyable first listings |
| 7. Power | Low. Two standard errors is about 6 pp pooled. An edge of 2 or 3 pp cannot be excluded |
| 8. Validator parity | Not applicable, no backtest arms |

## Strongest reason this could be wrong

The measure is ours, not the book's. Weinstein judges a base by eye, sideways after a decline, with volume drying up, and a
10 % band on the average also counts slow steady climbers as long bases. A chart-read label could find something this does not. The 71 and
59 long-base rows would also hide a moderate edge.

## What it means next

- Do not add base length to the score, the order or the size. Reopen it only with a base label that is not a stand-in for
  volatility, for example from the quiz-chart test set.
- Any future trait should show its doubler rate inside volatility thirds first. That check is cheap.
- N2 and N5 of #3883 are open.
