# Planted winners: what the strategy catches, keeps and drops in made-up markets

**Status.** Reading of the finished run, 2026-12-29. 20 made-up markets (seeds 100 to 119), every run
exit 0, all on commit f2c04672e.

**Settings.** The live-rule record's (`dev/experiments/record-live-rule-2026-12-28/`), not main's defaults; the full set is
in `results/pw-*-params.sexp`. The difference matters here: the record skips a stock with no usable chart stop
(`require_structural_stop` on, off by default), and that setting is why the stop check can be the largest leak. Two settings differ from the record: interest on cash and
dividend crediting are off, because these markets have neither.

**Rules.** Fixed before the run in `dev/plans/planted-winners-test-2026-12-29.md` (#3952), as amended before the run by
`dev/experiments/planted-winners-2026-12-29/README.md` (#3961). They are applied here as written.

**Where the numbers come from.** `results/` is `dev/experiments/planted-winners-2026-12-29/results/` (committed).
`out/x.txt` is `scripts/out/x.txt` in this folder, printed by `scripts/x.sh`.

**Words used.**

- *Textbook winner*: a planted big rise (3 times in a year, or 8 times in 18 months) that starts after a calm 40-week
  stretch with one heavy-volume week. *Plain winner*: the same rise with neither.
- *Ordinary stock*: one of the 420 stocks per market without a planted rise. Each gets a made-up window of the same
  length as a winner's. The plan calls these placebos.
- *Caught*: bought on or after the start week and before half of the planted rise had happened ("half-way").
  *Kept*: the share of the stock's rise over its whole window, in logs, that our trades earned.
- *Entry level*: 0.5 % above the highest high of 8 to 51 weeks ago. *Usable stop*: the stop rule needs a low made
  *after* the 90-day high, at least 8 % under it, that puts the stop at most 15 % below the entry level.

## In short

Items 1 to 3 and the kept shares behind item 7 apply the rules fixed before the run. Items 4, 5 and 6 and the rest of
item 7 are follow-up analysis that was not planned in advance.

1. **The entry rules find the pattern they were built for.** The strategy bought 67 of 798 textbook winners before
   half-way: 8.4 % (95 % interval 6.9 to 10.0). It bought 1.4 % of ordinary stocks over windows of the same length. The
   difference is 7.0 points (5.5 to 8.6) and is above zero in all 20 markets.
2. **They find the pattern, not the winner.** Plain winners rise just as far and are bought no more often than ordinary
   stocks (17 of 793, 2.1 % against 2.3 %).
3. **Two steps pass the main-leak rule:** the stop check (49 % of textbook misses) and the breakout check (34 %). By the
   plan each earns a check on real data. No rule changes on this result.
4. **The stop leak comes from the rule, not from our markets.** The rule wants an 8 % dip after the high. A stock that
   has just broken out has not dipped yet. The refusal rate is the same 90 % on the real baseline. Some stop refusals
   are filed under "cash"; with those added, the stop explains 57 % of the misses (section 1.5). The obvious repair,
   buying such names on an automatic stop, was the strategy until September; the settings that replaced it did
   better, on three seeds against one and with other settings changed too (4.4).
5. **The "breakout" leak is not about breakout volume.** In the first eight weeks no textbook winner failed on volume.
   These stocks were too long in Stage 2, or in a bearish market or a weak sector. Part of it is our generator.
6. **The order of the leaks does not carry over to real markets.** In the one real run that can be read this way
   (one seed, 7 December settings, not today's baseline), most big winners are lost earlier, in the cut to the best 20 names. Our markets have only 500 stocks, so that cut almost never
   bites here.
7. **Caught winners end all or little.** A third are held to the end and keep 86 % of the rise. 30 % go out on the first
   stop after about two weeks and 27 % through the laggard rule. Almost none are bought back. Real winners bought as
   early end in nearly the same proportions, though there are only 27 of them. By the fixed rule, exits are the larger
   problem for the two plain kinds and not for the two textbook kinds, but none of the four answers is firm (1.4).
8. **Recommendation:** build nothing. Do one cheap read-only check on real data for a group nobody has looked at on its
   own: Stage 2 names refused only for their age (section 5). Stopping here on entries is also a fair choice.

## 1. The rules, in order, as written

### 1.1 Is the test valid?

| check | limit | result | |
|---|---|---|---|
| all runs finish | no crash | 20 of 20 exit 0 (`results/run-log.txt`) | ok |
| size of the planted textbook rises | mean between half and double the target | 3.38 times (3x kind), 10.20 times (8x kind) | ok |
| weeks the market filter calls Bearish, median market | at most 40 % | 33.0 % | ok |

Source: `results/read.txt`. The index drift was raised once before the run, from 8 to 12 % a year, under the void rule.

### 1.2 Does the strategy find the pattern?

Rates are averaged over the 20 markets. Intervals are 95 %, from resampling whole markets 10,000 times.
`read.txt` prints the rates; the counts are in `out/figures.txt`.

| group | caught / catchable | rate | interval | source |
|---|---|---|---|---|
| textbook, both kinds | 67 / 798 | 8.4 % | 6.9 to 10.0 | `results/read.txt` |
| textbook 3x | 35 / 399 | 8.8 % | 6.0 to 11.5 | `results/read.txt` |
| textbook 8x | 32 / 399 | 8.0 % | 5.5 to 10.5 | `results/read.txt` |
| plain, both kinds | 17 / 793 | 2.1 % | 1.3 to 3.0 | `results/read.txt` |
| plain 3x | 8 / 397 | 2.0 % | 0.8 to 3.8 | `results/read.txt` |
| plain 8x | 9 / 396 | 2.3 % | 1.3 to 3.3 | `results/read.txt` |
| ordinary, windows as long as textbook (210 per market) | 58 / 4,179 | 1.4 % | 1.0 to 1.8 | `results/read.txt` |
| ordinary, windows as long as plain (210 per market) | 95 / 4,169 | 2.3 % | 1.9 to 2.7 | `results/read.txt` |
| ordinary, all 420 per market | 153 / 8,348 | 1.8 % | 1.6 to 2.1 | `out/figures.txt` |

Stocks already held in the start week are left out: 2 textbook, 7 plain, 52 ordinary.

| difference | points | interval | markets above zero |
|---|---|---|---|
| **textbook minus matched 210 (the rule reads this one)** | **7.0** | **5.5 to 8.6** | **20 of 20** |
| textbook minus all 420 (the plan's first version) | 6.6 | 5.0 to 8.2 | 20 of 20 |
| plain minus matched 210 | -0.1 | -1.0 to 0.8 | 9 of 20 |
| plain minus all 420 | 0.3 | -0.6 to 1.3 | 11 of 20 |
| textbook minus plain | 6.3 | 4.4 to 8.3 | 17 of 20 |

Sources: `results/read.txt` for the first row; `out/figures.txt` for the other rows and the last column. My own recount
gives the same first row.

**Answer.** Textbook winners are caught clearly more often than ordinary stocks, on both comparisons. The plan's reading
for this is "the rules work as intended; the miss table shows the price". Without the base and the volume the same rise
is not found.

### 1.3 Which step drops the textbook winners?

Each missed winner is filed under the furthest step it reached in any week before half-way. A step is a main leak when it
holds at least 30 % of the misses and the lower end of its interval is above 20 %.

| step | textbook misses (731) | share | interval | main leak? |
|---|---|---|---|---|
| **stop check** | 358 | 49.2 % | 45.0 to 53.6 | **yes** |
| **breakout check** | 247 | 33.6 % | 29.8 to 37.6 | **yes** |
| - of which breakout volume | 172 | 23.5 % | | |
| - of which stage | 75 | 10.1 % | | |
| cash or limits | 67 | 9.2 % | 6.7 to 11.9 | no |
| order placed, not filled in time | 21 | 2.9 % | | no |
| market filter | 21 | 2.8 % | | no |
| never in the candidate log | 15 | 2.1 % | | no |
| an order from before the start week, still waiting | 1 | 0.1 % | | no |
| grade | 1 | 0.1 % | | no |

Shares are averages over markets (`results/read.txt`), so they differ a little from the pooled counts.

**Answer.** Two main leaks: the stop check and the breakout check. Each is named and gets its own follow-up. For
comparison, plain winners fail mostly at the breakout check (562 of 776 misses, 72 %; 470 of them on volume), as they
should: they have no heavy week.

### 1.4 How much of the rise is kept?

| kind | caught | kept, mean over markets | interval | kept, all trades pooled | under a third? "Exits are the larger problem" |
|---|---|---|---|---|---|
| textbook 3x | 35 | .353 | .170 to .544 | .393 | **no** |
| textbook 8x | 32 | .441 | .272 to .607 | .487 | **no** |
| plain 3x | 8 | .122 | -.271 to .557 | .330 | **yes** |
| plain 8x | 9 | .325 | .057 to .619 | .297 | **yes** |
| all winners | 84 | .414 | .319 to .508 | .426 | |

Source: `results/read.txt`; pooled column `out/figures.txt`. Each kind is answered on its own, as #3961 says.

**None of the four answers is firm.** All four intervals contain one third. Textbook 3x sits just above it, and the two
plain answers rest on 8 and 9 catches.

Two caught winners have no kept share and are left out: seed 100 NT0029 (3x) and seed 112 NT0004 (8x). The planted rise
is an average push on top of the stock's own noise, and these two fell all the same.

Counting a missed winner as zero kept, the strategy earns 3.8 % of the textbook rises (2.5 to 5.1) and 0.6 % of the plain
ones (0.2 to 1.1) (`results/read.txt`).

### 1.5 Is the counter right?

I recounted every stock from the planted lists, the trades and the candidate logs with my own script. It agrees with
`capture.csv` on all 10,000 rows (`out/agreement.txt`). My intervals (`out/figures.txt`) differ from those in `read.txt`
by about .001 for the catch and miss shares and by up to .02 for the kept shares, because the random draws differ.

Two of the 67 caught textbook winners were filled by an order placed before the start week and still waiting. The plan
counts them as caught, because the purchase itself came after the start.

The three suspected faults in the counter are **not** real. The counter is
`trading/trading/backtest/planted_capture/lib/capture.ml`.

- *A missing stop counted as cash.* No. Line 26 files it under the stop check, and the strategy tests the stop before
  cash.
- *`Already_held` counted under the stop check.* No. It is filed under cash or limits, and never occurs in this run.
- *`weeks` and `weeks_bearish` swapped in the CSV.* No. The columns are in header order.

**A related fault is real.** When the stop comes out at or above the entry level, no share count is possible, and the log
says `Sized_to_zero`. The counter files that under cash (line 27). It has nothing to do with cash. Of the 67
textbook "cash or limits" misses, 61 are only this and 3 are truly cash (`out/cash_split.txt`). With those rows moved, the
stop explains 419 of 731 textbook misses (57 %) instead of 358 (49 %). This is an after-the-run correction; the rule in
1.3 was applied to the 49 %. It does not change which steps pass the rule.

## 2. Verdict

**In made-up markets of this design, the entry rules buy the book's pattern about six times as often as they buy ordinary
stocks. The stop check and the breakout check drop most of the rest.** Nothing is promoted or rejected. Both leaks earn a
look at real data, and most of that look has already been done (section 4).

The practice markets had shown the same outline before the run: a catch difference of 4.7 points, and the same two steps
over the main-leak line (the experiment `README.md`, "What had been seen before the rules were settled"). So this run
confirms the result on fresh markets and gives it numbers. It did not discover it.

| rigor check (`dev/rules/mechanism-validation-rigor.md`) | here |
|---|---|
| 1. right quantity | Yes for "is the pattern found, and where is it lost". No for "does it make money". |
| 2. distribution | The kept share is all or little. The average describes almost no single trade (section 3.7). |
| 3. economic size | About 3.4 textbook winners caught per market in ten years. |
| 4. selection | Winners were drawn before the run, so the catch rates carry no hindsight. The splits in section 3 were chosen after seeing the result. |
| 5. more than one setting | No. One strategy setting and one market design. Nothing here shows what a changed rule would earn. |
| 6. event level | Nine stocks traced week by week (section 3.9). There is no second arm to pair with. |
| 7. uncertainty | Enough for the catch difference (20 of 20 markets). Not enough for the exits by kind. |
| 8. V6 agreement of paired runs | Does not apply: there is one arm. |

**What this test cannot claim:**

- *That the strategy makes money, or how common such winners are.* We chose both.
- *That the pattern predicts anything.* Every textbook winner is given a heavy-volume week, so it passes the volume rule
  for eight weeks by construction. Part of the 8.4 against 1.4 % is built in.
- *Which leak is largest on real data.* The cut to the best 20 names drops 3.4 % of the rows that reach it here, and 94
  to 96 % in two real runs (`out/real_ladder.txt`, `out/gate_shares.txt`).
- *That the exit rules are bad.* Planted winners have a steady push upwards to the end and none is built to crash, so
  holding is nearly always right. The test sees only the cost of selling, never the benefit.
- *More than sampling error.* The intervals cover luck between markets of one design, not whether the design is right.

No review-pack images were asked for or supplied. I quote no exposure figure.

## 3. Why

### 3.1 How this part was measured

This section is **explanatory only**. It was measured after the run, was not pre-registered, and changes nothing in
section 1. The run did not save daily prices, so I rebuilt them for the same 20 seeds with the run's own generator and
arguments. The rebuilt `planted.csv` and `market_config.sexp` are byte-identical to the committed ones for all 20. No new
market was made and no backtest was run.

I re-derived the stage, the entry level and the stop from those prices, and compared them with what the run recorded
(`out/agreement.txt`):

| re-derived | agrees with the run's own record |
|---|---|
| stop check, passed or refused | 65,711 of 65,711 |
| entry level | 62,906 of 62,906 |
| stop price on orders placed | 3,813 of 3,813 |
| weekly stage | 2,252,734 of 2,252,735 |
| weeks in the stage | 98.7 % (the rest is a defect in the strategy, section 6 item 5) |

### 3.2 The stop check: the stock has not dipped yet

**Textbook winners get to this check far more often than others, and are then refused just as often**
(`out/reach_and_pass.txt`):

| first eight weeks | times at the stop check, per stock | refused |
|---|---|---|
| textbook winners | 1.80 | 95.0 % |
| ordinary stocks, same window length | 0.10 | 95.6 % |

So the whole advantage in the catch rate comes from the steps *before* the stop check. The stop rule rations; it does not
choose.

Why they were refused (`out/stop_split.txt`; real figures from
`dev/experiments/fresh-eyes-dated-2026-10-18/results/README.md`, a random 1,514 refusals over 26 years):

| reason there is no usable stop | textbook, start to half-way (1,735 refusals) | all planted-market stocks (59,093) | real data |
|---|---|---|---|
| the 90-day high was set that very day, so no low can follow it | 59.9 % | 37.6 % | 29.6 % |
| it dipped since, but by less than 8 % | 28.6 % | 23.2 % | 38.5 % |
| the low is more than 15 % below the entry level | 7.0 % | 36.9 % | 31.9 % |
| the low is more than 15 % *above* the entry level | 4.4 % | 2.3 % | not split out |

Per stock it is the same story. Of the 358, 256 (72 %) never once had a low to use.

**How I know this is the rule and not our markets:**

- *Same rate on real data.* Of names that reached the stop check, 89.9 % had no usable stop here. In the five seeds of the
  current real baseline it is 89.8 to 90.1 % (`out/real_baseline.txt`).
- *Not the wicks.* I redrew the highs and lows of the same weeks. With no wicks 2.8 % of textbook weeks have a usable
  stop, as generated 5.0 %, with wicks twice as long 7.9 %. Longer wicks make a stop *easier* to find. The generated wicks
  are also about as long as real ones (`out/wick_check.txt`).
- *Not the shape of our bases.* Among missed winners whose start week really was a breakout (a close above their own
  40-week high), the stop accounts for more of the misses, 221 of 345 (64 %), not fewer (`out/true_breakouts.txt`).
- *The code says so.* It looks for a low after the high. The book puts the stop under the low *before* the breakout
  (`docs/design/weinstein-book-reference.md` §5.1). A fresh high has no low after it.

**What our markets exaggerate** is the first row. The planted climb is steady, so far more refusals happen on the day of a
new high (60 against 30 %).

**Loosening one part of the rule lets in ordinary stocks as fast as winners** (`out/stop_single_change.txt`, share of
refused stocks that would get a stop, textbook against ordinary):

- no minimum dip: 12.5 against 14.0 %
- a 25 % limit instead of 15 %: 8.7 against 16.4 %
- measured from the current price: 32.7 against 37.8 %

The book's own stop, under the low before the breakout, would be usable for 168 of 387 refused textbook winners (43 %), but
only when measured from the old entry level. Measured from the current price it is 27 (7 %) (`out/book_floor.txt`). It has
been tested on real data and closed (section 4.4).

### 3.3 The breakout check: mostly age, market and sector, not volume

The label is the furthest step in *any* week before half-way, on average 30 weeks. It can come from a late week and hide
what happened when it mattered. In the first eight weeks, while the heavy week still counts, the picture is different
(`out/early_furthest.txt`):

| furthest step in the first eight weeks | all 731 missed textbook winners | the 247 labelled "breakout check" |
|---|---|---|
| no usable stop | 375 (51.3 %) | 0 |
| market Bearish in all eight weeks | 116 (15.9 %) | 74 |
| more than four weeks in Stage 2 and not at a new high | 107 (14.6 %) | 89 |
| Stage 2 but in a weak sector | 64 (8.8 %) | 43 |
| still in Stage 4 | 30 (4.1 %) | 24 |
| Stage 1 or 3 | 19 (2.6 %) | 16 |
| order placed, waiting, or held | 17 (2.3 %) | 1 |
| relative strength or grade | 3 (0.4 %) | 0 |
| **breakout volume** | **0** | **0** |

`out/breakout_split.txt` splits the same 247 stocks from the log alone and shows 43 in Stage 4, not 24. It counts a stock
there if its only logged weeks were Stage 4. This table also uses the weeks the log leaves out, so
some of those stocks count at a later step (weak sector, Stage 1 or 3).

On this early view only the stop check would pass 30 %. The rule's answer in 1.3 stands; this explains it.

- **Volume is our generator meeting an eight-week look-back.** We draw one heavy week. The strategy looks for the heaviest
  of the last eight. After eight weeks the planted week drops out, and 172 stocks end up labelled "volume". Real winners
  keep passing: volume and relative strength are fine in 97 % of their too-old weeks early on and in 77 % up to the peak
  (`out/real_ladder.txt`).
- **Stage age is half rule, half generator.** The rule allows four weeks from the crossing of the 30-week average. But our
  "quiet base" only halves the stock's own noise. The market, the sector and the upward drift go on. In the week before
  the start 44 % of textbook winners had already been in Stage 2 for more than four weeks, 33 % were in Stage 4 and only
  6 % in Stage 1 (`out/stage_at_start.txt`). So "textbook" is looser than the book's idea of a base.
  The 47 that did come straight out of Stage 1 were caught more often: 9 of them (19 %) against 7.7 % of the rest. Under
  five other ways to define "out of Stage 1" the gap keeps its sign but is clear in only two
  (`out/stage1_perturb.txt`). Take it as a hint that a cleaner base would be caught more often.
- **The market filter costs more than its 2.8 % label.** With no Bearish Friday among the first eight, 44 of 416 textbook
  winners were caught (10.6 %). With all eight Bearish, 3 of 119 (2.5 %) (`out/second_look.txt`). That is what the filter
  is for. How often it happens depends on the market we drew.

### 3.4 Did they get a second look?

Yes, many, with the same answer. The 358 "stop check" winners were refused 3.8 times each on average, 138 of them already
in the breakout week. 256 reached the entry checks only in the first eight weeks (a different group from the 256 in 3.2),
60 also later and 42 only later (`out/second_look.txt`). After that the heavy week no longer counted and they failed on
volume instead.

Of the 453 textbook winners that got past the stage gate within eight weeks, 423 (93 %) were refused for the stop on that
very first Friday (`out/first_pass.txt`).

### 3.5 The gates work against each other

**While a stock is fresh it has not dipped, so it has no stop. Once it has dipped it is no longer fresh.** This is the
centre of the result.

- If the stop were the only gate, 290 of 800 textbook winners (36 %) would have had a usable stop on some Friday in the
  first eight weeks. By half-way it is 668 (83.5 %), but by then the other gates have closed (`out/gates_in_series.txt`).
- Missed winners did have usable stops in those eight weeks. What stood in front was the stage gate (118 stocks), the
  market (88) and the candidate log, mostly weak sectors (57). A stock can count more than once.
- The same thing happens on real data. One real winner was refused for the stop in Stage 2 weeks 1, 2,
  3 and 4, and dropped for age in week 5 (12-07 candidate log, private).

**What if only the four-week limit were lifted?** (`out/age_limit_lifted.txt`, `out/age_only_fill.txt`; counts only, no
backtest)

| missed stocks, first eight weeks | would get an order | order fills before half-way | of those, never hit the first stop |
|---|---|---|---|
| textbook (731) | 116 (15.9 %) | 94 | 41 of 94 |
| ordinary, same window length (4,121) | 100 (2.4 %) | 90 | 19 of 90 |

This is the most selective change I found that leaves the stop rule alone. **It is flattered here.** All of its
selectivity comes from the planted volume week: volume and relative strength pass in 98 % of the textbook winners' too-old
weeks and in 12 % of the ordinary stocks'. On real data the same test passes in 97 % of the winners' weeks but also in 62 %
of everybody's (`out/real_ladder.txt`). After the first eight weeks the advantage is gone here too (5.6 against 5.4 %).

**The book's second-chance buy** (a breakout from a tight range after a pullback, with its own stop under the pullback)
would open 58 missed textbook winners (7.9 %) against 0.2 % of ordinary stocks. Only 19 of those 58 orders would fill
before half-way (`out/second_chance.txt`, `out/second_chance_fill.txt`). It is flattered in the same way.

**Orders that never fill.** The order has a limit 2 % above the entry level. When the price was still at or near that
level, all 44 textbook orders filled. When it was already 5 % or more above, 23 of 44 did (`out/order_fills.txt`). This is
the book's order and the user's choice of 08-05: a cost, not a fault.

### 3.6 Rule or generator, leak by leak

| leak | whose doing | how I know |
|---|---|---|
| no low after a fresh high | rule; "high that very day" exaggerated by the steady climb | same 90 % refusal on five real seeds; wicks and base shape ruled out (3.2) |
| low too far below the entry level | rule, but it hits volatile ordinary stocks, not textbook winners | 36.9 against 7.0 % of refusals |
| stop at or above the entry level | rule: the entry level is 8 to 51 weeks old and lags a fast riser; more common here | 3.2 % of checks here, 1.2 to 1.3 % on real data (`out/real_baseline.txt`) |
| "breakout volume" | generator: one heavy week | no such refusal in the first eight weeks (3.3) |
| too long in Stage 2 | both | 44 % were old before the start; but 26 % of real winners stop here too (4.2) |
| Stage 4, 1 or 3 in the first eight weeks | mostly generator | 33 % of bases were in Stage 4 the week before |
| Bearish market, weak sector | rule by design; how often is our draw | Bearish all eight weeks: 15 % here, 2.6 % for real winners (4.2) |
| cut to the best 20 | missing here because we have 500 stocks | 3.4 % of rows cut here, 94 to 96 % on real data (section 2) |
| order never filled | rule (2 % limit) | 3.5 |

### 3.7 The winners we caught: how they were sold, and what it cost

Where the rise went, all logs added up (`out/exit_split.txt`):

| | caught | gone before we bought | earned while held | between two trades | after the last sale |
|---|---|---|---|---|---|
| textbook | 67 | 19 % | 46 % | 4 % | 31 % |
| plain | 17 | 14 % | 31 % | 5 % | 51 % |
| all | 84 | 18 % | 43 % | 4 % | 35 % |

How the first purchase of the 67 textbook winners ended (`out/exit_split.txt`):

| ended by | stocks | mean days held | share of its rise kept | later rose 50 % or more | bought again |
|---|---|---|---|---|---|
| still held at the end of the window | 22 (33 %) | 559 | 86 % | | |
| first stop, never raised | 20 (30 %) | 15 | -8 % | 18 of 20 | 2 |
| laggard rule, at a gain | 18 (27 %) | 177 | 39 % | 11 of 18 | 0 |
| raised stop, at a loss | 5 (7 %) | 36 | -11 % | 5 of 5 | 1 |
| raised stop, at a gain | 2 (3 %) | 114 | 10 % | 2 of 2 | 0 |

The 17 plain winners look alike but worse: 5 held to the end, 8 out on the first stop after 8 days on average, 2 on a
raised stop and 2 through the laggard rule. In all, 34 of 84 first purchases (40 %) closed at a loss.

Of everything the 45 textbook winners sold early went on to do, first stops missed 52 %, laggard sales 29 % and raised
stops 18 %.

- **First stop.** These were shake-outs, not failures. 16 of the 20 closed back at our purchase price within 20 trading
  days (`out/stop_survival_read.txt`). A wider stop would not have helped much: a minimum width of 8 % avoids 1 of the 20
  sales, 10 % avoids 3, and 15 %, the widest the rules allow, 7.
- **Laggard rule.** It sells after two Fridays in a row behind the index over 13 weeks. The 18 stocks were behind by a
  median of 8.9 points, and 6 were still up. Three stocks carry two thirds of what was missed afterwards, and 4 of the 18
  ended below their sale price (`out/laggard_shortfall.txt`). This cost is the most flattered of all by our design,
  because planted winners never fail.
- **Not bought back.** Only 4 of the 84 were bought twice. After a stop-out the stocks met the same gates again: Bearish
  market 36 % of weeks, stage 25 %, not in the log 21 %, volume 16 % (`out/after_sale_read.txt`).

### 3.8 Calm winners are refused, volatile ones are shaken out

Found afterwards, so a hint. Textbook winners split into thirds by their own yearly volatility
(`out/volatility_split.txt`):

| own volatility | caught | held to the end | first stop | kept, pooled |
|---|---|---|---|---|
| 20 to 42 % | 14 of 267 (5.2 %) | 10 of 14 | 1 | .67 |
| 42 to 56 % | 19 of 267 (7.1 %) | 6 of 19 | 6 | .47 |
| 56 to 128 % | 34 of 266 (12.8 %) | 6 of 34 | 13 | .35 |

The rule wants an 8 % dip, and calm stocks rarely give one. I tried halves, quarters, fifths and volatility measured only
in the base. The two ends hold; the middle is not smooth. Shuffling the volatilities reproduces the gap in catch rate in 12
of 10,000 tries (`out/volatility_perturb.txt`). Its size depends on how we drew volatility, which has nothing to do with
being a winner here.

### 3.9 Nine stocks, start to end

All nine are textbook winners of the 8x kind. The source is `out/traces.txt`, which lists every Friday.

| stock | what happened | what it shows |
|---|---|---|
| 101 NT0335 | Started 2016-12-19 at 394. Refused for the stop on all of its first eight Fridays: the high was set that day, or the dip was 2 to 7 %. Then its sector was rated weak for seven weeks, then volume failed. Rose to 5,532. Never bought. | the stop leak in pure form |
| 104 NT0182 | Started 2018-10-08 at 92. In Stage 2 for over a year already. Refused for the stop seven times in eight weeks, once for the stage. Rose to 994. Never bought. | an "old" base, let in only at new highs, where no stop exists |
| 117 NT0355 | Refused in week 0 for no dip. In weeks 1 to 3 it had a usable stop, 1 to 5 % away, and strong volume, but was 5 to 7 weeks in Stage 2: refused for age. Bought in week 8 at 0.42, sold by the laggard rule six weeks later at 0.46. The price then doubled. | the gates against each other |
| 100 NT0251 | In weeks 3 and 4 it had a usable stop but failed the stage gate. An order came in week 6 with the price 9 % above the entry level. It never filled and lapsed after a year. | an order after the move |
| 102 NT0160 | Bought 2015-12-08 at 152.45, sold 2015-12-10 at 133.58 on the first stop. The price then rose 7.4 times. | a shake-out in two days |
| 110 NT0054 | Bought 2013-06-24 at 702. Up 12.4 % over 13 weeks when the index was up 13.3 %: sold 2013-08-05 at 784. It then rose 22 times. | the laggard rule on a stock that was rising |
| 108 NT0384 | Bought 2018-06-25, sold after 14 days. The 13 weeks it was judged on were mostly before we owned it. It then rose 5.4 times. | the look-back reaches behind the purchase |
| 111 NT0273 | Two Bearish weeks, two refusals for a new high, then a 12 % dip. Bought 2013-06-10 at 22.99 and held to the end of the window at 781. Kept 88 %. | how a catch works: it needs one good dip in the first weeks |
| 116 NT0300 | Bought 2020-09-28 at 961, out on a raised stop at -14 %. The price rose 11 times. Bought again a year later at 10,403 and stopped the next day. | a second purchase that came far too late |

## 4. How this fits what we know from real data

These comparisons were also made after the run. Real files marked private are in the `trading-results` repo; their
checksums are in the appendix.

### 4.1 The made-up markets behave like the real baseline at the stop check, less so afterwards

Real = the current baseline, five seeds, 2000 to June 2026 (`out/real_baseline.txt`).

| | made-up markets | real baseline, five seeds |
|---|---|---|
| names at the stop check: no usable stop | 89.9 % | 89.8 to 90.1 % |
| - stop at or above the entry level | 3.2 % | 1.2 to 1.3 % |
| - order placed | 5.8 % | 7.1 to 7.3 % |
| - cash | 1.0 % | 1.4 to 1.7 % |
| closed trades that end on the first stop | 50 % (ordinary stocks) | 37 % |
| closed trades that at least doubled | 1.7 % (ordinary stocks) | 1.2 % |
| yearly volatility of stocks bought, median (`out/wick_check.txt`) | 47 % | 37 % |

Our ordinary stocks are more volatile than real ones, so first stops are hit too often here.

### 4.2 Where real big winners are lost

The nearest real match to "textbook" is the profile card's list of stocks that broke a 26-week high on double volume and
then doubled within a year (private). I followed the 1,405 of them that were on the yearly stock list through the one real
run that logged every gate (`out/real_ladder.txt`). It is **one seed of the 12-07 settings, not the current baseline**. It
counts who got how far, not how anyone did afterwards.

| furthest step in the first eight weeks | made-up textbook winners (798) | real winners (1,405) |
|---|---|---|
| market Bearish throughout | 14.9 % | 2.6 % |
| Stage 1, 3 or 4, or a weak sector | 14.2 % | 1.8 % |
| too long in Stage 2, not at a new high | 13.8 % | 25.7 % |
| volume, relative strength or grade | 0.4 % | 0.4 % |
| **lost in the cut to the best 20** | **0** | **58.4 %** |
| not reached, or no cash | 0 | 0.1 % |
| **refused for the stop** | **48.2 %** | **9.5 %** |
| order placed, waiting or held | 8.5 % | 1.4 % |

- **On real data the cut to the best 20 comes first, age second and the stop third.** The current baseline agrees as far
  as it can be read: only 5.5 to 6.4 % of listed real winners reach the stop check in their first eight weeks, in all five
  seeds (`out/real_baseline.txt`). In our markets it is over half.
- **The stop rule still stands behind the cut.** The log says what the stop check would have done with the names that were
  cut. It would have refused 90 % of the winners' weeks. Only 184 of the 821 winners lost there (22 %) had even one week
  with a usable stop.
- So the *order* of the leaks does not transfer, but the stop rule's grip does: about nine weeks in ten in both.

This confirms the earlier real counts: the gate funnel (`dev/experiments/gate-funnel-2026-11-15/README.md`, #3602), the
price-band funnel (`dev/experiments/price-band-binding-2026-11-13/README.md`) and the monster funnel (#2490).

### 4.3 How real winners were sold

| first purchase ended | made-up textbook (67) | real, bought before half-way (27 winners, 95 purchases in five seeds, each winner counted once) |
|---|---|---|
| held to the end, or to the peak | 33 % | 33 % |
| first stop, never raised | 30 % | 33 %, after 9 days on average |
| laggard rule | 27 % | 26 % |
| raised stop | 10 % | 7 % |
| closed at a loss | 37 % | 37 % |
| bought again | 3 of 67 | none |

Source: `out/real_baseline.txt`, `out/real_first_purchase.txt`. The match is close, so this half of the test looks
realistic in shape. Cautions: 27 winners, five overlapping seeds, one setting, and every early sale of a stock picked
*because* it became a winner looks wrong.

The close match also depends on the test's own "before half-way" line. If purchases later in the rise count too (48
winners, 147 purchases), 33 % were held to the end, 42 % went out on the first stop, 19 % through the laggard rule and
6 % on a raised stop, and 52 % closed at a loss.

### 4.4 Ideas already tried on real data

These would be the natural fixes. None should be put forward as new.

| idea | where | outcome |
|---|---|---|
| **For the stop leak** | | |
| buy without a chart stop, on an automatic 4 % stop | `dev/experiments/investor-preset-2026-09-26/` (`results-2026-09-28.md`, `results-2026-09-30-26y.md`, `results-2026-10-01-26y-salts.md`); `dev/experiments/trader-presets-2026-09-29/results-2026-10-01.md` | This was the strategy until late September. From mid-2021 to mid-2026 the 114 to 124 such purchases per seed lost $285,000 to $390,000, on $1 million. Over 26 years (one seed) 495 purchases on stops under 4.5 % made $924,000. But over the same 26 years the settings that skip them ended far ahead: +401 to +624 % (three seeds) against +133 % (one seed), with a drawdown of 31 against 55 %. They also came first in 6 of 6 five-year cells. The two sets differ in other settings too, and the 26-year runs used different program versions. This rule was later run alone, see the next row. |
| that rule switched off alone (arm N3) | `dev/experiments/universe-depth-2026-11-23/RESULTS.md`; `_ledger/index.sexp`, slug `universe-depth` | Five seeds, 2000 to 2026: median log difference -1.091, worse in 5 of 5, drawdown +16.18 points. Formally INVALID, because the stock lists held renamed twins (V6 fails on 5 of 5 seeds), so it is not a verdict. The direction matches the row above. The repaired-list rerun did not repeat this arm. |
| the same with a wider automatic stop, 8 to 12 % | `_ledger/2026-09-09-stop-width-by-macro-state-surface.sexp`, `2026-09-13-stop-width-12pct-weekly-confirmation-grid.sexp` | Neither was adopted. The first was rejected. The second passed on the 26-year run, then lost all 6 five-year pairs. Both were compared with the old 4 % stop, not with today's rule of skipping. |
| an entry level from the last 4, 13 or 26 weeks | `dev/experiments/entry-anchor-recovery-2026-10-02/results-2026-10-03.md` | Worse in 6 of 6 cells, for each of the three values. |
| the same, but only when the old entry level is out of date | `_ledger/2026-11-14-stale-e-cap-k5.sexp` | Rejected: median -0.82 log, 0 of 5 seeds better, drawdowns of 41 to 46 %. |
| the book's stop, under the low before the breakout | `_ledger/2026-11-12-prebreakout-floor-screen.sexp` | Rejected. It drops 81 % of the trades in the main cell, including 6 of 8 doublers. |
| the nearest low instead of the low after the 90-day high | `_ledger/2026-10-25-floor-nearest.sexp` | Inconclusive, and stopped there. All 6 seeds came out below the baseline (median -0.41 log). Names it added made -1.4 % on average. Names they pushed out made +10.4 %, but only +0.4 % without two big winners. |
| a stop at the 30-week average, always or only after a bear market | memory `project_floor_after_breakout_pattern`, `project_recovery_reentry_gap` | Closed 11-29 and 12-12: about 0.6 times the doubling rate of the names we buy. |
| a stop limit of 12 or 18 % instead of 15 % | `dev/experiments/observatory/surface.tsv` (`msd-12`, `msd-18`) | Full 26 years, five seeds. Both ended below the baseline in 5 of 5 seeds (median -0.27 and -0.58 log). Year by year the sign was close to even, so neither was flagged as harmful. Run before the price-basis fix #3677. |
| a smaller minimum dip than 8 % | `dev/experiments/m5-5-min-correction-pct-2026-05-14/` | Tried only on the S&P 500 and under the old stop rule, so no answer. In this test it lets in ordinary stocks as fast as winners (3.2). |
| the stop check before the cut to 20 | `_ledger/2026-11-30-gate-before-cap.sexp` | Rejected: median -0.76 log, 0 of 5 seeds better. |
| **For the cut to 20** | | |
| a cut at 40 | `dev/experiments/observatory/surface.tsv` (`cap-40`); memory `project_top_n_grid_lane_2026_09_22` | Below the baseline in 4 of 5 seeds (median -0.45 log). Also before #3677. |
| score floors, other scores | `_ledger/2026-12-01-score-floor.sexp`, `2026-12-01-score-floor-2.sexp`, `2026-12-08-scoring-axes.sexp` | All rejected. |
| **For the breakout leak** | | |
| 2, 6 or 8 weeks instead of 4 for Stage 2 age | `_ledger/2026-07-06-early-stage2-window-surface.sexp` | Rejected, keep 4: they beat it in only 5, 6 and 5 of 13 windows. Run before today's stop rule existed, see 4.5. |
| age counted from the top of the range | #2433, #2448; audit on #3659, `dev/notes/next-session-priorities-2026-11-17-am.md` §2 | Not promotable. Both tests mixed price bases, so the verdict "needs a rerun". Not done yet. |
| favouring fresh Stage 2 names in the score or in ties | `_ledger/2026-06-10-cascade-w-early-stage2-reweight-top3000.sexp`, `2026-06-29-earliness-ranking-tiebreak-grid.sexp` | Both rejected. |
| the second-chance buy | `_ledger/2026-10-02-continuation-buys-trader-rerun.sexp` | Passed its rule, not promotable: one ticket carries each window. Its own stop was never switched on. |
| volume of 2 times instead of 1.5 | #3883 D3, memory `project_volume_rule_screen` | Keep 1.5. |
| a limit on how far above the entry level we buy | #3883 N2, memory `project_entry_distance_screen` | No build. |
| **For the sales** | | |
| wider or volatility-scaled first stops | `dev/experiments/p0-screens-2026-06-20/FINDINGS.md` | No build. |
| buying back after a stop | `_ledger/2026-11-12-post-stop-reentry-screen.sexp` | Rejected. With the 15 % stop limit 4 of 5 seeds lost money (median trade about -11 %). Without the limit the gain is one trade (GME). |
| the laggard rule off | `_ledger/2026-06-09-laggard-broad-recheck-top3000.sexp` | Keep it on. |
| the laggard rule after 4, 6 or 8 weeks instead of 2 | `_ledger/2026-06-25-laggard-cadence-surface.sexp` | Inconclusive, and on the S&P 500 only, so no answer. |
| sparing winners from the laggard rule | winner-exit screen, 12-09 (private) | No case for it: after the sale, winners did about as well as the index over the next 12 months (54 % beat it; median +0.013 log). |

**The stop leak in particular was already known, and its cost already measured.** The rule follows the book, which tells
investors never to use an automatic percentage (`audit_recorder.mli:87`), and the settings that skip such stocks did
better than the ones that bought them (first row above; three seeds against one, other settings changed too). The gate funnel then followed the refused names on real
data (`dev/experiments/gate-funnel-2026-11-15/README.md`, "What each gate's removed names did next"):

| real names, 2000 to June 2026 | doubled | average gain |
|---|---|---|
| bought | 6.5 % | +4.9 % |
| refused for the stop | 6.2 % | +3.6 % |
| lost in the cut to 20, although the stop was usable | 5.6 % | +3.0 % |
| refused by the stage gate, for any reason | 8.5 % | +1.2 % |

The gains are a standard what-if hold, not our trades. The stop rule throws away winners and losers alike, which is what
this test shows too. The cut to 20, the largest leak of real winners, does not throw away a better group either.

### 4.5 Two tensions to note

1. **The July age test and this result.** July said to keep four weeks. Six weeks earned more on average (21.6 against
   19.9 % per two-year window), but it won only 6 of 13 windows on Sharpe (8 of 13 on Calmar) and lost more in bad markets. The
   reason given: names five to eight weeks into Stage 2 are "later, more-extended entries with worse stop structure".
   Today's rule, which skips a stock without a proper stop, came only in late September (#2966). It deals with the very
   weakness July blamed. So July does not fully answer for today's settings. It is a reason to look, not to widen: the
   names let in would have to push others out of 20 places a week that 318,564 rows already failed to get
   (`out/real_ladder.txt`). The July entry also asks not to test this window on its own again, only inside a whole preset.
2. **The laggard rule.** It looks costly here and harmless on real data. The design explains it: planted winners keep
   rising, real ones on average did not. I trust the real result.

It also confirms a memory: `project_faithful_ticket_structural_exclusion` had noted that the stage clock starts at the
crossing of the average and not at the book's breakout.

## 5. What it implies next

The plan gives both leaks a follow-up on real data. Options, for the user to choose:

| | option | question it answers | cost | my expectation |
|---|---|---|---|---|
| **A** | **Age-only check (recommended)** | Do Stage 2 names refused *only* for age, with volume, relative strength and a usable stop, do better than the names they would push out? | read-only, from the 12-07 log and real prices; no backtest | low, but cheap and it closes the question |
| B | One unchanged baseline run with the candidate log switched on | Where are real winners lost under *today's* settings? Section 4.2 rests on one seed of older ones. | one broad run, with the winner list rebuild that is already planned | a measurement, no gain by itself |
| C | Count, then fix, the stage-age defect (section 6 item 5) | How many buy-backs does it block on real data? | the count is read-only | small |
| D | The second-chance buy with its own stop, inside the whole trader preset | The one stop idea never switched on | about 10 broad runs | low to moderate |
| E | Age counted from the top of the range, rerun on one price basis | Owed since November | about 10 broad runs | low: the stop check would still refuse about 93 % (`out/nearer_top.txt`) |
| F | Laggard rule after 4, 6 or 8 weeks instead of 2 | Tried only on the S&P 500 so far, without a clear answer (4.4) | about 15 broad runs | low |
| G | Stop here on entries | | none | a fair choice |

**Recommendation: A, then stop on entries.** C is worth doing as a defect in any case.

- **The stop check needs nothing new.** Its follow-up exists: the refused names were followed on real data and were no
  better than what we bought. The ways of loosening the rule have answers too (4.4). Buying these names on an automatic
  stop is what the strategy did until September; the settings that replaced it did better, and switching the
  rule off alone lost in 5 of 5 seeds (a formally invalid run, 4.4). Nearer entry levels,
  other stop limits and other places for the stop were worse or showed nothing. Two ways are still open: the
  second-chance buy with its own stop (D), and a smaller minimum dip, which this test gives no reason to try (3.2).
- **The breakout check has one open piece.** After taking out what is generator, market and sector, what remains is stage
  age. It is also the second-largest loss of real winners. The gate funnel followed everything the stage gate refuses as
  one group; it never split out the names that had only age against them.
- **Why I expect little from A.** Three earlier results point the same way. The July test kept four weeks (4.5). As a
  group, the names the stage gate refuses doubled more often than bought ones but made less on average (4.4). And among
  stocks under $14 the stage gate dropped later big winners about as often as everything else (0.99 and 0.88 times as
  often, `dev/experiments/price-band-binding-2026-11-13/README.md`). That study would have asked for a look at the
  four-week limit only from 1.25 times up. If you find these three enough, choose G.
- **How A should be fixed in advance:** the group as defined above, first such Friday per stock in 26 weeks; the gate
  funnel's own outcome measures; the comparison is the names bought in the same weeks; count how many would have made the
  best 20 and whom they push out; the re-derived stop must first reproduce the log's own verdicts. If the group does not
  clearly beat what it displaces, the question is closed.

**What would change this recommendation:**

- The age-only names clearly beat the ones they displace. Then a paired run of a longer window under today's settings is
  earned, inside a whole preset as the July entry asks.
- Option B shows real winners often holding a place in the best 20 and *then* failing the stop check.
- The rebuilt winner list gives a different order of leaks.

**If this test is ever run again:** 3,000 stocks so that the cut bites; a base that really is flat; heavy volume for several
weeks; ordinary stocks as calm as real ones; some winners that crash, so that selling can also be right; and report the
furthest step in the first eight weeks beside the present label.

## 6. Defects found

1. **"Sized to zero" hides a stop problem.** When the stop is at or above the entry level the log says `Sized_to_zero`, and
   the planted counter files it under cash (`trading/trading/backtest/planted_capture/lib/capture.ml:27`). 2,090 of
   2,095 such rows are this case (`out/agreement.txt`). Specimen: seed 100 NT0022, 2014-08-01, entry level 347.62, stop
   382.73. It happens on real data too, in 1.2 to 1.3 % of checks. Reporting only.
2. **The 15 % distance ignores direction** (`trading/trading/weinstein/strategy/lib/entry_audit_helpers.ml:95`, an absolute
   value). A stop more than 15 % *above* the entry level is reported as "no structural stop". 1,332 rows. Specimen: seed
   100 NT0070, 2013-06-28, entry level 7.59, stop 10.74. The refusal is right; the reason given is misleading.
3. **The miss label can come from a late week** and hide the reason in the breakout weeks (3.3). 172 "volume" labels are of
   this kind.
4. **The generator is looser than its description.** The "base" is a calmer random walk, not a flat range: 47 % of textbook
   winners closed above their own 40-week high in the start week, 53 % did not (`out/base_shape.txt`). Volume is heavy for
   one week only. A stock can sink to 0.0001 and stay there (seed 100 NT0444, from 2017-10-20) and still count as an
   ordinary stock.
5. **A held stock ages by trading days instead of weeks.** `trading/trading/weinstein/strategy/lib/stop_ma_stage.ml:54`
   saves the stage again on every daily stop update, so its weeks in Stage 2 grow by one per *day* held. After a sale
   the four-week limit can then block a buy-back.
   Specimen: seed 100 NT0355, bought 2013-01-14, stopped out the next day; on 2013-01-18 the log says week 7, the true
   count is 5. 330 wrong refusals in 218 stocks over 20 markets of ten years (`out/stage_age.txt`). It touched 11 weeks of
   5 caught winners and changes no conclusion here. The same code runs on real data. I found no record of it in the issues,
   findings, ledger or notes.
6. **Known: the laggard count survives a sale** (#3426; fix behind a switched-off flag, #3502). Specimen: seed 108 NT0132,
   bought back on 2013-11-29 and sold the next Monday after one lagging Friday, although the rule needs two.

Not a defect, but worth a line somewhere: `.claude/rules/weinstein-faithful-core.md` still cites the May rejection of the
second-chance buy (#1095). The November audit on #3659 calls that rejection void as evidence, and it was run on the S&P
500 (`dev/notes/next-session-priorities-2026-11-17-am.md` §2).

## Appendix: files, commands, clean-up

**Committed with this reading:** the folder `scripts/` and the files in `scripts/out/`, except `weekly_profile.txt` (9,942
lines, can be regenerated).

**Order of the scripts.** Each header says what it reads and writes. All are POSIX sh and awk.

1. `flatten_candidates`, `flatten_audit`, `recount`: the run's own logs into flat tables.
2. `rebuild_bars`: the prices of the 20 seeds again; stops unless `planted.csv` is byte-identical.
3. `stop_rederive`, `stage_rederive`, `stage_join`, `stock_weeks`, `sector_split`, `early_weeks`, `base_shape`,
   `volatility`: stage, entry level and stop for every stock and Friday.
4. `caught_trades`, `after_sale`, `stop_survival`, `laggard_check`: the trades.
5. The rest print the files in `out/`. `agreement` prints the agreement rates.

**Real-data scripts**, run from inside `scripts/` (`TR` = the `trading-results` clone, `SC` = the scratch folder):

```
sh real_baseline.sh $TR <monthly lists> $SC $SC/real <bars>          > out/real_baseline.txt
sh real_first_purchase.sh $SC/real <bars>                            > out/real_first_purchase.txt
AWK=gawk sh real_ladder.sh $TR <pit-v13/composition> $SC/real        > out/real_ladder.txt
sh wick_check.sh $SC $SC/wick $TR <bars> 100 101 ... 119             > out/wick_check.txt
```

**Not committed from the run**, because of size or because nothing here cites them: the candidate logs (148 MB, used in 1.5
and section 3), the trade audits (5 MB, used in section 3), the equity curves, summaries and per-market console logs.
`run.sh` on f2c04672e recreates them. Peak memory per market is in `results/peak-memory.txt`.

**Private inputs** (repo `trading-results`; only counts are quoted here):

| file | md5 |
|---|---|
| `dev/experiments/live-rule-rerun-2026-12-28/results/k0/lrr-LR-k0-s0-entries.tsv` (and k1 to k4) | 90b93422313c8744195a3dbbc33ebfb6 (k0; manifest `dev/experiments/live-rule-rerun-2026-12-28/results/k0/private-manifest.md5`) |
| `dev/experiments/scoring-axes-2026-12-07/results/k0/sa-E0-k0-s0-candidates.sexp.gz.part-aa` / `.part-ab` | fb897cccaf808623e6a73b9e4154c74b / fc3cb8223898318437f58f91a78288f4 |
| `dev/experiments/scoring-axes-2026-12-07/profile-card/capture/breakouts-v13pit-12710.csv.gz` | 334a60d874c38a1a83e7deb23b82a077 |
| `dev/experiments/scoring-axes-2026-12-07/profile-card/winner-exit-screen/README.md` | repo commit c4efa73 |

**Clean-up.** The rebuilt prices and the tables derived from private data were deleted from the scratch folder after
writing. `rebuild_bars.sh` and the real-data scripts recreate them.
