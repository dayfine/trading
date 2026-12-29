# RESULT: the live-rule universe (LR) vs the record's yearly lists (REF)

Rules: `PREREG.md` and `README.md` of this directory at 8eb345220. Since then only the README's status line has
changed. Five paired seeds,
2000-01-03 to 2026-06-26. REF is the record config on 27 yearly top-3000 lists. LR is the same config on
318 month-end lists built with the weekly picks' own rules. No sp500 cell.

**Verdict: the data checks pass, so LR becomes the baseline under the user's rule.** All five seeds are
valid. The bar walk finds one large defective trade in every LR seed (`VTIQ`, 2020) and one small one
(`LACO`, 2020) in three. They hold **3.76 / 4.07 / 4.03 / 3.90 / 4.05 %** of summed |w| in k0 to k4. The line
is 5 %. If every uncertain call is counted as a defect, the shares are 4.49 / 4.80 / 4.45 / 4.53 / 4.95 %.
A second, blind read also passes every seed. If every trade that either read doubted is counted, k4 reaches 5.25 % and
crosses the line (§1). The rule counts trades found defective, not doubted ones, so the check passes, narrowly.

**The pass depends on one reading of the rule.** 24 of LR's traded names have bars on a wrong but constant
price scale, for example a file that sits ten times too high because of a much later reverse split. That does
not change a trade's return, and it is not one of the three faults the rule names, so these trades are not
counted. If they were, every seed would fail (5.24 / 6.68 / 6.12 / 5.33 / 5.65 %). The second read
finds 38 such trades and reads the rule the same way. The PREREG names old closes restated too high as a
known limit of the lists, not as a defect. It does not mention files that are too low. The 5 % line is also the PREREG's own reading of "the data checks pass"; it says the user did not set it.

**On returns the arms are within path noise.** The median Δ is −0.070 log, about 0.3 % a year, and four of five
seeds are negative. That is not proof that the two are equal: one trade decides the wording in either
direction (§3).

Files are under `results/kK/` unless a path is given. "Private" means the same path in
`dayfine/trading-results`. w is a trade's P&L divided by NAV at entry. "Log points" are contributions to
ln(end NAV).

## 1. The rules, in order

### Validity: 5 of 5 seeds

- **Same build, same data.** All ten cells ran at SC_SHA 8eb345220 in image `sha256:86a5159aa054`, on
  warehouse `live-rule-13158` (`chain-kK.log`). The two arms' `params.sexp` differ only in `universe_size`,
  9,582 against 12,193.
- **V6 agrees in every seed**: 0 violations in REF, 0 in LR, exit 0 (`lru-LR-kK-s0.v6diff-REF.log`), and V6COUNT
  is 0. The paired read is licensed.
- **Other validators** (`*.validator.log`): V7 fails 27 to 35 times a cell and V13 5 to 8 times, at similar levels in both
  arms and as in earlier waves.
- **LISTWIRED is 0** for both arms in every seed: no placed long was missing from its governing list. I
  recomputed it from the lists and got 0 in all ten cells.
- **MACROSAME holds**: the macro trend is byte-equal between the arms in every seed.
- **k2 and k3 are reruns.** Same commit, specs and seeds as their first sessions, which could not publish. Their
  headline return and drawdown equal the first runs' (dispatcher's note; the first runs' files are not here).
- **The pre-launch checks hold.** 318 of 318 lists match `lists.md5.txt`. No `twin-pairs.txt` pair shares a list
  inside its span (3,967 rows checked, 0 found). No LR name is missing from the warehouse; REF lacks four
  (`DNGFF HLAN MDFI SYNI`).
