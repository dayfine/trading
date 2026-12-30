# What really changed between the old record and the new baseline

29 December 2026. This describes runs that already exist. No backtest was run for it, there was no pre-registered rule to apply, and it makes no promote or reject call. No review-pack pictures were asked for and none were viewed.

Statements are facts from the files named beside them, unless marked *Inference*.

## 1. Short answer

**The strategy did not change. What changed is which stocks it may buy, and which few big winners each run happened to catch.** Account size and price data changed too, but they hardly matter.

Scaled to $100,000, the old record ends at about $960,000 on the median seed (8.9 % a year). The new baseline ends at about $630,000 (7.2 %). Averaged over the five seeds, the new one ends with 28 % less money, which is 1.35 points less a year.

- **Most of the account is the same.** About 390 trades a seed are in both runs. That is two thirds of the old record's trades and 63 % of the new one's, and they earn about the same in both. The share of money invested is the same too, in good markets and bad.
- **A few trades decide the gap.** `ADMA` (2023, +300 %) was under $5, which the live rules forbid. Losing it costs 0.28, against a total gap of 0.33. `VTIQ` (2020, +217 %) is new, adds 0.26, and is booked from a faulty price line. The two nearly cancel. The rest is mostly who had cash, or won the draw between equal scores, when `APPS`, `MSTR`, `LAD` and `FOSL` came up.
- **Account size is not the reason** (-0.01). The last price refresh is a small part (-0.04). The change of stock lists looks like most of the rest, but it is not measured well enough to tell from chance.
- **Part of the old number was not open to an account on today's rules.** Stocks the live rules forbid brought the old record 0.38, more than the whole gap. Take those trades out and the old record reads 1.77 against the new baseline's 1.82.
- **The whole gap is within the noise:** -0.33, give or take 0.42.

Use the new baseline as the yardstick. Do not read the drop as harm done by the live lists.

**How to read the numbers.** A value such as 0.33 is a natural log of final over starting money, so 0.10 is about 10 % of final money. A trade's value is what it added to that log. The five runs in each set (seeds k0 to k4) differ only in how ties between equal scores are broken. Files named `scripts/…` are in this directory.

[Sources: `scripts/26-annual.txt`, `scripts/14-classes.txt`, `scripts/44-table.txt`, `scripts/16-exposure.txt`, `scripts/34-toptable.txt`, `scripts/40-attribution.txt`, `scripts/24-noise.txt`]

## 2. What was compared

| | A, old record | B, bridge | C, new baseline |
|---|---|---|---|
| run | obs-S | ips-IP | lrr-LR |
| code | e2778c7cf | a26f78fb6 | 59cbe3c51 |
| starting cash | $1M | $100k | $100k |
| a stock must trade this much a day, to buy / to hold | $1M / $500k | $100k / $50k | $100k / $50k |
| largest order, share of a day's volume | no cap | 10 % | 10 % |
| stock lists | yearly, v12 | yearly, v13 without `BASFY` | 318 month-end lists, live rule |
| price data | 2 Nov 2026 | 23 Nov 2026 | 27 Dec 2026 |
| return %, k0 to k4 | 892 / 859 / 730 / 509 / 861 | 995 / 829 / 505 / 451 / 551 | 508 / 530 / 569 / 434 / 546 |

[Sources: the three specs and chain logs listed in section 11, `git show e2778c7cf:dev/experiments/observatory/lane.sh` line 44, `scripts/01-returns.txt`]

The fifteen log changes and three means are recomputed from the return files (`scripts/40-attribution.txt`). The specs differ only in the rows above and in the flag `index_prior_stage_from_bars`, which B sets by hand and A and C take from the code's default.

Four points about the comparison:

1. B's lists are v13 without `BASFY` (#3775), not plain v13.
2. A to B can be split. Older runs change one thing at a time (section 4).
3. B ran on an older build than A and C. The code changes since then do not touch this setup. Commit 65fed3658 says "Trading results do not change for the record config", #3910 is off by default, and #3917 only makes B's flag the default.
4. v12 and v13 rank stocks the same way, by true dollar volume. Where both hold a stock in the same year, the figure agrees within 0.1 % in 97.2 % of 69,263 cases (`scripts/27-basis.txt`). v13 adds names at all ranks, which pushes v12's thinnest names off the bottom. So v13 is a slightly shallower list than v12, and the live lists are deeper than both.

Checks that passed: the V6 validator shows 0 violations in all 50 runs used. The weekly market gate is identical in all 15 runs of A, B and C. Every run's trades, interest and costs add up to its return. No run on an S&P 500 universe is used.

## 3. Which trades carry the gap

### 3.1 By reason

A trade only one run made is sorted by why the other run did not make it:

