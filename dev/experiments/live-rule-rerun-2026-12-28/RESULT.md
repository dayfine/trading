# Result: month-end live-rule lists (LR) on today's defaults

Rule: `PREREG.md` in this directory, merged at 59cbe3c51 before the run and unchanged since. Five seeds (k0 to k4) that differ only in how ties are broken, 2000-01-03 to 2026-06-26, starting with $100,000. **New** is this run. **Old** is the LR arm of `../live-rule-universe-2026-12-27/`, on the same lists, bars and corporate actions. No cell uses an S&P 500 universe.

**Verdict: the data checks pass in all five seeds. Under the rule fixed before the run, LR on today's defaults becomes the baseline.** Trades with defective prices hold **3.81 / 4.15 / 4.12 / 4.16 / 4.30 %** of summed \|w\| in k0 to k4. The line is 5 %, and no seed is within 0.3 points of it. Two readers called the walked trades independently and found the same defects among them (§1.3).

Three things to know about this pass:

- **One reading of the rule, written down before the run.** A file on a wrong but constant price scale is not a defect. If those trades counted, every seed would fail: 7.36 to 7.95 % on this read's list, 5.31 to 6.76 % on the clear cases alone.
- **k4 has little room.** With the uncertain calls counted it reads 4.62 %. It read 5.03 % until a company filing cleared `MRUS` during review (§1.2). With the trades that have a fault but a right return it would be over: 4.98 % on the first reader's eleven, 7.10 % with the three the second reader added, mostly `OGZPY`. The rule skips both groups.
- **Mostly one trade.** `VTIQ` 2020-03-13 is 89 to 100 % of the defective share. It is also the largest profit in every seed.

**Returns do not decide, and they are within path noise of the old run.** The median change is −0.098 log, about 0.4 points a year. The PREREG allows the word "lower" only from 0.20. All five seeds are down because all five miss the same trade: the index flag closes the gate on 2023-10-06, so `MMYT` is not bought. Without that one trade in the old run, the median change is +0.091. Every seed ends below SPY with dividends.

The move is for fidelity: backtests will screen the same kind of list as the live picks. It is not evidence that these lists earn more.

In this file, w is a trade's profit or loss divided by NAV on the last trading day before its fill, with open trades at their final price. Log points are contributions to ln(end NAV). Public files are under `results/kK/`. "Private" files sit at the same path in `dayfine/trading-results`. Names such as `b07` are the scripts listed in §9.

## 1. The rules, in order

### 1.1 Checks made by the chain

| check | needed | k0 / k1 / k2 / k3 / k4 | file |
|---|---|---|---|
| lists equal the old kit's | 318 of 318 | 318 in all | `chain-kK.log`; rechecked in `a03` |
| every listed name has bars | 0 absent | 0 of 12,208 in all | `lrr-LR-kK-absent.txt` |
| no twin pair on one list inside its span | 0 | 0 of 86,972 pair-lists (3,967 rows) in all | `chain-kK.log`; rechecked in `a03` |
| V6COUNT: one company held under two names | 0 | 0 in all | `lrr-LR-kK-s0.validator.log` |
| V6 against the old cell | logged | 0 and 0, exit 0, in all | `lrr-LR-kK-s0.v6diff-OLD.log` |
| LISTWIRED: placed names not on the list in force | 0 | 0 of 757 / 746 / 739 / 740 / 756 | `lrr-LR-kK-s0-listwired.tsv`; recomputed from private `entries.tsv` |
| MACROSERIES: weekly macro series equals the stored flag-on one | md5 `9ded2c4f…` | equal in all | `chain-kK.log`; private `macro_trend.sexp` |

All five seeds are valid. No chain log holds a warning, an abort or a mismatch.

