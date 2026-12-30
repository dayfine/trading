# Result: the live-rule baseline after the symbol-change fix

Rule: `PREREG.md` in this directory, merged before the run (#3970, 1c9369011) and unchanged since. Five seeds (k0 to k4) that differ only in how ties are broken, 2000-01-01 to 2026-06-26, starting with $100,000. No cell uses an S&P 500 universe.

| arm | what it is |
|---|---|
| **OLD** | the present baseline: the published `lrr-LR-kK` cells of `../live-rule-rerun-2026-12-28/` |
| **REN** | OLD's settings on lists that name the successor of a renamed company |
| **VOL** | REN plus `true_dollar_volume`, which corrects dollar volume for later splits. The baseline candidate |

**Verdict: the data checks pass in all five seeds. Under the rule fixed before the run, VOL becomes the baseline.** With the stricter of two readers' calls on every trade, trades with defective prices hold **0.65 / 0.70 / 0.96 / 0.86 / 0.91 %** of summed \|w\| in k0 to k4. The line is 5 %. The present baseline holds 3.81 to 4.30 %.

Four things to know:

- **It is not close.** Adding every uncertain call leaves at most 1.00 %. The rule does not count faults that leave the return right. If trades on a wrong but constant price scale counted, the check would still pass, at 4.88 % at most (§1.3). If every harmless file fault counted as well, it would fail in all five seeds, at 6.2 to 7.1 %.
- **Returns do not decide, and they hardly moved.** The median return is 575 % against OLD's 536 %: +0.044 log, about 0.2 points a year, inside path noise. Every seed ends below SPY with dividends (701 %).
- **One position explains most of what did move.** OLD bought `VTIQ` in March 2020 and sold it at a placeholder price. REN could not buy the successor, `NKLA`, because its stored volume is 30 times too low. VOL could, and held it through a large rise and fall.
- **The volume correction was the kit author's choice, not the user's.** The PREREG says so, and asks that the user be told. §3.3 says what it does: it removes a look-ahead.

In this file, w is a trade's profit or loss divided by NAV on the last trading day before its fill, with open trades at their final price. Dividends are not in w. Log points are contributions to ln(end NAV); 0.10 log over this window is about 0.4 points a year. Public files are under `results/kK/`. "Private" files sit at the same path in `dayfine/trading-results`. Names such as `b05` are the scripts and outputs listed in §9.

## 1. The rule, item by item

### 1.1 Checks made by the chain

| check | needed | k0 / k1 / k2 / k3 / k4, VOL | file |
|---|---|---|---|
| lists equal `lists.md5.txt` | 318 of 318 | 318 in all | `chain-kK.log`; md5s recomputed in `a02` |
| every listed name has bars | 0 absent | 0 of 12,203 in all | `scr-VOL-kK-absent.txt` |
| no twin pair on one list inside its span | 0 | 0 of 86,972 pair-lists (3,967 rows) in all | `chain-kK.log` |
| renamed names where the rule puts them | `VTIQ` on no 2018-2021 list, `NKLA` listed before 2020-06 | yes; `NKLA` is on all five lists of January to May 2020 | `chain-kK.log`; lists reread in `a02` |
| volume files | one for every listed name | 12,188 of 12,188 | `chain-kK.log` |
| V6COUNT: one company held under two names | 0 | 0 in all | `scr-VOL-kK-s0.validator.log` |
| V6 against OLD and against REN | logged | exit 0 in all | `scr-VOL-kK-s0.v6diff-*.log` |
| LISTWIRED: placed names not on the list in force | 0 | 0 of 763 / 747 / 741 / 749 / 752 | `scr-VOL-kK-s0-listwired.tsv`; recomputed in `a02` |
| MACROSERIES | md5 `9ded2c4f…` | equal in all | `chain-kK.log`; private `macro_trend.sexp` |

All five seeds are valid. The REN cells pass the same checks (LISTWIRED 0 of 763 / 748 / 739 / 738 / 755), so no comparison is dropped. No chain log holds a warning, an abort or a mismatch.

26 listed names have no `splits.csv` and are read as having no split. None of them appears in a VOL cell's `entries.tsv` (private), so none touched a trade.

### 1.2 The bar walk, first read

The 10 largest gains and 10 largest losses in each seed are 100 rows and 32 distinct trades. 31 of the 32 match a row of an earlier table by symbol, decision, fill and exit, and carry its call. The new one is `NKLA`. Two of VOL's trades are in renamed names, `NKLA` 2020-03-13 (all seeds) and `ELGXQ` 2000-08-25 (k0, k1), and I walked both. I also carried every earlier non-clean call to its matching trade. VOL made 971 distinct trades. 949 are in OLD with the same fill and exit prices, and I checked the other 22 against their bars.

| % of summed \|w\| (`c02`, `d01`) | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| **defective (decides; the line is 5)** | **0.00** | **0.27** | **0.27** | **0.19** | **0.26** |
| defective + uncertain | 0.09 | 0.36 | 0.28 | 0.21 | 0.35 |
| defective + other faults that leave the return right, as carried | 0.46 | 0.62 | 0.48 | 0.72 | 0.89 |
| the same + three the last run's second reader added | 2.54 | 2.70 | 2.56 | 2.89 | 3.02 |
| defective + wrong constant scale | 3.50 | 4.20 | 3.56 | 3.77 | 3.72 |
| the same + `VHI` 2007-03-26 and `VGR` 2021-12-06 | 3.74 | 4.45 | 3.63 | 4.02 | 3.96 |
| every row above together | 6.37 | 6.97 | 5.94 | 6.73 | 6.80 |
| present baseline (OLD), defective | 3.81 | 4.15 | 4.12 | 4.16 | 4.30 |
| summed \|w\| | 8.220 | 7.984 | 8.052 | 8.036 | 8.244 |

**New calls.**

| trade | seeds | call | why |
|---|---|---|---|
| `NKLA` 2020-03-13 | all | clean | the company's own bars in every session of the hold, on the traded scale; its 1-for-30 split of 2024 is outside the hold; the file's missing days and zero-volume bars all lie before the decision |
| `ELGXQ` 2000-08-25 | k0 k1 | clean | the same bars as `ELGX` on every day of 2000; its only split is in 2019 |
| `ABEV` 2004-05-21 | k0 k1 k4 | uncertain | an earlier exit of a trade already called uncertain; 18 of the 22 bars in the hold have no volume, the exit bar among them |
| `SATCQ` 2010-07-16 | k1 | wrong constant scale | prices 8 times too high throughout, so the return is right |

**Defective, both carried:** `LACO` 2020-05-22 (k1 k2 k4), another listing's prices, and `GRA` 2015-06-05 (k3), a spin-off factor applied a month early. **Uncertain:** `ABEV`, and `MTRJY` 2010-08-20 (all seeds, 0.01 %). Every row, with its reason, is in `barwalk-public.tsv`; prices are in `barwalk-private.tsv`.

The three added trades are `OGZPY` 2004-09-17 (1.65 to 1.74 %) and `WCRX`, bought on 2010-08-27 in k0 and k2 and on 2010-09-03 in k1, k3 and k4 (0.42 to 0.43 %). The table that is carried has them clean. The last run's second reader found a file fault that leaves the return right, which counts as clean under the rule.

**What would change the outcome.** Only `NKLA` is large enough to matter. It holds 3.23 to 3.36 %. If it were called defective, the seeds would read 3.23 to 3.60 %, still a pass. A seed would then need another 1.4 to 1.8 % of defects to fail. One more large trade could do it, such as `NFLX`, `LGND`, `TRGT`, `LAD`, `ODSY` or `OGZPY`, depending on the seed. All carry a clean call. `OGZPY` is the one to watch.

### 1.3 The second read

A second reader walked 33 trades without seeing any earlier call: the 32 above and `ELGXQ` (`barwalk-second-read.tsv`). It called 24 clean, 5 defective, 2 on a wrong constant scale and 2 with another fault. It called `NKLA` clean. Under the rule the stricter call stands unless a new fact settles it. I looked for no new fact, so none of its calls was cleared.

| % of summed \|w\| | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| second reader alone, defective | 0.65 | 0.43 | 0.69 | 0.86 | 0.65 |
| **standing call, defective (decides; the line is 5)** | **0.65** | **0.70** | **0.96** | **0.86** | **0.91** |
| standing call + uncertain | 0.74 | 0.79 | 0.97 | 0.87 | 1.00 |
| standing call + other faults | 2.92 | 2.85 | 2.82 | 3.13 | 3.25 |
| standing call + either reader's wrong scales + `VHI` + `VGR` | 4.40 | 4.88 | 4.32 | 4.69 | 4.61 |

**Where the readers differ:**

- **`CHH` 2012-07-13 (k2), `BKE` 2021-11-26 (k0 k3 k4), `WCRX` 2010-08-27 (k0 k2) and 2010-09-03 (k1 k3 k4): the second read has them defective, the carried call is clean.** A large special dividend went ex on the exit day. The prices are real, as the second reader notes, and the last report found the cash credited to NAV. The trade's return leaves the dividend out, so its loss is overstated. The PREREG's definition covers wrong prices, so clean is arguable; the stricter call stands all the same.
- **`OGZPY` 2004-09-17 and `ELGXQ` 2000-08-25: another fault, against clean.** `OGZPY`'s split file has a ratio change as 2 and a day late, while the return uses the right 2.5. `ELGXQ`'s adjusted close ignores a reverse split of 2019, long after the hold. Both returns are right, so neither counts.

Both readers have `GRA` (k3) defective and `GASS` on a wrong constant scale. `LACO`, carried as defective, was not among the 33.

If `NKLA` were called defective as well, the seeds would read 3.88 to 4.26 %, still a pass.

### 1.4 The three comparisons

**These decide nothing.** The PREREG rules out using them to pass or fail the run, or to choose between VOL and REN. It allows the words "higher" or "lower" only when the median Δ is at least 0.20 and four of five seeds share its sign.

| Δ in ln(NAV) at 2026-06-26 (`b03`) | k0 | k1 | k2 | k3 | k4 | median | wording allowed |
|---|---:|---:|---:|---:|---:|---:|---|
| REN − OLD, the lists alone | −0.277 | −0.195 | −0.220 | −0.177 | −0.192 | −0.195 | neither: just under 0.20 |
| VOL − REN, the volume correction | +0.324 | +0.254 | +0.235 | +0.146 | +0.237 | +0.237 | "higher" |
| VOL − OLD, how far the baseline moves | +0.048 | +0.060 | +0.015 | −0.031 | +0.044 | +0.044 | neither |

| Δ in maximum drawdown, points | k0 | k1 | k2 | k3 | k4 | median |
|---|---:|---:|---:|---:|---:|---:|
| REN − OLD | +5.1 | +0.0 | −0.0 | −1.6 | +1.0 | +0.0 |
| VOL − REN | −1.1 | +0.4 | +1.4 | +6.3 | +2.5 | +1.4 |
| VOL − OLD | +4.0 | +0.4 | +1.4 | +4.7 | +3.5 | +3.5 |

By period, almost all of the movement is in 2017-26: the median Δ there is −0.192 / +0.226 / +0.023 for the three rows in order. It is 0 in both earlier periods for REN − OLD, and at most 0.04 in either for the other two.

VOL ended higher than REN. That is not evidence that the correction earns more. It is one trade (§3.1), and the PREREG rules that claim out.

### 1.5 The new baseline's own numbers

| VOL (`b03`, `b09`) | k0 | k1 | k2 | k3 | k4 | median | OLD | REN | SPY with dividends |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| return, % | 542 | 575 | 585 | 415 | 581 | **575** | 536 | 424 | 701 |
| CAGR, % | 7.3 | 7.5 | 7.5 | 6.4 | 7.5 | **7.5** | 7.2 | 6.5 | 8.2 |
| maximum drawdown, % | 34.7 | 35.5 | 33.2 | 38.7 | 33.5 | **34.7** | 31.8 | 32.4 | 55.2 |
| 2000-08 return, % | 46 | 42 | 35 | 28 | 29 | **35** | 34 | 35 | −28 |
| 2009-16 return, % | 160 | 203 | 206 | 170 | 198 | **198** | 186 | 186 | 193 |
| 2017-26 return, % | 69 | 57 | 66 | 48 | 78 | **66** | 65 | 33 | 279 |
| 2000-08 maximum drawdown, % | 22.3 | 19.7 | 20.8 | 21.0 | 22.1 | **21.0** | 21.0 | 21.0 | 50.8 |
| 2009-16 maximum drawdown, % | 18.6 | 20.8 | 17.8 | 21.5 | 19.8 | **19.8** | 19.7 | 19.7 | 27.1 |
| 2017-26 maximum drawdown, % | 34.7 | 35.5 | 33.2 | 38.7 | 33.5 | **34.7** | 31.8 | 32.4 | 33.7 |
| trades | 639 | 614 | 616 | 624 | 625 | **624** | 618 | 618 | |
| win rate, closed trades, % | 38.7 | 39.1 | 38.1 | 37.3 | 38.2 | **38.2** | 38.4 | 38.0 | |
| doublers | 8 | 8 | 6 | 7 | 8 | **8** | 8 | 7 | |
| top five trades, % of net price profit | 88 | 84 | 76 | 104 | 77 | **84** | 92 | 79 | |
| top five trades, % of gross profit | 21 | 21 | 19 | 22 | 20 | **21** | 22 | 17 | |

In money, $100,000 becomes about $675,000 at VOL's median, against $801,000 in SPY. Every seed was ahead of SPY at the end of 2016. The gap comes from 2017-26: 5.5 % a year against 15.1 %. Most of it arose while SPY was above a rising 30-week average, where VOL gained 0.36 log against SPY's 1.04 (`b14`).

By period, VOL's medians are 171 / 184 / 267 trades, a win rate of 40 / 46 / 31 %, 2 / 3 / 3 doublers, and a top-five share of net profit of 189 / 60 / 286 %. In 2000-08 and in 2017-26, everything outside the top five trades lost money.

**Exposure, by market condition** (`b14`; share of NAV invested on 1,335 Fridays, by the run's own macro trend, median over seeds):

| VOL, % invested | all | Bullish | Neutral | Bearish |
|---|---:|---:|---:|---:|
| whole run | 55 | 64 | 55 | 22 |
| 2000-08 | 47 | 65 | 50 | 23 |
| 2009-16 | 58 | 60 | 65 | 30 |
| 2017-26 | 59 | 65 | 52 | 19 |

OLD and REN are within about 3.5 points in every cell. The three arms differ in what they held, not in how much.

## 2. What this can and cannot say

It can say that VOL's prices are sound enough for a baseline, by a rule fixed beforehand, and that the `VTIQ` fault is gone with no new fault found in its place. The walked trades hold 20 to 22 % of summed \|w\|. Beyond them I checked only the earlier non-clean calls and the 22 trades OLD does not have, so a fault in a small, never-walked trade could still be there.

It cannot say:

- **That VOL is a better strategy than OLD or REN.** The licence rules it out, and the data would not support it. Without one trade, the median VOL − REN is −0.004.
- **That five seeds agreeing is five confirmations.** The seeds share most trades. All five bought `NKLA` on the same day at the same price, so they agree because they saw one event.
- **What another history would give.** This is one path of the market, with ties redrawn.
- **That the flag matters in live use.** §3.3 gives a reason to think it does nothing there in most weeks. Nobody has tested that.

## 3. Why

### 3.1 One position

| | OLD | REN | VOL |
|---|---|---|---|
| name bought on 2020-03-16 | `VTIQ` | none | `NKLA` |
| size, % of NAV | 14.3 to 14.5 | | 14.3 to 14.5 |
| first stop, below the fill | 5.3 % | | 4.9 % |
| stop raised | 2020-04-14, 04-24 | | the same two days |
| sold | 2020-07-13, liquidity exit | | 2020-09-14, laggard rotation |
| return | +217 % | | +186 % |
| w | 0.311 to 0.315 | | 0.266 to 0.270 |
| contribution to ln(end NAV) | +0.262 to +0.266 | 0 | +0.237 to +0.243 |

Sources: private `trades.csv` and `trade_audit.sexp`; `n01`, `n02`, `b05`.

**OLD's exit was an artefact.** `VTIQ`'s file repeats its last close at zero volume from 2020-06-04. The average dollar volume then sank below the hold floor, and the liquidity exit sold at the frozen price.

**VOL's exit was the strategy's own.** `NKLA` kept trading, so nothing forced a sale in July. The position grew from about 14 % of NAV to just over half at its peak in early June 2020. The stop was last raised in April, to about 5 % above the fill, because the rule raises it only after a pullback has recovered to a new high, and none did after the June peak. Laggard rotation sold in September. The unrealised gain at the peak was about 3.5 times what was realised.

**This is why the "+657 %" in the PREREG did not appear.** That figure re-marked `VTIQ` at `NKLA`'s close on 2020-07-13, at about +404 %. VOL did not sell that day. It held two more months and gave back most of it.

| median Δ (`b05`) | as run | the one position | everything else |
|---|---:|---:|---:|
| REN − OLD | −0.195 | −0.262 | +0.067 |
| VOL − REN | +0.237 | +0.240 | −0.004 |
| VOL − OLD | +0.044 | −0.022 | +0.067 |

(Medians taken column by column, so rows need not add up.)

### 3.2 Why REN did not buy `NKLA`

REN had `NKLA` on its list and skipped it on 2020-03-13 and again on 2020-03-20, in all five seeds, with reason `Adv_participation_cap` (private `entries.tsv`). The cap blocks an order larger than 10 % of the 20-day average dollar volume; it does not shrink it.

`NKLA`'s stored volume is restated for its 1-for-30 split of 2024, while its close is the price of the day. So stored dollar volume is 30 times too low. Against that figure the planned order was 2.1 to 2.5 times the cap. Against corrected volume it was under 1 % of a day's trading, less than a tenth of the cap (`n03`).

So fixing the lists alone would have swapped a wrong price for a wrong refusal. The PREREG expected the damage at the liquidity exit in April. It came one step earlier, at entry.

`NKLA` also scored 30 points less than `VTIQ`, 61 against 91, because it had no relative-strength reading. The strategy reads 56 weekly bars and needs 52 that end on the same day as the index's. Missing days in `NKLA`'s file leave 40. It was still bought because 2020-03-13 was a thin Friday: 40 graded names for 20 places. I read this from the code and the file's dates; I did not trace it in the run.

### 3.3 What the volume correction does

**It removes a look-ahead.** Stored volume is restated for splits that had not happened yet. A company that would later do a reverse split looked too thin to buy. One that would later split its shares looked busier than it was. The strategy was reading the future through its liquidity floors. Every name the flag let in has a later reverse split: `NKLA`, `XAIR`, `CRIS`, `QNCX`, `MAXN`, `ABEO`, `CLIR`, `VHC`, `WATT`. The one it threw out, `ABEV`, has later forward splits. The month-end lists already use true dollar volume (#3910), so OLD and REN screened on one basis and traded on another. VOL uses one.

**It touches few decisions:** 38 of VOL's 3,118 filled trades (1.2 %) sit on different sides of a floor or the cap under the two bases, against about 1 % in #3605.

| VOL − REN, log points (`v02`) | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| `NKLA` | +0.237 | +0.240 | +0.240 | +0.240 | +0.243 |
| other names it let in | +0.026 | +0.016 | +0.027 | +0.027 | +0.016 |
| liquidity exits it changed | −0.023 | −0.018 | 0 | −0.005 | −0.023 |
| knock-on: other names bought or missed later | +0.086 | +0.016 | −0.032 | −0.113 | +0.003 |

Two of the other events, end to end:

- **`CRIS` 2009-11-27, let in.** Three later reverse splits make stored volume 1,200 times too low, far below the $100,000 entry floor. Corrected, it clears the floor. VOL filled it on 2009-11-30 and sold on 2010-01-19 at +20.6 %. REN never saw it as a candidate. It adds +0.021 in every seed.
- **`ABEV` 2004-05-21, sold early.** Later forward splits make stored volume 30 times too high. Corrected, it is under the $50,000 hold floor, so VOL's liquidity exit sold it on 2004-06-28 at +8.3 %. REN held it to 2005-01-31 for +34.4 %. That costs 0.018 in k0, k1 and k4. The correction was right on the facts: the line barely traded.

**In live use it should seldom matter,** because no split lies in the future of today's bars. The exception is the weeks after a split, when the averaging window spans it. This is reasoning, not a test. The live picks leave the correction off today, both when they build their list (`dev/weekly-picks/weekly.sh`) and in their gates (`live-size-overrides.sexp`).

### 3.4 First differences, and whether #3945 left results alone

| seed | REN against OLD | VOL against REN |
|---|---|---|
| k0, k1 | 2000-09-27: `ELGXQ` sold at a lower stop than `ELGX` | 2004-06-28: `ABEV` sold early |
| k2 | 2000-09-05: `ELGX` bought, `ELGXQ` not | 2009-11-30: `CRIS` bought |
| k3 | 2020-03-16: `VTIQ` bought, `NKLA` not | 2009-11-30: `CRIS` bought |
| k4 | 2020-03-16: the same | 2004-06-28: `ABEV` sold early |

Source: `b12`, daily NAV in private `equity_curve.csv`.

**#3945 left results alone, as far as this run can see.** In k3 and k4, REN's NAV equals OLD's on every day to 2020-03-13. In k0 to k2, no placed order differs between 2000-08-25 and 2020-03-13. Every first difference has a list or volume cause.

**`ELGX` against `ELGXQ`.** The two files have the same prices and volumes on all 252 days of 2000. Both arms bought on the same day at the same price and size. They differ only in adjusted close, which `ELGX` carries restated for a 2019 reverse split. The stop rule compares a raw low with an average of adjusted closes, so OLD raised its stop once and lost 11.9 %, while REN never raised it and lost 13.9 %. This is the known defect #2982, seen here with everything else equal.

**k2 did not buy `ELGXQ`.** Its list had 288 graded names for 20 places that Friday. Ties are broken by a hash that includes the ticker, so a renamed company gets a new draw. It most likely missed the cut; the run writes no skip row on a Friday with no order, so I infer this. A rename can move a path without any price changing.

### 3.5 Drawdown

VOL's median maximum drawdown is 34.7 %, against 31.8 % for OLD. **That rise is `NKLA` alone.** In k0, k2, k3 and k4 the maximum drawdown now starts at `NKLA`'s peak on 2020-06-09, and `NKLA` is 84 to 99 % of the fall (`b11`). Take that trade out and the seeds read 31.1 / 35.5 / 31.8 / 34.0 / 28.8 %, median 31.8 %. k1's drawdown is December 2021 to June 2026 in every arm and has nothing to do with it.

It is a mark that OLD never showed, not a new loss. OLD was frozen at `VTIQ`'s last price during the same days.

Three of the five seeds never pass that June 2020 day again: on 2026-06-25, k0, k3 and k4 stand 31, 38 and 27 % below it. OLD's seeds stand 27 to 34 % below their own peaks, which came in 2021 or 2025, so the weak years since then are common to all arms (`d01`).

The other moves are small. REN's k0 is 5.1 points deeper than OLD's because of other names bought in early 2021: `NVDA` 2021-04-30 (−0.033), `OPRA` 2021-02-26 (−0.017), `NVDA` 2021-04-23 (−0.010).

### 3.6 Against seed noise

Two VOL seeds differ by 0.006 to 0.285 in ln(end NAV), median 0.061. VOL − OLD, at +0.044, is smaller than the gap between two typical seeds. The other two are larger than that, and each comes from the one trade. I took trades out to see what survives (`b07`):

| median Δ | as run | without `VTIQ` / `NKLA` | also without the 3 best others | also without the 3 worst others |
|---|---:|---:|---:|---:|
| REN − OLD | −0.195 | +0.067 | +0.010 | +0.073 |
| VOL − REN | +0.237 | −0.004 | −0.038 | +0.038 |
| VOL − OLD | +0.044 | +0.067 | −0.031 | +0.095 |

Past the one position, the sign depends on which three trades are removed. There is nothing else to explain.

## 4. How it fits what we know

- **The edge is the fat tail** (`project_edge_is_the_fat_tail`): confirmed. The top five trades make 76 to 104 % of net price profit, and one trade decides how each comparison reads, as `MMYT` did in the last run (`../live-rule-rerun-2026-12-28/RESULT.md` §3).
- **Path noise** (`project_26y_path_noise_floor`: under 0.2 log is one draw): confirmed.
- **The volume correction moves about 1 % of decisions** (`project_true_dollar_gate_chain_w`, #3605): confirmed at 1.2 %. **Refined:** that read put the flag's own profit near zero. The 1 % is not a random 1 %. It is mostly names with later reverse splits, and one of them is the largest or second-largest trade in every seed here. The fault that spoiled part of that earlier run, short test files replacing full ones, is not here: the chain stops if it finds one, and the validator's V7 and V13 counts are the same in all three arms.
- **Winners give back their gains** (`project_strategy_profile_card`): `NKLA` is a large case. It is no reason to reopen the exits that would keep more of a spike: they were screened over the whole record and not built, because they cost the big winners more (`project_extension_stop_screen_no_build`, `project_harvest_rotate_rejected`).
- **Stop raise mixes price bases** (#2982): a clean specimen, `ELGX` / `ELGXQ`.
- **No contradiction found** with a memory or ledger entry.

## 5. What follows

**Licensed:** the baseline PR. **Not licensed:** a change to the code default of `true_dollar_volume`, any other default, any claim that the correction earns more, or reopening an earlier verdict.

**The baseline PR must carry:**

1. **A new record directory,** with the five `specs/scr-VOL-kK.sexp`. Write `index_prior_stage_from_bars` into them, as `../record-live-rule-2026-12-28/` does; the kit's specs leave it to the default. Pins are in §9.
2. **The new seed band:** ln(end NAV) 1.64 to 1.92, median 1.91, sd 0.12; maximum drawdown 33 to 39 %, median 35 %. The present band is 1.67 to 1.91, median 1.85. The wider sd comes from k3.
3. **A line in the README that the flag was the kit author's choice,** and what it does.
4. **The observatory lane:** `../observatory/lane.sh` (spec directory, warehouse, lists, counts and md5 pins, lines 4 to 56 and 151), `trading/devtools/checks/observatory_lane_check.sh`, `../observatory/README.md`, and `docs/howtos/claude_cloud_sessions.md`.
5. **A guard the lane lacks.** `lane.sh` line 338 copies `trading/test_data` over the bar store. The flag reads its volume from those files, so a leftover test file would silently change trades. This kit stops on that (`chain.sh`, `stage`); the lane does not.
6. **The forward track.** Its README says a promotion starts a new track and keeps the old one as control.
7. **The records:** the registry row of #3957 (still `open`, "not re-pinned until the five-seed rerun"). The ledger row, this kit's README and the memory note are already done.
8. **A rebuilt episode list for the profile card.** The present one comes from an older universe and counts `VTIQ` and `NKLA` as two episodes.

**Main limits of the new baseline:**

- One history, and a few trades carry it. `NKLA` and `NFLX` are the two largest in k1 to k4, and `NKLA` sets the maximum drawdown in four of five seeds.
- `NKLA`'s volume is about a quarter of `VTIQ`'s even when corrected. Its order was under 1 % of a day's trading, so this did not limit it.
- No spread or price impact is charged.
- Lists are month-end; the live picks are weekly. The list faults in `../live-rule-universe-2026-12-27/RESULT.md` §7 remain.
- Every seed ends below SPY with dividends.

**Options, for the user:**

- **Adopt VOL, as the rule says.** This is the default and needs no further run.
- **For later comparisons, print each Δ with and without its largest trade.** Two reruns in a row were decided by one name. It costs one more column.
- **Count the names that lose their relative-strength reading to missing days,** as `NKLA` did. A read-only count would say whether this is one name or many.
- **Decide whether the live picks should carry the correction too.** It would matter only in the weeks after a split.
- **For strategy levers, nothing.** This run was about data, and it points at no new rule.

## 6. The review pack and the profile card

The pack of the five VOL cells holds vendor prices, so it stays off the public repo and has no link. It charts k0. The renderer left large blank areas in its one tall screenshot (§7, item 10), so I read those parts from the page's own text and from separate screenshots of the yearly chart, the year table, the best and worst trades and the seed section. I did not open single trade charts. The headline figures equal k0's `actual.sexp`: +537 %, 7.2 % a year, drawdown 34.7 %, 633 closed trades, 6 open.

| signal | reading |
|---|---|
| 1. eras against SPY | confirmed: k0's lead peaks at 2.02 times SPY in 2008 and 1.99 at the end of 2020, and ends at 0.79 |
| 2. cash in the 2003-04 rebound | confirmed: every seed trails SPY in both years |
| 3. lag in 2009-10 | refined: 2009 in every seed, 2010 only in k0, which did not hold `NFLX` |
| 4. 2018-19 behind | confirmed: every seed trails SPY in both years |
| 5. rising days since 2021 far behind SPY | confirmed: every seed trails SPY in every year from 2021 |
| 6. the 2020-06-09 peak given back | confirmed: `NKLA`. Its open gain went from +629 % to +186 % at the sale |
| 7. one open gain is 47 % of peak NAV | confirmed: `NKLA`; all five seed lines jump together in June 2020 |
| 8. stop under 2 % below entry, 14 to 18 trades | small; no action |
| 9. entry level 10 % or more below the decision close, 11 to 19 trades, a loss in every seed | known stale-entry class, screened as no-build |
| 10. trail never raised across a basis change, 90 to 100 trades | known (#2982); net positive |
| 11. 579 of 633 fills under twice normal volume | known; volume screen was no-build (#3883) |
| 12. 124 fills from above the entry level | known from earlier packs |
| 13. 21 gate reopenings, late in 2010-08, 2020-06 and 2025-05 | 2020-06 is new against the last pack, and is `NKLA`'s fall |
| 14. 2023-25: +4 % against SPY +86 % | confirmed in every seed |
| 15. ten trades made more than all realised profit | confirmed: fat tail |
| 16. no trade used the 4 % fallback stop | as configured |
| 17. 95 of 346 stop exits more than 0.5 % past the stop, one sold late | the late one is `JBLU` 2010-06-14, sold two trading days after its low touched the stop to the cent |
| 18. 56 % invested, 5.4 positions | same level as the last run |
| 19. no fill without a bar; V13 = 7 | same level as the last run |
| 20. seed spread 537 / 569 / 579 / 417 / 575 % | k3 is the low one; the seeds split over trades such as `NFLX`, `LAD` and `LGND` |

"Fill at or above the trigger" fails for all 16 trades it measures in k0. The last report traced that count to split factors the pack does not undo; I did not repeat the trace here.

**Profile card** (`card/card.md`, medians OLD / REN / VOL). The three arms have one profile: average win 21.4 / 20.6 / 21.1 %, average loss −8.5 / −8.4 / −8.5 %, beta 0.35 / 0.35 / 0.34, winners held 151 days and losers 39 in all three, % invested 53.7 / 53.8 / 54.2. In the 2008 fall each lost 6.5 % against the index's 56.8 %. The arms differ where `VTIQ` / `NKLA` acts: the top trade is 45 / 21 / 37 % of profit, and the longest drawdown is 1,641 / 1,850 / 2,207 days.

Section G labels REN `Changes_capture` (−1.2 episodes caught, paired t −3.2) and VOL `Redraw` (+0.2, t 0.3). REN's label is the one missed episode counted in five seeds, not a change in what the strategy catches.

## 7. Defects found

| # | what | specimen |
|---|---|---|
| 1 | **The PREREG describes the store's basis the wrong way round.** It says prices are adjusted for later splits and volume is not. The close is raw and the volume is restated (`dollar_volume_basis.mli`). The rule and the direction of the effect are not affected | `PREREG.md` lines 17-18; `NKLA` around 2024-06-25 |
| 2 | **Stop raise mixes bases (#2982),** isolated | `ELGX` / `ELGXQ`, 2000-09-27, k0 k1 |
| 3 | **Missing days cost a name its relative-strength score,** 30 points here | `NKLA` 2020-03-13: 40 of 56 weeks end on the index's day, 52 needed |
| 4 | **The liquidity exit can fill on a bar with no volume** | `ABEV` 2004-06-28, k0 k1 k4 |
| 5 | **The tie-break hashes the ticker,** so a rename redraws the pick | `ELGXQ` 2000-08-25, k2 (inferred) |
| 6 | **The lane has no guard against test bar files** (§5, item 5) | `observatory/lane.sh` line 338 |
| 7 | **`private-manifest.md5` omits `equity_curve.csv`.** Its md5s are in §9 | `results/kK/private-manifest.md5` |
| 8 | **The committed chain logs stop at `PACKPREP`.** I saw no `SYMBOL-CHANGE-RERUN kK DONE` line. They were probably copied before it was written | `results/kK/chain-kK.log` |
| 9 | **The chain's count of `NKLA` lists leaves out 2018.** It says 5 before 2020-06; there are 7. The check itself is right | `chain.sh` line 318 |
| 10 | **The pack renderer leaves blank areas** in a very tall page: Chrome did not paint parts of a 41,618 px screenshot | `review_pack_render.sh`, parts 10, 22 to 26 and 28 |

A search of the issue tracker found no issue for items 1 and 3 to 9; item 10 was not searched. Items 3 and 4 fit the checklist of #3239. The list and file faults in the last two reports are not repeated here.

## 8. Not applied exactly as written; not verified

- **Δ is at 2026-06-26, but the daily curves end on 2026-06-25.** I valued open positions at their final prices. To 06-25 the medians are −0.195, +0.237 and +0.044, the same.
- **Drawdown has no wording rule in the PREREG,** so I report it and call nothing higher or lower.
- **No cell isolates #3945.** §3.4 shows no effect on the days it can check. It cannot show one that a list change hides.
- **`NKLA` is the same company under a ticker it did not have in March 2020.** That is what the rule does by design. No later price enters the decision.
- **Bar files.** The run used the 2026-12-27 bars. 48 of the 826 symbols VOL traded were fetched again here on 2026-12-28. The fills still lie inside the newer bars for all but `UUGRY` 2006-08-14, whose scale has since been corrected (`c03`).
- **Not verified:** the missing relative-strength reading and k2's miss, as said above; and that the flag does nothing in the live picks.

## 9. Evidence

- **Code and image:** 1c9369011a48d48ad634ce65d4510e015b17abcb; `ghcr.io/dayfine/trading-ci@sha256:55ebf7f781b24c44bdad7e4ea119c5b1a77824eded2a77d1ee72b18e21870463`.
- **Data stage:** warehouse `live-rule-13161` (13,161 entries, manifest md5 `ad9dd0d85d0354ff08da66ef183964e3`); `corpact-2026-12-27`; bars `data-20261227`; 16,119 `dividends.csv`; lists `live-rule-lists-2026-12-30` (`lists.md5.txt`).
- **Cost:** 7.50 to 7.55 GB peak memory, 74 to 92 minutes a cell.

| seed | VOL `trades.csv` md5 | REN `trades.csv` md5 | `private-manifest.md5` |
|---|---|---|---|
| k0 | 235a7dd226b5262d44f322fa2a0b9929 | 3d98b9cbe9e356c2ee5514034b1d1ba0 | 7a88790fac13990417e4195ceb8d0a01 |
| k1 | 23bedd43f6fe0c48822ecc544fd59c76 | 8695d19c05bd6a558c2573fa24abe315 | 1c498c77cd94442d2f907bc3ba47fbc0 |
| k2 | ad60f7f9aba67a8863a2a49f6d43450e | 1bab60c4a5de0024ca2c7803879bb064 | 89db35b05b3af4c6b592c21393142ec9 |
| k3 | 65548ea3e80e2b7113dda20858f10d9d | d4e91c6184c36cc5383bd57e0a80c123 | 57edf5a12dfda421b698d2658f659628 |
| k4 | 271c542728de34e2ab52e7d23ff72b18 | ffa6f70131cf3d2cd23a1d8cd595ca54 | 1ca9fe3c54d81552aaa0abb09e402095 |

| seed | VOL `equity_curve.csv` md5 (private) | REN `equity_curve.csv` md5 (private) |
|---|---|---|
| k0 | d217102667d0e3896fb48726919da755 | 421ab538a1ec53b8687e78f2cc1bad49 |
| k1 | 202a82d5c540671f2a011236b10d202f | b3ab55eb3cf19309967e43c77f8b2168 |
| k2 | ba54a35ee7394f698fad52a5f72924c9 | 73938f359eabf8865c8c7e633ddbbd97 |
| k3 | d9ee402f7f8e67b3ac7fce52f74c8335 | 5731248a16b29c07bc4073872485d673 |
| k4 | 0f598a5a582722646f8120eebc23d3d2 | 49894a65380b55336a1bffed23d79dbc |

**Tables.** `barwalk-public.tsv` (319 rows, md5 `99c25cd157821d1daeb72664f1483399`) has the old columns plus `call_from`, which names the table each call comes from. `barwalk-private.tsv` (107 trades with prices, md5 `80a5abeb9b751425ad468f0ba6e9e658`) is private.

**Scripts** (Python, in the private copy under `reading-scripts/`, each with its output in `out/`):

| script | what it reads |
|---|---|
| `a02` | validity: lists, V6, LISTWIRED, macro series, md5s |
| `a01`, `a06`, `a07`, `a08` | w, and scans of bars, scale and factor changes |
| `c01`, `c02`, `c03` | carried calls, the share table and both bar-walk tables, bar-file dates |
| `b03`, `b09` | returns, drawdown and own numbers by period; SPY |
| `b04`, `b05`, `b07`, `v02` | split of each Δ by trade; seed noise and removals; direct and knock-on effects |
| `b11`, `b12`, `b14` | drawdown windows; first differences; exposure by market condition |
| `n01`, `n02`, `n03` | the `NKLA` / `VTIQ` position: size, stops, volume |
| `d01` | the last second reader's three trades, distance below peak at the end, `NKLA`'s matching weeks |