- Both arms ran with the index previous-stage flag off. The runs predate its default flip (#3917).

### The data check: the bar walk

For each seed the 10 largest gains and the 10 largest losses by w were judged from their bars, in both arms:
200 rows, 42 distinct trades. Other LR trades were searched by four further routes (below). The table of every
call is `barwalk-public.tsv`. Prices and bar dates are in the private `barwalk-private.tsv`.

| LR seed | Σ\|w\|, all trades | defective trades | **defective share** | with every uncertain call | room under 5 %, strict / with uncertain |
|---|---:|---|---:|---:|---|
| k0 | 8.26 | `VTIQ` | **3.76 %** | 4.49 % | 1.24 / 0.51 |
| k1 | 8.17 | `VTIQ` `LACO` | **4.07 %** | 4.80 % | 0.93 / 0.20 |
| k2 | 8.24 | `VTIQ` `LACO` | **4.03 %** | 4.45 % | 0.97 / 0.55 |
| k3 | 8.08 | `VTIQ` | **3.90 %** | 4.53 % | 1.10 / 0.47 |
| k4 | 8.32 | `VTIQ` `LACO` | **4.05 %** | 4.95 % | 0.95 / **0.05** |

REF, for comparison: 1.52 / 0.42 / 1.98 / 2.50 / 2.01 %, and with uncertain calls 2.12 / 1.01 / 2.63 / 3.15 / 2.63 %.
The shares were computed by three separate scripts from the raw files and agree.

- **`VTIQ` is almost the whole numerator.** Without it the LR shares would be 0 to 0.27 %.
- **In this read the outcome does not turn on any uncertain call**, one at a time or all together. Pooled with the
  second read's doubts, k4 does cross (below). In k4 one more bad trade
  of about 0.4 % of NAV would tip the version that counts all of them.
- **It would turn on a missed defect in one of the large clean winners.** `MMYT` 2023-10-06, `TRGT` 2009-07-31,
  `OGZPY` 2004-09-17, `ODSY` 2009-10-30, `DXCM` 2019-07-05 and `PEGA` 2016-10-28 are each big enough to fail all
  five seeds. `NFLX` 2010-02-12, `LQDT` 2020-08-28 and `AN` 2020-07-31 would fail four, `LGND` 2012-12-14 and `GPN`
  2014-10-17 three, and `LAD` 2012-08-10, `LAD` 2012-08-17, `HURN` 2006-03-10 and `HOV` 2019-09-27 one each. All were judged from
  their bars, and no larger trade was left unjudged. These are the calls for `qc-results` to re-check first.
- **The 20 walked trades hold 22 to 24 % of Σ|w|** in LR and 20 to 27 % in REF. In LR the ten gains hold 19 to 22 %
  and the ten losses about 2.5 %. The losses alone could not fail the check.

**The defective LR trades**

- **`VTIQ`, decided 2020-03-13, exit 2020-07-13, +217 %, w +0.31, all five seeds. Placeholders.** The company
  took the symbol `NKLA` on 2020-06-04. The old file then repeats its last close at zero volume until
  2021-03-02, when a second company takes over the ticker. 27 of the 83 bars in the hold are such rows, and the
  exit fills on one. The whole recorded gain was already there on the last real bar (2020-06-03). `NKLA`'s real
  close on the exit day is about 59 % above the placeholder, so the fault **understates** LR.
- **`LACO`, decided 2020-05-22, exit 2020-10-09, +31 %, w +0.022, seeds k1, k2, k4. Another company's listing.**
  The series has no bar on 12 Mexican exchange holidays in 2019-20 and has real volume on the days around them.
  It is La Comer's Mexico City line in pesos, filed under the old US symbol of Lakes Entertainment. The cleaning
  rule for foreign series dropped it for 2017-18 only, so it was back on the lists in 2019 and 2020. REF held it
  too, in k2 and k4.

**The uncertain LR calls (four trades)**

| trade | seeds | % of Σ\|w\| | why it is uncertain |
|---|---|---:|---|
| `MRUS` 2025-06-06, +45 % | all | 0.40–0.42 | The last bar (2025-12-29) has zero volume and sits below the takeover price. The delisting exit took it, about 7 % under the last real close. The gain should read about +57 %. |
| `ABEV` 2004-05-21, +34 % | k0 k1 k4 | 0.31 | A thin New York line of a real company. 110 of 172 bars in the hold carry the last close forward at zero volume. The exit filled on one of them, at the last traded close. |
| `GRA` 2015-06-05, −20 % | k3 k4 | 0.19 | The one-day fall on 2016-02-04 is a spin-off. The store has no split, dividend or ratio step for it. The run took the loss and credited nothing. |
| `MTRJY` 2010-08-20, −1.5 % | all | 0.01 | A thin OTC line. 16 of 28 bars have zero volume and the exit filled on one. |

**Faults that are not counted, shown apart**

| % of Σ\|w\| | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| defective (the rule) | 3.76 | 4.07 | 4.03 | 3.90 | 4.05 |
| uncertain | 0.73 | 0.74 | 0.42 | 0.63 | 0.90 |
| other price faults on file, not covered by the wording | 0.32 | 0.07 | 0 | 0.33 | 0.21 |
| wrong constant price scale | 1.48 | 2.62 | 2.09 | 1.43 | 1.60 |
| real price gap on a special dividend, cash credited | 0.65 | 0.42 | 0.67 | 0.66 | 0.64 |
| *defective + wrong scale* | *5.24* | *6.68* | *6.12* | *5.33* | *5.65* |
| *everything above together* | *6.94* | *7.92* | *7.22* | *6.95* | *7.41* |

- **Wrong constant scale, 24 LR names.** The raw closes of the whole hold sit a fixed multiple away from the price
  people paid: 18 too high, 6 too low. The return is right in all of them, because fill and exit share the scale.
  What can be wrong is the list's $5 test and its $1M dollar-volume test. Seven names were truly under $5 at the
  decision: `ITRA`, `RTKH`, `SATCQ`, `EPRS`, `CGRN`, `WAVX`, `CASC`. If only those seven were counted with the
  defects, the shares would be 4.29 / 4.45 / 4.44 / 4.19 / 4.60 %, still a pass. With the uncertain calls as well,
  k0, k1 and k4 would cross (5.02 / 5.18 / 5.50 %). `WAVX` stands in the row of other price faults, because its file
  has a second fault. The full list is in §7. REF has 16 such names.
- **Other price faults, 5 trades**: `MRH` 2014-09-19, `WATT` 2018-01-19, `LSTA` 2013-09-20, `HPC` 2007-07-27,
  `WAVX` 2014-05-30 (§7). With these and the uncertain calls, k4 would stand at 5.16 %.
- **Special-dividend gaps**: `WCRX` 2010 (30 %), `CHH` 2012 (18 %) and `BKE` 2021 (20 %) are walked losses. The
  prices are real and the run credited the cash. w here is price P&L only, so they look worse than they were.

**How the other trades were searched.** All 937 distinct LR trades went through these four searches. REF's trades
went through the second and third, and a shorter form of the first.

- *Bars in the hold.* Zero-volume rows, repeated closes, missing days, one-day moves of 25 % or more, and steps in
  the adjusted-to-raw ratio that no split or dividend on file explains. New finds: `ABEV`, `MTRJY`, `MRUS`.
- *US-holiday calendar, from 400 days before the fill to the exit.* A foreign series skips its own country's
  holidays. 919 of the 937 trades have a bar on every US trading day. The rest miss one to four, except `LACO`,
  which misses 20.
- *Tick size, split file and later one-day steps*, for a wrong scale.
- *The twin list and the vendor's name table*, for renamed or recycled symbols.

**Nothing has moved since the freeze** for the judged names. Every fill and exit of the 94 judged trades lies
inside today's bar in the store. `OGZPY` needs the ×2.5 ADR ratio change the run applied; the store's split file
says ×2 (§7).

**REF's walk.** 11 distinct REF trades are defective, more than LR has, but none is large. Ten are other countries'
listings: `SK` 2010-05-28 (Chile, +105 %, four seeds), `STEC_old1` 2010-07-02 (Thailand, +76 %, k3), `LACO`,
`SUPR_old2` 2014-10-24, `KSL` 2011-08-12, `NKRSF` 2003-10-03, `DPM` 2004-03-05, `ALTN` 2009-10-09, `ISA` 2018-06-29
and `HUB` 2021-10-01. The eleventh is `GC` 2020-04-03, the gold future the PREREG names. LR placed only `LACO` of
these. Seven of the others are on no LR list. `SUPR_old2` (36 lists), `DPM` (30) and `STEC_old1` (1) still are.

**A second, blind read.** A second analyst walked LR's trades from the bars without seeing the first read. Its public calls
are in `barwalk-second-read.tsv` (LR only; every trade not listed there was called clean or is on a real price scale).

| % of Σ\|w\| | k0 | k1 | k2 | k3 | k4 |
|---|---:|---:|---:|---:|---:|
| first read, defective | 3.76 | 4.07 | 4.03 | 3.90 | 4.05 |
| second read, defective | 0.00 | 0.26 | 0.26 | 0.00 | 0.26 |
| second read, with its own uncertain calls | 4.08 | 4.39 | 4.04 | 4.36 | 4.84 |
| **both reads pooled: every trade either one doubted** | 4.49 | 4.80 | 4.45 | 4.79 | **5.25** |

- **Both reads pass the check in every seed.** Both call every large winner except `VTIQ` clean, including the six that
  could each fail all five seeds.
- **They differ on `VTIQ`.** The second read calls it uncertain, leaning clean: the last real close was a price people could
  trade at, and `NKLA` closed higher on every session of the hold from 2020-06-05 on (about 0.6 % lower on
  2020-06-04). This report keeps the first read's call, which is
  the stricter one, because the rule names placeholders and the exit fills on one.
- **They differ on `MRUS`.** The first read calls it uncertain, the second clean.
- **The second read doubts three trades the first did not count as uncertain**: `WDR` 2000-06-01 (k4), `HPC` 2008-04-18 (k3 k4) and `LSTA`
  2013-09-23 (k3), dated by fill. Their own bars are right; the history before entry is faulty. It leans clean on all three.
- **It leans towards defective on `GRA`**, the uncredited spin-off. Counted with the defects, it takes k3 to 4.10 % and k4 to
  4.23 %.
- **Pooling every doubt puts k4 over the line.** The rule counts trades *found* defective, so this does not fail the check.
  It does mean that the pass in k4 rests on those doubts not all being defects.
- **k4 is thin in other ways too.** On top of its own uncertain calls, the second read names three groups that would each take
  k4 over the line: five ADRs that show one price a day (5.05 %), `VGR` with `VHI` (5.08 %) and names really under $5 (5.39 %).
  It calls all of them clean or outside the rule. It also rejects a wider reading, in which every exit at a last or repeated
  close is a placeholder. That would fail every seed (6.76 to 7.51 %), mainly through `ODSY`, whose last close is the cash
  price it was bought for.
- **On wrong constant scales the second read reaches the same reading of the rule**, and finds more of them: 38 trades, 22 to
  27 a seed. Two of the 38, `VHI` 2007-03-26 and `VGR` 2021-12-06, change factor while held, because a spin-off was folded
  into the earlier prices; their returns are still fair. With them and the defects of this report the shares would be 7.21 / 7.84 / 7.04 / 7.33 / 7.56 %, a fail in every
  seed.

### Returns: within path noise

| seed | return %, REF / LR | **Δ** at 2026-06-26 | Δ at the curves' last row | max DD %, REF / LR | ΔDD, pp | Ulcer, REF / LR | closed trades | win rate % |
|---|---|---:|---:|---|---:|---|---|---|
| k0 | 984 / 595 | **−0.446** | −0.444 | 35.5 / 30.3 | −5.2 | 12.6 / 11.8 | 595 / 617 | 40.2 / 38.4 |
| k1 | 904 / 657 | **−0.283** | −0.283 | 37.7 / 26.8 | −10.9 | 14.0 / 11.1 | 582 / 601 | 38.1 / 38.1 |
| k2 | 572 / 638 | **+0.092** | +0.093 | 25.7 / 28.5 | +2.9 | 10.8 / 10.3 | 591 / 605 | 38.9 / 37.7 |
| k3 | 509 / 475 | **−0.070** | −0.056 | 29.1 / 30.7 | +1.7 | 12.2 / 13.0 | 605 / 607 | 38.5 / 37.1 |
| k4 | 567 / 549 | **−0.033** | −0.027 | 25.5 / 29.6 | +4.1 | 11.5 / 13.1 | 602 / 619 | 38.2 / 37.6 |
| **median** | 572 / 595 | **−0.070** | −0.056 | 29.1 / 29.6 | **+1.7** | 12.2 / 11.8 | | |

Source: `lru-{REF,LR}-kK-s0-actual.sexp`. The equity curves end on 2026-06-25, one day before the rule's date, so Δ is
also given with open positions marked at the run's final prices (private `equity_curve.csv`, `open_positions.csv`,
`final_prices.csv`). The wording is the same either way.