- **List:** the other run's list did not hold the stock that day.
- **Cash:** the other run had too little cash, on the Friday or when the order filled.
- **Not picked:** it had the cash, but the stock was not among the 20 names it looked at, or lost the draw between equal scores.

| | trades a seed, earlier / later run | mean | k0 | k1 | k2 | k3 | k4 |
|---|---|---|---|---|---|---|---|
| **A to B:** list | 33.6 / 15.6 | -.156 | -.340 | -.083 | -.118 | -.006 | -.230 |
| cash | 56.6 / 60.8 | -.221 | +.157 | -.430 | -.118 | -.422 | -.293 |
| not picked | 13.0 / 46.2 | +.237 | +.383 | +.476 | -.152 | +.328 | +.150 |
| other | 2.4 / 1.8 | +.008 | -.031 | +.026 | -.001 | +.045 | +.001 |
| trades in both | 474 | -.020 | -.073 | -.022 | +.061 | -.046 | -.018 |
| interest and costs | | +.003 | +.003 | .000 | +.011 | +.001 | .000 |
| **total** | | **-.148** | +.099 | -.032 | -.317 | -.100 | -.391 |
| **B to C:** list | 46.8 / 144.6 | +.269 | +.335 | +.288 | +.341 | +.048 | +.332 |
| cash | 84.2 / 63.4 | -.149 | -.459 | -.181 | -.258 | +.015 | +.137 |
| not picked | 77.8 / 22.8 | -.332 | -.522 | -.528 | -.066 | -.076 | -.471 |
| other | 1.2 / 2.2 | -.005 | +.002 | -.035 | +.046 | -.054 | +.018 |
| trades in both | 388 | +.048 | +.070 | +.082 | +.052 | +.050 | -.016 |
| interest and costs | | -.013 | -.015 | -.014 | -.014 | -.015 | -.008 |
| **total** | | **-.183** | -.589 | -.388 | +.101 | -.032 | -.007 |
| **A to C:** list | 47.8 / 128.0 | +.053 | -.012 | +.077 | +.182 | +.002 | +.019 |
| cash | 77.6 / 60.2 | -.308 | -.329 | -.622 | -.270 | -.221 | -.100 |
| not picked | 57.0 / 35.8 | -.104 | -.182 | +.045 | -.187 | +.116 | -.310 |
| other | 3.0 / 3.6 | +.006 | +.026 | +.028 | +.019 | -.021 | -.025 |
| trades in both | 394 | +.032 | +.019 | +.067 | +.043 | +.006 | +.026 |
| interest and costs | | -.010 | -.012 | -.015 | -.003 | -.014 | -.008 |
| **total** | | **-.331** | -.490 | -.420 | -.216 | -.132 | -.398 |

[`scripts/33-nets.txt`, `scripts/44-table.txt`, `scripts/04-split.txt`. Rows can miss a total by .001 or .002 through rounding.]

The other reasons hardly matter:

- The lower liquidity floor let in about four trades a seed, worth +.004 together (`scripts/42-extras.txt`).
- The 10 % cap blocked one trade on one seed (-.012), and a missing chart stop is worth .010 at most (`scripts/31-cause3.txt`).
- Refreshed prices barely moved the trades both runs made ("trades in both" above).

### 3.2 The largest trades, seed by seed

L = list, C = cash, P = not picked, O = already held or an older order. Each value is the effect on the later run. [`scripts/35-perseed.txt`]

