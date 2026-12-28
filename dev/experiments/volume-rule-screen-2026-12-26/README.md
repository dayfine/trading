# Volume-rule screen (#3883, D3)

**Reading: do not prioritise a build. Keep the 1.5x floor and the eight-week maximum.**

The book wants breakout-week volume of at least twice the prior four-week average, or a 3-to-4-week build-up of that
size that still rises on the break (`docs/design/weinstein-book-reference.md` §4.2). Our screener admits at 1.5x and
measures the biggest of the last eight weeks (`volume.ml:18-20`, `stock_analysis.ml:60`). Would the book's version be
worth an A/B?

- **A 2x floor: no.** Dropping the record's entries below 2x changes log account value by −0.07 over 26 years and loses
  in all five seeds; the plan asked for +0.10. Listed names at 2x or more returned 1.1 percentage points (pp) less over
  12 weeks than names below 2x listed the same week; the plan asked for clearly more. Faulty price files make more than
  half of that gap. Repaired, it is −0.4 pp (SE 0.5)†. Names our stop rule would have let us buy also lean against heavier
  volume, but too few to settle it (see "Could buy" below).
- **The measurement week: no A/B now, but the question stays open.** It misses the plan's bar, which dates the heavy
  week from the listing. Measured in the breakout week itself†, volume of 1.5x or more goes with better returns
  (+1.8 pp, SE 0.7), but that comes from names our stop rule refuses. Names we could buy show no
  gain, and the record's own trades (−3.2, SE 1.6) lean the other way.
- **Why.** Our ratio mostly does not measure the breakout. A high reading marks a wilder stock, and the heavy week
  usually came weeks before the breakout.

This is a read-only screen; it does not measure portfolio return. The three reads and the rule were fixed first
(`PREREG.md`, ba7afac77). Numbers marked † come from `why.sh`, written after the outcomes were seen; they and every
explanation are exploratory. The rest come from `screen.sh`. All tables are in `summary/`; to rebuild them, run
`screen.sh`, then `why.sh`.

## The rule, clause by clause

| Clause | Needed | Got | Met |
|---|---|---|---|
| Drop entries below 2x, freed cash used when the book is full | ≥ +0.10 log | −0.067 (SE 0.16†) | no |
| Same, seeds positive | ≥ 4 of 5 | 0 of 5 (−0.124 to −0.004) | no |
| Same, each year left out | always positive | −0.111 to +0.044 | no |
| Listed names, 2x or more minus below, 12 weeks | ≥ +2 SE | −1.10 pp (SE 0.75); repaired −0.42 (0.48)† | no |
| Recent minus older heavy week, 12 weeks | ≥ 2 SE, one sign with each year left out | +0.63 pp (0.96; −0.08 to 0.99); repaired +1.22 (0.93; 0.56 to 1.50)† | no |

(`drop_below.tsv`, `same_week.tsv`, `clean_same_week.tsv`†, `why_trades.tsv`†.) As written, that is "do not prioritise
a build. The screen cannot reject the rule."

- **Freed cash.** Left idle, the change is −0.309; always at work, +0.063. At 2.5x, 3x and 4x the middle estimate is
  −0.177, −0.081 and −0.838. With an SE of 0.16, this clause alone cannot tell −0.07 from +0.10.
- **Choices made after the plan.** The same-week weights do not matter: with every week counted equally the repaired
  gap is −0.53 (0.56)†. The ±60 % clip does: −1.26 (0.42), repaired −1.12 (0.41)†. The plan names no clip, so the
  unclipped number decides; both miss.

## Data

- **Trades.** Five seeds of the record config, top-3000 point-in-time, 2000-01 to 2026-06 (arm REF of
  `../ad-splice-rescale-2026-12-22/`, private): 2,970 closed longs, 886 different. The 156 below 2x averaged 2.7 %
  (median −1.5 %), the others 4.1 % (−3.6 %) (`trades_by_ratio.tsv`).
- **Listed names.** 7,722 first listings from seed 0's audit, but only from the 502 of 1,125 list Fridays† on which an
  order was placed (defect 3). "Every Friday" adds the rest.
- **Most listed names cannot be bought.** The strategy skips a name with no recent pullback low to put a stop under
  (`require_structural_stop`): 94 % of list rows and about 90 % of first listings† (`why_trades.tsv`, `why_bands.tsv`).
  "Could buy" means the others.
- **Repaired:** zero prices are dropped, and a return stops at the last close before a break in the price file†.
- **Breakout week.** The plan set the fill-week version aside. It is read here because that is the week the book
  measures.

## Why the bands come out as they do