- **Size clause: not met.** |median Δ| is 0.070, below 0.20. **Sign clause: met**, four of five are negative. Both are
  needed. So the only wording the rule allows is that the difference is **within path noise**.
- k0 and k1 are beyond 0.20. k2, k3 and k4 are one path draw each.
- In plain terms LR ends about 0.3 % a year behind at the median: 1.7 % a year behind in k0, 1.1 % in k1, and 0.35 %
  ahead in k2.
- SPY's total return over the window is +706 %, 8.2 % a year (review-pack header). All five LR seeds and three of five
  REF seeds end below it.
- Drawdown has no rule here. LR's is shallower in the two seeds where REF's is deepest, and 2 to 4 points deeper in the
  other three.
- Both arms end the run below their peaks, LR by more in every seed: 28 / 23 / 27 / 30 / 20 % against
  18 / 18 / 16 / 20 / 8 %.

| period | Δ, k0 to k4 | median | seeds negative | max DD %, REF / LR | median ΔDD, pp |
|---|---|---:|---|---|---:|
| 2000–08 | +.055 +.106 −.011 −.005 +.035 | +0.035 | 2/5 | 18.8 / 21.0 | +1.9 |
| 2009–16 | −.165 −.200 +.068 +.107 +.046 | +0.046 | 2/5 | 24.0 / 19.7 | −3.1 |
| 2017–26 | −.336 −.189 +.035 −.171 −.114 | −0.171 | 4/5 | 29.1 / 29.6 | +1.7 |

No period reaches the 0.20 line. LR was ahead in every seed at the end of 2020 and of 2021 (+.06 to +.55). It gave back
more than that lead in four seeds, and most of it in k2, over 2022–26 (§3).

### Measures 1 to 8

Medians over seeds, REF / LR. Definitions: `dev/experiments/score-floor-2-2026-12-01/PREREG.md`.

| measure | whole run | 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|---|
| 1. ln(final / initial) | 1.91 / 1.94 | 0.21 / 0.24 | 1.03 / 1.04 | 0.85 / 0.68 |
| 2. max drawdown, % | 29.1 / 29.6 | 18.8 / 21.0 | 24.0 / 19.7 | 29.1 / 29.6 |
| 2. Ulcer index | 12.2 / 11.8 | 8.7 / 11.0 | 9.5 / 7.6 | 16.5 / 14.4 |
| 3. placed longs a year | 26.8 / 28.1 | 20.8 / 22.7 | 27.4 / 28.1 | 32.0 / 33.5 |
| 3. funded doublers | 9 / 9 | 1 / 2 | 3 / 3 | 5 / 4 |
| 3. win rate, % | 38.5 / 37.7 | 39.9 / 38.9 | 47.0 / 44.9 | 32.2 / 31.3 |
| 3. median return, % | −3.8 / −4.0 | −3.3 / −3.9 | −1.8 / −2.1 | −5.1 / −5.5 |
| 3. median score at entry | 95 / 95 | 95 / 95 | 95 / 95 | 95 / 99 |
| 3. Σw | 1.95 / 1.97 | 0.07 / 0.13 | 1.16 / 1.20 | 0.94 / 0.63 |
| 8. no-structural-stop skips a year | 795 / 794 | 690 / 688 | 842 / 841 | 856 / 855 |

Placed longs by seed: REF 709 / 696 / 702 / 724 / 715, LR 752 / 743 / 735 / 736 / 753. Doublers: REF 10 / 9 / 6 / 7 / 9,
LR 9 / 9 / 7 / 8 / 9.

**Measure 4, bear windows.** Inside the three windows together Δ is −.070 −.033 +.036 −.098 −.086 (median −0.070).
Outside them it is −.376 −.250 +.056 +.028 +.053 (median +0.028).

| window | Δ, k0 to k4 | median | what made it |
|---|---|---:|---|
| 2000-01 to 2003-06 | −.085 +.010 −.062 −.095 −.020 | −0.062 | many small trades. `HOFF` 2000 (LR, k1 only, +.08) is why k1 is not negative too |
| 2007-10 to 2009-12 | +.144 +.111 +.127 +.168 +.104 | +0.127 | `TRGT` 2009 (LR). Without it the window is level |
| 2022-01 to 2023-12 | −.128 −.154 −.029 −.172 −.170 | −0.154 | `CLS` 2023 (REF) and the give-back of `TRT` 2021 (LR). Without both it is −.03 to +.07 |

Leaving one window out moves the median of the bear-window Δ to −0.003, −0.190 and +0.074. So this is not a bear-market
effect of the lists. In two of the three windows one or two trades set the sign.

**Measure 5, exposure.** Invested share of NAV on Fridays, %, REF / LR, with the median paired difference in points.

| period | all Fridays | Bullish | Neutral | Bearish |
|---|---|---|---|---|
| 2000–26 | 54.3 / 54.9 (+0.6) | 63.6 / 63.8 (+0.6) | 43.3 / 47.5 (+4.2) | 22.2 / 22.1 (−0.5) |
| 2000–08 | 43.7 / 47.5 (+3.6) | 58.4 / 64.5 (+4.2) | 38.8 / 48.7 (+9.8) | 22.5 / 21.4 (−1.2) |
| 2009–16 | 58.7 / 57.8 (−1.6) | 63.6 / 61.5 (−1.9) | 59.7 / 57.6 (−1.1) | 22.6 / 28.4 (+5.8) |
| 2017–26 | 60.6 / 59.2 (−1.3) | 66.6 / 66.1 (−0.5) | 40.5 / 40.0 (−0.4) | 23.0 / 16.9 (−6.0) |

- There are 1,335 Fridays: 943 Bullish, 182 Neutral, 210 Bearish (233 / 95 / 127, 319 / 39 / 44 and 391 / 48 / 39 by
  period). Both arms hold about 5.3 names.
- Inside the bear windows the arms are 25.9 / 28.4 % invested, outside them 66.6 / 66.0 %.
- In 2000–08 LR was fuller in every seed, in Bullish and in Neutral weeks. In 2009–16 it was about 2 points emptier in
  Bullish weeks in every seed, and in 2017–26 6 points emptier in Bearish weeks, on 39 Fridays.
- Over the whole run the two are equally invested. The gap between them is about which names they held, not how much.