| | lost by the later run | gained | all other one-sided trades |
|---|---|---|---|
| **A to B** k0 | `HURN` -.095 L, `SBUX` -.071 C, `IPHI` -.059 L, `CONNQ` -.056 L, `SGEN` -.055 C | `APPS` +.288 C, `CLS` +.217 P, `TIBX` +.086 P, `NAVBQ` +.066 L, `JNS` +.049 C | -.201 |
| k1 | `APPS` -.308 C, `SK` -.076 C, `ARCH` -.070 P, `ATML` -.050 P, `NJDCY` -.040 L | `MSTR` +.271 P, `CLS` +.219 P, `NAVBQ` +.067 L, `BHC` +.051 P, `REGN` +.046 P | -.119 |
| k2 | `NFLX` -.220 P, `LAD` -.143 C, `GDI1` -.043 C, `NJDCY` -.039 L, `TLND` -.033 C | `NAVBQ` +.068 L, `REGN` +.047 P, `OPSW` +.038 C, `TNXP` +.036 P (a loss avoided), `HURN` +.033 C | -.132 |
| k3 | `LAD` -.145 C, `FOSL` -.100 C, `SKX` -.054 C, `GDI1` -.043 C, `WING` -.042 C | `CLS` +.218 P, `NAVBQ` +.065 L, `CHDN` +.046 C, `TNXP` +.036 P, `ATI` +.029 O | -.066 |
| k4 | `NFLX` -.210 P, `IPHI` -.059 L, `SKX` -.055 C, `SGEN` -.054 C, `STEC_old1` -.046 C | `CLS` +.218 P, `TIBX` +.084 P, `RPRX` +.056 P, `AMED` +.053 C, `OPSW` +.038 C | -.398 |
| **B to C** k0 | `APPS` -.288 C, `MSTR` -.246 P, `ADMA` -.236 L, `CLS` -.217 P, `TIBX` -.086 P | `VTIQ` +.262 L, `TRGT` +.134 L, `OGZPY` +.118 L, `HURN` +.093 L, `LQDT` +.085 L | -.266 |
| k1 | `MSTR` -.271 P, `ADMA` -.238 L, `CLS` -.219 P, `LAD` -.143 C, `FOSL` -.097 P | `VTIQ` +.262 L, `TRGT` +.134 L, `OGZPY` +.119 L, `LQDT` +.085 L, `HOV` +.073 L | -.161 |
| k2 | `ADMA` -.278 L, `LGND` -.124 P, `FOSL` -.095 P, `SK` -.079 L, `NAVBQ` -.068 L | `VTIQ` +.262 L, `NFLX` +.243 P, `TRGT` +.134 L, `OGZPY` +.123 L, `LQDT` +.087 L | -.142 |
| k3 | `APPS` -.312 C, `ADMA` -.236 L, `CLS` -.218 P, `SK` -.079 L, `BGO` -.067 L | `VTIQ` +.266 L, `NFLX` +.247 P, `LAD` +.142 C, `TRGT` +.134 L, `OGZPY` +.130 L | -.076 |
| k4 | `ADMA` -.236 L, `CLS` -.218 P, `LAD` -.143 P, `FOSL` -.095 P, `TIBX` -.084 P | `VTIQ` +.265 L, `NFLX` +.243 P, `TRGT` +.134 L, `OGZPY` +.129 L, `HURN` +.092 L | -.071 |

A to B is mostly a lottery over who caught `APPS`, `CLS`, `MSTR`, `NFLX` and `LAD`. B to C is `ADMA` and `CLS` lost against `VTIQ`, `TRGT` and `OGZPY` gained, plus the same lottery.

### 3.3 Old record against new baseline

| stock, decision date | trade result | seeds | effect, mean | why only one run has it |
|---|---|---|---|---|
| *only the old record* | | | | |
| `ADMA` 2023-08-18 | +300 % | all | -.276 | off the live list, under $5 |
| `APPS` 2020-06-12 | +526 % | k1 k3 | -.124 | no cash: `VTIQ` was a third of the account |
| `LAD` 2012-08-10 | +117 % | k1 k2 k4 | -.086 | no cash on k1 and k2; on k4 it lost the draw, by elimination |
| `FOSL` 2010-08-13 | +83 % | k1 to k4 | -.076 | **untraced**: 26 to 40 % cash, nothing placed, shortlist not saved |
| `SK` 2010-05-28 | +105 % | all | -.076 | off the live list: foreign share line with a faulty price |
| `BGO` 2003-07-11 | +103 % | all | -.066 | off the live list, under $5 |
| `MSTR` 2020-09-18 | +303 % | k0 | -.053 | **untraced**, most likely lost the draw |
| `SKX` 2014-03-07 | +54 % | four | -.043 | no cash, 86 to 95 % invested |
| `SGEN` 2019-10-11 | +40 % | four | -.043 | an older order took the cash on the day it filled |
| `WING` 2017-05-12 | +51 % | all | -.042 | no cash, 96 to 99 % invested |
| `GDI1` 2005-08-12 | +60 % | all | -.041 | no cash, 93 to 95 % invested |
| `CPE` 2010-02-19 | +42 % | all | -.038 | off the live list, under $5 |
| `VICR` 2021-07-23 | +21 % | all | -.030 | not among C's 20: more names graded, tied score |
| *only the new baseline* | | | | |
| `VTIQ` 2020-03-13 | +217 % | all | +.264 | too thin for the yearly list |
| `TRGT` 2009-07-31 | +100 % | all | +.134 | same |
| `OGZPY` 2004-09-17 | +197 % | all | +.124 | not in the old record's stock data at all |
| `LQDT` 2020-08-28 | +117 % | all | +.086 | too thin for the yearly list |
| `HOV` 2019-09-27 | +53 % | all | +.072 | same |
| `NFLX` 2010-02-12 | +239 % | k3 | +.050 | draw between equal scores |
| `TNXP` 2025-06-06 | -25 % | all | +.036 | a loss only the old record took |