| First listings, repaired† | Below 2x | 2 to 3x | 3 to 4x | 4x or more |
|---|---|---|---|---|
| Listings | 2,171 | 3,604 | 943 | 1,004 |
| 12-week return, mean / median, % | 3.2 / 2.9 | 2.7 / 1.8 | 0.8 / 0.6 | 1.8 / 0.4 |
| 12-week return, 10th / 90th percentile, % | −17 / 23 | −20 / 23 | −22 / 23 | −30 / 27 |
| Return to the exit, mean / share doubled, % | 4.4 / 1.0 | 4.4 / 1.9 | 3.7 / 2.3 | 4.2 / 2.4 |
| Weekly volatility / four-week run-up, medians, % | 4.2 / 10 | 4.8 / 11 | 5.3 / 14 | 6.2 / 20 |
| Heavy week had reached the breakout price, % | 13 | 24 | 27 | 37 |

(`why_bands.tsv`. "Exit" is the first weekly close below the 30-week average, after 52 weeks at the latest. The
breakout price is where our order rests, 0.5 % above the old high.)

| Explanation tested† | 2x or more minus below 2x, 12 weeks, pp (SE) | Clipped at ±60 % |
|---|---|---|
| As committed | −1.10 (0.75) | −1.26 (0.42) |
| Faulty price files: repaired | −0.42 (0.48) | −1.12 (0.41) |
| Wilder stocks: volatility, run-up and distance held fixed | −0.45 (0.47) | −0.52 (0.43) |
| Scoring: the other points held fixed | −0.56 (0.59) | −1.14 (0.48) |
| The list: similar names that did not make it | −0.03 (0.17) | −0.26 (0.14) |
| Not the breakout: heavy week below the breakout price, every Friday | −0.67 (0.40) | −1.37 (0.33) |
| Not the breakout: heavy week at or above it, every Friday | +0.26 (0.43) | −0.10 (0.40) |
| Stop rule: names it refuses | −0.20 (0.52) | −0.95 (0.44) |
| Stop rule: names we could buy (model estimate, see below) | −3.51 (1.93) | −3.80 (1.68) |

(`clean_same_week.tsv`, `why_gap.tsv`, `why_level.tsv`, `why_stop_gate.tsv`; every row after the first is repaired.)

**"Could buy" figures are model estimates.** Every one from `why_stop_gate.tsv` sets each week's baseline from all
listed names, about 90 % of them refused, plus one constant offset for names we could buy. Comparing names we could buy
only with each other in the same week is much weaker. The direct pairs were computed in the review of #3888 and have no
table here:

| 12 weeks, repaired, pp (SE) | Model estimate | Direct pairs |
|---|---|---|
| 2x or more minus below 2x, Fridays the screen read | −3.51 (1.93) | −1.23 (3.33) |
| 2x or more minus below 2x, every Friday | −4.45 (1.77) | −2.44 (2.61) |
| Breakout week, 1.5x or more minus less | −1.42 (2.49) | −0.40 (5.09) |

The signs hold; none of the direct pairs is near two standard errors.

1. **Faulty price files make most of the unclipped gap.** A takeover brings heavy volume and then ends the listing, and
   some files run on with zeros or another security's prices. Only 42 of 7,643 returns are affected, but 18 of the 21
   false losses of 80 % or more fall on names at 2x or more (`bar_defects.tsv`).
2. **Heavier volume marks a wilder stock.** Both tails widen, so the median and the clipped gap suffer while the return
   to the exit does not (+1.26 pp, SE 0.83). Volatility, run-up and distance explain about half of the clipped gap. The
   rest is all from 2018 on (−1.80, SE 0.76; +0.43 and +0.18 in the two periods before), which is unexplained and may
   be chance.
3. **The ratio is mostly not breakout volume.** When an order fills, the heavy week is a median five weeks old, and
   within a week of the fill in only 7 % of cases (635 of 886 fills could be matched to their order; `why_trades.tsv`). When listed names break out later, 19 % pass the
   book's test, while our ratio reads 2x or more on 49 %, for 34 % because of an earlier week (`why_break_shares.tsv`).
   The gap sits in names whose heavy week never reached the breakout price.
4. **Scoring does not create it.** A name below 2x needs 85 other points on average to be listed, against 77. But those
   points do not predict returns (−0.02 pp each), and names listed only thanks to the ten extra points did no worse
   than other 2x names (−0.17 pp, SE 0.83). The gap is 0.59 pp (SE 0.33) wider on the list than off it, which is not
   settled.
5. **Whether the gap is wider among names we could buy is not settled.** The model says −4.5 pp (SE 1.8) on every
   Friday, negative in all three periods; direct pairs say −2.4 (SE 2.6). It rests on 135 names below 2x, is gone at a 3x cutoff (+0.2, SE 1.9) and shrinks to −1.5 (SE 2.6) at
   the exit. Nothing in it favours a 2x floor.