**Measure 6, cascade reach.** In both arms fewer than 20 names pass the long grade on the same 210 Fridays, and on each
of them none does. All 210 are Bearish (127 / 44 / 39 by period). LR has more to choose from: 313 breakouts on an average
Friday against 275, and 345 against 274 in 2017–26. The shortlist stays at 20. REF placed a long on 509 Fridays and LR
on 529. On 106 Fridays (median; 22 / 40 / 45 by period) REF placed one and LR none. On 122 (28 / 36 / 58) it was the other
way round.

**Measure 7, cohorts by symbol and decision date.** Funded trades of tickets that only one arm placed.

| seed | only REF: count / Σw / doublers | only LR: count / Σw / doublers | net Σw |
|---|---|---|---:|
| k0 | 213 / +1.11 / 6 | 239 / +0.59 / 5 | −0.52 |
| k1 | 193 / +1.15 / 5 | 223 / +0.64 / 5 | −0.51 |
| k2 | 219 / +0.88 / 4 | 234 / +1.05 / 5 | +0.18 |
| k3 | 219 / +1.03 / 5 | 222 / +0.97 / 6 | −0.06 |
| k4 | 212 / +0.91 / 6 | 239 / +0.80 / 6 | −0.10 |

- Tickets placed in both arms made nearly the same money in each: Σw 1.43 / 1.38, 1.36 / 1.40, 0.98 / 0.92, 0.83 / 0.80 and
  1.05 / 1.10.
- By period the REF-only and LR-only medians are .04 / .15, .40 / .41 and .61 / .30. Inside the bear windows they are
  .42 / .06, outside them .68 / .74.
- By decision year the net runs, 2000 to 2026: −.04 +.01 −.04 −.06 +.14 +.01 +.03 −.05 .00 +.15 −.07 −.02 −.08 +.03 −.12 +.02 +.02
  −.02 +.07 +.07 +.10 −.01 +.04 −.52 +.02 −.06 −.06. All five seeds share a sign in 13 of these years.
- In seven of those 13 one or two tickets make the sign: `BGO` 2003, `OGZPY` 2004, `TRGT` 2009, `HOV` 2019, `VTIQ` 2020, `VICR` 2021,
  and `ADMA` with `CLS` 2023. 2014 (−.12) and 2018 (+.07) are the two sizeable years made of many small trades.

### L1 to L5

**L1. Where the placed longs come from** (placed / funded / win rate % / doublers / Σw of the funded trades)

| seed | LR, names only its list offers | LR, names both lists offer | REF, names only its list offers | REF, names both lists offer |
|---|---|---|---|---|
| k0 | 177 / 149 / 37.6 / 5 / +.71 | 575 / 474 / 38.8 / 4 / +1.26 | 60 / 53 / 41.5 / 3 / +.38 | 649 / 546 / 40.3 / 7 / +2.17 |
| k1 | 180 / 147 / 38.1 / 4 / +.61 | 563 / 462 / 38.5 / 5 / +1.43 | 48 / 40 / 35.0 / 2 / +.29 | 648 / 547 / 38.8 / 7 / +2.21 |
| k2 | 181 / 146 / 38.4 / 4 / +.80 | 554 / 466 / 37.8 / 3 / +1.17 | 53 / 48 / 45.8 / 3 / +.49 | 649 / 547 / 38.6 / 3 / +1.37 |
| k3 | 174 / 141 / 37.6 / 4 / +.56 | 562 / 474 / 37.3 / 4 / +1.21 | 59 / 53 / 47.2 / 3 / +.46 | 665 / 556 / 37.9 / 4 / +1.39 |
| k4 | 183 / 149 / 36.9 / 5 / +.65 | 570 / 477 / 38.2 / 4 / +1.26 | 52 / 47 / 38.3 / 3 / +.32 | 663 / 560 / 38.6 / 6 / +1.64 |

About a quarter of LR's tickets are in names REF's list does not hold. They win as often as the others. Their money is
five names: `VTIQ`, `TRGT`, `OGZPY`, `LQDT` and `HOV` together make +.76 to +.78 in every seed. The other 140 or so a seed
sum to −.05 / −.15 / +.03 / −.22 / −.13.

**L2. Dollar volume at entry** (median of the 20 bars before the fill, true dollars, pooled over seeds)

| | LR-only names | LR, shared names | REF-only names | REF, shared names |
|---|---:|---:|---:|---:|
| median traded a day, $M | 2.2 | 19.4 | 7.8 | 20.7 |
| position as % of a day, median | 1.22 | 0.13 | 0.23 | 0.12 |
| position as % of a day, 90th percentile | 4.4 | 0.7 | 1.4 | 0.7 |

LR-only names trade about a ninth of the volume of shared names. Three to five LR-only trades a seed, of about 146,
took more than 10 % of a day's volume; no shared-name trade did. The thinnest is `RCC` 2025-04-25, at 180 to 245 % of a
day. `ABEV` 2004-05-21 was 95 to 100 % in true dollars but 3 % on the run's own volume basis (#3136). The five names
above were fundable: 0.6 to 3.9 % of a day. The run starts with $100,000, so these are a small account's shares. A $1M
start would take about ten times more of each day. No spread or impact is charged.

**L3. Blank sector labels.** LR placed 230 / 234 / 216 / 228 / 233 longs with no sector (29.4 to 31.5 %), REF 224 / 222 /
226 / 225 / 232 (31.1 to 32.4 %). By period it is 48 / 34 / 18 % in LR and 48 / 37 / 18 % in REF. Of 8,726 names in both
unions, 187 carry a different label, as the PREREG counted. LR placed 18 to 22 longs a seed in those names, Σw −.06 to
−.02; REF 13 to 15, +.01 to +.05. Labels do not carry the gap.

**L4. Profile card, section G.** LR caught 34.0 of the reference winners on average and REF 26.6. The paired difference
is +7.4 with t 4.3, and the card reads `Changes_capture`. The share of the winners' move that was kept falls from .34 to
.11. §3 shows that the count reflects list membership, not better capture. Other card medians are level: average win
22.9 / 22.3 %, average loss −8.5 / −8.5 %, winners held 158 / 153 days, beta .37 / .36.

**L5. The bar walk** covers both arms, above.

## 2. What this design can and cannot say

- **It can say** that the live-rule lists carry the strategy through 26 years with bad prices under the pre-registered
  line, and that the median effect of swapping the lists is smaller than a path re-draw on this one history.
- **It cannot say the arms are equal.** The five Δ have a standard deviation of 0.21. A true effect of up to about 0.2 log
  either way, 0.8 % a year, would read the same.
- **Five seeds are not five tests of the lists.** They re-draw tie order only. The lists and the market are the same in
  all five. When all five agree in a year, it is often one trade that reached all five.
- **It cannot split the bundle.** LR changes the refresh rate, the $5 and $1M floors, the size cap, REITs and
  preferreds, the cleaning rules and some sector labels together. §3 counts tickets by cause; returns cannot be split that way.
- **It does not test weekly lists**, which live uses, or a larger account.
- **Both arms live on a few trades.** The top five make 94 % of REF's net P&L and 106 % of LR's (card medians).

## 3. Why

Trades are matched by symbol and decision date. "Names" means that only one arm's governing list held the name that day.
"Path" means both lists held it and only one arm ended up with the trade. Figures are log points of end NAV.