[`scripts/34-toptable.txt`, `scripts/21-trace.txt`]

The gains are concentrated on both sides. The new baseline's five largest own trades add .68, more than the .59 all its own trades add, so its other 223 a seed lost money together. The old record's five largest add .64 of its .94 (`scripts/45-topsum.txt`).

### 3.4 Traces, end to end

[`scripts/21-trace.txt`, `scripts/22-cut.txt`, run logs]

- **`ADMA`, measured.** A and B placed it on 18 August 2023 on all five seeds, bought on 19 December, and sold on 23 December 2024 for +300 % at 9 to 10 % of the account. C's list did not hold it because it was under $5. C had 58 % cash that day and placed two other orders. The cause is the list rule.
- **`VTIQ` and `APPS`, measured.** C bought `VTIQ` in March 2020 on all five seeds. By 12 June it was 34 to 35 % of the account, and 7 to 13 % was in cash. That Friday `APPS` was among C's 20 on four seeds and was turned down for cash each time. On the fifth nothing was placed. A bought it on k1 and k3 and was itself short of cash on the other three. So the faulty winner is also why the new baseline has no `APPS`.
- **`SGEN`, measured.** Both runs placed it on 11 October 2019. In C an order for `GWRE`, waiting since 27 September, filled the same day and left 12 to 13 % cash for a 14 % order. The log reads "portfolio rejected fill for SGEN".
- **`LAD`, partly measured.** A bought it on all five seeds. C bought it on k0, and on k3 a week later. C had 12 % cash on k1 and 6 % on k2 for a 14 % order (measured). On k4 it had 25 % cash and placed nothing. `LAD` had the lowest score in the 20, so it most likely lost the draw (by elimination).
- **`CLS`, 30 June 2023, +231 %.** Only B has it, on four seeds, as the last of its 20. It is not in C's recorded 20 on any seed: C graded 285 names that day against 250, and others took the place (measured). For A the reason comes from its stand-in (section 3.5).
- **`MSTR`, not settled.** A caught it on k0, B on k0 and k1, C never. C had 40 to 48 % cash and placed nothing. `MSTR` had the lowest score that still made the 20, with seven names tied there. Refreshed prices are not the reason: lru-REF bought it on the December data on the same two seeds. The draw is the likely cause, but it is not recorded.

### 3.5 How sure the reasons are

Of the .94 the old record earned in trades the new one lacks, .83 is traced to a direct record: the list file, the run log, the cash balance or C's own decision log. The other .12 is by elimination. C had the cash, placed nothing, and its shortlist was not saved (`scripts/31-cause3.txt`).

Limit: the old record saved no decision log. Where the question is why *A* lacked a trade, I used ns-F-1M, which has the same lists, settings and seeds but the earlier market gate. That covers `CLS`, `APPS` on k0 and most "not picked" gains in A to B.

About 27 % of all orders in B and C had exactly the lowest score that made the 20, usually with four or five names tied there (`scripts/22-cut.txt`). *Inference:* roughly a quarter of the trades depend on the draw.

### 3.6 What the split can and cannot bear

**It cannot tell you whether lists or luck did it.** As booked, the list change nets +.05 and stocks on both lists net -.41. Take out the five largest trades of each sign in each group and they read -.14 and -.18. Without `ADMA` alone the list effect is +.33; without `VTIQ` alone it is -.21 (`scripts/37-perturb.txt`).

**What is steady is that new names replace old ones.** On an average Friday C has 8.9 % of its money in stocks the old list did not show; A has 4.5 % in stocks the live list does not show. Those 4.4 extra points come almost exactly out of C's other own picks (8.9 % against 13.0 %). Shared trades and cash take the same share in both (`scripts/36-crowd.txt`). The deeper lists did not put more money to work. They changed what it was in.

**The typical trade is no worse.** Among stocks on both lists, the median result is -3.1 % for the trades only A made and -2.9 % for the trades only C made. The averages differ, +4.9 % against +1.6 %, and that is a few big winners (`scripts/14-classes.txt`).

*Inference:* most of this looks like luck in who had cash when the big ones came. I cannot rule out a real cost. Deeper lists do take money away from stocks both lists hold, and in this one history those did better.

## 4. Size, lists or prices

Each row changes one thing, using runs that already exist, except where the row says otherwise. [`scripts/40-attribution.txt`; error from `scripts/24-noise.txt`; run names are explained in section 11]