6. **In the trades, the slice below 2x is an average one:** 16.6 % of entries and 14.8 % of log growth. Six winners
   make 0.277 of the 0.309 log lost with idle cash (`why_trades.tsv`).

## The measurement week

| 12 weeks, pp (SE)† | All listed | Refused by the stop rule | Could buy | Not listed |
|---|---|---|---|---|
| Listing Friday: recent minus older heavy week, every Friday | +0.20 (0.62) | +0.12 (0.65) | +1.53 (1.93) | |
| Breakout week: 1.5x or more minus less | +1.78 (0.68) | +2.03 (0.69) | −1.42 (2.49) | +0.17 (0.35) |
| Breakout week: passes the book's test minus all others | +0.81 (0.92) | +1.18 (0.93) | −5.41 (3.22) | +0.33 (0.37) |
| Breakout week: heavy only earlier minus never 2x | −1.49 (0.52) | −1.66 (0.55) | −1.07 (1.89) | −0.03 (0.46) |
| Heavy week at the breakout price minus below it, every Friday | +1.13 (0.52) | +1.13 (0.56) | +2.64 (1.64) | +1.14 (0.25) |

(`why_level.tsv`, `why_break.tsv`, `why_stop_gate.tsv`. "Not listed" names meet similar price, trend and liquidity
tests.)

- **As planned: no.** The repaired gain, +1.22, is 1.3 standard errors and fades to +0.20 when every Friday is read.
- **In the breakout week it depends on the names.** The 1.5x row is the best case for measuring there. On names the
  stop rule refuses it holds from 4 weeks to the exit (+1.0 to +3.0 pp), though clipped it fades after 12 weeks. Names
  we could buy do not show it, and breakouts we had not listed, three times as many, barely do. The book's 2x is no
  better a cut: breakouts at 1.5 to 2x averaged 4.4 %, at 2 to 3x 3.3 % (`why_break_bands.tsv`).
- **The record's own fills say the same as the names we could buy**, and are partly the same names. 103 of 886 pass the
  book's test; they made 0.1 % against 4.4 % for the rest (−4.3 pp, SE 2.2). Over the 12 weeks after the fill they did
  5.1 pp worse (SE 2.2); at 1.5x, 3.2 pp worse (SE 1.6). Selling every fill that fails would sell 30 of the 32 trades
  that made 50 % or more, about what chance gives (28) (`why_fill.tsv`, `why_fill_diff.tsv`).
- **What drags on listed names is an old week of 3x or more** (−3.5 pp, SE 0.9, against never 2x; 2 to 3x −0.6,
  SE 0.6). 82 % of the old heavy weeks sat below the breakout price.
- **Where the heavy week sat is mostly a fact about price.** Off the list, asking the same of the lightest week gives
  +0.91 (SE 0.22); on it, that check is too noisy to help (−0.17, SE 0.99). With the price's own position held fixed,
  about 0.6 pp is left for volume (SE 0.23 off the list, 0.66 on it).
- **A possible reason for the split, not tested.** The stop rule skips clean breakouts and passes names that have
  already pulled back from a recent high (`project_floor_after_breakout_pattern`). The book's test is about the first
  kind.

Traces (private inputs, no names):

- *Below 2x, large gain.* Ratio just over 1.5, from the oldest of the eight weeks, with the price falling and 20 %
  under the breakout price. Filled on 0.75x volume and held ten months for +57 % in all five seeds. A 2x floor removes
  it.
- *Very high ratio, quick loss.* Ratio 38 from three weeks earlier, when the price more than doubled in a week. Listed
  60 % above its average, filled a week later on 0.2x volume, stopped after six days at −9 %.
- *Faulty file.* Ratio 20 on a cash takeover: −100 % as committed, −5 % repaired.
- *The largest winner.* Ratio 5.2 from the week before listing, filled on 0.76x volume, +526 %. An at-fill rule would
  have sold it in its first week.

## The eight checks

| Check | Answer |
|---|---|
| 1. Estimand | What the removed entries earned, and what listed names returned over fixed horizons. Not what would replace them |
| 2. Distribution | Percentiles, share doubled, unique trades and seeds above. The clip hides the right tail |
| 3. Magnitude | 3.7 entries a year below 2x at 8.7 % of the account each†: 1 pp per position is about 0.3 % a year, 0.09 log over 26 years. The repaired gap is worth −0.04 log |
| 4. Selection | The list is a top 20 by score and mostly unbuyable; both are split out. The stop-rule split came last of many cuts, so a lone result at two SE means little |
| 5. Surface | Repaired gap at 1.75, 2, 2.25, 2.5, 3 and 4x: +0.08, −0.42, −1.08, −1.08, −1.14, −0.09 (SE 0.5 to 1.1)† |
| 6. Paired | Within the listing or breakout week; per seed for the trades |
| 7. Power | A five-seed A/B detects about 0.14 to 0.19 log (`project_path_stability_seeded_noise`), or 1.6 to 2.2 pp per replaced position. Among names we could buy, two SE is about 4 pp at the listing and 5 to 6 pp at the breakout in the model, 5 to 7 and 10 in direct pairs |
| 8. Validator parity | Not applicable, no backtest arms. Any A/B must pass `validator_diff -check V6` |