| seed | shared trades | LR-only names | REF-only names | LR path | REF path | rest | **Δ** | list part | path part |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| k0 | +.031 | +.580 | −.308 | −.146 | −.624 | +.021 | **−.446** | +.272 | −.739 |
| k1 | +.072 | +.491 | −.228 | +.112 | −.702 | −.029 | **−.283** | +.263 | −.517 |
| k2 | −.003 | +.676 | −.430 | +.224 | −.381 | +.005 | **+.092** | +.246 | −.160 |
| k3 | +.062 | +.436 | −.391 | +.321 | −.485 | −.012 | **−.070** | +.044 | −.102 |
| k4 | +.009 | +.517 | −.249 | +.122 | −.422 | −.011 | **−.033** | +.268 | −.291 |

The list part is the two "names" columns. The path part is the shared trades plus the two path columns. Trade counts a
seed: about 370 shared, 146 LR-only names, 48 REF-only names, 99 LR path, 180 REF path.

**1. The list part is one trade, and it is the defective one.** `VTIQ` gives LR +.26 in every seed. Without it the list
part is +.010 / +.001 / −.016 / −.222 / +.003.

**2. The path part is REF's big winners that LR missed.** These trades carry the gaps:

| trade | arm | why only one arm had it | seeds | log points |
|---|---|---|---|---:|
| `VTIQ` 2020-03-13 | LR | list: under $1M a day the May before | all | +.26 to +.27 |
| `NFLX` 2010-02-12 | LR | tie draw for the 20 places | k2 k3 k4 | +.24 to +.25 |
| `LAD` 2012-08-17 | LR | a week after REF's ticket | k3 | +.14 |
| `TRGT` 2009-07-31 | LR | list: under $1M a day the May before | all | +.13 |
| `OGZPY` 2004-09-17 | LR | list: outside the 3,000 on the May list | all | +.12 to +.13 |
| `HURN` 2006-03-10 | LR | list: below the yearly 3,000-name cut | k0 k4 | +.09 |
| `LQDT` 2020-08-28 | LR | list: under $1M a day the May before | all | +.09 |
| `HOFF` 2000-03-31 | LR | not in REF's 20 | k1 | +.08 |
| `HOV` 2019-09-27 | LR | list: below the yearly 3,000-name cut | all | +.07 |
| `APPS` 2020-06-12 | REF | LR had no cash, `VTIQ` among its holdings | k3 | −.31 |
| `MSTR` 2020-09-18 | REF | LR placed nothing that Friday | k0 k1 | −.26, −.27 |
| `ADMA` 2023-08-18 | REF | list: under $5 | all | −.20 to −.24 |
| `CLS` 2023-06-30 | REF | crowded out of LR's 20 | k0 k1 k3 k4 | −.21 |
| `LAD` 2012-08-10 | REF | LR 88 and 75 % invested, placed nothing | k1 k4 | −.14 |
| `LGND` 2012-12-14 | REF | LR placed nothing that Friday | k2 | −.13 |
| `FOSL` 2010-08-13 | REF | LR placed nothing that Friday | k1 k2 k4 | −.09 to −.10 |
| `TIBX` 2010-07-09 | REF | LR placed nothing that Friday | k0 k4 | −.08 to −.09 |
| `SK` 2010-05-28 | REF | list; defective prices | k0 k2 k3 k4 | −.08 |
| `BGO` 2003-07-11, `NAVBQ` 2011-01-14 | REF | list: under $5 | all; k0 to k3 | −.07 each |

**3. On average the swap is neutral.** An LR-only name earned 0.45 % of NAV a trade, and 0.24 % without `VTIQ`. A REF-only
name earned 0.81 %, and 0.24 % without `ADMA`. A shared name that only REF bought earned 0.37 %, and 0.14 % without
`CLS`, `MSTR` and `APPS`. A shared name that only LR bought earned 0.18 %, and 0.01 % without `NFLX`.

**4. The extra names act by taking places in the weekly 20.** Each Friday the screener keeps 20 of about 300 graded names.
Only then does it ask for a structural stop, which turns away about 18. LR-only names took 4.2 of the 20 places: 13 % in
2000–08, 19 % in 2009–16 and 28 % in 2017–26. REF-only names took 2.2. So 57 of REF's path trades a seed were crowded out
of LR's 20, against 13 the other way. In money each side lost mainly one name that way, `CLS` for LR and `NFLX` for REF.

| why the other arm lacked the path trade | REF's trades: a seed / log points | LR's trades: a seed / log points |
|---|---|---|
| not in the other arm's 20 | 57 / .20 | 13 / .19 |
| the other arm placed nothing that Friday, so its 20 are not recorded | 76 / .25 | 47 / −.03 |
| not enough cash | 26 / .07 | 20 / −.07 |
| placed but not filled | 17 / .03 | 14 / .03 |
| already held | 3 / −.03 | 5 / .01 |

**5. What each arm's own names are.** Means a seed; the tests are run on my own reading of the bars, so they describe
rather than attribute.

| REF-only tickets, tested at LR's month-end | tickets | Σw | LR-only tickets, tested at REF's May 31 | tickets | Σw |
|---|---:|---:|---|---:|---:|
| under $5 | 17 | +.31 | over $5 and $1M but outside the 3,000 | 108 | +.17 |
| real-estate label | 14 | +.04 | under $1M a day | 55 | +.41 |
| under $1M a day | 9 | −.01 | under $5 | 14 | +.08 |
| on no LR list at any date | 8 | +.03 | not trading yet | 2 | +.01 |
| cleaned, too new or stale that month | 6 | +.02 | | | |

- **Corrected 2026-12-29.** The "under $5" row on the LR-only side says what those 14 tickets looked like on May 31, not why
  REF lacked them: the yearly lists have no $5 rule (`ADMA`, `BGO` and `CPE` were under $5 on the list date and were on
  them). `TRGT` 2009, in that row, was absent because it was too thin: under a tenth of the dollar volume of the last name on that list. Item 1's table is
  corrected too. See `dev/experiments/baseline-old-vs-new-2026-12-29/READ.md` §8.
- Stocks under $5 made nearly all of REF-only's money. `ADMA` alone is +.28 of the +.31.
- Most LR-only tickets are the depth the yearly cut leaves out. That cut works as a rising volume floor: about $0.8M a
  day in 1999, $2M to $4M in the 2010s, $4M to $8M in 2020-22. The live floor stays at $1M, so LR reaches deeper each
  decade.
- **Depth or refresh?** On each May 31, 98.3 to 99.7 % of LR's 2,140 to 2,593 largest names are on REF's list too, so REF's
  cut can be placed inside LR's own volume order. Tested that way at LR's month-end, 127 of the 179 extra tickets a seed are
  there because the list is deeper, and 52 because it is refreshed. Σw is +.35 and +.32. Without `VTIQ` the deeper half made
  +.04. The refreshed half made all its money before 2017 (`OGZPY`, `HURN`, `TRGT`) and −.02 since. This counts tickets by
  cause. It does not test either change.

**6. Section G counts list membership.** I rebuilt its 6,144 reference winners and placed each on the list in force at its
breakout. Means a seed, LR / REF:

| the winner at its breakout was on | caught | Σw | caught at a loss |
|---|---|---|---|
| both lists | 17.0 / 21.4 | .89 / 1.39 | 6.0 / 6.0 |
| LR's list only | 8.4 / 0 | .44 / 0 | 3.8 / 0 |
| REF's list only | 1.2 / 4.6 | .02 / .32 | 0.8 / 2.4 |
| neither, that week | 7.4 / 0.6 | .17 / .02 | 4.6 / 0.2 |
| **all** | **34.0 / 26.6** | **1.52 / 1.73** | **15.2 / 8.6** |

- **Membership: yes.** On names both lists held, LR caught fewer. Its extra catches are names REF's list did not hold, or
  names that joined a monthly list after the breakout week.