| step | runs | k0 | k1 | k2 | k3 | k4 | mean | ± (years as the unit) |
|---|---|---|---|---|---|---|---|---|
| account size, floors, cap | ns-F-1M to ns-P-100k | +.028 | -.012 | .000 | +.004 | -.080 | **-.012** | .035 |
| v12 to v13, lists **and** price data | ns-P-100k to udr-S3 | +.068 | -.260 | -.365 | -.222 | -.352 | **-.226** | .203 |
| `BASFY` taken off v13 | udr-S3 to sa-S3 | .000 | .000 | +.061 | +.044 | +.063 | +.034 | .022 |
| November to December price data | ips-REF to lru-REF | -.148 | +.040 | .000 | +.023 | -.097 | **-.036** | .083 |
| yearly v13 to month-end live lists | lru-REF to lru-LR | -.444 | -.283 | +.093 | -.056 | -.027 | **-.143** | .433 |
| two later code settings, old lists against new | see below | +.006 | +.095 | -.006 | +.075 | +.095 | +.053 | |
| **A to C** | | -.490 | -.420 | -.216 | -.132 | -.398 | **-.331** | .419 |

The two settings are the 40-week Momentum Index and the index's previous stage. A, B and C all have both, but the one-step runs came earlier. Taking them off on the v12 lists is worth +.243. Putting them back on the later lists costs -.190.

The same steps for each half:

- **A to B (-.148):** -.012 for size, -.226 for v12 to v13, +.034 for `BASFY`, +.056 for the settings.
- **B to C (-.183):** -.036 for prices, -.143 for lists, -.003 for the settings.

**What stays confounded:** only the v12 to v13 step, where lists and price data changed together. The trades point to the lists: stocks v13 dropped cost -.168, stocks it added -.006, and trades in both runs -.012 (`scripts/12-restate.txt`). The dropped stocks are the thin bottom of v12, such as `MOV`, `HURN`, `IPHI`, `HCI` and `ENB`. That is evidence, not a clean separation.

**The one cheapest run that would separate it:** the new baseline's code, settings and December data, with the old v12 yearly lists, five seeds.

- Against C it gives the full effect of the lists with nothing else changed. Against A it gives prices plus account size, and size is known to be about nothing.
- It needs about 11 hours of machine time in all: 2.0 to 2.6 hours and about 6 GB a seed, from the lru-REF chain logs.
- 289 of the 9,185 names on those lists are missing from the December data, many of them old tickers (`scripts/43-union.txt`, lists of 1999 to 2025). A traded eight of them, worth between -.024 and +.015 a seed (`scripts/46-oddlines.txt`), so a declared exception would do.
- I would not expect it to settle much: the error on a list change is .2 to .4.

## 5. Is it larger than noise?

No. [`scripts/24-noise.txt`, `scripts/41-trimse.txt`]

| | gap | ± (years) | t | still negative when years are resampled | seeds negative |
|---|---|---|---|---|---|
| A to B | -.148 | .209 | -0.7 | 76 % | 4 of 5 |
| B to C | -.183 | .425 | -0.4 | 66 % | 4 of 5 |
| A to C | -.331 | .419 | -0.8 | 79 % | 5 of 5 |

- An error of .42 is about 1.7 points a year. The gap is 1.35.
- Counting each distinct trade once gives the same answer: -.353 ± .533 for the 906 trades only one run made. Dropping the largest trades of each sign, up to 40 a side, keeps the sign but never takes t beyond -1.3.
- **Five of five seeds is not five votes.** The seeds share one market history and about two thirds of their trades. The largest one-sided trades are the same on every seed: `ADMA`, `SK` and `BGO` on one side, `VTIQ`, `TRGT`, `OGZPY`, `LQDT` and `HOV` on the other. Each of them counts once.
- One step is measured tightly: account size, -.012 ± .035. An effect beyond about .1 either way is unlikely, on the v12 lists.

## 6. How the new baseline behaves differently

**Returns by era.** Lower in all three, by a similar amount. [`scripts/15-years.txt`; median seed, %]

| | A | B | C | A to C, log |
|---|---|---|---|---|
| 2000 to 2008 | +52 | +31 | +33 | -.10 |
| 2009 to 2016 | +224 | +194 | +186 | -.14 |
| 2017 to mid-2026 | +79 | +99 | +66 | -.09 |

Inside the eras a few names decide it. [`scripts/39-bignames-by-year.txt`; mean log]

| | A | C | gap | measured names behind it |
|---|---|---|---|---|
| 2000-02 | -.063 | -.087 | -.024 | |
| 2003-07 | +.518 | +.453 | -.065 | |
| 2008-09 | .000 | +.123 | +.123 | `TRGT` +.136 |
| 2010-13 | +.801 | +.585 | -.216 | `LAD` -.087, `SK` -.075, `FOSL` -.060, `CPE` -.038 |
| 2014-17 | +.530 | +.479 | -.051 | |
| 2018-19 | +.009 | -.038 | -.047 | |
| 2020-21 | +.368 | +.630 | +.262 | `VTIQ` +.263, `LQDT` +.086, `APPS` -.124, `MSTR` -.053 |
| 2022-23 | -.132 | -.191 | -.058 | |
| 2024-26 | +.117 | -.138 | -.255 | `ADMA` -.272 |

