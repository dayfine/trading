# RESULT: index previous stage, none (REF) vs read from the index's own bars (IP)

Issue #3883 defect 1, code PR #3894. Rules: `PREREG.md` and `ADDENDUM-1.md` at a26f78fb6, unchanged since. Five paired
seeds, 2000-01-03 → 2026-06-25, top-3000 pit-v13 yearly schedule minus BASFY. No sp500 cell.

**Decision after this result, 2026-12-27:** the user turned `index_prior_stage_from_bars` on by default as a faithfulness fix
(#3917). The verdict and text below are unchanged; "stays off" is what the rule said on its own.

**INCONCLUSIVE (row 5).** `index_prior_stage_from_bars` stays off and stays an axis. IP ends below REF on 5 of 5 seeds,
by a median of 0.105 log: about 10 % less end NAV, or 0.4 % a year. NO-HARM fails on its sign clause, which allows three
negative seeds. The whole loss is one stock, listed on one Friday. REF bought MMYT from its 2023-10-06 list and made +155 %
on it. IP's gate was closed that Friday, and IP never got the stock back. Without that one stock the blocked tickets cost
nothing.

Files are under `results/kK/` unless a path is given. "Private" means the same path in `dayfine/trading-results`;
`evidence-manifest.md5` lists every private file cited, the reading scripts included, with its md5.

## 1. The rules, in order

### Validity: 5 of 5 seeds

`ips-34-validity.sh` re-reads each item from the committed files.

- **Build.** All ten cells ran at SC_SHA a26f78fb6 on image sha256:86a5159aa054 (`chain-kK.log`). IP's `params.sexp` is
  REF's plus the one pre-registered line, on 5/5.
- **V6.** 0 violations in either arm, `agree`, exit 0, on 5/5 (`*.v6diff-REF.log`).
- **IPWIRED.** `*-macrodiff.tsv` equals `expected_macrodiff.tsv` byte for byte on 5/5.
- **GATEWIRED.** IP placed no long on the ten closed Fridays, and the first decision date on which the arms' placed longs
  differ is 2000-03-17. Both hold on 5/5 (private `entries.tsv`).
- **Live, with both counts.** The trend differs on 123 of 1,335 Fridays. Only 11 of them move the long gate: ten close it
  and one opens it.
- **REFNOTE.** REF's `trades.csv` md5 equals the ad-splice kit's `asr-REF-kK` on 5/5, so the addendum's counts describe
  this REF.
- **Other validators** (`*.validator.log`). V7 (26 to 35 a seed) and V13 (7 or 8) fail in every cell, as in earlier waves,
  and the arms differ by at most one. Every trade joins its audit row. The reports name at most ten hits per check, so they
  cannot clear a single trade. The bar walk below does that for MMYT.
- **Known before launch.** The addendum read the 42 blocked tickets before any cell ran. Their size, and the one large
  trade among them, were known. The open question was whether IP buys that stock later.

### The decision table

| seed | ln end REF / IP | Δ_k | max DD % REF / IP | ΔDD_k pp | Δ_BW | Δ_rest |
|---|---|---:|---|---:|---:|---:|
| k0 | 2.531 / 2.393 | −0.1379 | 43.8 / 42.6 | −1.26 | −0.0298 | −0.1081 |
| k1 | 2.267 / 2.229 | −0.0382 | 37.7 / 37.7 | +0.00 | −0.0291 | −0.0091 |
| k2 | 1.905 / 1.800 | −0.1052 | 31.3 / 30.2 | −1.05 | −0.0160 | −0.0892 |
| k3 | 1.783 / 1.707 | −0.0760 | 28.8 / 29.1 | +0.30 | −0.0295 | −0.0465 |
| k4 | 1.994 / 1.873 | −0.1217 | 25.4 / 26.2 | +0.73 | −0.0629 | −0.0588 |
| median | 1.994 / 1.873 | **−0.1052** | 31.3 / 30.2 | **+0.00** | **−0.0295** | −0.0588 |

Source: private `ips-{REF,IP}-kK-s0-equity_curve.csv`; the end values equal the `RESULT` lines of `chain-kK.log`. The last
equity row is 2026-06-25, one day before the rule's end date. At the 2026-06-26 closes (private `final_prices.csv`) the
median is −0.1051 and the row is the same.

**Rows in order.**
1. GATE-INERT / INVALID: no. The trend differs and five seeds are valid.
2. HARM: no. The median −0.1052 is above −0.20. (Its sign clause holds, 5/5.)
3. PASS: no. The median is not ≥ +0.20 and no seed is positive.
4. NO-HARM: no. Two clauses fail. All five seeds are negative where at most three may be, and the median is below −0.10,
   by 0.005. Two clauses hold: median ΔDD +0.00 pp (≤ +3) and median Δ_BW −0.0295 (≥ −0.10).
5. **INCONCLUSIVE.** The deciding clause is the sign count. It fails by two seeds; the median clause fails by a hair.

**Clauses after the table.**
- *Noise floor.* Every |Δ_k| is under 0.20. M4's direct_k has Δ_k's sign and is larger than it on 5/5, so all five are
  attributed to the gate episodes and none is written off as "no effect". The attribution is one ticket. Without MMYT,
  direct_k runs from −0.002 to +0.037 and no seed's loss would be attributed.
- *Trace test.* For a PASS only. Not reached.
- *Section-G cap.* Its condition is met (`Changes_capture`, t −3.16), so it would have capped a NO-HARM or a PASS. It
  cannot move this row. It is MMYT again (M5).
- *Bar walk.* No data defect among the five largest trades of A or of D, so no cap (below).
- *Tie structure.* Across-seed SD of ln end: REF 0.301, IP 0.295.
- *Multiplicity.* One arm against one control, no correction.

### Measures 1–8 (median over seeds, REF / IP)

| | whole run | 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|---|
| 1. ln(final / initial) | 1.994 / 1.873 | 0.246 / 0.266 | 1.062 / 1.079 | 0.785 / 0.688 |
| 1. paired Δ | **−0.105** | +0.020 | +0.016 | −0.141 |
| 2. max drawdown % | 31.3 / 30.2 | 18.8 / 18.8 | 24.9 / 24.0 | 31.3 / 30.2 |
| 2. paired ΔDD pp | +0.00 | −0.05 | −0.12 | +0.00 |
| 2. Ulcer index | 12.52 / 12.35 | 8.30 / 8.26 | 9.55 / 9.46 | 16.74 / 16.40 |
| 3. placed longs a year | 26.7 / 26.7 | 20.6 / 20.3 | 27.5 / 27.1 | 31.8 / 32.3 |
| 3. funded doublers | 8 / 8 | 1 / 1 | 3 / 3 | 5 / 4 |
| 3. win rate % | 38.8 / 39.3 | 40.4 / 40.9 | 47.0 / 47.8 | 31.0 / 31.6 |
| 3. median return % | −3.87 / −3.85 | −3.27 / −3.03 | −1.68 / −1.57 | −5.16 / −5.16 |
| 8. `No_structural_stop` skips a year | 795.2 / 789.5 | 689.4 / 679.3 | 841.9 / 840.0 | 857.1 / 852.1 |

Sources: private `equity_curve.csv`, `trades.csv`, `open_positions.csv`, `entries.tsv`; public `*-nss.tsv`.

- **Measure 3 per seed.** Doublers: REF 11/9/6/7/8, IP 10/8/5/6/8. IP is one short on k0–k3. k4 is level because of a
  re-drawn trade (TIBX, below). The median score at entry is 95 in both arms in every period.
- **Measure 4.** Median Δ by window: 2000–03 +0.020, 2007–09 0.000, 2022–23 −0.049. Median Δ_BW with that window left
  out: −0.049, −0.030, +0.020. The last window ends on 2023-12-31, in the middle of the MMYT hold, so one trade sits in
  both Δ_BW and Δ_rest.
- **Measure 8.** The differences sit in the gate years 2000, 2007, 2011, 2015 and 2023. A closed Friday lists nobody.

**Measure 5.** Mean invested % on Fridays, weeks labelled by REF's trend in both arms (pack `site/data/kK_nav.json`):

| | all | Bullish | Neutral | Bearish |
|---|---|---|---|---|
| whole run | 54.3 / 53.7 | 63.5 / 63.1 | 43.5 / 43.2 | 22.4 / 21.3 |
| 2000–08 | 43.3 / 43.2 | 59.1 / 59.1 | 38.5 / 38.0 | 20.4 / 20.4 |
| 2009–16 | 59.6 / 59.7 | 63.5 / 64.0 | 60.3 / 61.6 | 24.0 / 24.0 |
| 2017–26 | 59.9 / 58.7 | 66.5 / 65.3 | 38.9 / 37.9 | 20.3 / 18.1 |
| inside BW | 24.1 / 23.3 | 29.9 / 28.6 | 29.8 / 28.9 | 17.8 / 17.3 |
| outside BW | 66.9 / 66.5 | 69.0 / 68.8 | 60.5 / 60.9 | 33.0 / 32.9 |

No median paired difference is larger than about 1.5 pp. IP did not lose by being out of the market.

**Measure 6** (private `cascade.tsv`, REF's label). Fridays on which no long passes the grade: Bullish 0 / 0, Neutral
0 / 10, Bearish 210 / 209. By period: 127 / 132, 44 / 45, 39 / 42. Fridays with a placed long: Bullish 423 / 424, Neutral
87 / 82, Bearish 0 / 1. By period: 133 / 132, 164 / 162, 214 / 217. Longs placed: 575 / 582, 132 / 124, 0 / 1.

**Measure 7.** D = placed by REF only, A = placed by IP only, matched on symbol and decision date (not `position_id`, see §8).

| seed | D: trades, Σw, doublers | A: trades, Σw, doublers | Net_k = Σ_A − Σ_D | Net_k without MMYT |
|---|---|---|---:|---:|
| k0 | 24, +0.236, 1 | 18, −0.015, 0 | −0.251 | −0.023 |
| k1 | 16, +0.160, 1 | 14, −0.009, 0 | −0.168 | +0.063 |
| k2 | 20, +0.168, 1 | 21, −0.034, 0 | −0.202 | +0.024 |
| k3 | 15, +0.186, 1 | 14, +0.009, 0 | −0.176 | +0.055 |
| k4 | 17, +0.276, 1 | 17, +0.067, 1 | −0.209 | +0.020 |

The other 568 to 593 filled trades a seed are the same tickets in both arms, with a median Σw of 1.746 and 1.751. By
period, median Σw of D and A: 2000–08 −0.019 and 0; 2009–16 0 and +0.001; 2017–26 +0.205 and −0.020. Over distinct
symbol-dates D holds 56 trades with one doubler (MMYT) and A holds 53 with one (TIBX).

### Mechanism read (description; it does not set the verdict)

**M1. The moved weeks were not weak weeks for the index.** The 123 Fridays form 35 episodes (appendix). In 26 of them IP
first turns Bullish into Neutral. The S&P then gained 2.7 % over 13 weeks and 5.2 % over 26 on average, and fell in 8 and
6 of the 26. An ordinary Bullish Friday of REF is followed by +2.4 % and +4.8 %. The closings, S&P after 26 and 52 weeks:

| closed Fridays | +26 weeks | +52 weeks | was the top call right? | REF tickets, all seeds |
|---|---|---|---|---:|
| 2000-03-17 | +0.1 % | −21.4 % | yes, slowly | 11 |
| 2007-09-14, 09-28, 11-09, 11-16 | −13.9 to −2.3 % | −40.1 to −15.7 % | yes | 0 |
| 2015-08-07, 08-14 | −10.8 to −9.5 % | +4.4 to +5.1 % | for half a year | 6 |
| 2023-10-06, 10-13, 11-10 | +18.3 to +20.8 % | +33.5 to +35.8 % | no | 25 |

The opened Friday, 2011-11-25: +13.7 % and +21.6 %. S&P closes: local CSV store, price index, newer vintage.

**M2. All 42 blocked tickets are lost. None is delayed.** They are 14 distinct symbol-dates (private `gatecohort.tsv`,
`entries.tsv`, `trades.csv`):

| listed | symbol | seeds | filled → exit | return % | w |
|---|---|---|---|---:|---:|
| 2000-03-17 | AMSY | 5/5 | 04-03 → 04-17 stop | −4.6 | −0.007 |
| 2000-03-17 | SCMWY | 5/5 | 03-20 → 03-29 stop | −10.3 | −0.012 |
| 2000-03-17 | HDC | k1 | never filled | | |
| 2015-08-07 | ZLTQ | k2, k4 | 08-17 → 08-24 stop | −14.1 | −0.011 |
| 2015-08-14 | ACH | k2, k4 | 11-09 → 2016-01-12 stop | −7.8 | −0.006 |
| 2015-08-14 | MZTI | k2, k4 | 09-03 → 2016-02-08 laggard | −2.5 | −0.002 |
| 2023-10-06 | **MMYT** | 5/5 | 10-26 → 2025-02-25 stop | **+154.5** | **+0.225 to +0.231** |
| 2023-10-06 | ONTO | k1, k2, k3 | 10-16 → 10-23 stop | −11.2 | −0.012 |
| 2023-10-06 | LKNCY | k2 | 10-13 → 11-01 stop | −12.3 | −0.012 |
| 2023-10-13 | E | 5/5 | 10-16 → 12-18 laggard | −0.2 | −0.000 |
| 2023-10-13 | SUN | 5/5 | 10-27 → 2024-02-05 laggard | +21.2 | +0.026 to +0.027 |
| 2023-11-10 | BRO | k0, k1, k3, k4 | 11-27 → 12-11 laggard | −0.7 | −0.000 |
| 2023-11-10 | AGYS | k2 | 11-14 → 12-13 stop | −10.5 | −0.011 |
| 2023-11-10 | EPAC | k2 | 11-14 → 2024-01-29 laggard | +8.3 | +0.009 |

- Distinct, placed / filled / winners: 2000 3/2/0, 2007 none, 2015 3/3/0, 2023 8/8/3. In all 14/13/3, with one doubler.
- Return over the 13 filled: mean +8.5 %, median −4.6 %, p10 −12.1 %, p25 −10.5 %, p75 −0.2 %, p90 +18.6 %. Without MMYT the
  mean is −3.7 %. Σw is +0.191, and −0.038 without MMYT.
- Per seed, placed / filled / winners / doublers: 6/6/2/1, 8/7/2/1, 12/12/3/1, 7/7/2/1, 9/9/2/1, as the addendum read them.
- Σw per seed and episode: 2000 −0.019 on each seed; 2007 nothing; 2015 −0.018 on k2 and k4 and nothing on the others; 2023
  +0.254, +0.245, +0.225, +0.245 and +0.254. Without MMYT 2023 is +0.026, +0.014, −0.000, +0.014 and +0.026.
- IP placed none of these symbols in the next 26 weeks. The nearest is AGYS, 29 weeks later (k2).
- The opened Friday 2011-11-25: WWD (k0, k4) +6.8 %, w +0.005; HUM (k1) +1.2 %, w +0.001; nothing on k2 and k3.

**M3. Bears and re-entries.** Weeks are counted from the S&P's closing peak and trough. IP's single Bearish weeks before
the peak (2000-03-17, 2007-09-14, 09-28) are not counted as the first Bearish Friday.

| | first Bearish after the peak | first non-Bearish / Bullish after the trough | NAV over the decline, log ×100 | max DD inside % | mean invested % | longs placed in the next 26 weeks, Σw |
|---|---|---|---|---|---|---|
| 2000–02 | +6.0 / +6.0 | +12.3 / +28.3, same | −10.76 / −9.26 | 18.8 / 18.8 | 29.1 / 28.6 | 1 / 1, +0.009 both |
| 2007–09 | +6.4 / +4.4 | +5.6 / +8.6, same | −7.36 / −7.35 | 10.5 / 10.4 | 24.6 / 24.6 | 4 / 4, −0.016 both |
| 2022 | +6.6 / +6.6 | +6.3 / +6.3, same | −24.43 / −24.77 | 22.3 / 22.3 | 33.8 / 33.8 | 7 / 7, −0.008 both |
| 2015 | +13.1 / +11.1 | +9.4 / +28.4, same | −9.24 / −9.04 | 11.7 / 11.7 | 78.7 / 78.1 | 2 / 2, +0.002 both |
| 2023 | +11.6 / +9.6 | +1.0 same / +1.0 vs +5.0 | −7.09 / −5.33 | 6.9 / 5.2 | 55.0 / 52.9 | 11 / 16, +0.001 / −0.018 |

At the three named re-entries (2003, 2009, 2022) both arms placed the same number of longs on every seed. The macro is the
same there, so nothing else was expected. No doubler was placed in any of these 26-week windows, in either arm.

**M4. Blocked tickets against the re-drawn path.**

| seed | Δ_k | direct_k | re-drawn path = Δ_k − direct_k | direct_k without MMYT |
|---|---:|---:|---:|---:|
| k0 | −0.1379 | −0.2299 | +0.0920 | −0.0019 |
| k1 | −0.0382 | −0.2249 | +0.1867 | +0.0061 |
| k2 | −0.1052 | −0.1877 | +0.0825 | +0.0374 |
| k3 | −0.0760 | −0.2262 | +0.1502 | +0.0047 |
| k4 | −0.1217 | −0.2115 | +0.0898 | +0.0165 |
| median | −0.1052 | −0.2249 | +0.0920 | +0.0061 |

direct_k is the addendum's pre-launch figure (−0.235/−0.226/−0.188/−0.226/−0.217) plus the longs IP placed on 2011-11-25.
There is no delayed re-entry to add.

Log NAV gap, IP − REF, at the end of each gate episode → 26 weeks later:

| seed | 2000-03 | 2007-09/11 | 2011-11 | 2015-08 | 2023-10/11 |
|---|---|---|---|---|---|
| k0 | 0 → +0.0194 | +0.0200 → +0.0200 | +0.0217 → +0.0268 | +0.0543 → +0.0538 | +0.1195 → −0.0134 |
| k1 | 0 → +0.0196 | +0.0196 → +0.0196 | +0.0199 → +0.0216 | +0.0216 → +0.0216 | +0.0098 → −0.0885 |
| k2 | 0 → +0.0197 | +0.0195 → +0.0195 | +0.0215 → +0.0215 | +0.0216 → +0.0359 | +0.0675 → −0.0946 |
| k3 | 0 → +0.0197 | +0.0196 → +0.0197 | +0.0217 → +0.0217 | +0.0212 → +0.0212 | +0.0239 → −0.0703 |
| k4 | 0 → +0.0186 | +0.0202 → +0.0203 | +0.0308 → +0.0360 | +0.0354 → +0.0499 | +0.0169 → −0.0984 |

**M5. Card section G** (`card/card.md`; names from the private `card/capture.sexp`). Caught: REF 26.2, IP 25.2 (28/27/28/22/26
against 28/26/26/21/25), mean difference −1.0, t −3.16, Jaccard 0.90 against REF's own-seed 0.61, reading
`Changes_capture`. MMYT is missing on 5/5. The other names are ONTO (k1–k3) and NAVBQ (k4) in REF only, and OKLO (k0), SOUN
(k1, k3) and TIBX (k4) in IP only. Without MMYT the differences are +1, 0, −1, 0, 0 and the flag goes away.

**M6. The rest of the card.** Little moves. Win rate 38.8 / 39.3 %, average win 22.4 / 21.8 %, average loss −8.5 % both, beta
0.37 / 0.36, up capture 0.53 / 0.51, down capture 0.42 / 0.41. Falls by bear: 2000–02 −10.2 / −8.8 %, 2007–09 −7.1 % both,
2020 −12.8 % both, 2022 −21.7 / −21.9 %. The top trade is 31.4 / 36.9 % of P&L and the top five 103.6 / 104.3 %. SD of ln
end 0.30 both. Longest drawdown 1,096 / 1,175 days. Section F labels weeks by each arm's own trend; use measure 5 instead.

**Bar walk.** D: MMYT, NAVBQ (k4), TWLO (k0), ATI (k0, k2), SUN. A: TIBX (k4), ATI (k3), OKLO (k0), WTTR (four seeds), AD
(k2). The window runs from 60 weeks before the decision to 4 weeks after the exit. The bars are the local CSV store, a newer
vintage than the run's. No gap over 5 days, no zero-volume day, no open or close outside the day's range, every fill and
exit inside its day's bar, no split step inside a hold. Large jumps come with volume (TWLO 2026-05-01 +23.8 %, ATI
2024-04-30 +15.0 %). AD's +92.9 % (2023-08-04) and OKLO's −53.6 % (2024-05-10, merger day) fall before the decision. MMYT
has no split, no dividend and no one-day close move of 12 % in the window. Two of its one-day highs stand 15 % and 18 %
above both neighbours (2022-11-01, 2022-12-08). They lie eleven and ten months before the decision and were not in the way
of its new-high test. **No defect.**

### The addendum's question: IP loses the stock, it does not buy it later

IP never buys MMYT, on any seed. The weekly audit record keeps the 19 or 20 names listed on every Friday (private
`trade_audit.sexp.gz`). MMYT is not on IP's list on any Friday after 2023-09-29, on any seed.

**Before the split both arms saw the same rows.** MMYT was listed on 2023-08-04 and 09-08 (5/5), 08-25 (k0–k3) and 09-01
(k0), and skipped each time for `No_structural_stop`. On 09-29 (k0) it was listed with a stop that was not below its entry
price, so it was sized to zero.

**2023-10-06.** It now had a valid support stop, 4.1 % away. REF's five votes gave 0.364, just above the Bearish line of
0.35, so REF was Neutral and placed it on 5/5, at rank 8 to 12. IP read the index as Stage 3, which adds a bearish vote of
weight 3. Its score was 0.235, its trend Bearish, and it listed nobody. REF's ticket filled on 10-26, in a week both arms
call Bearish. A resting ticket is not cancelled.

**What kept it out of IP, Friday by Friday:**

| Friday | what stopped it |
|---|---|
| 2023-10-13, 10-20, 10-27 | gate closed (REF's own gate is closed on the last two); also below new high ground |
| 11-03 | gate open. The close is 0.2 to 3.7 % below the middle of five earlier weeks' ranges, so it is not at new high ground. That is the only way in for a Stage 2 this old. The list cut was 70 and its best score, 80, would have made it |
| 11-10 | gate closed again, by the same Stage 3 vote |
| 11-17, 11-24, 12-01 | volume: the busiest of the last eight weeks is 1.25× its average and 1.5× is needed (the last two also miss new high ground) |
| 12-08 | passes. Volume 1.98× is only "adequate", so its best score is 70. The list cut is 100 |
| 12-15, 12-22, 12-29, 01-12, 01-19, 01-26 | passes, best score 70, not on the list (no scores kept: IP placed nothing those days) |
| 2024-01-05, 02-23 | not at new high ground |
| 02-02, 03-01 | passes with volume 3.09×, best score 80, not on the list (no scores kept) |
| 02-09 | best score 80, list cut 81. It misses by one point |
| 02-16, 03-08, 03-15, 03-22 | best score 80, list cut 95, 90, 90, 90 |
| 03-28 → 07-12 | volume fails every week (1.11 to 1.47×) |
| 07-19, 11-08, 11-22 | passes, best score 70, 80, 80, not on the list (cut 90 on 11-08) |

It clears every test before the list cut on 14 of the 26 Fridays after the listing, and is never listed. An old Stage 2 name
gets no breakout points, so 80 is its ceiling (70 with adequate volume). It reaches a 20-name list only when few names pass.

**It needed a thin list, and IP was closed on the thin one that mattered.** On 2023-10-06 only 71 names passed the grade in
REF and the cut was 70. Just 2 % of the Neutral and Bullish Fridays have fewer. On 11-03 the list was still thin (105 names in
IP, cut 70), but the stock was not at new high ground that day. When it next passed, on 12-08, 476 names passed in IP and the
cut was 100. Thin lists on closed Fridays are a 2023 feature: 66 to 72 names passed on its three, and 201 to 265 on the other
seven, which is ordinary (`ips-36-breadth.sh`).

Sources: `ips-28-mmyt-cut.sh`, `ips-27-mmyt-weeks.sh`. That it is not listed is a direct reading. The reason is worked out
from the screener code and the newer-vintage bars, because the run keeps nothing for a name that misses the cut.

## 2. What this design can and cannot say

This is a full backtest of the flag itself, so it measures what the flag does and not a proxy. The flag is a boolean, so
there is no surface to sweep.

**Can say.** In this config and on this history, reading the index's previous stage closes ten Fridays. It blocks one
doubler on every seed. It changes no re-entry after the three bears, and it does not change drawdown or exposure.

**The row rests on one year.** With 2024's change left out, the median is +0.014 with one negative seed, and NO-HARM's
return clauses hold. No other year moves the row (`ips-33-loyo.sh`; `mechanism-validation-rigor.md`, read rule c).

**Cannot say.**
- *That IP is worse in general.* All five seeds hold the same ticket, so 5/5 is one observation (n ≈ 1).
- *That IP times tops better.* It was right about the index in 2000, 2007 and 2015 and wrong in 2023.
- *Anything about the 2007 top in practice.* REF placed nothing on those four Fridays.
- *Anything about settings that make Neutral act.* The other 112 Fridays were never exposed.

## 3. Why

- **The loss is one ticket out of 13 (fat-tail tax).** Twelve of the 13 filled blocked tickets lose a little together, so
  missing them helps. One was a doubler. direct_k is −0.19 to −0.23 with it and −0.002 to +0.037 without it. REF makes 8
  doublers in 602 filled longs. At that rate 13 tickets hold at least one about 16 % of the time.
- **The gap opens only while REF holds it (timing).** On 2023-10-05 IP was ahead on 5/5 seeds, by 0.021 to 0.143. From then
  to the end of February 2025, the month REF sold, the gap moved by −0.053 to −0.188. Over the rest of the 26 years it moved
  by +0.015 to +0.050, in IP's favour, on 5/5.
- **Where the top calls were right, little was at stake.** 2000: AMSY and SCMWY are avoided, +0.019 on 5/5. 2015: ZLTQ, ACH
  and MZTI are avoided, about +0.018 on k2 and k4. 2007: no tickets. 2023: the call was wrong and 25 of the 42 tickets were
  there.
- **The freed cash bought no replacement (picks).** On 2023-10-27 REF was 82 % invested and IP 45 % (medians). In the 26
  weeks after the re-opening IP placed 4 to 9 more longs than REF. The common ones were TK +2.5 %, TNK −5.9 % and IOT −7.4 %.
- **The re-drawn path gave part of it back.** It is +0.083 to +0.187, in IP's favour. Three things are in it:
  - Scale, +0.042 to +0.058. w divides MMYT's gain by NAV at entry; its marked share of log NAV is 0.170 to 0.183.
  - Weight, +0.036 to +0.044. MMYT's gain made REF's NAV larger, so the same shared positions were a smaller part of it.
  - Truly different later trades and small terms, −0.011 to +0.094.
- **The paths re-synchronise, against the PREREG's expectation.** It expected nearly all of Δ_k to be later trades drawn
  differently. Only 14 to 24 of about 600 trades per arm and seed differ. In 15 to 21 of the 27 calendar years the log gap
  moves by less than 0.001.
- **The largest re-draw is rounding, and it nearly cancels.** k4, 2010: IP's NAV is 2 % larger, so its SK stake rounds to a
  slightly larger share of NAV. On 06-24 IP then lacks the cash for SBUX, which REF buys (−10.4 %). IP takes SO instead and
  places SATCQ a week before REF. That frees one place on IP's list of 2010-07-09, and TIBX enters at rank 20: +112 %, w
  +0.10. While it held TIBX, IP was short of cash for NAVBQ on 2011-01-14 (rank 10 on both lists, `Insufficient_cash` in
  IP), which gave REF w +0.065. Over 2010–14 k4's gap moves by +0.016. The gate had nothing to do with it.
- **k0 is the noisiest seed.** Its gap gains 0.089 between 2018 and September 2023, mostly from four REF losers it did not
  hold in 2018 (ANIK, AAON, XLRN, PEGA). It loses 0.093 after February 2025 on different trades. Neither stretch has a gate
  episode in it.
- **The ten closings exist only because a Stage 3 index votes bearish (gate interaction).** Each is the same event. The
  30-week average goes flat; REF reads Stage 1, a neutral vote; IP reads Stage 3, a bearish vote of weight 3. An awk replay of
  the five votes reproduces both arms' `macro_trend.sexp` on 1,335 of 1,335 Fridays (`ips-25-vote-replay.sh`). With the
  previous stage read and a neutral Stage 3 vote, 11 Fridays differ from REF instead of 123, and one gate Friday
  (2011-11-25) instead of eleven. The book reference calls a Stage 3 index "caution, not a veto" (§2.1). So the cost belongs
  to that vote, the confound the PREREG named, and not to reading the stage. This replay is a description made after the run.
- **Not the cause:** turnover (26.7 longs a year in both arms), exposure (within about 1.5 pp in every regime and period),
  data (no defect in the bar walk).

**Perturbed before believing it** (description; the rule is not re-applied to these).
- *Leave one stock out.* Net_k without MMYT is −0.023/+0.063/+0.024/+0.055/+0.020: median +0.024, positive on 4/5. Without
  the best trade of each arm the median is +0.005 (3/5 positive); without the best two, +0.016 (3/5). Without the worst trade
  of each arm nothing changes (−0.203). Only MMYT carries the sign.
- *First-order estimate of Δ_k without it.* Adding MMYT's marked contribution back gives +0.034/+0.136/+0.078/+0.097/+0.049,
  median +0.078 and no negative seed. The score-floor-2 method, adding ln(1 + w), gives a median of +0.098. Both are
  estimates. The exact figure needs a rerun without the name.
- *Leave one year out.* 2024 is the only year whose removal moves the row (section 2). Without any other single year four or
  five seeds stay negative.
- *End date.* Stopped on 2023-10-05 the run would read NO-HARM (median +0.040, 0/5 negative), and also at the end of 2023
  (−0.014, 3/5). At the end of 2024 (−0.124) and 2025 (−0.079) it is 5/5 negative (`ips-32-cut.sh`).
- *Placebo.* Ten Fridays drawn at random from REF's 182 Neutral Fridays, 20,000 times (`ips-30-placebo.sh`). Closing them
  costs 0.01 on average and nothing at the median. IP's ten cost 0.19 to 0.23, which 2 to 3 % of the draws reach.

## 4. How it fits what we know

- **Confirms** `project_edge_is_the_fat_tail`: one trade in about 600 sets the sign.
- **Confirms** `_ledger/2026-09-13-deteriorating-breadth-long-gate.sexp`: closing the gate on a regime label loses return,
  because labels turn over inside the moves the edge comes from. **Refines** the re-draw size: 290–330 later fills there, 14–24
  a seed here. `Seeded` tie order lets the paths meet again.
- **Fits** `_ledger/2026-09-21-index-stage-veto.sexp`: a stricter index read did nothing in 2001–02 and 2008, where the
  composite was already Bearish. IP does nothing there either.
- **Same size and shape as** `_ledger/2026-12-16-momentum-index-period.sexp` (median −0.113, 4/5 negative, one episode). The
  user adopted the book's 40 weeks there (#3874).
- **Confirms** `project_ticket_dies_on_cash_shortfall`: 27 shared tickets filled in one arm only.
- **A flag.** The same MMYT trade is named among the trades behind nine earlier ledger entries: floor-nearest,
  floor-refresh-sm, prebreakout-floor-screen, stale-e-cap-k5, universe-depth, gate-before-cap, score-floor, score-floor-2 and
  scoring-axes. Those verdicts and this one are not independent evidence. They share one trade.

## 5. What it implies next

**Decision, 2026-12-27:** the user chose (b), turn it on as a faithfulness fix. The result below is unchanged, and the
Stage 3 vote described in (c) is still open. What follows is the text as written before the decision.

The default stays off. As the PREREG says for this row, the faithfulness question goes to the user with the median Δ (−0.105),
its sign count (5/5 negative) and M1–M5 above. In one line: the measured cost is one stock. The options:

- **(a) Keep it off** and record a measured deviation from the book.
- **(b) Turn it on as a faithfulness fix** and accept the measured cost, as with the Momentum Index period. It needs its own
  PR with the blast-radius goldens, and it moves the macro line of the weekly picks (last moved Friday: 2026-03-20). It would
  make the label right and the action wrong: ten of its eleven gate moves stop buying on a Stage 3 index, which the reference
  says not to do.
- **(c) Correct both halves together:** read the previous stage, and let a Stage 3 index vote neutral. This is what the
  reference describes. By the replay it moves 11 Fridays and one gate Friday. It needs a default-off field for the vote and
  its own pre-registration. A trend dump and a one-seed gate check would settle most of it, because it is almost gate-inert.
- **(d) Stop here.** Macro-vote details have now cost two wave-sized runs, and each turned on one episode.

Ruled out: a rerun of this A/B, a claim that IP times tops better, and any lever that narrows buying by regime label. For
later pre-registrations: state the verdict once more with the largest shared winner left out. MMYT has decided too many.

## 6. Review-pack look

All 58 images were opened: `top.png` and `part-1` to `part-28` for REF and for IP. The charts are k0. The pack sources are
`.sweep-output/index-prior-stage/review-{REF,IP}/` (local: the packs hold vendor prices, so they are not published; the 38 JSON files cited here are in `evidence-manifest.md5` and
in trading-results,
[`pack-data/`](https://github.com/dayfine/trading-results/tree/main/dev/experiments/index-prior-stage-2026-12-26/pack-data)).

| k0 | REF | IP |
|---|---|---|
| total return (SPY +706 %) | +1,157 % | +995 % |
| CAGR / max DD / Sharpe | 10.0 % / −43.9 % / 0.56 | 9.5 % / −42.6 % / 0.53 |
| trades / win rate / profit factor | 597 / 39.7 % / 1.64 | 596 / 40.3 % / 1.53 |
| 2023 / 2024 | +26.5 % / +59.2 % | +19.1 % / +29.5 % |

Every signal the pack prints, with REF / IP counts for k0:

- *Eras against SPY: confirmed, and the arms differ by the one stock.* REF "built 2023–24" (1.74× → 2.22×). IP has no such
  era, only "eroded 2021–26" (2.27× → 1.36×). The older eroded eras have the same causes in both arms.
- *Worst three years: refined.* REF 2017–19 (+13.9 %, SPY +52.4 %), IP 2024–26 (+14.1 %, SPY +59.1 %). REF made +42.3 % in
  2024–26. The gap is MMYT plus k0's own later trades.
- *Gave back open gains after the NAV peak, IP only: mostly a k0 effect.* IP gave back 60 % of the open gain it held at its
  peak, REF 36 %, and the rule fires at 50 %. After February 2025 the gap loses 0.093 on k0 and 0.005 to 0.020 on k1–k4.
- *Concentrated open gains before a drawdown: both arms, not an IP effect.* 2021-02-09 (MSTR, APPS) in both; then 2024-12-11 in
  REF (MMYT, ADMA) and 2024-11-08 in IP (ADMA). The one "n/a" position at the 2000-12-28 peak is GGG, in both arms.
- *Gate re-opens: refined.* IP has 21 after eight or more closed weeks, REF 15, because more Neutral weeks make longer
  non-Bullish spells (`ips-37-reopen.sh`). Both arms are flagged on the same three (2009-05, 2011-11, 2025-05). The pack marks
  IP's 2023-12-01 re-open "ahead of SPY". Only the paired read shows the cost.
- *Trades filled in Bearish weeks do well: rejected.* REF's 21 average +7.9 % and IP's 18 average +0.1 %. Without MMYT REF's
  average is +0.6 %.
- *Neutral entries are weak: rejected.* 92 trades at +0.9 % in REF, 158 at +5.0 % in IP. The label moved, not the trades.
- *Ten trades made more than the whole realised P&L: confirmed in both arms,* 128 / 144 % of it.
- *One-trade years* (a collapsed note, recomputed): 2011 TIBX in both, 2024 ADMA in REF only. Both arms made the ADMA trade.
  MMYT was still open at the end of 2024, so a rule on realised trades misses it.
- *Seed spread:* +495 to +1,157 % and +451 to +995 %. See the tie-structure clause.
- *No bearing, the counts are about the same:* stops under 2 % (13 / 11), entries 10 % or more below the close (13 / 12),
  trails never raised (92 / 92, #2982), fill-week volume under 2× (547 / 546), filled from above (115 / 118), stop fills more
  than 0.5 % past the stop (83 / 81), losers that moved 15 % the trade's way within 13 weeks (135 / 140), fallback stops
  (0 / 0), fills on a day without a bar (0 / 0), V13 (8 / 8), average invested (55 / 55 %; the split by regime and period is
  measure 5).

*A pattern the pack cannot flag:* the whole difference between the arms is one shared ticket. A pack reads one arm at a time.
The check belongs in the paired tools: Net_k with the largest trade left out.

## 7. Defects

1. **Stage 3 vote.** `trading/analysis/weinstein/macro/lib/macro_indicators.ml:14-18,30` labels Stage 3 "caution" and votes
   Bearish. The reference says caution, not a veto (`docs/design/weinstein-book-reference.md` §2.1). All ten closings come from
   it, for example 2023-10-06.
2. **`private-manifest.md5`** lists `cascade`, `entries` and `macro_trend` but omits `equity_curve.csv` (6,899 lines). The
   Momentum Index kit has the same gap.
3. **End marks.** `final_prices.csv` holds 2026-06-26 closes; the equity curve and final NAV stop at 2026-06-25. QCOM differs by
   −7.6 % and APPS by +9.0 %. Δ_k moves by at most 0.002.
4. **IP pack is partly blank from part-6 on** (#3762). Parts 23, 24, 25, 27 and 28 are blank and byte-identical; 8, 10 and 11
   are almost blank; 6, 7, 9, 12, 13, 15 and 22 are partly blank. Their content was read from `review-IP/site/data/*.json`.
5. **Pack scale** (#3760, `dev/lib/review_pack/index.html:143`): the SPY line starts ten times higher than the strategy's.
   Columns are cut off on REF parts 4, 5 and 15–27, and a card is clipped on part 9.
6. **Card section F** uses each arm's own trend. IP's Neutral weeks go from 188 to 276 and "Neutral invested" from 44.6 to
   53.8 %, with no change in trading.
7. **`entries.tsv` skips** are kept only for Fridays with a placement. MMYT's 2023-09-29 row (k0) is missing from it. The weekly
   record has it, without a score, and keeps nothing for names below the cut.
8. **Tickets that die for lack of cash leave no dated trace.** SBUX, k4, 2010-06-24: placed in both arms, filled only in REF.
   There are 27 such cases, and the PREREG's cohorts A and D do not see them.
9. **A hint, the same in both arms.** 182 to 194 listed names per REF seed are `Sized_to_zero`: their stop is not below the
   entry price (`trading/trading/weinstein/portfolio_risk/lib/portfolio_risk.ml:230-239`). Each takes a list place and cannot be
   bought. Specimen: MMYT 2023-09-29, k0.
10. **Section G counts a losing trade as "caught":** ONTO −11.2 % in REF, SOUN −19.1 % in IP.
11. The kit README said "Not yet run". Corrected in this PR.

## 8. Rules not applied as written, and what was not computed

- *End date.* The rule says 2026-06-26. The last equity row is 2026-06-25. The later marks give the same row.
- *Noise floor.* "Attribute" has no numeric test. Used here: direct_k has Δ_k's sign and at least its size.
- *direct_k and Δ_k are on different scales* (share of entry NAV, and log). "The re-drawn path" therefore also holds a scale
  gap, a weight effect and interest. Section 3 splits it.
- *Cohort key.* Measure 7 is pre-registered "by `position_id`". It is matched here on (symbol, decision date), the key the
  PREREG's own trace test uses for the same cohorts.
- *Cohorts A and D* match placements, so 27 one-arm fills fall outside both.
- *Cohort periods.* The table splits the cohorts into three periods, not by entry year. The per-year split
  (`ips-17-cohort-years.sh`) puts the loss in 2023, the only year negative on all five seeds.
- *Ulcer index.* Measure 2 (12.52 / 12.35) is computed from the daily equity rows. The card and `summary.sexp` compute it
  differently and give 12.29 / 12.13. Compare the arms within one source, not across the two.
- *M6, section F* is not on REF's labels.
- *Peaks and troughs* are not defined for 2015 and 2023. S&P closing highs and lows were used.
- **Not computed:** the exact Δ_k without MMYT (it needs a rerun); IP's list scores on Fridays with no placement (10 of the 17
  Fridays to 2025-02 on which MMYT passes); the effect of the other 112 Fridays under settings that make Neutral act.

## 9. Evidence

- Private files: `evidence-manifest.md5` (md5, lines, path). `macro_trend.sexp` has one md5 per arm on all seeds: REF
  a0bd3c37cf1d4cae93d5f0edfc95e2c9, IP 9ded2c4fce8fe10ad5488bc0c47e8953.
- Scripts (private, `reading-scripts/` beside the results; shell and awk; `ips-env.sh` holds the paths): `ips-34-validity.sh` (validity), `ips-1-nav.sh` (measures 1, 2, 4),
  `ips-14-measures.sh` (3, 8), `ips-15-exposure.sh` (5), `ips-16-cascade.sh` (6), `ips-6-cohorts.sh` and
  `ips-17-cohort-years.sh` (7), `ips-18-m1.sh` and `ips-19-gate-fridays.sh` (M1), `ips-7-m2m4.sh`, `ips-35-m2-episode.sh` and
  `ips-13-episode-gap.sh` (M2, M4), `ips-20-m3.sh` (M3), `ips-21-capture.sh` (M5), `ips-11-attrib2.sh` and
  `ips-12-shared-weight.sh` (the split of the re-drawn path), `ips-22-barwalk.sh` (bar walk), `ips-27-mmyt-weeks.sh`,
  `ips-28-mmyt-cut.sh` and `ips-36-breadth.sh` (the addendum's question), `ips-37-reopen.sh` (the pack's re-open table),
  `ips-26-perturb.sh`, `ips-30-placebo.sh`, `ips-32-cut.sh`, `ips-33-loyo.sh`, `ips-25-vote-replay.sh`, `ips-24-end-0626.sh`.

## Appendix: the 123 Fridays in episodes (M1)

S&P price return after the first Friday of each episode. Bu = Bullish, N = Neutral, Be = Bearish.

| episode | Fridays | REF → IP | +13 wk % | +26 wk % |
|---|---:|---|---:|---:|
| 2000-03-17 | 1 | N → Be | −0.0 | +0.1 |
| 2001-06-15 → 06-29 | 3 | N → Bu | −10.0 | −7.5 |
| 2001-12-14 | 1 | N → Bu | +3.8 | −10.3 |
| 2002-04-12 → 04-26 | 3 | Bu → N | −17.1 | −24.8 |
| 2004-05-14 → 07-23 | 10 | Bu → N | −2.8 | +8.1 |
| 2005-04-01 → 06-10 | 11 | Bu → N | +1.8 | +4.8 |
| 2005-06-24 → 07-01 | 2 | Bu → N | +2.0 | +6.5 |
| 2005-10-07 → 11-11 | 6 | Bu → N | +7.5 | +8.3 |
| 2006-05-26 → 06-16 | 4 | Bu → N | +1.2 | +9.4 |
| 2007-03-23 → 03-30 | 2 | Bu → N | +4.6 | +6.2 |
| 2007-08-03 → 08-10 | 2 | Bu → N | +5.3 | −2.6 |
| 2007-09-14 → 10-05 | 4 | N → Be 2, Bu → N 2 | −1.1 | −13.2 |
| 2007-11-09 → 11-16 | 2 | N → Be | −8.4 | −4.5 |
| 2010-05-21 → 05-28 | 2 | Bu → N | −1.5 | +10.3 |
| 2011-06-10 → 07-15 | 6 | Bu → N | −9.2 | −1.2 |
| 2011-07-29 → 08-05 | 2 | Bu → N | −0.6 | +1.9 |
| 2011-11-25 → 12-16 | 4 | Be → N 1, N → Bu 3 | +17.9 | +13.7 |
| 2012-05-25 | 1 | Bu → N | +7.1 | +6.9 |
| 2012-07-06 → 07-27 | 4 | Bu → N | +7.8 | +8.3 |
| 2012-11-09 → 12-14 | 6 | Bu → N | +10.0 | +18.4 |
| 2012-12-28 | 1 | Bu → N | +11.9 | +14.5 |
| 2014-10-24 → 10-31 | 2 | Bu → N | +4.4 | +7.8 |
| 2015-01-30 → 02-06 | 2 | Bu → N | +5.7 | +5.5 |
| 2015-06-12 → 08-14 | 9 | Bu → N 7, N → Be 2 | −6.4 | −3.9 |
| 2016-10-21 → 11-18 | 5 | Bu → N | +6.1 | +9.7 |
| 2018-04-20 → 06-08 | 8 | Bu → N | +4.9 | +3.7 |
| 2018-07-06 → 07-13 | 2 | Bu → N | +4.6 | −8.3 |
| 2018-11-09 | 1 | Bu → N | −2.6 | +3.6 |
| 2019-08-23 → 09-06 | 3 | Bu → N | +9.2 | +17.2 |
| 2020-03-13 | 1 | N → Bu | +12.2 | +23.2 |
| 2022-01-28 → 02-11 | 3 | Bu → N | −6.8 | −6.8 |
| 2022-09-09 | 1 | N → Bu | −3.3 | −5.1 |
| 2023-10-06 → 10-13 | 2 | N → Be | +9.0 | +20.8 |
| 2023-11-03 → 11-24 | 4 | Bu → N 3, N → Be 1 | +13.8 | +17.7 |
| 2026-03-06 → 03-20 | 3 | Bu → N | +9.6 | +14.5 |