- **The count rises and the money does not.** Almost half of LR's catches lost money, against a third of REF's.
- **The reference set's construction: little.** It was built from a warehouse wider than REF's own lists, so it can credit LR
  for names REF never held. The PREREG expected that it could not. LR has 2 to 3 such catches a seed (`MIELY`, `OCC`, `TRT`).
  About 1,087 of LR's 12,193 names are outside that warehouse (approximate, §8). LR has 7 to 9 trades a seed in them, Σw
  +.14 to +.16, one a doubler (`TRGT`).
- **A few names: no.** The largest single name adds 1 of the 7.4.
- The t of 4.3 is over tie-order seeds that share both lists. It does not test the lists.

**7. When it happened.** LR led in every seed at the end of 2021 (+.06 to +.55) and lost more than that by the end in four of
five. `ADMA` and `CLS` are 71 to 98 % of what it lost in 2022-26. In 13 of 27 calendar years all five seeds lean the same
way. The big ones follow single names: 2020 +.24 (`VTIQ`), 2024 −.19 (`ADMA`, then `CLS`), 2009 +.14 (`TRGT`), 2023 −.11
(`CLS`). 2014 is the exception: −.12 from many small trades, the largest 0.04 (`GTIV`, three seeds).

**Four trades, end to end**

- **`VTIQ` (LR).** On LR's 2020-02-29 list, not on REF's May-2019 list. 2020-03-06: skipped, no structural stop.
  2020-03-13, a Neutral week: placed in all five seeds. Filled 2020-03-16 at 14 % of NAV. The last real bar is
  2020-06-03. After that the file shows no volume, and the liquidity exit sold it on 2020-07-13 at the repeated price.
- **`ADMA` (REF).** Its close was under $5 on every day from June to December 2023, so no LR list of 2023 holds it. REF's
  May-2023 list does. 2023-08-11: skipped, no structural stop. 2023-08-18: placed in all five REF seeds. Filled 2023-12-19
  from a four-month-old ticket, at 9 to 10 % of NAV. Sold 2024-12-23 by the laggard rule, +300 %, w +0.27 to +0.29.
  The one big winner that every REF seed has and no LR seed can have is a stock the live rules refuse.
- **`CLS` (REF).** On both lists. Skipped for no structural stop on 2023-06-16 and 06-23 in both arms. On 2023-06-30 REF had
  250 graded names and placed `CLS` and `HPE` in four seeds. LR had 285 and placed only `HPE`. `CLS` was not in its 20 in
  any seed. `ALKT`, `LOMA`, `NPWR` and `SMHI`, and `HCKT` in four seeds, were; REF's list holds none of the five. None of
  them got a ticket. `CLS` filled 2023-07-03 at 10.5 % of NAV and was sold 2024-08-12, +231 %, w +0.24.
- **`NFLX` (LR).** On both lists. On 2010-02-12 the tie order decided who got it: LR k1 to k4 and REF k1. Filled 2010-02-25
  at 12 % of NAV, stopped out 2011-08-19, +239 %, w +0.28 to +0.29.

**Perturbed before believing it.** Each row removes a trade's log contribution. These are not reruns.

| change | k0 | k1 | k2 | k3 | k4 | median | negative |
|---|---:|---:|---:|---:|---:|---:|---|
| as run | −.446 | −.283 | +.092 | −.070 | −.033 | **−.070** | 4/5 |
| without `VTIQ` (LR) | −.708 | −.545 | −.170 | −.336 | −.298 | **−.336** | 5/5 |
| `VTIQ` marked at `NKLA`'s real close that day | −.267 | −.108 | +.267 | +.111 | +.144 | **+.111** | 2/5 |
| without `ADMA` (REF) | −.241 | −.069 | +.328 | +.141 | +.173 | **+.141** | 2/5 |
| without both | −.503 | −.331 | +.066 | −.125 | −.093 | **−.125** | 4/5 |
| without every defective trade in either arm | −.663 | −.584 | −.095 | −.220 | −.235 | **−.235** | 5/5 |
| without `CLS`, `MSTR` 2020 and `APPS` 2020 (REF) | +.021 | +.196 | +.092 | +.450 | +.173 | **+.173** | 0/5 |
| without `NFLX` 2010 (both) | −.446 | −.312 | −.151 | −.317 | −.276 | **−.312** | 5/5 |
| without `TRGT`, `OGZPY`, `LQDT` and `HOV` (LR) | −.855 | −.693 | −.326 | −.493 | −.455 | **−.493** | 5/5 |
| without `MMYT` 2023 (both) | −.467 | −.314 | +.075 | −.110 | −.071 | **−.110** | 4/5 |

- One trade decides the wording. Without `VTIQ`, or without all defective trades, the rule would let the read say "LR is
  lower". With `VTIQ` priced at its real value the sign turns.
- Leaving out one year does the same: −.285 without 2020, −.209 without 2021, +.125 without 2024.
- So −0.070 is not a measurement of the lists. It is the balance of about five large trades on each side.

## 4. How it fits what we know

- **Confirms** `2026-11-29-universe-depth-rerun` (a deeper yearly list, inconclusive, +0.125, 3 of 5). Depth displaces names
  inside the weekly 20 instead of adding to them, and the sign follows which of `APPS`, `MSTR`, `CLS` and `ADMA` each path
  catches. The same four names carry REF's side here.
- **Confirms** `2026-10-26-floor-refresh-sm` (a monthly refresh of the top-3000 list, inconclusive, −0.193). About 70 % of that
  gap was which arm's cash reached seven tail names, `APPS`, `ADMA`, `MMYT` and `MSTR` among them. 2017–26 leans negative here
  too, partly on the same names, so it is not a second vote. None of its 123 entrant trades (2019–24) doubled. The names that a
  monthly refresh adds here did no better in 2017–26: −.02 a seed, no doubler. Its line that the yearly lists stay the record
  universe is now replaced by the user's fidelity rule, not by evidence on returns.
- **Fits** the path-noise floor and the fat-tail law. Removing one trade moves the median by 0.2 to 0.3.
- **Fits** the low-price trait (`project_trait_y_low_price`). The live $5 floor gives up the stocks that made most of
  REF-only's money. This run shows that cost but cannot size it, because `ADMA` is nearly all of it.
- **Refines** the profile card's section G. It was built for two arms on one list. Across two lists it measures membership.
- **Refines** the splice suspected in `KSWS` by `gate-before-cap-2026-11-30/RESULTS.md`. The break of 2003-09-10 is
  market-wide (§7).
- **Contradicts** two lines of the PREREG. On trades in foreign-priced names: "REF keeps them; LR does not have them." LR kept
  `LACO` in three seeds. On section G: the set "cannot credit LR for a big winner that only LR's lists hold." It credited 2 to
  3 a seed.