**Drawdown.** The depth is about the same. The timing is not. [`scripts/17-dd.txt`]

- Worst fall, k0 to k4: A 39 / 34 / 27 / 31 / 26 %, C 31 / 35 / 32 / 34 / 30 %.
- In A four of the five came in 2021 to 2023, and three of those recovered in 2024.
- In C four of the five hit bottom in June 2026, the last month of the test. None has recovered, and four of five seeds have made no new high since 2021.
- The old record is not at a high either. Seeds k1 to k4 have been 22 to 24 % down since November 2024, and k0 never regained its 2021 high.

**Money invested.** The same. [`scripts/16-exposure.txt`; median seed, % of the account, A / B / C, split by the strategy's own market gate, which is identical in all three]

| | all Fridays | bullish | neutral | bearish |
|---|---|---|---|---|
| 2000-26 | 54.0 / 53.7 / 54.5 | 62.6 / 62.3 / 62.7 | 53.1 / 52.5 / 54.9 | 22.5 / 23.1 / 22.0 |
| 2000-08 | 46.4 / 43.1 / 47.6 | 60.1 / 57.9 / 64.5 | 48.2 / 44.7 / 50.5 | 23.6 / 22.2 / 22.6 |
| 2009-16 | 59.7 / 60.0 / 57.7 | 62.4 / 62.5 / 60.3 | 67.1 / 68.0 / 63.5 | 28.5 / 26.4 / 26.9 |
| 2017-26 | 56.8 / 58.6 / 58.8 | 63.4 / 64.7 / 64.3 | 47.3 / 48.9 / 52.9 | 15.7 / 20.1 / 19.1 |

**Winners and losers.** The number of doublers is the same, and so is the gain from them. The new baseline has more losing trades and fewer in the +50 to +100 % range. [`scripts/13-bysize.txt`; trades a seed, log]

| a trade's own result | A | C |
|---|---|---|
| +100 % or more | 7.2, +1.09 | 7.4, +1.09 |
| +50 to +100 % | 18.2, +1.10 | 15.0, +0.94 |
| +20 to +50 % | 46.2, +1.37 | 49.2, +1.41 |
| 0 to +20 % | 162.6, +1.18 | 167.6, +1.26 |
| -10 to 0 % | 209.2, -1.25 | 229.8, -1.37 |
| below -10 % | 135.8, -1.53 | 152.0, -1.70 |

**Kinds of stocks.** Thinner and cheaper. [`scripts/19-kinds.txt`, `scripts/17-dd.txt`]

| | A | B | C |
|---|---|---|---|
| trades a seed | 579 | 598 | 621 |
| under $5 a share | 2.2 % | 1.9 % | 0.1 % |
| under $20 a share | 22.3 % | 21.6 % | 29.2 % |
| trading under $5M a day | 18.0 % | 15.2 % | 30.3 % |
| median trading a day | $20.6M | $21.3M | $13.3M |
| win rate, median seed | 40.4 % | 39.3 % | 38.4 % |
| average days held, median seed | 87 | 85 | 82 |

- The 128 trades a seed in newly visible stocks were held 66 days against 87 for shared trades, and won 33 % against 40 % (`scripts/42-extras.txt`). That difference is not solid: counted by distinct trade the win rate is 36.6 % ± 3.4 (`scripts/24-noise.txt`).
- Sector shares are nearly equal, except that real estate goes from 1.6 % to nothing because the live rules leave it out. About 30 % of trades have no sector label in any run, so the sector read is weak.

**Could a real $100,000 account on the live rules have made the old record's extra return?** Partly, and not enough to keep the gap. [`scripts/20-unlisted.txt`, `scripts/42-extras.txt`]

- **.38 of the .94 came from stocks the live lists do not hold.** That is .26 under $5, .05 foreign or other excluded types (mostly `SK`), .04 under $1M a day, .02 real estate and .02 other. The under-$5 part is two trades, `ADMA` and `BGO`. The other 19 such stocks lost the old record .09.
- **.56 came from stocks the live lists do hold.** An account could have bought them with free cash and the right draw. Of that, .22 was in trades at least one of the new baseline's five seeds did make, and .34 in trades none of them made.
- **Size was no obstacle.** At $100,000 the median position is 0.13 % of the stock's daily trading (`dev/experiments/nav-scale-participation-2026-11-23/READ.md`).

The subtraction cuts both ways. Without the stocks the old list did not show, the new baseline reads 1.38. On stocks both lists hold, the old record is ahead, 1.77 to 1.38. Nothing in the rules explains that lead. It is also subtraction, not a re-run: freed cash would have bought something else.

## 7. What to conclude, and what not to

Conclude:

1. The new baseline is the number to use. It buys what the live picks may buy. Its five seeds make 6.5 to 7.4 % a year, below the S&P 500 with dividends (8.2 %) on every seed. The old record was above it on four of five. [`scripts/26-annual.txt`; `dev/experiments/live-rule-rerun-2026-12-28/RESULT.md` lines 112 to 134]
2. The old number is not a target you could have reached. Part of it was stocks the live rules forbid. About .11 of it was trades in lines that do not belong on a US stock list, mostly `SK` at a faulty price (`scripts/46-oddlines.txt`).
3. Whether the account is $100,000 or $1M made no difference on the old lists.
4. The return still hangs on six to eight doublers a seed, and which ones you get is partly a draw.

Do not conclude:

1. That the live lists made the strategy worse. The data cannot show that.
2. That the $5 rule should go. The case for that is two trades.
3. That the strategy broke or faded between the two dates. The rules are the same.
4. That a $1M account could trade the new baseline's thinner stocks. That was not tested.
5. That the new number is exact. `VTIQ` alone moves the new baseline's median return between about 390 % (trade removed) and 660 % (trade priced at `NKLA`), and the gap between -.60 and -.15. [`scripts/26-annual.txt`; `scripts/37-perturb.txt`; private `dev/experiments/live-rule-rerun-2026-12-28/reading-scripts/b31_defects.out`]

This design cannot say whether the old settings had been fitted to the old lists. That was not tested.

## 8. How it fits what we know

- **Confirms** `project_universe_depth_audit` ("depth displaces, doesn't add"), now measured in money at nearly one for one. The stocks that note names as deciding the sign, `APPS`, `MSTR`, `CLS` and `ADMA`, are the ones found here.
- **Confirms** `project_edge_is_the_fat_tail` and `project_26y_path_noise_floor` (one list name once moved the end value by .204).
- **Confirms** `project_nav_scale_participation` and ledger `2026-11-23-nav-scale-participation`: no size effect at $100,000.
- **Adds to** `project_live_rule_universe` and ledger `2026-12-28-live-rule-rerun`. Their reading, that +859 % to +530 % is a change of what is measured, stands. This says what is inside it.
- **Refines** `project_trait_y_low_price`. Cheap stocks do hold the odd monster, but the other 19 under-$5 names here lost money.
- **Contradicts two merged write-ups, corrected in the same change as this file:**
  - `dev/experiments/live-rule-universe-2026-12-27/RESULT.md` lines 370 and 411 give "under $5" as a reason a stock was off the yearly list. The yearly lists have no $5 rule: `ADMA`, `BGO`, `CPE`, `SIRI` and `KSL` were under $5 on the list's own date and were on it (`scripts/25-list5.txt`). `TRGT` was off because it was too thin: over the 60 calendar days to the list date it traded under a tenth of the dollar volume the last name on the list had.
  - `dev/experiments/universe-depth-rerun-2026-11-26/RESULTS.md` lines 441, 583 and 585 blame a new true-dollar ranking for `HURN` and `IPHI` leaving the top 3000. Their dollar volume is the same in v12 and v13. They fell because names were added above them.

## 9. What it implies next

Options, not a plan.

- **Nothing, stop here.** No decision hangs on the split, and the run that would sharpen it is unlikely to beat the noise. This is what I would do.
- **Fix the symbol change behind `VTIQ`.** It is the largest known fault in the new baseline, about +.18 before knock-on effects. It also decides who had cash in June 2020, so the baseline would need a re-run.
- **Save the 20-name shortlist on Fridays when nothing is placed.** This is a logging change with no effect on trades. It would replace the elimination step in the next comparison like this.
- **Run the separating arm** from section 4, if the list question has to be answered.

Nothing here supports going back to the old lists, dropping the $5 rule or changing the account size.

## 10. Defects found

1. **`VTIQ`** in C, decided 2020-03-13, sold 2020-07-13 on a placeholder bar after it became `NKLA` on 2020-06-04. Understated by about .18. Known: live-rule-rerun `RESULT.md` line 54, #3239.
2. **Lines that do not belong on a US stock list,** on the yearly lists: `SK` 2010-05-28 (+.076 in A on all seeds, faulty price), `STEC_old1` 2010-07-02 (+.028), `GC` 2020 (a gold future), `LACO` 2020, `NKRSF`, `DPM`, `KSL` 2011. Together +.11 in A (`scripts/46-oddlines.txt`).
3. **`BASFY`,** bar of 2017-10-06 (#3775). It is still on the v12 lists, but A never traded it. udr-S3 did, on k3 and k4, for -74 %.
4. **Split errors in the older price data:** `ON` 2006-12-28, `RGR` 2010-05-20, `CMRE` 2012-10-03, `BFH` 2004-03-10. The fills are off today's bars by one constant ratio.
5. **`TGOPY`,** ordered on 2025-10-24 in both B and C. B filled on 4 November and was stopped out on 13 November at -22 %. C filled on 28 October and sold on 10 November at -2 % (`scripts/46-oddlines.txt`). No cash refusal is logged in B, so revised recent prices are the likely cause. Not traced.
6. **`entries.tsv` holds no shortlist for Fridays without an order.** The old record has no decision log at all.
7. **The Friday screen does not see cash from stops that sold that same Friday** (`trading/trading/simulation/lib/simulator.ml`, `_process_step_day`). Cases in C: `SIMO` 2021-12-17 (k3, k4), `ELV` 2002-05-31 (k1 to k3), `AZO` 2013-11-08 (k0, k1). Small, on the careful side, and the same in all runs.
8. **289 names on the v12 lists are missing from the December data.** A traded eight of them.
9. **The wrong sentences in the two write-ups** in section 8, now corrected.

## 11. Files and limits

**Limits.** One market history and five seeds. Taking trades out is not a re-run. A's missing decision log is filled by a stand-in. 0.12 of the old record's own gains is explained by elimination only.

**Run names.**

| name here | directory under `dev/experiments/` |
|---|---|
| A, obs-S | `observatory/runs/e2778c7cf/S/` (private repo) |
| ns-F-1M, ns-P-100k | `nav-scale-participation-2026-11-23/` |
| udr-S3 | `universe-depth-rerun-2026-11-26/` |
| sa-S3 | `scoring-axes-2026-12-07/` |
| ips-REF, and B = ips-IP | `index-prior-stage-2026-12-26/` |
| lru-REF, lru-LR | `live-rule-universe-2026-12-27/` |
| C, lrr-LR | `live-rule-rerun-2026-12-28/` |

**Specs.** A `dev/experiments/record-kseed-2026-10-27/specs/rk-kK.sexp`, B `dev/experiments/index-prior-stage-2026-12-26/specs/ips-IP-kK.sexp`, C `dev/experiments/live-rule-rerun-2026-12-28/specs/lrr-LR-kK.sexp`. Chain logs are `results/k0/chain-k0.log` in the same directories, and in `live-rule-universe-2026-12-27` and `nav-scale-participation-2026-11-23`.

**Private trade tables**, in the `trading-results` repo at `results/kK/<run>-kK-s0-*` in the directories above. First eight characters of the md5 of `trades.csv`, k0 to k4:

| | k0 | k1 | k2 | k3 | k4 | recorded in |
|---|---|---|---|---|---|---|
| A | b743f608 | 01407e5b | f42b6699 | 3b80e03f | 7ceef6c9 | `dev/experiments/observatory/reads/half-ticket-scripts/inputs.md5` |
| B | ce7d6a77 | 3cdcca6f | a0f86f4e | 7ce7f7cd | a0e98d15 | `ips-IP-kK-s0-trades.md5.txt` |
| C | b4dc7ba4 | f280e883 | 8041c82a | 6154ed8a | bdaa71e6 | `lrr-LR-kK-s0-trades.md5.txt` |

`private-manifest.md5` files, k0 to k4: index-prior-stage ab8b30ab aeaccad6 f654744e 96af5824 c7ca7758; live-rule-rerun fcb1a439 37740146 bc4298a7 04dd0e45 679043a9; live-rule-universe 99c63b28 767a73db 3a492985 e9a83b2e ada94987.

**Scripts.** `scripts/NN-*.sh`, each with a matching `.txt` output where quoted; paths are set in `scripts/bon-env.sh`. `28-named` (dollar volume by name) and the priced daily marks the scripts write to `BON_WORK` are private and not committed. The final cause table is `31-cause3`; `08-why`, `23-cause` and `30-cause2` are earlier versions: do not quote them. Run the first two, because later scripts read the files they write; nothing reads what `30-cause2` writes.

**A shortcut in two scripts.** `18-names.sh` and `20-unlisted.sh` get true volume by dividing by every later split. The list builder does so only when the split shows in the price and the volume (`trading/analysis/data/universe/lib/dollar_volume_basis.mli`). A few names therefore get the wrong reason in `20-unlisted.txt`, `OGZPY` among them. The review of this PR recomputed both under the builder's rule: no total by reason quoted here changes, the section 6 medians move by at most $0.3M and the shares by at most 0.2 points.