**One thing changed between the runs.** Under `trading/`, the commits from 8eb345220 to 59cbe3c51 change one default, `index_prior_stage_from_bars` (false to true, #3917), besides comments, tests and CI. The container image is newer too, and it changed nothing: the 3,003 trades that both runs made (594 to 608 a seed) have exactly the same return in both, and NAV is identical for the first 53 trading days, up to 2000-03-17 (`d04`). That is the first Friday on which the flag changes the macro label (`b01`). `params.sexp` lists overrides only, so it does not show the flag; the commit and MACROSERIES do.

### 1.2 The bar walk, first read

The 10 largest gains and 10 largest losses in each seed are 100 rows and 32 distinct trades. 31 match a row of the old table by symbol, decision, fill and exit. One is new: `FN` 2024-08-30, in k1. I called all 32 from their bars: 2 defective, 2 on a wrong constant scale, 28 clean. I also scanned all 963 distinct trades for bars without trades, missing days, foreign holidays, factor changes and scale (`a06` to `a12`), and found no defect beyond those below. The 26 trades that no old cell made all read clean (`e02`). Calls and reasons are in `barwalk-public.tsv`.

| % of summed \|w\| (`a09`) | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| **defective (decides; the line is 5)** | **3.81** | **4.15** | **4.12** | **4.16** | **4.30** |
| defective + uncertain | 4.14 | 4.48 | 4.13 | 4.17 | 4.62 |
| defective + other faults that leave the return right (`f14`) | 4.34 | 4.50 | 4.33 | 4.76 | 4.98 |
| defective + wrong constant scale, this read's list | 7.36 | 7.95 | 7.40 | 7.80 | 7.91 |
| the same, clear multiples only | 5.31 | 6.76 | 6.27 | 5.64 | 5.93 |
| both readers' lists + `VHI` + `VGR` | 7.60 | 8.20 | 7.48 | 8.05 | 8.15 |
| old run, defective | 3.76 | 4.07 | 4.03 | 3.90 | 4.05 |
| summed \|w\| of all trades, new run | 8.146 | 7.998 | 8.069 | 7.953 | 8.204 |

**The three defective trades**

- `VTIQ` 2020-03-13 (all seeds, +217 %, 3.81 to 3.96 % on its own). The company became `NKLA` on 2020-06-04, but the position stayed on the old symbol. 27 of its 83 bars are placeholders, and it was sold on one on 2020-07-13.
- `LACO` 2020-05-22 (k1, k2, k4, +31 %, 0.26 to 0.27 %). The bars are the Mexico City line in pesos; none exists on a Mexican holiday. It is the only trade outside the walk that carries an old DEFECTIVE call.
- `GRA` 2015-06-05 (k3, k4, −19.9 %, 0.19 to 0.20 %). The old table had it uncertain; this read is stricter. The file carries a later spin-off's factor (about 0.8) up to 2015-12-31 and drops it on 2016-01-04, a month before the ex-date. The false step triggered a ticket that had rested since June 2015. The real spin-off on 2016-02-04 then fell inside the hold, unadjusted and uncredited, so the true return is near zero. The rule names "an unadjusted split" and adds that a factor that changes during the hold counts "where it makes the trade's return wrong". This one does. With `GRA` left uncertain, k3 and k4 read 3.96 and 4.11 %, and the outcome is the same.

**The two uncertain trades**, neither of them in the walk

| trade | seeds | return | share, % | why it cannot be settled from the bars |
|---|---|---:|---:|---|
| `ABEV` 2004-05-21 | k0 k1 k4 | +34 % | 0.31 to 0.32 | 110 of 172 bars repeat a price with no volume; the exit is at the last traded close |
| `MTRJY` 2010-08-20 | all | −1.5 % | 0.01 | 16 of 28 bars have no volume |

**Cleared during review: `MRUS` 2025-06-06** (all seeds, +45 %, 0.41 to 0.43 %). It was uncertain because the delisting exit took a last bar with no volume, below the last traded close. The company's [filing](https://www.sec.gov/Archives/edgar/data/1651311/000119312525335925/d949701dsc14d9a.htm) says the shares ceased to trade before the open on 2025-12-30, so that bar, 2025-12-29, was the last session. It also says the last tender period ended that day and the holders left were paid the offer price less Dutch withholding tax. The bar's range lies between that net amount and the offer price. `qc-results` found the filing after the result was known, and the call moved in the favourable direction; the deciding row does not use it. With `MRUS` still uncertain the row reads 4.55 / 4.90 / 4.55 / 4.60 / 5.03 %.

**Other faults, not counted.** The rule asks about a trade's own prices. Eleven trades (dated by fill) have a fault in the file or in the order, but real prices in the hold and a right return. They are the OTHER_FAULT rows of `barwalk-public.tsv`:

- **Tickets that rested across a split:** `CUBI` 2014-05-30 (all seeds), `CVBF` 2002-01-22 (k3), `WDR` 2000-06-01 (k4). The run moved the stop at the split and not the trigger (§7, item 13; `f12`).
- **A false step in the adjusted series** (`f13`): `WDR` and `CVBF` again, `BN` 2013-10-17 and `TTDKY` 2009-12-14 (all seeds), `WAVX` 2014-06-03 (all but k2), `LSTA` 2013-09-23 (k3), `MRH` 2014-10-22 (k0).
- **Others:** `HPC` 2008-04-18 (k3, k4), one price repeated without volume in the months before the fill; `WATT` 2018-01-24 (k0, k3, k4), sold by the liquidity exit on a wrong volume; `FANUY` 2015-02-17 (k1, k4), a doubtful dividend.

The old second read called `WDR`, `HPC` and `LSTA` uncertain. The rule carries only the calls in the old public table, so that stays a note; with those three added to the uncertain, k3 and k4 would read 4.43 and 4.90 %. The scan for false steps used a cut of 8 % and 400 days before the decision. It also finds `UUGRY` 2006-08-14, which is in the wrong-scale list; added to the eleven other faults, it would put k4 at 5.11 % (`f14`). At a cut of 5 % six more trades come in, where an ordinary day's move looks the same as a false step.

**What would change the outcome.** `MRUS` alone as a defect still passes everywhere (4.71 % at most). `MRUS` and `ABEV` together put k4 at 5.01 % (`d02`). `MRUS` and the eleven other faults together put k3 and k4 at 5.19 and 5.39 % (`f14`). `qc-results` checked both: `MRUS` is clean, and `ABEV` stays uncertain, leaning clean. With `MRUS` settled, no call on `ABEV` or `MTRJY` can fail a seed. One missed defect in a large clean winner would also fail a seed: `TRGT` `OGZPY` `ODSY` `DXCM` `PEGA` `LQDT` in every seed; `NFLX` `AN` `GPN` `HOV` in k1 to k4; `LGND` `HURN` `LAD` in some; `HOFF` in k1; `TGI` `BHC` `ADNT` in k4. No walked loss is large enough.

**Wrong constant scale.** 43 trades (23 to 28 a seed) sit on a file whose closes differ from the traded price by one constant factor through the hold, so their returns are right. 24 are the old first reader's clear multiples (`ARDX` `BFH` `CASC` `CBI` `CEDCQ` `CGRN` `CPA` `DSGR` `EMWP` `EPRS` `GECC` twice `HOFF` `ITRA` `MECA` `MTCH` `NVLN` `OVRL` `PARL` `PHLY` `RTKH` `SATCQ` `SGU` `VION`). Another 13 were on the old second reader's list (`CBSH` `CRESY` `GASS` twice `IART` `IMOS` `IP` `JEF_old` `RAH` twice `UUGRY` `WAVX` `ZD`). Six are new finds (`ARA_old` `DSCP` `IUSA_old` `RSE1` `ZWS` twice). The two `GASS` trades are walked; the old first read had them clean, and its second read put them on a wrong scale. Test (`a07`): every close from 90 days before the decision to the exit fits one factor at least 1 % away from the cent grid, or the tick grid or a later reverse split shows a clear multiple.

The walked trades hold 20.6 to 22.7 % of summed \|w\|. Counting credited dividends in w changes no outcome (`a14`). I used no new fact, so no call was cleared by one.

### 1.3 The second read

A second reader called the 32 walked trades from the bars alone. It saw no earlier call, no trade names from earlier reads and not this file. Its calls are in `barwalk-second-read.tsv`: 25 clean, 2 defective, 2 on a wrong constant scale, 3 with another fault, none uncertain.

| % of summed \|w\| | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| second reader alone, walked trades: defective | 3.81 | 3.88 | 3.85 | 4.16 | 4.03 |
| **standing call (the stricter of both reads and the carried call): defective** | **3.81** | **4.15** | **4.12** | **4.16** | **4.30** |
| standing: defective + uncertain | 4.14 | 4.48 | 4.13 | 4.17 | 4.62 |
| standing: defective + other faults, both readers' | 6.41 | 6.58 | 6.41 | 6.95 | 7.10 |
| every trade either reader puts on a wrong scale, + `VHI` + `VGR` | 7.60 | 8.20 | 7.48 | 8.05 | 8.15 |

- **Same two defects:** `VTIQ` and `GRA`. The second reader nearly called `GRA` "other fault", because its prices are real; the wrong return decided it. `LACO` is not walked and stays defective by the carried call.
- **Same wrong scales:** both `GASS` trades.
- **Three trades this read had clean and the second has as "other fault".** `OGZPY` 2004-09-17 (1.64 to 1.76 %): the split file has the 2006 change of the receipt ratio as 2-for-1 and a day late, while the bars and the trade use 2.5, so the return is right. `WCRX` 2010-08-27 and 2010-09-03 (0.42 to 0.43 % together): the special dividend is stored about a quarter too small, so the price return is right and the dividend credit too low. Under the rule both count as clean. If `OGZPY` were a defect every seed would fail. `qc-results` checked it and calls it clean, because the bars and the factor the run applied are both 2.5. The [form of the 2006 deposit agreement](https://www.sec.gov/Archives/edgar/data/1358581/000101915506000052/gazpromdep.htm) gives four shares a receipt (Exhibit A, read by `qc-results`); no source read here gives the earlier ten or the effective date.

One call was cleared by a new fact: `MRUS`, during review (§1.2). It is not in the walk.

### 1.4 Against the old run (description only)

None of this decides anything.

| seed | return to 06-26, new / old % | Δ log | max drawdown, new / old % | change, points | filled trades, new / old | win rate of closed trades, new / old % |
|---|---:|---:|---:|---:|---:|---:|
| k0 | 513 / 600 | −.134 | 30.7 / 30.3 | +0.4 | 632 / 623 | 38.7 / 38.4 |
| k1 | 536 / 664 | −.183 | 35.1 / 26.8 | +8.4 | 614 / 609 | 38.4 / 38.1 |
| k2 | 574 / 644 | −.098 | 31.8 / 28.5 | +3.3 | 614 / 612 | 38.1 / 37.7 |
| k3 | 431 / 473 | −.075 | 34.0 / 30.7 | +3.3 | 618 / 615 | 37.7 / 37.1 |
| k4 | 551 / 555 | −.005 | 30.0 / 29.6 | +0.4 | 627 / 626 | 38.5 / 37.6 |
| **median** | 536 / 600 | −.098 | 31.8 / 29.6 | +3.3 | 618 / 615 | 38.4 / 37.7 |

Sources: `lrr-LR-kK-s0-actual.sexp`, private `equity_curve.csv` and `final_prices.csv`, `b03`, `e01`. Changes are taken before rounding. The curves stop on 2026-06-25 (508 / 530 / 569 / 434 / 546 % new, 595 / 657 / 638 / 475 / 549 % old). The PREREG asks for 06-26, so I marked the open positions at the run's final prices.

Every \|Δ\| is under 0.20, so each seed is one path draw, and the median is under 0.20, so the new cells may not be called lower.

**SPY with dividends** made +701 % to 06-26 and +706 % to 06-25, which confirms the old report's figure: 8.2 % a year, with a maximum drawdown of 55 %. All five seeds of both runs end below it.

### 1.5 The baseline's own numbers (description only)

New cells, median of five seeds, range in brackets (`d01`, `b03`, `b09`). Win rates here include open trades at their final price.

| | whole run | 2000-08 | 2009-16 | 2017-26 |
|---|---:|---:|---:|---:|
| return % | 536 (431 to 574) | 33.5 (28 to 50) | 186 (150 to 203) | 65 (54 to 70) |
| a year % | 7.24 | 3.26 | 14.05 | 5.45 |
| SPY with dividends, return % (a year) | 701 (8.17) | −28 (−3.55) | 193 (14.36) | 279 (15.08) |
| maximum drawdown %, LR / SPY | 32 / 55 | 21 / 51 | 20 / 27 | 32 / 34 |
| filled trades | 618 | 171 | 183 | 264 |
| win rate % | 38.8 | 40.0 | 45.8 | 31.7 |
| trades that at least doubled | 8 (6 to 8) | 2 | 3 | 3 |
| top five trades, % of net price profit | 92 (81 to 97) | 203 | 62 | 303 |
| top five trades, % of gross profit | 22 | 32 | 35 | 33 |

LR beats SPY in 10 to 12 of 27 calendar years. All five seeds trail it in every year from 2021 to 2026.

## 2. What this run can and cannot say

**It can say** that LR on today's defaults passes the data checks as written, and that the gap to the old run is one traced trade plus the reshuffle behind it.

**It cannot say**

- that LR earns more or less than the yearly lists on today's defaults. That arm was not rerun. The new cells end below the stored yearly-list cells of the old kit in all five seeds (median −0.145 log), but those ran with the flag off, so that figure mixes two changes. Against the flag-on yearly cells of `../index-prior-stage-2026-12-26/` (arm IP, same size settings, older data stage) the median is −0.03, from −0.59 to +0.10. That is no test either.
- that the index flag helps or hurts. It opens or closes the gate on eleven Fridays of one history, and one missed trade sets the sign.
- that five of five seeds is strong evidence. The seeds redraw tie order only. They share the market, the lists and most trades, so it is one observation.
- anything about return gaps under roughly 0.2 to 0.3 log.
- what the strategy earns after spread and market impact. Neither is charged.

## 3. Why the new run differs from the old one

### 3.1 One default, eleven Fridays

The flag makes the macro read use the index's previous stage. It changes the label on 123 of 1,335 Fridays (`b01`). On 112 of them the label moves between Bullish and Neutral, and the number of candidates admitted barely changes. On eleven it moves the gate (`b08`): closed on 2000-03-17, 2007-09-14, 2007-09-28, 2007-11-09, 2007-11-16, 2015-08-07, 2015-08-14, 2023-10-06, 2023-10-13 and 2023-11-10; opened on 2011-11-25.

Placed entries that differ: 15 to 21 only in the old cell and 18 to 26 only in the new one, 2 to 3.4 % of those placed (`b02`). The old cells placed 9 to 13 on the ten closed Fridays. The rest come later, from the cash and slots this sets free: of 113 distinct entries that differ, 34 fall before 2023-10-06.

The ten closed Fridays gave the old cells 14 distinct fills. Two won: `MMYT` (+155 %) and `SUN` (+21 %). Without `MMYT` they lost 0.04 to 0.07 log a seed (`b07`). So the flag kept out a run of small losers and one very large winner.

### 3.2 Three traces

1. **2000-03-17, the first difference in every seed** (`b12`). Old: the gate is open, and `AMSY`, `PTIX1` and `SCMWY` are placed in every seed, `ATYT` and `HDC` in some. All that filled were stopped out by 2000-04-17, at −4 to −14 %. New: nothing is placed. The new cells lead by 0.03 to 0.04 log at the end of 2000.
2. **`MMYT` 2023-10-06** (`b10`, `b15`). Old: placed that Friday, filled 2023-10-26 at about 14.5 % of NAV, sold 2025-02-25 at +154.5 %, worth 0.18 to 0.20 log a seed. New: the gate is closed and the audit has no row for it. The name appears on 2023-08-04 in every seed and on 2023-09-08 in k1 and k4 (skipped, no structural stop), and never again. **It is not bought in any seed.** Part of the cash stayed idle: the new cells were 47 to 62 % invested on 2023-10-25 against 57 to 65 %, 41 to 54 % on 2024-03-28 against 54 to 64 %, and about level by 2024-06-28. The rest went to `TK`, `OKE`, `TNK`, `IOT`, `GKOS`, `AGI`, `WPM`, `CNTA`, `TGI` and others.
3. **k1's maximum drawdown, 26.8 to 35.1 %** (`b06`, `b11`). Both cells fall about 27 % from 2021-12-27 to autumn 2023. The old one then rises 0.31 log to October 2024, 0.20 of it from `MMYT`, and passes its 2021 peak. The new one rises 0.17 log and stops 14 % short of it. From their own late-2024 peaks both fall by about a quarter again (25.8 % old, 24.8 % new). In the new cell that second fall joins the first. With `MMYT` taken out, the old k1 reads 32.2 %, so that trade explains about 5.4 of the 8.4 points. About eight small losers that only the new cell holds (`SKYT`, `GOOGL`, `MNSO`, `WWD`, `WABC`, `MGNI`, `FN`, and `AGI` giving back a gain) explain most of the rest. The new k0, k1, k3 and k4 never regain their 2021 peak; k2 does in December 2024. In the old run only k4 did not. In k3 and k4 the old run without `MMYT` would have fallen further (35.7 and 36.5 %) than the new one did (`b07`).

### 3.3 The change, split by trade

| log points (`b05`) | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| trades in both runs | .000 | −.006 | −.004 | +.003 | +.003 |
| `MMYT` not made | −.182 | −.195 | −.189 | −.203 | −.197 |
| other old trades not made | +.052 | +.060 | +.060 | +.099 | +.116 |
| trades only in the new run | −.007 | −.042 | +.037 | +.024 | +.071 |
| interest, dividends, rest | +.003 | .000 | −.001 | +.001 | +.002 |
| **Δ** | **−.134** | **−.183** | **−.098** | **−.075** | **−.005** |
| Δ without `MMYT` | +.048 | +.011 | +.091 | +.127 | +.191 |

`MMYT` alone is larger than the whole gap in every seed. New winners explain part of the spread between seeds: `TGI` 2024-11-15 (+.06 in k3 and k4) and `CNTA` 2024-08-16 (+.05 in k0 and k2).

### 3.4 Larger than seed noise? No

Two seeds of the same run differ by 0.02 to 0.24 log in the new run (median 0.08) and 0.03 to 0.29 in the old (median 0.13). The change from old to new is 0.005 to 0.183, median 0.098. A permutation test over the ten cells gives p = 0.15 (`b07`). The paired read looks stronger (mean −0.099, standard deviation 0.067, five of five negative), but the five share one missed trade.

| changed by hand (`b07`) | median Δ | seeds down |
|---|---:|---:|
| as run | −.098 | 5 |
| old cells without `MMYT` | +.091 | 0 |
| old cells without the 2000-03-17 tickets | −.135 | 5 |
| without both | +.054 | 1 |
| old cells without every ticket of the ten closed Fridays | +.038 | 1 |
| new cells without `TGI` and `CNTA` | −.146 | 5 |
| both without `VTIQ` | −.098 | 5 |

Only `MMYT` flips the sign. The cause is traced; its size says nothing general.

### 3.5 What is not the cause

Not turnover: 1 to 9 more filled trades a seed. Not a data defect: `VTIQ`, `LACO` and `GRA` are in both runs with the same returns. Not exposure over the whole run: 54.5 % invested against 55.0 %.

### 3.6 Exposure by market and period

Mean invested share of NAV on Fridays, median of seeds, new / old (`b14`). The market is SPY against its 30-week average, a week earlier.

| | all weeks | rising | mixed | falling |
|---|---:|---:|---:|---:|
| 2000-26 | 54.5 / 55.0 | 63.5 / 64.2 | 44.8 / 45.0 | 29.9 / 30.5 |
| 2000-08 | 47.6 / 47.6 | 61.2 / 61.3 | 43.8 / 43.9 | 31.5 / 31.6 |
| 2009-16 | 57.7 / 58.0 | 62.9 / 63.1 | 48.4 / 48.0 | 33.2 / 34.3 |
| 2017-26 | 58.8 / 59.1 | 66.7 / 67.2 | 38.0 / 39.1 | 22.5 / 22.5 |

Exposure follows the market in both runs. Even in rising weeks about a third of NAV is cash.

### 3.7 Where LR trails SPY

New cells, sums of weekly returns (`b30`). "Idle cash" is SPY's return on the share not invested. "Picks" is what the invested share earned beyond SPY, with interest and dividends. Medians are taken column by column, so the parts need not add exactly.

| | invested % | LR | SPY | gap | idle cash | picks |
|---|---:|---:|---:|---:|---:|---:|
| 2000-08 | 47.5 | +.356 | −.192 | +.548 | +.130 | +.467 |
| 2009-16 | 57.6 | +1.141 | +1.215 | −.074 | −.735 | +.601 |
| **2017-26** | 59.0 | +.606 | +1.478 | −.872 | −.558 | −.323 |
| 2017-26, rising | 66.8 | +.419 | +1.103 | −.684 | −.416 | −.267 |
| 2017-26, mixed | 39.3 | +.010 | −.053 | +.063 | +.129 | −.057 |
| 2017-26, falling | 23.5 | +.175 | +.428 | −.253 | −.267 | +.018 |

Until 2016 the picks paid for the idle cash. Since 2017 they do not: about five eighths of the shortfall is idle cash and three eighths is picks (−.28 to −.41, all five seeds). About a third of the picks' part is new in this run; the old run reads −.210.

In the first eight weeks after a fill, trades since 2017 lag SPY by a median of 2.5 points in the new run, and by about 2.7 in the old run and on the yearly lists (`b26`). 40 to 42 % of them beat SPY, against 52 to 58 % before 2017. Over whole holds the yearly lists' picks came out level with SPY (median +.009, −.205 to +.201 by seed), on a few large trades. That is not a test of the lists.

## 4. How it fits what we know

- **The flag's own A/B** (`_ledger/2026-12-27-index-prior-stage.sexp`, yearly lists): median −0.105, five of five negative, all `MMYT`. Same Fridays, same trade. This run repeats that result; it does not confirm it independently. That entry asks later reads to restate the result without the largest shared winner, which §3.4 does.
- **The old report** (`_ledger/2026-12-28-live-rule-universe.sexp`) said its cells could not pin main and estimated the shares after losing `MMYT`: 3.86 / 4.18 / 4.14 / 4.01 / 4.16 %. With `GRA` at its old call, the new shares are 0.02 to 0.05 points below that. Everything the PREREG expected came true.
- **The edge is the fat tail** (memory `project_edge_is_the_fat_tail`): the top five trades make 81 to 97 % of the net price profit. Again one name decides how a comparison reads.
- **26-year path noise** (memory `project_26y_path_noise_floor`): a gap under 0.2 log is one draw. It fits.
- **The record's seed band does not carry over.** The record's own cells on today's defaults (`obs-S` in `_ledger/2026-12-28-half-ticket.sexp`) return 892 / 859 / 730 / 509 / 861 % to 06-25: median 2.26 log, four of five above SPY. The new cells have a median of 1.84 to the same date, none above SPY. Lists, data stage, starting cash and liquidity floors all differ, so this gap measures none of them. With only the lists changed, the old kit read −0.07, inside noise. The 2.48 in memory `project_record_kseed_band` (`vsb-1`) is older than the last two macro changes (#3874, #3917) and needs a note.
- **Weak picks since 2017** widen what `project_2025_anatomy` and `project_picks_2026_scoreboard` found for two years.

I found no contradiction with the ledger or the memories.

## 5. What it licenses, and what the baseline PR must carry

**Licensed:** the baseline PR. It moves the record's specs and pins to these five cells, on this frozen data stage.

**Not licensed:** a change of any strategy default; the sentence "the live rules pick better stocks"; re-opening or confirming verdicts measured on the yearly lists.

**The PR must carry**

1. **Pins that name one data stage**: the commit, image, warehouse, corporate actions, bars, lists tag and the five `trades.csv` md5s in §9. The old report saw the yearly lists move by up to 0.15 log between two stages.
2. **Every place that reads the record.** Its specs are `dev/experiments/record-kseed-2026-10-27/specs/rk-kK.sexp`. `dev/experiments/observatory/lane.sh` reads them (line 34), stages the record's own bars, warehouse and corporate actions with their counts (lines 44 and 46), pins the k0 md5 (line 48) and allows 6 GB a cell (line 50). LR's specs read their lists from `.sweep-output/live-rule-ab/lists/`, so the lane must stage those too, and an LR cell peaks at 7.5 to 7.6 GB (`lrr-LR-kK-s0.rss`). `dev/experiments/observatory/README.md` quotes the md5 (line 219), and `trading/devtools/checks/observatory_lane_check.sh` copies the specs and checks the text (lines 54 to 147). The forward track (`record-484ae7c99`) needs a decision: a new track for LR, with the old one kept as control.
3. **The change of size, said out loud.** LR's specs are the record config at live size: $100,000 to start instead of the default $1M, liquidity floors of $100,000 (entry) and $50,000 (hold) a day instead of $1M and $500,000, and an entry cap of 10 % of average daily volume. Apart from those lines, the lists and the names, the specs are the same. Together with the lists and the data stage, the switch takes the median that people quote from +859 % to +530 % (to 06-25, both on today's defaults). That fall is a change of what is measured, not a finding.
4. **`index_prior_stage_from_bars` written into the specs**, because `params.sexp` does not show defaults.
5. **Only md5s for the lists.** They are vendor data.
6. **Section G's reference list** of the profile card, rebuilt from LR's warehouse before the next card.
7. **The new seed band** for later pre-registrations: 1.67 to 1.91 log, median 1.85, standard deviation 0.09; maximum drawdown 30 to 35 %, median 32.
8. The ledger row, this directory's `README.md` and the memory note (all done with this report).
9. **The known list faults, each with an owner** (#3239 holds the checklist). Each fix is a rule on every list, never a name taken out by hand. The yearly lists' own faults, ten foreign lines and a gold future, leave with them.
   - **Symbol changes.** A held name must move to its new symbol; a dead symbol must not return to the lists or be reused (`VTIQ`). Expect a re-pin: marked at its successor's close, `VTIQ` alone adds about 0.18 log a seed (`b31`).
   - **Foreign series** in edge years (`LACO`, `MGROS`, `DPM`) or never flagged (`SUPR_old2`).
   - **Files on a wrong constant scale.** They let in names that really traded under $5 (`CGRN` `EPRS` `ITRA` `RTKH` `SATCQ` `CASC` `WAVX`) and kept `CMRE` out.
   - **Funds, notes, units, preferreds, futures and blank cheques** (`BFK`, `RCC`, `GFLU`, `JPMPRD`, `FGBMM26`, `CCIX`).
   - **REITs with no label** (`SNH` `APTS` `TCR` `MHX` `GBP`, and `EFC` under "Financials"): `trading/analysis/data/universe/lib/composition_policy.ml`, lines 68-78, reads only the label.
   - **Vendor basis breaks** on 2003-09-10 and 2016-01-04, exits on bars with no trade, uncredited spin-offs (#3215) and false dividend credits (§7).
   - **Smaller store faults** from the old §7: mixed volume basis (`WATT`, #3136), bad rows (`LSTA` `HPC` `WAVX` `CMD`), wrong split files (`OGZPY` `BFH` `CBI` `ARDX`) and a bar on a US holiday (`USAS` 2019-01-01).

**Main limits of the new baseline**

- It is one history with five redraws of tie order.
- Its largest profit is a defective trade. Without `VTIQ` the seeds return 371 / 389 / 419 / 307 / 399 %. Marked at the successor's close they return 632 / 657 / 703 / 536 / 677 % (`b31`). The run understates that trade.
- No spread or impact is charged. The median ticket is 0.19 % of a day's dollar volume and the 90th percentile 1.9 %. The 10 % cap is checked at the decision; measured at the fill, 3 to 8 tickets a seed are above it (volume faults such as #3136 are not corrected, so some are overstated). The worst, `RCC` (decided 2025-04-25, filled 2025-12-22), is about twice a day's volume (`b32`).
- It starts 27 to 33 % below its peak (`b06`).
- Month-end lists are not the weekly lists that live uses.

**Options. The choice is the user's.**

- (a) Make the baseline PR now and fix the list faults by rule later, with a re-pin. This is what the rule licenses and what the user chose on 2026-12-28.
- (b) Fix the symbol-change fault first, since `VTIQ` is nearly all of the defective share and the largest profit. The price is a new pre-registration and another run. The rule does not ask for it.
- (c) Decide by rule whether funds, notes, units and unlabelled REITs belong on the live lists. The weekly picks have the same question.
- (d) Look at the two parts of the shortfall since 2017, idle cash in rising weeks and weak picks, under a new pre-registration, after checking the ledger for the deployment levers already rejected.
- (e) On returns, stop here. More tie-order seeds test nothing about the lists.

## 6. Review-pack look

The pack holds vendor prices, so it stays off the public repo and has no link. It charts k0. I looked at every tab to its end. The headline figures equal `lrr-LR-k0-s0-actual.sexp`: +508 %, 7.1 % a year, drawdown 30.7 %, 626 closed trades, 6 open. No empty panel and no broken text.

| signal | reading |
|---|---|
| 1. eras against SPY | confirmed: LR's lead peaks at 1.93 times SPY at the end of 2020 and ends at 0.75 |
| 2. cash in the 2003-04 rebound | confirmed: every seed trails SPY in both years |
| 3. lag in 2009-10 | refined: 2009 in every seed, 2010 only in k0, which did not hold `NFLX` |
| 4. 2015-19 "eroded … mostly led while the market rose" | wording rejected: the erosion is on falling and mixed days |
| 5. rising days since 2021 far behind SPY | confirmed: §3.7 |
| 6. the 2021-12-27 peak given back | confirmed: §3.2 |
| 7. stop under 2 % below entry, 15 to 19 trades | small; no action |
| 8. entry level 10 % or more below the decision close, 11 to 20 trades, a loss in every seed | known stale-entry class, screened as no-build |
| 9. trail never raised across a basis change, 89 to 101 trades | known (#2982); net positive |
| 10. 574 of 626 fills under twice normal volume | known; volume screen was no-build (#3883) |
| 11. 121 fills from above the entry level | known from earlier packs |
| 12. 21 gate reopenings, late in 2010-08 and 2025-05 | same as the old run |
| 13. 2023-25: +5 % against SPY +86 % | confirmed: the `MMYT` trace |
| 14. ten trades made more than all realised profit | confirmed: fat tail |
| 15. no trade used the 4 % fallback stop | as configured |
| 16. 96 of 342 stop exits more than 0.5 % past the stop, one sold late | the late one is `JBLU` 2010-04-23: the stop was touched to the cent two days before; also in the old run |
| 17. 55 % invested, 5.4 positions | §3.6 |
| 18. no fill without a bar; V13 = 7 | same level as the old run |
| 19. seed spread 508 / 530 / 569 / 434 / 546 % | §3.4 |

The faithfulness table agrees with my own counts. In k0, 19 fills came while the gate was closed, all on tickets placed on an earlier Friday when it was open (`b20`). `JJSF` 2010-04-20 was placed with relative strength negative but improving, which the book allows when everything else is positive; there are one to three such tickets a seed, in the old run too (`f04`).

Two of the pack's fault counts are false alarms with one cause: it does not undo a split or spin-off factor during the hold. "Fill at or above the trigger" fails for 15 or 16 trades a seed, 23 in all. With the run's own factors undone, no fill in the five cells is under its trigger (`f10`). "One fill outside the day's range" is the same thing (`CBSH` in k0, `OKE` 2013-09-18 in k1). Stop distances are right (`f11`), except for the three tickets that rested across a split (§7, item 13).

**Profile card**, old to new, medians: beta .36 to .35; up capture .51 to .50 and down capture .41 to .40; win/loss ratio 2.61 to 2.53; largest trade's share of profit 34 to 45 %; longest drawdown 1,569 to 1,641 days. Section G catches 34 of the reference winners instead of 35 and reads `Redraw`. Its reference list still comes from the record's universe.

## 7. Defects found

Vendor-data items belong in the checklist of #3239.

1. **A false step triggered a resting ticket.** `GRA`, 2016-01-04 (§1.2). The old report found 14 names on that break by looking for steps of 1.4 times or more. This one is smaller, so 14 is a floor. Of the trades and tickets that cross the two known breaks, only `GRA` shows a false step (`b17`).
2. **Dividend credits that look wrong** (`a13`): `TTDKY` ex 2010-03-30, about 15 times too large (0.58 % of NAV, all seeds); `RAH` ex 2004-10-06, counted twice (0.24 to 0.28 %, all seeds); `FANUY` 2015-03-26 and 03-29, a Sunday (0.42 %, k1 and k4); `MRH` ex 2015-07-29, merger cash although the price did not fall (2.16 %, k0; already in the old report). On a file with a wrong scale the dividend is not scaled with the prices. Besides `RAH`, the only sizeable case is `UUGRY` ex 2006-12-20, probably about twice too large (0.14 % too much, k0, k1, k3, k4); all dividends on the 43 wrong-scale trades come to 0.45 to 0.79 % of NAV a seed (`f14`).
3. **A delisting exit on a market holiday.** `S1` leaves on Good Friday 2005-03-25 in every seed; its last bar is the day before.
4. **Stock dividend applied with a wrong ratio.** `CBSH` 2005-11-25: a 5 % stock dividend applied as 19/18.
5. **More files on a wrong constant scale**: the 19 beyond the old first list in §1.2, `GASS` among them.
6. **`private-manifest.md5` leaves out `equity_curve.csv`** (6,900 lines a cell), as in the last two runs. The md5s are in §9.
7. **`params.sexp` does not show defaults**, so a run cannot prove from it which default it used.
8. **`chain.sh` calls docker in its card step** (and at lines 102, 103, 118, 136, 142 and 197), and this Mac no longer has it.
9. **Pack**: the strategy line starts at a tenth of SPY's under "both start at $1M" (#3760); some tables are cut at the right edge; the trade table rounds to whole thousands, so with a $100,000 start many early trades read `$0k`; the last overview table (missed names) sets its headers off its columns, so the owned count, 116, reads as "Episodes"; k0 and k3 are drawn in almost the same orange; `VTIQ` is graded A with no data flag. Five of the 13 faithfulness checks, 7 of 18 points, are never evaluated, as the pack itself says (Stage 2 with a rising average, a year of history, overhead supply, the sector gate, no Stage-4 hold), so a grade A says nothing about them (`f09`). The render script's one tall screenshot is blank below about 5,300 pixels (#3762), so I captured the tabs one by one. Section G counts a losing trade as a catch (`BYRN` 2023-12-22, k1).
10. **A count in the old report.** It gives 937 distinct trades in the old LR cells. I count 954 by symbol, decision and fill. Nothing here rests on it.
11. The list faults in the old report's §7 are all still there; this run was not meant to fix them.
12. **A dividend can still trip a stop** (#3174; `ex_dividend_stop_adjust` is off by default). Three trades were sold only because the price fell by the dividend: `CHH` 2012-08-24 (−18.2 %, k2), `BKE` 2021-12-17 (−20.5 %, k0, k3, k4) and `CQP` 2010-01-29 (−6.3 %, k0, k3, k4). The old run has the same three in the same seeds. The cash was credited, so no call changes (`f07`).
13. **Tickets that rest across a split** (#3075, open in `dev/findings/registry.sexp`). At the split the run rescales a ticket's stop but not its trigger. `CUBI` (placed 2013-12-20, 11-for-10 on 2014-05-22) and `CVBF` (placed 2001-09-28, 5-for-4 on 2002-01-22) had triggers 7 and 10 % below the close on the day they were placed. The split brought the price down to the order, so they were bought without a breakout. For `WDR` (placed 2000-04-07, 3-for-2 on 2000-04-10) the file's earlier closes were already divided, so the trigger was right and the stop wrong: 41 % below the fill instead of 11 %. In all three the stop that was used is the screened one divided by the split factor. They left by laggard rotation, with returns of +6.5, −2.9 and +13.9 %. The old run has the same three in the same seeds, and of 953 closed trades no other shows a rescaled stop (`f12`). `cancel_resting_entry_on_split` cancels such tickets; it is off by default, and turning it on is a separate decision.

## 8. Not applied exactly as written, and not computed

- **Δ at 2026-06-26.** The equity curves stop on 06-25; I used the run's final prices for 06-26.
- **`GRA`.** It is a spin-off factor, not a split. I read it under the PREREG's later line on factors that change during the hold, and give the share without it.
- **w leaves dividends out**, as the old read did.
- **Not computed:** LR against the yearly lists with the flag on in both, on one data stage; the path if `VTIQ` had become `NKLA` (§5 re-marks one trade only); spread, impact and capacity; weekly lists; the effect of the false dividends on the path.
- **Not verified by me:** the exit codes of the dispatcher's native card run (§9).

## 9. Evidence

- **New cells:** 59cbe3c51, image `ghcr.io/dayfine/trading-ci@sha256:55ebf7f781b24c44bdad7e4ea119c5b1a77824eded2a77d1ee72b18e21870463`. **Old cells:** 8eb345220, image `sha256:86a5159aa054`.
- **Data stage, both runs:** warehouse `live-rule-13158` (manifest md5 `d855e1235722f6b3d89545fc302b1ab8`), `corpact-2026-12-27`, bars `data-20261227`, lists `live-rule-lists-2026-12-27b`.
- **md5s.** `trades.csv` is public in `lrr-LR-kK-s0-trades.md5.txt`; `equity_curve.csv` is private and in no manifest.

| seed | `trades.csv` | `private-manifest.md5` | `equity_curve.csv`, new | `equity_curve.csv`, old |
|---|---|---|---|---|
| k0 | `b4dc7ba46f4b8279df1f1f199de03ead` | `fcb1a439a6af1781902f648ec66ca21f` | `935327d76d0c102751c4b6ea3878d77c` | `6caf784bc2fff45b83ff87f4586498e4` |
| k1 | `f280e8832c9a0add9ccd4fdf8651921e` | `37740146882116656564183a243693fe` | `0db0439adf38ce0e8787ff148289b880` | `f3d89719235e6028ee66f98f3a7e3745` |
| k2 | `8041c82a1ddad88631d80e931e259d33` | `bc4298a7aec9268917141d2fd7b0ff30` | `74a69bc4a1f168be62c80420f73b6c1a` | `851787317a663de6810b6ef34778064e` |
| k3 | `6154ed8a9ec2832f6d802aee37cbfe04` | `04dd0e4523d9c096b7904b939fe942d0` | `36254a9eaf462db47dd9b8d4abf48d7a` | `de2f45095f93737caeeeecdf387924d5` |
| k4 | `bdaa71e641468a022e19879ea4e7031d` | `679043a9d14e0aed2be6401e0c8869ee` | `a7daff197a4d8cea66bbf7a1eabeb816` | `fb4001d16c1c98d726f815c277bbbf86` |

- **Pack:** built by the dispatcher at b199bb224 with the native toolchain; `pack.out` ends with exit 0.
- **Card:** `card.out` shows "exit 1", because the card step of `chain.sh` calls docker, which this Mac no longer has. The dispatcher ran the same command with the native toolchain on the same inputs, and both variants exited 0. I checked that its 40 input files match the cells by md5.
- **Scripts:** private, `reading-scripts/`. `a01` dispatcher's tables, `a02` validity, `a03` lists and twins, `a04` match to the old table, `a06` scan, `a07` scale, `a10` pre-decimal price grid, `a08` `a11` `a12` factor changes, `a09` shares, `a13` dividends, `a14` walk with dividends, `b01` macro labels, `b02` entries, `b03` returns, `b04` `b05` split of Δ, `b06` `b11` drawdowns, `b07` noise and perturbations, `b08` admissions, `b09` trade measures, `b10` `b15` `MMYT`, `b12` first difference, `b14` exposure, `b17` vendor breaks, `b20` pack data, `b21` `JBLU`, `b23` fills inside bars, `b26` eight weeks after a fill, `b30` cash and picks, `b31` value of the defective trades, `b32` size against volume, `d01` periods, `d02` flips, `d04` shared trades, `e01` return table, `e02` new-only trades, `e03` count of wrong-scale trades, `f01` calendar years and the flag-on yearly cells, `f04` tickets with negative relative strength, `f07` stops tripped by a dividend, `f09` `f10` `f11` pack checks, `f12` tickets across a split, `f13` false steps in the adjusted series, `f14` shares with the faults the rule does not count. The other scripts there are side checks that this text does not quote; do not use `b28`, its output is unreliable.
- **Tables:** `barwalk-public.tsv` md5 `cb99563d9e7696fec20a26209b120575` (123 distinct trades: the walk, every trade with a fault in §1.2 or in §7 items 1 to 4 and 13, and every trade that only the new run made). `barwalk-private.tsv` md5 `75eb82eb6ff65386f22368b7e7524998` holds prices and stays private.

The md5s of the private files cited here (bar walk with prices, second read, card, scripts) are in `evidence-manifest.md5`.