- **A flag.** `MMYT` 2023-10-06 is in all ten cells here. It is also the whole effect of the index previous-stage flag
  (#3894), and ten earlier ledger entries name `MMYT`. Those records share one trade.

## 5. What the result licenses, and what it does not

**Licensed.** "LR becomes the baseline." That is a separate PR which moves the record's specs and pins, and later
experiments compare against LR. Earlier verdicts were measured on the yearly lists. They are not re-opened by this run,
and they are not confirmed on LR.

**Not licensed.** A change of any strategy default. The sentence "the live rules pick better stocks". Any claim about which of
the bundled changes made a difference.

**What the baseline PR has to account for**

1. **The previous-stage flag.** These cells ran with it off. Main has it on since #3917, and its only effect was to lose
   `MMYT` 2023-10-06, which every cell here holds. So these cells cannot pin main as it stands. Either rerun LR on main's
   defaults or pin the flag to false.
2. **If LR is rerun, the bar-walk share has to be read again.** With `MMYT` simply taken out, the strict shares become 3.86 /
   4.18 / 4.14 / 4.01 / 4.16 %. With every uncertain call they become 4.61 / 4.94 / 4.58 / 4.66 / **5.09 %**, so k4 would be
   over on that count.
3. **One frozen data stage.** On the same specs and seeds, REF moved by −.15 / +.04 / .00 / +.02 / −.10 log between the last
   stage and this one, with 1 to 7 % of its trades changed. Pins belong to one stage (`live-rule-13158`, bars
   `data-20261227`).
4. **Symbol changes.** A held name must move to its new symbol, and a dead one must not return to the lists (`VTIQ`).
5. **The list faults in §7**: foreign series in edge years, files on a wrong price scale, funds and notes, REITs with
   no label. Each is a rule change on every list, never a name taken out by hand.
6. **Private lists.** The month-end lists are vendor data. Public pins can carry only their md5s.
7. **Section G's reference set** must be rebuilt from LR's warehouse before the next card.
8. **Size and cost.** A quarter of LR's tickets are in names with about $2M a day. Nothing in the simulator charges for that.
9. **Where it starts.** All five LR seeds end 20 to 30 % below their peak.
10. **Month-end is not weekly.** Live rebuilds its list every week.

**Options.** The choice is the user's.

- (a) Make the baseline PR with a fresh LR run on main's defaults, re-walk the bars there, and file the defects beside it.
- (b) Fix the list rules first (foreign edge years, symbol changes, wrong scale), pre-register, rerun, then move the
  baseline. The PREREG asks for this only after a failed check. The narrow margin in k4 is the argument for it.
- (c) Done before this report was merged: the second, independent read of the bar walk is in §1.
- (d) Decide by rule whether closed-end funds, notes, units and unlabelled REITs belong on the live lists. The weekly picks
  use the same rules, so they have the same question.
- (e) On returns, stop here. More tie-order seeds cannot test the lists.

**Ruled out:** keeping the yearly lists for their return; reading section G across two different lists.

## 6. Review-pack look

Both packs chart k0 (run 8eb345220, pack b194a48ac, built with `--no-container`). I opened every image: LR `top.png` and
`part-1` to `part-28`, REF `top.png` and `part-1` to `part-27`.

| k0 header | REF | LR |
|---|---:|---:|
| return, % (SPY total return 706) | 984 | 595 |
| max drawdown, % | 35.5 | 30.3 |
| Sharpe | 0.54 | 0.44 |
| profit factor | 1.61 | 1.34 |
| closed trades a year | 21.7 | 22.5 |
| years ahead of SPY, of 27 | 13 | 13 |

Both headers match the run's summaries.

- **LR falls behind after 2020: confirmed.** Its ratio to SPY is 1.81 at the end of 2020 and 0.86 at the end. REF's is 1.94 at
  the end of 2024 and 1.34 at the end. Both arms trail SPY in all five seeds in 2021, 2022, 2025 and 2026. The arms part in
  2023 and 2024: in 2024 REF made 47 to 59 % and LR 16 to 27 %.
- **2026 entries are poor in both arms.** LR k0 closed 18 trades with no winner, REF k0 15 with one.
- **Gate reopens.** LR k0 was invested and lagged in 2010-08 and 2025-05. REF k0 lagged in 2011-11 and 2025-05 and sat out
  2009-05.
- **Give-backs.** LR's largest: `TRT` (+73 % open, −10 % closed), `MMYT` (+222, +155), `BMA` (+146, +91). REF's: `MSTR`
  (+665, +303), `ADMA` (+436, +300).
- **The pack does not catch the data faults.** `VTIQ` is graded A, and "13 weeks after" reads 0 % because those bars are
  placeholders. Its blank-cheque detector reads n/a without the container. `GC`, `HUB` and `KSL` are not flagged in REF.
- **REF's render is broken from part 7 on** (#3762): parts 23, 24, 25 and 27 are blank, part 13 mostly so, and the per-trade
  table stops half-way in part 22. I read its yearly returns and exposure from the pack's `site/data/*.json`.

## 7. Defects found

Each needs an issue. Numbers 1 to 8 are about LR's lists or trades.

1. **A held name is not carried to its new symbol.** `VTIQ` became `NKLA` on 2020-06-04. The position sat on 27 placeholder
   bars and was sold on one on 2020-07-13. `twin-pairs.txt` line 3706 already names the successor.
2. **A dead symbol returns to the lists, and the ticker is then reused.** `VTIQ` is on the June and July 2020 lists beside
   `NKLA`, on placeholder bars. The twin rule drops it only for 2020-03-31 to 2020-05-31. From 2021-03-03 the same file holds a
   second blank-cheque company, which is on four lists from 2022-09 to 2022-12. The local script that splits a file by company
   needs more than 90 days without a bar, so the placeholder rows hid the change from it. No cell bought the second company.
3. **The foreign-series rule leaves edge years.** It drops a series only between its first and last flagged year. `LACO`
   (Mexico) stays on 31 lists in 2016, 2019 and 2020. `MGROS` (Istanbul) stays on 28 in 2000-01 and 2020; all ten cells placed
   it on 2020-04-24 and none filled. `DPM` (Toronto) stays on 30. In all, 56 flagged series still hold 3,137 entries. Most are
   real US lines such as `NSRGY`, so the rule needs a sharper test, not a wider one. The local script (`clean-rules.awk`) also
   drops a series for good when at least half its listed years are flagged. The PREREG does not say so.
4. **A foreign series the rule never flagged.** `SUPR_old2` is on 36 LR lists between 2011-12 and 2016-12. Its zero-volume
   days match Indonesian holidays. REF traded it in three seeds; LR never did.
5. **Files on a wrong constant price scale.** Too high: `CGRN` 2014-01-10 (200×), `DSGR` 2001-01-12 and `EPRS` 2011-01-14
   (about 64× and 60×), `HOFF` 2000-03-31 (25×), `SGU` 2004-02-13, `MECA` 2005-03-11 and `EMWP` 2015-06-12 (20×), `OVRL` 2004-01-16
   (15×), `VION` 2000-01-14, `ITRA` 2003-10-10, `RTKH` 2005-09-02 and `WAVX` 2014-05-30 (10×), `SATCQ` 2010-07-02 (8×), `CASC`
   2015-05-29 (6×), `NVLN` 2012-06-15 (5×), `GECC` 2014-03-07 (about 4.6×), `ARDX` 2021-04-16 (4×), `MTCH` 2019-08-23 (3.5×).
   Too low: `BFH` 2004-02-20 (a fifth), `CBI` 2001-04-06 (about a quarter), `PHLY` 2001-10-19 (a third), `CEDCQ` 2003-09-19
   (1/2.25), `CPA` 2011-05-27 and `PARL` 2005-06-17 (half). In REF only: `CMRE` 2012-09-28 (a fifth), `AROC` 2007-02-23
   (about 0.6), `ENLK` 2003-09-12 (half). This is a floor: only traded names were tested, and small factors can hide.
6. **A wrong scale also kept a real stock out.** `CMRE` 2012-09-28 traded well above $5. Its file reads a fifth of that, so
   LR's $5 test refused it.
7. **Funds, a note, a unit, a preferred and futures on the lists.** The vendor types them all as common stock. LR bought
   closed-end funds 4 to 6 times a seed (`BFK` `BFZ` `VGM` `VKI` `VKQ` `LEO` `EOT` `TY` `HQH`); on 2012-08-10 they held 15 to
   31 % of its NAV. It also bought `RCC` 2025-04-25 (a debt note, by its ticker and flat prices) and `GFLU` 2021-08-20 (an
   equity unit). On the lists but not bought: `JPMPRD` (a preferred, 69 lists from 2018-11 to 2024-07), `FGBMM26` (a bond
   future, 4 lists in 2026; the PREREG names seven) and blank-cheque companies such as `CCIX` and `GPAT`.
8. **REITs with no label pass the REIT rule**, which reads only the sector label
   (`trading/analysis/data/universe/lib/composition_policy.ml` lines 68-78): `SNH` `APTS` `TCR` `MHX` `GBP` (blank), `EFC`
   ("Financials").
9. **A vendor basis break on 2003-09-10.** 56 of the 2,379 names on LR's list that day jump by 1.4× or more in both raw and
   adjusted close; no other day that autumn has more than three. In the whole union 108 do (`CMCSK` `LM` `RHT` `STAR` `KSWS`
   and others). For 43 of the 56 the jump is within 8 % of the product of the later splits on file. A smaller break sits on
   2016-01-04 (14 names on the list in force, such as `EMWP` `HK` `KEG`). No trade in either arm held one of the names across
   either date.
10. **Exits on bars with no trade.** `MRUS` 2025-12-29 (delisting exit, all ten cells, about 7 % under the last real close),
    `ABEV` (decided 2004-05-21), `MTRJY` (2010-08-20), and in REF `SUPR_old2`.
11. **Spin-offs are not credited** (#3215): `GRA` 2016-02-04, all REF seeds and LR k3 and k4.
12. **Merger cash looks counted twice.** `MRH` 2015-07-29, LR k0: a special dividend worth 30 % of the stake was credited
    although the raw close did not fall.
13. **Mixed volume basis** (#3136): `WATT` 2018-01-19. Its volume is divided by 600 for later reverse splits, so the
    liquidity exit fired falsely.
14. **Bad rows in the store.** `LSTA` 2013-08-05 to 08-09 (adjusted close and volume). `HPC` 2007-07-31 to 2007-12-17 (flat
    rows with no volume). `WAVX` 2013-07-01 (a false four-fold drop of the adjusted close). `CMD` 2011-12-19, 2012-02-02 and
    2012-12-17 (false steps; no trade held across them).
15. **Wrong split files.** `OGZPY` says ×2 on 2006-04-19; the ADR changed by ×2.5 on 2006-04-18, which the run used. `BFH`
    2006-06-06, `CBI` 2015-09-24 and `ARDX` 2021-07-20 list splits that did not happen.
16. **REF's own faults**: the ten foreign lines and the gold future in §1. The record as it stands keeps them.
17. **A bar on a US holiday.** `USAS` 2019-01-01 gives LR one extra equity row. Join the curves by date.
18. **`private-manifest.md5` leaves out `equity_curve.csv`** (about 6,900 lines each). Same omission as in the #3894 run. The
    md5s are in §9.
19. **Section G** has no list test and counts a losing trade as a catch.
20. **Pack.** Charts start the strategy at a tenth of SPY's level under a title that says both start equal (#3760); the "Eras
    vs SPY" chart has the same fault. The missed-winners, faithfulness and overlap tables are cut at the page edge. The
    forward-return table's values do not sit under their headers. k0 and k3 are drawn in almost the same colour.

## 8. Rules not applied as written, and what was not computed

- *w and dividends.* The PREREG does not say whether credited dividends count. I used price P&L. With dividends the LR shares
  are 3.73 / 4.04 / 4.01 / 3.88 / 4.03 %, and with uncertain calls 4.46 / 4.78 / 4.43 / 4.51 / 4.94 %.
- *"Defective".* The three named faults do not clearly cover a wrong constant scale, a spin-off that is not credited, bars
  carried forward for a thin stock, or a last print with no volume. The first is shown apart. The others are uncertain calls
  or "other price faults".
- *End date.* The curves stop on 2026-06-25, one day before the rule's date. Both versions are given.
- *Measure 7.* The older file joins on `position_id`. This PREREG says symbol and decision date, and I used that.
- *Ulcer.* The whole-run figure is the run's own. The sub-period figures are from my script, which reads about 2 % higher.
- *Exposure* is read from the review pack's daily NAV data on Fridays.
- *The ten largest losses* hold 2.4 to 2.6 % of Σ|w|. The PREREG expected 2.5 to 2.7 %. Nothing turns on it.
- *L2* has two dollar bases. I report true dollars; the run's own basis gives the same picture. For files on a wrong scale the
  figure can be off.
- *Section G.* The warehouse list behind its reference set was not available. Membership is approximated by the union of the
  committed yearly lists, 3,000 and 4,000 names deep.
- *Skipped names* are recorded only for Fridays on which the arm placed a ticket. For about 76 of REF's path trades a seed, the
  reason LR lacked them cannot be read.
- *REF's review pack* could be looked at only in part.

**Not computed:** what LR would have made with `VTIQ` carried into `NKLA` (that needs a rerun; only a re-mark is given). The
effect of each bundled change. Weekly lists. A larger account or trading costs. How many names on LR's lists are funds, notes
or units, how many files are on a wrong scale, and how many of the 56 partly flagged series are really foreign. Which store
change moved REF since its last run.

## 9. Evidence

- **Bar walk:** `barwalk-second-read.tsv` (the second read's calls), `barwalk-public.tsv` (all 94 first-read calls, no prices; route `walk-div` marks three clean trades that enter the 20 only
  if dividends count in w), private `barwalk-private.tsv` (w, bars, prices, call, reason).
- **Private halves:** `evidence-manifest.md5` lists every private file with its md5: `second-read/`, `card/`, `pack-data/`,
  `reading-scripts/` and the cells.
- **Scripts:** `lru-NN-*.sh`, shell and awk, read-only on every input: 01 validity, 15, 64 and 76 the shares (three
  versions), 77 the faults not counted, 16, 20, 65 and 78 the walk tables, 24 L1, 26 the split of Δ, 27 NAV by period and
  window, 28 to 31 measures 3 to 8, 33 and 34 section G, 36 L2, 39 L3, 40 perturbations, 41 years and drawdowns, 42 and 43
  traces, 45 the weekly 20, 46 path reasons, 47 funds, 51 and 52 why a name was not listed, 54 foreign edge years, 55 bars
  in the hold, 57 to 62 and 73 price scale and vendor breaks, 66 REF against its last run, 67 to 70 small checks, 71 and 72
  the trades behind each year and window, 74 and 75 how deep LR's own names sit.
- **md5 of `private-manifest.md5`:** k0 `99c63b28420eaf4d7c3766f544d1c1b2`, k1 `767a73db0fe3519360c4b85668429700`, k2
  `3a492985762d9fe13f3114e72f73304d`, k3 `e9a83b2eefd0f7748e6376f6cce5619f`, k4 `ada949873ac7a6e87c60270dd64372a8`.
- **`equity_curve.csv`, private, not in the manifests (REF / LR):**
  k0 `67116812dd353e4889c43cbe50c6d7d9` / `6caf784bc2fff45b83ff87f4586498e4`,
  k1 `8c236c35a6be7545b61ac2a08f3900de` / `f3d89719235e6028ee66f98f3a7e3745`,
  k2 `5611a824d35869b60cb8f91a22dd071d` / `851787317a663de6810b6ef34778064e`,
  k3 `7746515d8b29fbb0f8fe907a145d88a0` / `de2f45095f93737caeeeecdf387924d5`,
  k4 `23df13567c798710f49aa63d3d442b0a` / `fb4001d16c1c98d726f815c277bbbf86`.
- **`trades.csv`, private; md5s are public in `lru-*-trades.md5.txt`** and equal the private files in all ten cells.
- **Section G's source:** `monsters.csv`, md5 `0abcae3ab2431940c406059703ad5875` (private). 120 of its 78,379 rows carry `nan`.
