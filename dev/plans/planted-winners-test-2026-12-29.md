# Planted big winners (plan and pre-registration, 2026-12-29)

User approval: 2026-12-29 ("Build it"). Written before any planted market was generated or any backtest run on one.
Follows step 4 of `no-trend-market-test-2026-12-28.md` and reuses its generator and run kit.

## Question

The strategy's profit comes from a handful of big winners. When a big winner is there, how often does the strategy buy it, how much
of the advance does it keep, and which rule drops the ones it misses?

On real data the list of winners is chosen after the fact, so the count depends on how "winner" is defined (#2490). Here we
place them ourselves, so the right answer is known.

It cannot say whether the strategy makes money in real markets, or how common each kind of winner is there. We choose both.

## The market

The no-trend market (500 stocks, 13 years, 10 traded), with two additions. Both are off by default, and with both off the
output for a given seed stays byte-identical to today's.

1. **A rising index.** The market factor drifts up 8 % a year; every series gets its beta's share. Without it the market filter was
   Bearish in 59 % of weeks and would hide every other rule.
2. **Planted winners.** 80 of the 500 stocks each get one advance, 20 in each of four kinds. Start dates are spread evenly at
   random over the traded window, leaving room for the advance to finish. No stock gets two.

| kind | before the start | start week | advance |
|---|---|---|---|
| textbook, 3x | 40-week base: own volatility halved, no own drift | +10 % own drift, volume x2.5 | to 3x over 52 weeks |
| textbook, 8x | same | same | to 8x over 78 weeks |
| plain, 3x | nothing special | no jump, no added volume | to 3x over 52 weeks |
| plain, 8x | same | same | to 8x over 78 weeks |

The multiple is the planted drift alone; each stock's own noise comes on top. After the advance the drift returns to zero.
Textbook winners have what the book asks for: a base, a breakout and volume. Plain ones rise just as far without them. The gap between
the two is what the book's entry pattern costs or saves when it is absent.

The generator writes `planted.csv` (symbol, kind, window kind, the start, half-way and end dates, and the closes on the eve of the start, the half-way date and the end date). Nothing in the backtest reads it.

**Placebo.** Each of the 420 ordinary stocks gets one fake window, drawn the same way. The rate at which the strategy holds those is
what chance alone would catch.

## The run

20 markets, seeds 100-119, with the no-trend kit's spec (live-rule config, fixed list, no cash interest, no dividends),
tie seed = market seed, and `--emit-candidates` on. Practice uses seeds 1000 and up only.

## Measures, fixed now

- **Caught:** bought on or after the start date and before half of the planted log advance has passed.
- **Kept:** the sum over the stock's trades of log(exit / entry), restricted to the advance window, divided by the log price change
  over that window. Reported for caught winners, and with zero for missed ones.
- **Where a miss stopped:** the furthest step the stock reached in any week before the half-way date, in this order: not in the log at all, market filter,
  breakout check (with its sub-reason), sector, grade, top-20 cut, stop check, cash or position limits, order placed but not
  filled. Each miss is counted once. A stock already held at the start is its own row, neither caught nor missed.
  Details settled while building the counter, before any run:
  - Weeks before the start are ignored. A stock sold on the start day counts as held at the start.
  - In Bearish weeks the log has no long rows, so a stock that is not in the log counts as stopped by the market filter only when
    every week of its window up to half-way was Bearish. Otherwise it stays "not in the log at all".
  - "Dropped after the top-20 cut" (liquidity, recency, delisting, falling average) is its own step between that cut and the stop check.
  - An order placed before the start and still waiting hides the stock from the log. Such stocks are flagged and counted separately.
  - An order placed before half-way but filled later is a miss at "placed but not filled".
  - A trade held past the end is valued at the window's last close. Kept is blank when the stock did not rise over the window.
  - Chance leaves some planted winners with little or no gain, and a ratio over a tiny move explodes. The kept figure the reading uses is
    therefore pooled: the sum of kept log gains over the sum of log price changes, over the caught winners of each kind in a market.
  - The stated multiples are expected values. On three practice markets the pooled means were 3.2 and 7.8 (textbook) and 3.1 and 9.6 (plain).

Rates are averaged over markets, with a 95 % bootstrap interval over the 20 markets (10,000 resamples).

## Reading, fixed now

| Result | Reading |
|---|---|
| textbook catch rate not above the placebo rate (interval of the difference contains 0) | the entry rules do not find the pattern they were built for: look for a defect first |
| textbook clearly above placebo | the rules work as intended; the miss table shows the price |
| one step holds at least 30 % of textbook misses, interval lower end above 20 % | that step is the **main leak** and gets a follow-up |
| no step does | no single leak; no follow-up on entries |
| caught winners keep under a third of the advance on average | the exits are the larger problem, whatever the miss table says |

**No rule is changed on this result.** A main leak only earns a screen on real data, checked first against what is already closed: a longer
shortlist, a looser stop search and monthly lists were all tried without a reliable gain.

Void, not a result: any market with a crashed run; a textbook group whose mean realised multiple is outside half to double its target;
or a median market with the filter Bearish in over 40 % of weeks. In the last case the index drift is raised once, on practice
seeds, before any test market is run.

## Order of work

1. Generator: index drift, planted winners, `planted.csv`, tests. PR with full review.
2. Counter and run kit under `dev/experiments/`, tried on practice seeds.
3. Run on the Mac, read against the tables above, results PR.

## Amendment 1 (2026-12-29, before any test market was run): the index drift is 12 % a year

The 8 % drift was void on practice seeds 1000-1003: the filter was Bearish in 43 % of weeks in the median market (29, 38, 48 and 52 %).
The one raise allowed above was used. At 12 %, on practice seeds 1000-1007, the median is 36 % (23, 26, 29, 34, 39, 39, 40 and 52 %), and
the textbook groups' mean realised multiples are 3.3x and 8.7x against targets of 3x and 8x. The test runs at 12 %; every other setting
and every reading rule is unchanged. The margin is thin, so the test's own 20 markets can still come out void. No second raise is allowed.
Catch and miss figures were printed for the practice markets too, but the drift was chosen on the void check alone.