## How it fits what we know

- Confirms `project_edge_is_the_fat_tail`. No ledger entry had tested the volume floor or the lookback on
  first entries (`_ledger/2026-07-05-continuation-add-v2-surface` tested a 1.5x confirmation on continuation adds).
- Agrees with the July feature screen (`../feature-screen-2026-07-08/report-grade-F.md` l.25: volume ratio −0.45,
  SE 0.36) and `_ledger/2026-10-26-floor-refresh-sm` (names with a volume spike realised worse than what they
  displaced).
- Extends `../arc-rerun-2026-09-01/` D3: 6.5 % of fill weeks passed there (5-year cell, different order), 11.6 % here.
- **Tension with the chart audit** (`dev/notes/weinstein-chart-audit-2026-12-24.md` l.90). The difference it found is
  real, but its charts are the book's chosen examples. Across all later breakouts of listed names, passing the test is
  worth +0.8 pp (SE 0.9)†.

## What it implies next

Options; the choice is the user's.

1. **Stop here on D3.** A 2x floor could be tested without a build (`volume_ratio_exclude_range`, `screener.mli:223`),
   but nothing here justifies the runs.
2. **The measurement week is open, not next.** Our order goes in before the breakout, so using that week's volume means
   selling fills that fail or buying after the week closes, a different entry. The first is built
   (`volume_confirm_at_fill`). It would sell 88 % of fills, and an earlier one-seed test on three windows found no gain
   in profit and a smaller drawdown (`dev/notes/arc-rerun-dissection-2026-09-01.md`).
3. **What would reopen it** is a way to buy the names the stop rule refuses. The ways tried so far were closed without
   a look at breakout volume (`project_floor_after_breakout_pattern`). The measure to pre-register then is 1.5x in the
   breakout week, not 2x.
4. Counting a heavy week only if it reached the breakout price can be done at order time, but it buys after the price
   has already been there. At 0.6 pp on the 47 % of fills it would change, it is worth about 0.14 log at best, the
   least a five-seed A/B can see.
5. Keep the ten extra points, and set no volume ceiling: 11 of the 12 trades that doubled were at 2x or more.
6. N2 in #3883 (distance above the average) gets no support from a first look: +0.17 pp per ten points (SE 0.39)†. N1
   and N5 are untouched. Any screen on listed names should show those that pass the stop rule on their own.

## Strongest reason this could be wrong

Held to the exit, listed names at 2x or more did 1.26 pp better (SE 0.83), and better with any year left out (0.39 to
1.79)†. That is about +0.11 log, the plan's bar. They also hold most of the doublers: 2.1 % of listings against 1.0 %†.

The advice stands because every Friday gives +0.46 (SE 0.59), the clipped gap is −0.64 (SE 0.44), names we could buy
give −0.5 (SE 3.1)†, and the record's trades, with their real exits, give −0.07 log. The screen also cannot see
replacements: 28 % of first listings are below 2x, so a floor would reach further down the list.

## Defects found

Data (no issue found for either):

1. Some price files hold zero prices after a listing ends, another security under a re-used ticker, and splices.
   `forward.awk:15-17` and `lib.awk:3` do not guard against them. Read 1 uses realised trades and is not affected. The repair in `why.sh` is itself imperfect:
   it freezes two returns on one-day price spikes, one falsely up to +232 %. Fixing both moves the gap from −0.42 to
   −0.45 (review of #3888).
2. An exchange test symbol sits in every top-3000 list from 2018 to 2025 (`top-3000-2021.sexp:5397`). It was never
   traded.

This screen (none changes the reading):

3. The listing extract (`screen.sh:11-23`) reads only Fridays on which an order was placed, 45 % of listed names†. The plan does not say so.
   Every Friday gives −0.46 pp (SE 0.35)†.
4. `drop.awk:5,8`: the average return pools all seeds and is not recomputed when a year is left out. Idle cash earns
   nothing, though the record pays interest.
5. `trades.awk:11`: profit leaves out dividends, 0.45 % of entry below 2x and 0.38 % above†.
6. `screen.sh:15`: the by-seed table lacks the median, percentiles and winners the plan promised. `same_week.awk:7`:
   the counts include weeks with only one group, which do not enter the difference.
7. `PREREG.md`: read 3 dates the heavy week from the listing, not the breakout, and read 2 does not say that most
   listed names cannot be bought.
