# Universe depth at live size, rerun on the repaired pit-v13 lists: results (K=5)

**Pre-registration.** `PREREG.md` (e7412f20cf73, #3732) was committed with the kit before any cell ran and has not changed since. It carries over the first run's tripwire, V6 gate, liveness rule, measures, decision rule and addendum A1–A3 word for word (`../universe-depth-2026-11-23/PREREG.md` 237b2bb8d228 and `PREREG-ADDENDUM.md` 376b2f5ab059). The rule is applied as written, and no threshold is added.

**Run.**
- Five cloud sessions ran on 2026-11-29, from the first `HEAD=` line at 07:22Z to the last `PAIR` line at 15:04Z.
- Each session built once, at SC_SHA e7412f20c (the kit commit) on image sha256:3f6295d1efe4. None relaunched: every `chain-kK.log` has one `HEAD=` line and one `BUILD_DONE` line.
- Artifacts are in `results/k0..k4/`, committed as "experiment(universe-depth-rerun): S3 + U4 public artifacts, k0-k4". The price-bearing half is in `dayfine/trading-results` under the same path.
- Universe: pit-v13 top-3000 (S3) and top-4000 (U4). #3727 repaired these lists and #3734 re-nested them. Both are broad lists, and no sp500 cell is used.

**What this read could see.** Everything the kit keeps:
- **public:** `summary.sexp`, `actual.sexp`, `params.sexp`, `macro_trend.sexp`, `entries.tsv`, `depth.tsv`, `nss.tsv`, the validator and V6 diff logs, and the chain logs;
- **private:** `trades.csv`, `equity_curve.csv`, `open_positions.csv`, `final_prices.csv`, `splits.csv` and the in-session trade-audit reports;
- **review packs:** both packs, as built and rendered by the dispatcher (`.sweep-output/universe-depth-rerun/review-{S3,U4}/`);
- **measure 7:** NAV-scale's P-100k results.

The A2 bar walk used the local bar store, which is a later vintage than the run's `data-20261123` (Appendix A). No per-trade price, fill level or bar value appears in this file; those stay in trading-results.

## Verdict

| read | pre-registered verdict | reason | addendum |
|---|---|---|---|
| U4 vs S3 (depth) | **INCONCLUSIVE** | median Δ +0.125 is below +0.20, and 3/5 positive is below 4/5; median ΔDD −0.15 pp. V6 agrees on 5/5 seeds, U4 is live on 5/5 and the tripwire matched 5/5 | A1 not reached, since there is no PASS. A2's walk of the nine names that are top-5 deep-band contributors on some seed found no bar defect. A3 not triggered |

The PREREG's branch for this outcome reads: "INCONCLUSIVE: depth adds nothing measurable; picks stay on top-3000."

What this leaves for decisions:
- **Backtests and the record** stay on the top-3000 list family.
- **Live picks:** nothing moves. The weekly screen does not read the PIT lists: it screens every eligible US stock above a price floor and an ADV floor (`dev/weekly-picks/weekly.sh`). So "picks stay on top-3000" changes nothing there; §5 item 4 covers the mismatch.
- **Size of the effect:** at 95 %, depth is worth between −0.15 and +0.50 log over 26 years (§2). The read cannot rule out a useful effect, and it does not find one.

## Review-pack look

**Checked:** `render/top.png` and `part-1.png` to `part-27.png` of both packs, 56 images. Odd rows were traced to the artifacts before this read was written. The Overview tab shows k0, the pack's default run.

| check | S3 | U4 | reading |
|---|---|---|---|
| Window; KPI strip against `summary.sexp` / `actual.sexp` (k0) | 2000-01-03 → 2026-06-25; +1,304 %, CAGR 10.5 %, max DD 43.0 %, 572 trades, win 40.9 %, PF 1.67 | +1,169 %, 10.1 %, 35.8 %, 551, 39.9 %, PF 1.46 | match |
| Trades on the 4 % fallback stop | 0 of 572 | 0 of 551 | as configured (`require_structural_stop true`) |
| Fills dated on a day with no bar (Saturday-fill defect) | 0 | 0 | as expected |
| Filled against the macro (screen before the fill), per seed | 15–17 | 12–17 | by design. The gate blocks placement, and a ticket resting from a Bullish week can still fill after the screen turns, because `entry_ticket_macro_suspend` is off. The count equals V23's (U4 k0: 12 and 12) |
| Sold at an open after the stop traded (k0) | 0 | 1 (JBLU, entered 2010-06-14) | a stop tie (D4). CAL in S3 k2 (entered 2014-12-30) is the same case, flagged 7 sessions before its exit |
| Stop exits filled more than 0.5 % beyond the stop (k0) | 76 of 295 | 72 of 290 | gap-downs; the same in both arms |
| Text | no mojibake, NaN or empty panel | same | the header reads "pack unknown · snapshot none (--no-container)"; one card's text overflows its box (cosmetic, not traced) |

**Found by eye: a pack defect (D1).** The Overview chart is titled "both start at $1M". Its SPY line does start at $1M, but NAV starts at $100k. The Eras ratio chart therefore ends at 0.17 (S3) and 0.16 (U4), while the bullets beside it say 1.74× and 1.57×. The bullets are right and the charts are off by 10×. This is the first $100k-start pack, which is why nobody saw it before. The signals sized on start NAV (≥ 10 % of start) are also about 1 % of late NAV in a run that grows 8–14×.

**RV3: each bullet the k0 Overview printed.**
1. **Eras vs SPY.**
   - S3: built 2000–02, eroded 2003–05, built 2006–08 (to 2.16×), eroded 2009, built 2010–14, eroded 2015–19, built 2020–24, eroded 2025–26; the ratio ends at 1.74×.
   - U4: built 2000–02, eroded 2003–05, built 2006–08 (to 2.46×), eroded 2009–12, built 2013–17, eroded 2018–19, built 2020, eroded 2021–26; the ratio ends at 1.57×.
   - **Confirmed and attributed (§3.4).** U4's larger 2006–08 build is OGZPY and GMCR, both deep band. S3 k0's 2020–24 build and U4 k0's 2021–26 erosion are MSTR, CLS and ADMA, which S3 k0 holds and U4 k0 does not.
2. **Cash through rebounds or rises.** S3: 2003–05, 2009 (UP days +3.6 % against SPY +21.7 % at 21 % invested) and 2015–19. U4: 2003–05, 2009–12 and 2018–19. **Confirmed, and not a depth effect.** The macro path is byte-identical in all 10 cells, and DOWN-regime exposure is within 3 pp between the arms in every period (§3.5).
3. **Holdings lagged while the market rose.** S3 2025–26: UP days −22.6 % against SPY +22.8 % at 62 % invested. U4 2021–26: +11.3 % against +100.4 % at 65 %. S3 2003–05 also lagged in UP days. **Confirmed as picks, not exposure:** UP-regime exposure is within 1–3 pp between the arms in every period (§3.5). U4's 2021–26 leg includes the 2021–23 give-back of APPS.
4. **Concentrated open gain before a drawdown.**
   - S3 k0: MSTR held 32.3 % of peak NAV, with APPS beside it, at the 2021-02-09 peak; NAV then fell 43.0 % to 2023-05-04. ADMA held 20.8 % at the 2024-11-26 peak, followed by a 24.1 % fall.
   - U4 k0: NAVBQ held 15.3 % at 2011-05-31 (then −19.8 %); APPS 32.4 % at 2021-03-12 (then −35.8 %); MMYT 19.6 % at 2024-12-11 (then −21.3 %).
   - **Confirmed for the seven cells that held APPS or MSTR:** their whole-run max DD starts at a 2021 peak set while that position was held. S3 k2 and k4 held neither, and their max DD is a spread book's 2021–22 give-back (§3.6). NAVBQ is a band 1–3000 name, held by both arms.
5. **Concentrated gains at the 2018-01-26 peak (U4 k0): n/a for one position.** **Refined:** the position is WING, whose hold has special dividends that move the raw/adjusted basis. The whole WING trade made about 3.9 NAV %, far below the 15 % threshold, so the n/a hides no signal.
6. **Initial stop under 2 % below E (D4).**
   - S3 k0: 13 trades, −$60k.
   - U4: 16–19 trades a seed (k0: 19, −$17k). Every seed's list includes HOV 2019 at a 0.2 % stop, and HOV is one of the top-5 deep-band contributors.
   - **Refined:** this is a geometry flag, not a bar defect. HOV's entry is inside the day's range, and the trade rode +53 % (§1.7 A2).
7. **E 10 % or more below the decision close (D5).** S3: 11–13 trades a seed (k0 −$119k). U4: 10–14 (k0 −$108k). **Trail never raised with a basis factor of 1.05 or more (D1).** S3: 81–88 a seed (k0 $541k). U4: 86–95 (k0 $423k). **Confirmed, and shared by both arms:** these are the #2982 vintage-frozen trail and the D5 geometry, not depth.
8. **Fill-week volume under 2×** (S3 525 of 572, U4 506 of 551) and **filled from above** (111 and 101). Shared by both arms; no depth signal.
9. **Gate reopen episodes: 14 in each arm.**
   - Both arms sat out the 2009-05 reopen: S3 −1.6 % and U4 +2.1 %, against SPY +19.1 %.
   - Both were invested and lagged in 2025-05: S3 +0.9 % and U4 +3.1 %, against SPY +16.6 %. S3 also lagged in 2011-11.
   - **Confirmed and shared:** the macro path is the same in every cell.
10. **Worst three-year stretch.** S3: 2017–19, +21.8 % against SPY +52.4 %. U4: 2023–25, +37.0 % against SPY +85.5 %. **Confirmed (§3.4):** U4's stretch is when S3 k0 held CLS and ADMA.
11. **Ten trades made more than the realised total.** S3: $1.37M of $1.07M. U4: $957k of $751k. Dividends were $74k and $107k, and interest $113k and $117k. **Confirmed:** this is the fat tail (`project_edge_is_the_fat_tail`).
12. **Average invested.** S3: 54 % of NAV (5.3 positions). U4: 52 % (5.0 positions). **Refined (RV2):** §3.5 splits this by regime and period. U4 is not more invested anywhere.
13. **Seed spread.** S3: +1,304 / +857 / +615 / +537 / +676 %. U4: +1,169 / +814 / +967 / +942 / +780 %. The U4 Seeds tab also shows:
    - trade overlap: 342 trades on every seed, 320 on some and 157 on one only;
    - the largest trades held by some seeds only: ADMA (k1), NFLX (k1), LAD (k1, k3), LGND (k0) and HQCL (k4);
    - U4 k4 ends 19.2 % below its 2021-03-17 peak (1,926 days, while SPY made +99.1 %).

    **Confirmed:** the figures match `summary.sexp`, and the some-seed trades are the draw described in §3.3.
14. **"Years that rest on one trade or on the salt"** is collapsed in the render and was not read. §3.4 traces every large year-step to named tickets instead.

**Pattern seen by eye that the pack did not flag:** the stop-tie convention (D4). It is a definitional mismatch between the pack and the simulator, so it needs a decision, not a detector. D1 is a defect in the pack itself and needs a test, not a detector.

**RV1.** The packs carry prices, so they stay private. They are committed privately in trading-results 9c0d40f at `dev/experiments/universe-depth-rerun-2026-11-26/review-pack/{S3,U4}/` (`site/index.html` plus the rendered `top.png`), and were looked at before this read. **RV2.** Every exposure figure in this read comes with its regime split by period (§3.5).

## 1. The rules, in order, as written

### 1.1 Build tripwire

> "NAV-scale P-100k k0 (v12 warehouse `v12wk-9236`) is re-run at the run build and must reproduce its `trades.csv` md5 (`results/k0/ns-P-100k-k0-s0-trades.md5.txt`). If it does not, stop."

All five sessions logged `TRIPWIRE MATCH ns-P-100k-k0-s0 trades.csv md5 f7746eb838618c9eac4aed7f969e63af (563 lines)`, with `log_nav_ratio 2.5739` and `max_drawdown_pct 39.55`. **Pass.** No session relaunched, so the first run's D6 (a resumed cell skipping the tripwire after a rebuild) could not arise.

### 1.2 Lists, stage and preflight

| check | result | source |
|---|---|---|
| List checks | Every session logged twice, before the build and again before the preflight: `LIST CHECKS OK: composition.md5 140ae53e42ab75d812ebbe4350fd5688 (58 lists match); top-3000 inside top-4000 in all 27 schedule years; OK: pit_twin_cooccur_check: ... the lists nest` | `chain-kK.log` |
| ABSENT | On every seed, 4 of 9,598 loadable names (S3) and 4 of 12,236 (U4): DNGFF, HLAN, MDFI, SYNI | `chain-kK.log`, `udr-<arm>-kK-absent.txt` |
| Corporate-action extras | `td-ca-extra-v12.txt` and `td-ca-extra-v13.txt` are empty in every seed folder | `results/kK/` |
| Params | `initial_cash` 100000 in all 10 cells. `universe_size` is 9,583 (S3) and 12,221 (U4), the schedule unions | `params.sexp`, `summary.sexp` |
| Macro path | `macro_trend.sexp` has one md5 (c78c8ae2…) across all 10 cells | md5 of the files |
| Steps | `n_steps` is 6,898 in S3 and 6,899 in U4. The extra U4 step is 2019-01-01 (D6) | `summary.sexp`, `equity_curve.csv` |

### 1.3 V6 gate

> "V6 on every paired read (U4 vs S3, N3 vs S3, UN4 vs U4) at the same seed. A V6-failing seed is dropped; < 4 valid seeds = INVALID."

- Every session logged `PAIR kK U4 vs S3: trades.csv differ; V6 exit=0`.
- Every `udr-U4-kK-s0.v6diff-S3.log` ends with "OK: every selected check agrees across all reports" and `exit=0`.
- Every cell's own validator log reads `V6 INV PASS`.

The list repair held: none of the first run's twin pairs (GLPG/LKFT, CMD/CMN, KONA/KONAQ, NCS/CNR_old2) is held twice. **Valid seeds: 5 of 5.**

The bare form of the validator is an audit, not the gate. Its counts for k0 / k1 / k2 / k3 / k4 are:

| check | S3 | U4 |
|---|---|---|
| V7 | 31 / 22 / 28 / 32 / 30 | 29 / 29 / 32 / 34 / 31 |
| V13 | 8 / 8 / 7 / 7 / 7 | 6 / 7 / 5 / 6 / 8 |
| V16 (fallback exits) | 1 / 1 / 1 / 1 / 1 | 1 / 1 / 1 / 2 / 1 |
| V18 | 9 / 10 / 8 / 13 / 12 | 12 / 12 / 10 / 14 / 10 |

U4 k3's second V16 exit is SWAY (D3). The other, in all ten cells, is NLC (D8). The audit join matched every round trip in every cell.

### 1.4 Liveness

> "U4 is live if, on ≥ 3 of 5 seeds, at least 10 of its round trips are in names that are in top-4000 but not top-3000 for that decision year."

The `LIVE kK U4` lines read 137 / 128 / 126 / 134 / 124. **U4 is live on 5/5.** S3 has 0 round trips in band 3001–4000 on every seed, and neither arm has an off-list row, which checks the join.

### 1.5 Measures

All measures are per arm: median over seeds, for the whole run and for 2000–08, 2009–16 and 2017–26.
- Periods are cut at the last 2008 and 2016 equity rows, and each period's drawdown peak resets at the period start.
- Round trips are assigned to periods by entry date.
- SPY's total return over the window is ln 2.087 (+706 %), split −0.325 / 1.073 / 1.339 by period.

**M1: ln(final / initial).** Whole run from `summary.sexp`; periods from `equity_curve.csv`.

| arm | k0 | k1 | k2 | k3 | k4 | median | median CAGR |
|---|---|---|---|---|---|---|---|
| S3 | 2.6422 | 2.2591 | 1.9667 | 1.8519 | 2.0492 | 2.0492 | 8.04 % |
| U4 | 2.5405 | 2.2123 | 2.3672 | 2.3436 | 2.1742 | 2.3436 | 9.25 % |

Final NAV:
- S3: $1,404,379 / $957,427 / $714,739 / $637,177 / $776,199;
- U4: $1,268,561 / $913,679 / $1,066,765 / $1,041,822 / $879,523.

| arm | 2000–08 k0…k4 | median | 2009–16 k0…k4 | median | 2017–26 k0…k4 | median |
|---|---|---|---|---|---|---|
| S3 | 0.448 / 0.272 / 0.401 / 0.334 / 0.371 | 0.371 | 1.062 / 1.232 / 1.033 / 0.786 / 1.017 | 1.033 | 1.132 / 0.755 / 0.533 / 0.732 / 0.662 | 0.732 |
| U4 | 0.575 / 0.377 / 0.574 / 0.625 / 0.582 | 0.575 | 1.126 / 1.054 / 0.993 / 0.888 / 0.889 | 0.993 | 0.839 / 0.781 / 0.801 / 0.831 / 0.703 | 0.801 |

**M2: max drawdown % and Ulcer index.**
- Whole-run figures come from `actual.sexp`; period figures from `equity_curve.csv`.
- The CSV recipe reproduces the whole-run max DD exactly. Its whole-run Ulcer does not match `actual.sexp` (S3 k0: 14.97 against 14.69), so period Ulcers compare only within this table.

| arm | max DD k0…k4 | median | Ulcer k0…k4 | median |
|---|---|---|---|---|
| S3 | 43.01 / 38.15 / 32.10 / 29.56 / 26.16 | 32.10 | 14.69 / 13.61 / 11.46 / 12.03 / 10.68 | 12.03 |
| U4 | 35.75 / 35.55 / 31.95 / 32.94 / 35.65 | 35.55 | 12.37 / 12.74 / 11.26 / 11.41 / 12.54 | 12.37 |

By period, as median (range):

| arm | DD 2000–08 | DD 2009–16 | DD 2017–26 | Ulcer 2000–08 | Ulcer 2009–16 | Ulcer 2017–26 |
|---|---|---|---|---|---|---|
| S3 | 13.50 (11.77–14.99) | 24.04 (20.76–26.99) | 32.10 (26.16–43.01) | 6.00 (5.63–6.93) | 9.55 (8.11–10.36) | 16.93 (14.48–23.08) |
| U4 | 14.35 (13.34–14.69) | 21.08 (19.83–23.64) | 35.55 (31.95–35.75) | 6.54 (5.93–7.42) | 8.17 (7.36–9.35) | 18.13 (16.45–18.54) |

Every cell's whole-run max DD falls in 2017–26.

**M3: entries at or below $14 raw, and doublers.**
- The measure is over round trips in `trades.csv`. Raw entry is the entry price times the split factors inside the hold, from `splits.csv`.
- A doubler returned ≥ +100 %.
- Positions still open at the end are not counted.

| arm | share ≤ $14, k0…k4 | median | cheap doublers k0…k4 | all doublers k0…k4 (total) |
|---|---|---|---|---|
| S3 | 11.71 / 10.97 / 12.46 / 13.12 / 11.47 % | 11.71 % | 4 / 1 / 2 / 3 / 3 | 11 / 8 / 6 / 7 / 9 (41) |
| U4 | 18.51 / 18.67 / 18.13 / 18.62 / 18.73 % | 18.62 % | 2 / 3 / 2 / 2 / 2 | 9 / 8 / 6 / 7 / 7 (37) |

- **U4's cheap share by band:** 13.3–14.5 % in band 1–3000 and 30.2–37.1 % in band 3001–4000.
- **Every cheap doubler in either arm is a band 1–3000 name:**
  - BGO 2003, in all ten cells;
  - APPS 2020: U4 5/5, S3 k0 and k3;
  - ADMA 2023: S3 k0, k2, k3 and k4; U4 k1;
  - TIBX 2010: S3 k0 and k4.

  The deep band's 224 cheap round trips (pooled over seeds) produced none.
- **By period, medians of share / cheap doublers / all doublers:**
  - S3: 10.49 % / 1 / 1 (2000–08), 14.61 % / 0 / 3 (2009–16), 9.80 % / 1 / 4 (2017–26);
  - U4: 15.44 % / 1 / 3, 20.33 % / 0 / 1 and 19.30 % / 1 / 3.
- **All doublers by seed** (* marks the deep band):
  - S3 k0: SK, BGO, LAD, CLS, TIBX, LGND, DXCM, APPS, MSTR, MMYT, ADMA. k1: BGO, LAD, CLS, NFLX, LGND, DXCM, MSTR, MMYT. k2: SK, BGO, LGND, DXCM, MMYT, ADMA. k3: SK, BGO, CLS, DXCM, APPS, MMYT, ADMA. k4: SK, BGO, LAD, CLS, TIBX, LGND, DXCM, MMYT, ADMA.
  - U4 k0: SK, BGO, HURN*, GMCR*, LGND, DXCM, APPS, MMYT, OGZPY*. k1: SK, BGO, LAD, NFLX, DXCM, APPS, MMYT, ADMA. k2: BGO, GMCR*, DXCM, APPS, MMYT, OGZPY*. k3: BGO, LAD, GMCR*, DXCM, APPS, MMYT, OGZPY*. k4: BGO, GMCR*, HQCL*, DXCM, APPS, MMYT, OGZPY*.

**M4: round trips by universe band, and their summed NAV %.**
- A trade's NAV % is its P&L over the NAV on or before its entry date. The sums are additive, not logs.
- The band comes from `depth.tsv`, where every row's `date_source` is the audit.

| arm, band | round trips k0…k4 | summed NAV % k0…k4 |
|---|---|---|
| S3 (all band 1–3000) | 572 / 556 / 570 / 587 / 584 | 283.11 / 225.55 / 182.54 / 183.26 / 190.49 |
| U4, band 1–3000 | 414 / 413 / 420 / 430 / 426 | 163.27 / 194.61 / 148.81 / 151.95 / 117.06 |
| U4, band 3001–4000 | 137 / 128 / 126 / 134 / 124 | 72.48 / 24.70 / 71.81 / 60.49 / 81.94 |
| U4, all | 551 / 541 / 546 / 564 / 550 | 235.75 / 219.31 / 220.62 / 212.44 / 199.00 |

- The deep band is 22.5–24.9 % of U4's round trips.
- Its P&L is +$132,538 / −$20,724 / +$154,349 / +$89,625 / +$141,852, and its win rate 40.9 / 37.5 / 42.1 / 40.3 / 41.9 %.

By entry period, as round trips and summed NAV %:

| seed | S3 2000–08 | S3 2009–16 | S3 2017–26 | U4 1–3000: 2000–08 | 2009–16 | 2017–26 | U4 3001–4000: 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 147, 30.78 | 180, 125.90 | 245, 126.43 | 91, 15.27 | 137, 94.61 | 186, 53.39 | 45, 29.77 | 45, 35.76 | 47, 6.95 |
| k1 | 142, 12.30 | 165, 145.67 | 249, 67.58 | 99, 25.06 | 129, 90.83 | 185, 78.73 | 37, −2.91 | 45, 31.98 | 46, −4.37 |
| k2 | 141, 25.49 | 178, 115.45 | 251, 41.61 | 95, 24.31 | 139, 68.65 | 186, 55.86 | 38, 17.79 | 47, 43.13 | 41, 10.89 |
| k3 | 143, 19.36 | 194, 86.31 | 250, 77.59 | 104, 27.88 | 138, 71.58 | 188, 52.50 | 43, 21.59 | 44, 31.38 | 47, 7.52 |
| k4 | 143, 22.62 | 186, 117.17 | 255, 50.70 | 96, 23.11 | 142, 41.74 | 188, 52.20 | 37, 21.55 | 47, 56.91 | 40, 3.48 |

**M5: entries by initial-stop kind.**

| arm | placed `Support_floor` k0…k4 | round trips `Support_floor` | `Buffer_fallback` |
|---|---|---|---|
| S3 | 674 / 664 / 682 / 698 / 683 | 572 / 556 / 570 / 587 / 584 | 0 placed, 0 round trips |
| U4 | 653 / 661 / 650 / 676 / 662 | 551 / 541 / 546 / 564 / 550 | 0 placed, 0 round trips |

Every entry is `Support_floor`, so the per-kind figures are each arm's own:

| arm | win rate k0…k4 | median return k0…k4 | doublers k0…k4 |
|---|---|---|---|
| S3 | 40.91 / 39.39 / 39.82 / 39.86 / 39.38 % | −3.27 / −3.87 / −3.84 / −3.68 / −3.92 % | 11 / 8 / 6 / 7 / 9 |
| U4 | 39.93 / 39.19 / 40.29 / 39.89 / 40.00 % | −3.30 / −3.87 / −3.30 / −3.30 / −3.32 % | 9 / 8 / 6 / 7 / 7 |

Skip reasons on Fridays with a placement (`entries.tsv`), as ranges over seeds:

| skip reason | S3 | U4 |
|---|---|---|
| `No_structural_stop` | 8,580–9,076 | 8,182–8,667 |
| `Insufficient_cash` | 148–176 | 147–168 |
| `Sized_to_zero` | 99–111 | 81–96 |
| `Share_class_held` | 2–3 | 0–2 |
| `Adv_participation_cap` | 1–2 | 1–2 |

**M6: `No_structural_stop` skips per year.** Source: `nss.tsv`, over 1,335 screening Fridays. Each cell gives the median over seeds, with the range in brackets.

| year | Fridays | S3 | U4 |
|---|---|---|---|
| 2000 | 51 | 370 (369–373) | 369 (367–371) |
| 2001 | 50 | 235 (234–235) | 224 (223–224) |
| 2002 | 51 | 273 (272–274) | 270 (269–273) |
| 2003 | 50 | 710 (707–712) | 694 (690–697) |
| 2004 | 50 | 942 (941–944) | 916 (911–919) |
| 2005 | 51 | 964 (963–965) | 965 (960–966) |
| 2006 | 51 | 960 (958–964) | 949 (945–950) |
| 2007 | 51 | 880 (875–884) | 870 (865–870) |
| 2008 | 50 | 157 (155–159) | 158 (157–158) |
| 2009 | 49 | 675 (674–676) | 660 (659–661) |
| 2010 | 50 | 923 (918–930) | 921 (913–928) |
| 2011 | 51 | 815 (813–822) | 808 (805–810) |
| 2012 | 51 | 975 (973–977) | 958 (956–960) |
| 2013 | 51 | 952 (950–957) | 943 (941–944) |
| 2014 | 50 | 942 (937–947) | 937 (933–942) |
| 2015 | 49 | 717 (712–720) | 723 (719–726) |
| 2016 | 51 | 855 (852–857) | 859 (858–862) |
| 2017 | 51 | 944 (941–945) | 927 (927–931) |
| 2018 | 51 | 822 (820–825) | 836 (833–837) |
| 2019 | 51 | 880 (873–885) | 881 (877–884) |
| 2020 | 49 | 890 (886–892) | 891 (888–896) |
| 2021 | 50 | 906 (904–909) | 898 (892–899) |
| 2022 | 51 | 580 (579–580) | 580 (578–581) |
| 2023 | 51 | 982 (977–984) | 977 (975–980) |
| 2024 | 51 | 899 (893–905) | 902 (898–905) |
| 2025 | 50 | 931 (927–932) | 936 (933–937) |
| 2026 | 23 | 411 (407–412) | 413 (410–413) |

- **Totals:** S3 20,574–20,600 and U4 20,439–20,466. U4 skips about 0.7 % fewer.
- **By period** (2000–08 / 2009–16 / 2017–26): S3 5,486–5,501 / 6,850–6,862 / 8,233–8,249; U4 5,402–5,416 / 6,799–6,814 / 8,234–8,242.

**M7: S3 against NAV-scale P-100k (descriptive, no decision).** P-100k is the same config on the v12 lists and warehouse. Source: `../nav-scale-participation-2026-11-23/results/kK/ns-P-100k-kK-s0-{summary,actual}.sexp` and `-entries.tsv`.

| seed | P-100k ln (v12) | S3 ln (v13) | Δ | P-100k DD | S3 DD | ΔDD pp | S3 placed also placed by P-100k | S3 placed in names absent from the v12 list in force |
|---|---|---|---|---|---|---|---|---|
| k0 | 2.5739 | 2.6422 | +0.0683 | 39.55 | 43.01 | +3.46 | 523 / 674 (77.6 %) | 25 |
| k1 | 2.5188 | 2.2591 | −0.2597 | 35.23 | 38.15 | +2.92 | 515 / 664 (77.6 %) | 20 |
| k2 | 2.3318 | 1.9667 | −0.3651 | 28.48 | 32.10 | +3.62 | 551 / 682 (80.8 %) | 24 |
| k3 | 2.0741 | 1.8519 | −0.2222 | 31.90 | 29.56 | −2.34 | 548 / 698 (78.5 %) | 24 |
| k4 | 2.4010 | 2.0492 | −0.3518 | 26.56 | 26.16 | −0.40 | 543 / 683 (79.5 %) | 22 |

- **Whole run:** median Δ is −0.2597, negative on 4/5 seeds, and median ΔDD is +2.92 pp. P-100k's median Ulcer is 11.82, against S3's 12.03.
- **By period,** S3 − P-100k:

  | period | Δ k0…k4 | median | negative seeds |
  |---|---|---|---|
  | 2000–08 | −0.212 / −0.162 / −0.077 / −0.082 / −0.130 | −0.130 | 5/5 |
  | 2009–16 | −0.060 / +0.011 / −0.151 / −0.125 / −0.239 | −0.125 | 4/5 |
  | 2017–26 | +0.341 / −0.108 / −0.137 / −0.016 / +0.017 | −0.016 | 3/5 |
- **Method check:** P-100k's own placements in names absent from its v12 list number 0 on every seed.

### 1.6 Decision rule

> Paired Δ = ln(arm_final / control_final) at the same seed. PASS: median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp. PAYS-WITH-RISK: the same with median ΔDD > +3 pp. HARM: median Δ ≤ −0.20, ≥ 4/5 negative. INCONCLUSIVE: anything else. DEAD / INVALID: liveness fails / < 4 valid seeds.

| read | Δ k0…k4 | median Δ | signs | ΔDD pp k0…k4 | median ΔDD | V6 | valid seeds | verdict |
|---|---|---|---|---|---|---|---|---|
| U4 vs S3 | −0.1017 / −0.0468 / +0.4005 / +0.4917 / +0.1250 | +0.1250 | 3 + / 2 − | −7.26 / −2.60 / −0.15 / +3.38 / +9.49 | −0.15 | agrees on 5 | 5 | **INCONCLUSIVE** |

ΔUlcer is −2.32 / −0.87 / −0.20 / −0.62 / +1.86 (median −0.62).

**The floor clause.** It reads: "A Δ inside the 0.45-log single-cell floor that is not traced to the lever's own trades is reported as no effect."
- Only k3 (+0.49) is outside the floor.
- k2 (+0.40) and k4 (+0.13) are inside it but traced: the deep band's round trips exceed half their Δ (§1.7).
- k0 (−0.10) and k1 (−0.05) are inside it and not traced to the deep band, whose own round trips are positive on both (+72.5 and +24.7 NAV %). They are reported as no effect.

The clause moves no count the rule uses. Set k0 and k1 to zero, and the median is still +0.125 with 3/5 positive.

### 1.7 Addendum A1–A3

**A1 (deep-band trace): not reached,** because there is no PASS. Read descriptively, it would have held on all three positive seeds under every reading of "Δ in NAV % terms":

| seed | Δ | ½Δ as 100·Δ | ½Δ as 100·(e^Δ − 1) | ½Δ as the net NAV % gap | deep-band round trips, NAV % | met |
|---|---|---|---|---|---|---|
| k2 | +0.4005 | 20.0 | 24.6 | 19.0 | 71.81 | yes |
| k3 | +0.4917 | 24.6 | 31.8 | 14.6 | 60.49 | yes |
| k4 | +0.1250 | 6.3 | 6.7 | 4.3 | 81.94 | yes |

The test reads the band's gross contribution, which is also positive on k0 and k1, where Δ is negative. The knock-on effects that A1 asks to see reported are in §3.1–3.3:
- **displaced S3 round trips:** −62 to −123 NAV % per seed;
- **U4-only round trips in band 1–3000:** +3 to +79 NAV %;
- **open positions at the end:** TH alone is worth about 0.13 log of k3's Δ. A round-trip count does not see it.

**A2 (top-5 walk): done; no bar defect; the cap does not bind.**
- **The top-5 deep-band contributors by NAV %, per seed:**
  - k0: OGZPY, GMCR, ANIK, AUTH, HURN;
  - k1: ANIK, AUTH, HOV, IPHI, BBDC;
  - k2 and k3: OGZPY, GMCR, ANIK, AUTH, HOV;
  - k4: HQCL, OGZPY, GMCR, ANIK, AUTH.
- **The walk.** Each of the nine names was walked against the local bar store from entry to exit, checking:
  - the entry inside the day's raw range;
  - the exit inside its range;
  - the adjusted-close return against the trade's return;
  - one-day moves above 40 %;
  - zero-volume days.
- **Results:**

  | name | trade return | adjusted-close return | notes |
  |---|---|---|---|
  | OGZPY | +196.7 % | +197.5 % | the −60 % day on 2006-04-18 is an ADR ratio change, which the run's `splits.csv` carries as 2.5. The local store's split table disagrees (D7) |
  | GMCR | +139.4 % | +117 % | the −66 % day on 2007-07-30 is the 3:1 split, in `splits.csv`. The gap is the fills against the closes, both inside their day's range |
  | ANIK | +82 % | +76 % | |
  | AUTH | +87.9 % | +74 % (to the last bar) | the +66 % day on 2012-07-27 is the Apple takeover. The exit is `delisted`, the day after the last bar |
  | HOV | +53.2 % | +52.4 % | |
  | HQCL | +106 % | +95 % | |
  | HURN | +131.5 % | +135 % | |
  | IPHI | +44 % | +26.5 % | the entry filled well under that day's close, still inside its range |
  | BBDC | +49 % | +66 % (with dividends) | the gap is the dividends |

  - Every entry is inside the day's raw range, at 0.88–1.01 of the close. Every exit that has a bar is inside its range.
  - No hold has a zero-volume day.
- **The #3735 confound.** None of the nine is an ADV-scaling mover in the list year of its decision (`../adv-scaling-extent-2026-11-27/results/`). GMCR is a repeat mover, but only in 2002, 2006 and 2007; its decision used the 2005 list.
- **MDS, the band's worst trade** (−47.9 %, all five seeds), is a vendor splice (D2). It is a loser, not a top-5 contributor, so A2 does not bind. Its effect is to understate U4.

**A3 (confirmation): not triggered,** because there is no PASS or PAYS-WITH-RISK.

## 2. Verdict, calibrated

**What the run can claim.** This is the first valid read of depth on these lists. At $100k live size over 2000–26, going from 3000 to 4000 names has no measurable effect at K=5:
- Δ has median +0.125, mean +0.174 and SD 0.264 across pairs (SE 0.118).
- A t-interval at 95 % runs from −0.15 to +0.50 log, which is −0.6 to +1.9 log-pp a year.

The run can claim neither "depth does not pay" nor "depth pays". All five seeds share one market history, and the PREREG calls ≥ 4/5 "a consistency check, not a significance test".

**Perturbations before believing it.**
- **Leave one seed out.** Dropping k0 or k1 gives a median of +0.263; dropping k2 or k3, +0.039; dropping k4, +0.177. One seed moves the median across the +0.20 bar.
- **Move the endpoint.** This is read only as a perturbation; the registered endpoint is the rule. The year-end running Δ, ln(U4 NAV / S3 NAV), has the PASS shape (median ≥ +0.20 with ≥ 4/5 positive) at 9 of the 27 year-ends: 2009, 2017–2022, 2024 and 2025.
  - At end-2025 it was +0.268 with 4/5 positive, and the max DD to that date already equals each cell's whole-run max DD, so the median ΔDD is −0.15 there too. That date reads PASS on all three thresholds.
  - The first half of 2026 then took 0.13 log off k1 and 0.14 off k4 (§3.4).
  - These are many correlated looks at one path, so they are no evidence for a PASS. They show that the registered endpoint sits on the boundary, and that a PASS read there would have been as fragile as this INCONCLUSIVE one.
- **The 2000–08 split** is positive on 5/5 seeds (+0.11 to +0.29). Its dollar decomposition shows a mechanism on four seeds and a coincidence on the fifth (§3.2).

**Power.** The per-pair SD is 0.264, close to the PREREG's 0.29. PREREG's table gives the PASS shape 6 / 43 / 68 / 87 % of the time at a true effect of 0 / +0.2 / +0.3 / +0.4. At the observed mean of +0.17, the run had about a one-in-three chance of the PASS shape. The INCONCLUSIVE is the outcome the PREREG called likely.

**Seed spread.** U4's seed SD is 0.145, against S3's 0.311. The variance ratio of 4.6 is below the 5 % critical value of 6.39 for F(4,4), so this is not evidence that depth reduces path risk. The arms correlate 0.53 across seeds (0.24 on the first run's twin-bearing lists), so pairing now removes some variance.

**Economic scale.** Over 26.48 years, median CAGR is 8.04 % for S3 and 9.25 % for U4. The median paired Δ of +0.125 is +0.47 log-pp a year, and the mean is +0.66. At the median seed, U4 ends with about 1.13× S3's NAV. S3's median (ln 2.049) is below SPY's 2.087; U4's (2.344) is above it.

## 3. Why

### 3.1 Depth reaches the book only by displacing top-3000 names

The record buys from a 20-row shortlist each Friday, cut by score with a seeded tie-break. Only after that cut come the structural-stop gate and cash, which are gates 1 and 2 of `project_path_stability_seeded_noise`.
- **A quarter of U4's slots go to deep names.** In U4, 2,205–2,348 of the 9,065–9,590 rows evaluated on buying Fridays (about 24 %) are band 3001–4000 names.
- **They pass the gate at the same rate.** They fail the structural-stop gate at the same rate as top-3000 names (90.2–90.6 % against 90.1–90.5 %), and are placed at the same rate (6.7–7.4 % against 7.0–7.2 %).
- **So placements switch one for one.** U4 places 650–676 tickets against S3's 664–698, and 22.5–24.9 % of its round trips are deep band.
- **The book is no more invested.** In each regime and period, U4's exposure is equal to S3's or slightly below it (§3.5).
- **The paths come apart.**
  - Only 59.4–63.0 % of S3's round trips appear in U4 at the same seed (Jaccard 0.44–0.47).
  - About a fifth of each arm's buying Fridays have no placement in the other arm (k0: 116 of S3's 479 and 97 of U4's 460; k2: 107 of 490 and 89 of 472).

**Trace 1: CLS, 2023-06-30 (`entries.tsv`).**
- **S3** evaluates 20 rows on every seed. On k0, k1, k3 and k4 it places CLS and HPE, and the other 18 fail the structural-stop gate. On k2 the seeded tie-break put APH on the shortlist instead of CLS, so S3 k2 places HPE only: the same gate-1 draw, inside one arm.
- **U4** evaluates 20 rows on every seed, and two or three of them are deep-band names: ALKT and AUR on all five seeds, and HCKT on k0, k2, k3 and k4. In the 3,796-name top-4000-2023 list they sit at positions 2903, 3170 and 3049; top-3000-2023 has 2,855 names, and CLS is at 2451.
  - All the deep names fail the gate.
  - CLS is off U4's shortlist on every seed, with REAL, and on three seeds one more top-3000 name (JBLU on k0, SNDR on k3, CACI on k4). U4 places HPE only.
- **The cost:** CLS returns +231.0 %, worth 24.2 NAV % to S3 on each of k0, k1, k3 and k4, about 0.22 log a seed. U4 never places CLS.

Names that could not be bought took the slot of the one that could.

### 3.2 The deep band's own trades are positive, and five tickets carry them

| seed | deep band NAV % | its top 5 | the other trips |
|---|---|---|---|
| k0 | +72.5 | +59.2 (OGZPY, GMCR, ANIK, AUTH, HURN) | +13.3 (132 trips) |
| k1 | +24.7 | +41.0 (ANIK, AUTH, HOV, IPHI, BBDC) | −16.3 (123) |
| k2 | +71.8 | +56.4 (OGZPY, GMCR, ANIK, AUTH, HOV) | +15.4 (121) |
| k3 | +60.5 | +56.9 (OGZPY, GMCR, ANIK, AUTH, HOV) | +3.6 (129) |
| k4 | +81.9 | +64.1 (HQCL, OGZPY, GMCR, ANIK, AUTH) | +17.8 (119) |

- **The top five are the same few events on most seeds:**
  - OGZPY 2005-07-28 on k0, k2, k3 and k4: +196.7 %, worth 13.7–14.3 NAV %;
  - GMCR 2006-11-16 on the same four seeds: +139.4 %, 12.1–12.6 NAV %;
  - ANIK 2013-06-24 on 5/5: +82.0 %, 11.8–12.0 NAV %;
  - AUTH 2012-06-04 on 5/5: +87.9 %, 11.0 NAV %.

  83 of the band's 186 distinct events recur on all five seeds. The seeds are one history of the band, sampled five times.
- **Pooled distribution** (pnl %, all seeds together):

  | cohort | n | win % | mean | median | p10 | p25 | p75 | p90 | p95 | p99 | max | ≥ +100 % |
  |---|---|---|---|---|---|---|---|---|---|---|---|---|
  | S3 (band 1–3000) | 2,869 | 39.9 | 4.12 | −3.81 | −13.41 | −9.72 | 7.28 | 24.67 | 45.03 | 116.68 | 525.6 | 41 |
  | U4 band 1–3000 | 2,103 | 39.7 | 4.23 | −3.76 | −13.10 | −9.37 | 7.37 | 24.40 | 42.16 | 103.23 | 525.6 | 27 |
  | U4 band 3001–4000 | 649 | 40.5 | 4.84 | −2.42 | −12.82 | −9.69 | 8.25 | 26.91 | 53.25 | 139.41 | 196.7 | 10 |

- **Perturbation: trim each cohort's top 4 % of trips by NAV %.**
  - The deep band keeps +0.10 / −0.13 / +0.13 / +0.03 / +0.15 NAV % per trip (SE 0.11–0.15).
  - S3 falls to −0.03 to −0.11 on every seed (SE about 0.055), and so does U4's band 1–3000 (−0.06 to −0.11).
  - Per seed, the gap is −0.5 to +1.6 SE, and the seeds share most events. So the band's body is a little better than the top-3000 body in this history, but this is not a measured edge.
- **The tail.** The band's best trip is +196.7 %, against +525.6 % in band 1–3000. At S3's rate of ≥ +200 % events (6 of 854 distinct events), the band's 186 distinct events would hold about 1.3, and none is roughly a one-in-four outcome. This says nothing either way about the band's tail.
- **Cheap names.** The band is cheap (30–37 % of its trips are ≤ $14), yet none of its cheap trips doubled (M3).
- **v12 against v13.**
  - 24–28 of each seed's deep-band trips, worth 10.0–24.9 NAV %, are names that v12 ranked inside its top-3000 that year. Among them are HURN (2005 list) and IPHI (2014 list): v13 added names above them, which pushed them below 3000 (corrected 2026-12-29: v12 and v13 rank on the same true dollar volume, `dev/experiments/baseline-old-vs-new-2026-12-29/READ.md` §2).
  - OGZPY, GMCR, ANIK, AUTH, HOV and HQCL were outside v12's top-3000 too.

**Trace 2: OGZPY and GMCR, the 2000–08 lead.**
- **OGZPY.**
  - Placed on 2004-09-17 on k0, k2, k3 and k4. On k1 it appears only as a `No_structural_stop` skip on 2005-03-11.
  - The ticket rested until it filled on 2005-07-28, and the trade exited on 2006-05-01 on laggard rotation.
- **GMCR.**
  - Placed on 2006-05-19 on the same four seeds. k1 skipped it for `Insufficient_cash`.
  - Filled on 2006-11-16 and exited on 2007-08-13.
- **The 2000–08 dollar split.** Over closed round trips, the trips both arms share earn within $3k of each other on every seed. The rest:

  | seed | U4 deep band | S3-only trips | U4-only trips in band 1–3000 |
  |---|---|---|---|
  | k0 | +$41.8k | +$19.5k | −$2.7k |
  | k1 | −$3.0k | −$13.5k | +$1.5k |
  | k2 | +$23.9k | −$0.8k | −$1.9k |
  | k3 | +$32.9k | −$1.7k | +$13.9k |
  | k4 | +$30.1k | −$3.1k | −$3.8k |
- **So U4's 5/5 2000–08 lead has two sources.** On four seeds it is OGZPY and GMCR. On k1, which has neither, it is S3 k1's own losing trips, which U4's displaced path happened to avoid. The 5/5 is four seeds of mechanism and one of coincidence.

### 3.3 Displacement takes and gives monsters, and that decides the sign

Matching round trips on symbol and entry date splits each seed's NAV % gap into four parts. The Jaccard index counts trips by symbol and entry date across the two arms.

| seed | shared trips (% of S3's) | Jaccard | shared NAV %, S3 / U4 | S3-only (lost) | U4-only, band 1–3000 | U4 deep band | net |
|---|---|---|---|---|---|---|---|
| k0 | 341 (59.6 %) | 0.436 | 161.1 / 160.6 | 231 trips, −122.0 | 73 trips, +2.7 | 137 trips, +72.5 | −47.4 |
| k1 | 341 (61.3 %) | 0.451 | 116.1 / 116.0 | 215, −109.4 | 72, +78.7 | 128, +24.7 | −6.2 |
| k2 | 359 (63.0 %) | 0.474 | 110.0 / 108.6 | 211, −72.5 | 61, +40.2 | 126, +71.8 | +38.1 |
| k3 | 370 (63.0 %) | 0.474 | 121.1 / 123.7 | 217, −62.2 | 60, +28.2 | 134, +60.5 | +29.2 |
| k4 | 347 (59.4 %) | 0.441 | 67.2 / 67.9 | 237, −123.3 | 79, +49.2 | 124, +81.9 | +8.5 |

The spread lives in the one-arm columns, and a handful of tickets carries it:

| ticket (entry) | return | NAV % | S3 seeds | U4 seeds |
|---|---|---|---|---|
| APPS 2020-06-15 | +525.6 % | about 37 | k0, k3 | all five |
| MSTR 2020-10-12 | +303.2 % | 32–33 | k0, k1 | none |
| ADMA 2023-12-19 | +300.0 % | 27–30 | k0, k2, k3, k4 | k1 |
| CLS 2023-07-03 | +231.0 % | 24.2 | k0, k1, k3, k4 | none |
| LGND 2012-12-17 | +232.8 % | 15.5 | k0, k1, k2, k4 | k0 |
| TIBX 2010-07-12 | +112.4 % | about 10 | k0, k4 | none |

Others swing single seeds: SK 2010, LAD 2012, ODSY 2009 and FOSL 2010.

**Trace 3: APPS and MSTR, 2020.**
- **APPS** (decision 2020-06-12): U4 places it on 5/5 seeds. S3 places it on k0 and k3, skips it for cash on k1, and on k2 and k4 places nothing that Friday.
- **MSTR** (decision 2020-09-18):
  - S3 k0 and k1 place it.
  - U4 has no placement that Friday on any seed, so `entries.tsv` cannot show whether MSTR was on its shortlist (D9).
  - U4's MSTR candidacies on 2020-08-21 and 2020-10-09 were `No_structural_stop` skips.
- **On k1 the two cross.** APPS is in U4 and MSTR in S3. The running Δ rises 0.25 in 2020 and falls 0.18 in 2021, and k1 ends at −0.05.

### 3.4 The path in time

Year-end running Δ, ln(U4 NAV / S3 NAV), from `equity_curve.csv`:

| year-end | k0 | k1 | k2 | k3 | k4 | median | positive |
|---|---|---|---|---|---|---|---|
| 2008 | +0.128 | +0.106 | +0.173 | +0.291 | +0.212 | +0.173 | 5 |
| 2009 | +0.203 | +0.165 | +0.248 | +0.360 | +0.269 | +0.248 | 5 |
| 2011 | −0.037 | −0.073 | −0.041 | +0.156 | −0.134 | −0.041 | 1 |
| 2013 | +0.127 | +0.065 | +0.128 | +0.481 | +0.151 | +0.128 | 5 |
| 2019 | +0.295 | −0.073 | +0.323 | +0.586 | +0.238 | +0.295 | 4 |
| 2020 | +0.187 | +0.179 | +0.554 | +0.695 | +0.481 | +0.481 | 5 |
| 2022 | +0.069 | +0.037 | +0.630 | +0.689 | +0.604 | +0.604 | 5 |
| 2023 | −0.018 | −0.059 | +0.621 | +0.540 | +0.438 | +0.438 | 3 |
| 2025 | −0.218 | +0.084 | +0.463 | +0.381 | +0.268 | +0.268 | 4 |
| 2026-06-26 | −0.102 | −0.047 | +0.400 | +0.492 | +0.125 | +0.125 | 3 |

- **The steps follow named tickets.**
  - 2005–07: U4 rises on OGZPY and GMCR.
  - 2010–11: every seed falls, on SK, TIBX, ODSY and FOSL in S3.
  - 2012–13: U4 rises on AUTH, ANIK and HQCL, plus LAD on k1 and k3.
  - 2020: U4 rises on APPS.
  - 2021: k0 and k1 fall on MSTR.
  - 2023–24: k0, k2, k3 and k4 fall on CLS and ADMA in S3.
  - 2026: see Trace 4.
- **The steps are as large as the endpoint.**
  - The yearly step is positive in 52 / 63 / 67 / 56 / 67 % of years.
  - The largest single-year step per seed is k0 2024 −0.188, k1 2020 +0.252, k2 2020 +0.230, k3 2007 +0.225 and k4 2010 −0.352.
  - On four seeds that step is at least half of the endpoint Δ: the endpoint is a few landings, not a slope.

**Trace 4: TH and the first half of 2026.**
- **TH** is a band 3001–4000 name in the 2025 list (decision 2026-03-20, entry 2026-03-23).
  - U4 k0 and k3 hold it at the end, +116 % open and about 13.5 NAV % each. It is worth about 0.13 log of k3's Δ, and A1's round-trip count does not see it.
  - The walk: entry inside the day's range, the final mark equal to the last close, no zero-volume day. Whether the move is real could not be checked against news (Appendix A).
- **2026 H1.**
  - Both arms stop out of the same run of failed breakouts (INOD, SARO, SATL, CLFD, ROAD, ALGM and URBN, about −1 NAV % each in most cells).
  - U4 adds deep-band stop-outs: VUZI, EVCM, PLX, TE and ALMU on k1, and EVCM, PLX, TE and ALMU on k4, partly offset on k4 by GILT (+4.8 NAV %).
  - Realised 2026 P&L: U4 k1 −$193k against S3 k1 −$106k; U4 k4 −$106k against S3 k4 −$56k.
  - The half-year moved Δ by +0.12 (k0), −0.13 (k1), −0.06 (k2), +0.11 (k3) and −0.14 (k4).

### 3.5 Exposure against market condition (RV2)

- **Regime rule:** SPY's weekly close against its 30-week MA and the MA's 4-week slope, applied to the following week (the pack's rule).
- **Exposure:** invested % of NAV, marked daily, from the pack's NAV series.
- **Returns** are cumulative within each regime's days.
- Each cell is the median over seeds; ranges are in brackets where they matter.

| period | regime (days) | SPY | S3 invested | U4 invested | S3 return | U4 return |
|---|---|---|---|---|---|---|
| 2000–08 | UP (1,113) | +8.9 % | 57.5 % (56.0–58.6) | 56.4 % (55.0–59.6) | +47.6 % (28.3–53.6) | +81.6 % (54.3–93.6) |
| | MIXED (374) | +8.7 % | 40.6 % | 37.7 % | −1.0 % | −4.7 % |
| | DOWN (775) | −39.0 % | 14.9 % | 17.5 % | +0.1 % | +1.4 % |
| 2009–16 | UP (1,522) | +93.4 % | 65.1 % | 62.5 % | +142.6 % (71.8–198.4) | +125.5 % (104.8–144.4) |
| | MIXED (231) | +2.4 % | 46.1 % | 48.3 % | +2.6 % | +2.6 % |
| | DOWN (261) | +47.7 % | 36.0 % | 33.7 % | +14.8 % | +14.7 % |
| 2017–26 | UP (1,824) | +170.0 % | 68.4 % | 66.3 % | +120.4 % (88.0–215.0) | +133.2 % (118.5–145.5) |
| | MIXED (280) | −23.6 % | 43.2 % | 36.5 % | −10.3 % | −9.8 % |
| | DOWN (278) | +84.9 % | 22.9 % | 20.3 % | +3.4 % | +3.9 % |
| whole | UP (4,459) | +468.7 % | 64.2 % | 62.3 % | +618.5 % | +848.1 % |
| | MIXED (885) | −15.0 % | 43.6 % | 40.5 % | −4.6 % | −13.7 % |
| | DOWN (1,314) | +66.7 % | 21.1 % | 21.4 % | +21.4 % | +24.4 % |

- **U4 is not more invested.** In UP regimes its exposure is 1–3 pp below S3's in every period. In MIXED regimes it is 3–7 pp below in 2000–08 and 2017–26, and DOWN-regime exposure is within 3 pp.
- **2000–08 is picks.** At equal UP-regime exposure, U4's UP days return +81.6 % against S3's +47.6 %, while SPY made +8.9 %. That gap is OGZPY and GMCR, not exposure.
- **2009–16.** U4 is 2.6 pp less invested in UP days and earns less there: S3's 2009–12 monsters.
- **2017–26.** U4's UP-day median is higher and its range much narrower (118.5–145.5 % against 88.0–215.0 %). APPS is in every U4 seed, while MSTR, CLS and ADMA are in some S3 seeds.
- **Cash through rebounds is the macro gate's, shared by both arms.** It is what the pack's eroded eras show:
  - in 2009–16 DOWN days, SPY made +47.7 % and the arms +14.8 % and +14.7 % at 34–36 % invested;
  - in 2017–26 DOWN days, SPY made +84.9 % and the arms +3.4 % and +3.9 % at 20–23 % invested.

  The lever does not touch the gate.

### 3.6 Drawdown and seed spread

- **No consistent drawdown change.**
  - ΔDD runs from −7.26 to +9.49 pp (median −0.15), and ΔUlcer from −2.32 to +1.86 (median −0.62).
  - Every cell's max DD runs from a 2021 peak to a 2022–23 trough (`equity_curve.csv`). In the seven cells that held APPS or MSTR, the peak falls while that position is held (the pack's concentrated-gain bullet names it for both k0 cells). S3 k2 and k4 held neither: they peak on 2021-06-01 and 2021-11-17 with spread books (AN, ADNT, FCNCA; VICR, ON, FDS).
  - On the two seeds where only U4 held APPS, ΔDD is +9.49 (k4) and −0.15 (k2). The drawdown gap follows the path, not depth.
- **Seed spread** is discussed in §2: the variance ratio is 4.6, below the F critical value.

### 3.7 Measure 7: the v13 rebuild moved the baseline more than depth did

- **S3 against P-100k.** S3 is −0.260 log against P-100k at the median, negative on 4/5 seeds, with median ΔDD +2.92 pp. The first run, on twin-bearing lists, gave −0.259, so the twin repair did not move this.
- **Where it costs.** The rebuild costs in 2000–08 (median −0.130, 5/5 negative) and 2009–16 (−0.125, 4/5), and almost nothing in 2017–26 (−0.016).
- **Path, not new names.**
  - 77.6–80.8 % of S3's placements are also placed by P-100k on the same date.
  - Only 20–25 per seed are names absent from the v12 list in force. Their round trips (18–23 per seed) sum to −4.4 to +4.6 NAV %.
  - Most of the gap is the cascade re-drawing the path.
- **Names moved down a band.** The names v13 added also pushed some v12 top-3000 names into v13's band 3001–4000 (corrected 2026-12-29: not a change of ranking basis), such as HURN in the 2005 list and IPHI in the 2014 list. P-100k traded both: HURN 2006-03-13 at +131.5 % on two seeds, and IPHI 2015-01-06 at +44.1 % on two seeds. U4 takes them back on some seeds.
- **U4 against P-100k.** Descriptively, U4 is −0.033 log against P-100k at the median (range −0.307 to +0.270).
- **Confounded,** as in the first run: bars, corporate actions, warehouse, survivorship fill and list membership all change at once (corrected 2026-12-29: the ranking basis is the same).

### 3.8 In one line

Depth from 3000 to 4000 names does not add shots. Two things block it:
- the shortlist is cut before the structural-stop gate;
- the book is cash-bound.

So a quarter of the slots go to deep names, bought at the same 7 % rate as the top-3000 names they push out. Depth changes which monsters each seed lands:
- **the band's own trips:** about +25 to +82 NAV % gross per seed, most of it from OGZPY, GMCR, ANIK and AUTH;
- **the re-drawn path:** it wins or loses a few 24–37 NAV % tickets (APPS, MSTR, CLS, ADMA).

At K=5 on one history, the second outweighs the first.

## 4. How it fits what we know

- **`project_cell_e_2020_stall_regime` ("broad universe is THE lever"): refined, not contradicted.**
  - Its gains came from sp500 to top-3000 and from top-1000 to top-3000. The second, on the Cell E config over 2020–24, raised return 3.7× and Calmar 4×.
  - From 3000 to 4000 names, on the record config at $100k, the marginal band adds nothing measurable (−0.15 to +0.50 log at 95 %).
  - The mechanism says why breadth shows no measurable gain at this margin. Once the 20-row shortlist fills, as it does on buying Fridays (19.7–19.8 rows), more names reshuffle it rather than add to it.
- **`project_edge_is_the_fat_tail`: confirmed from a new angle.** The sign of Δ is decided by where 4–6 monsters land per seed, and the largest single-year step is about as large as the endpoint.
- **`project_path_stability_seeded_noise`, `project_record_kseed_band`, `project_26y_path_noise_floor`: confirmed.**
  - Gate 1 (the top-20 tie cut) and gate 2 (cash) re-draw the tails, and depth acts through gate 1.
  - S3's seed SD is 0.311 (first run 0.284; the vsb-1 record band 0.20). Only k3 is outside the 0.45 floor.
- **`project_axis_observatory_gate_funnel`: consistent.**
  - "Endpoint verdicts reduce to which monster landed." The D(t) read in §3.4 is the observatory's: the yearly sign is 52–67 %, and the largest step is at least half the endpoint on 4/5 seeds.
  - The funnel found most of the top 20 failing the structural-stop gate (94 % in the empty-book state). Here 90.1–90.6 % of rows fail it on buying Fridays, in both bands.
- **`project_trait_y_low_price`: not extended below rank 3000.**
  - Depth raises the ≤ $14 share from 11.7 % to 18.6 %, close to the 17 % of breakouts trait Y counted. But cheap doublers do not rise (median 3 to 2), every cheap doubler is a top-3000 name, and the deep band's 224 cheap round trips (66 distinct events) produced none.
  - This is not a contradiction: trait Y's population was top-3000 members, and its monster measure (2× within 52 weeks) is not a realised round trip.
  - Its binding arithmetic does transfer: a re-ordered shortlist reaches the book only through the ~7 % of rows that pass the gate.
- **`project_nav_scale_participation`: consistent.** There, the live-size floor added about 6 non-doubler names a seed, and the structural-stop gate took back 238 of 249 sub-$1M-ADV candidates. Depth works the same way: deep names reach the shortlist, and the gate drops 90 % of them, the rate it drops top-3000 names at.
- **`project_universe_depth_audit`: partly confirmed.**
  - It sampled a 2.4 % hard-defect rate in band 3001–4000. This read found one splice (MDS) and one ticker reuse (SWAY) among 186 distinct deep events, about 1 %, and none in the top-5 walk.
  - Its count of names at or above $1M ADV, 3.3k–4.2k a year, bears on §5 item 4.
- **`project_pit_survivorship_inflation`: consistent in direction.** M7's −0.26 is what filling in fallen names should do, but it is confounded (§3.7).
- **The first run (#3721, INVALID): its shapes are reproduced on clean lists.** U4 − S3 goes from median +0.045 to +0.125, with 3/5 positive both times. S3 − P-100k goes from −0.259 to −0.260. The twin legs did not drive the first run's shapes.
- **Ledger.** `_ledger/2026-11-25-universe-depth.sexp` carries Inconclusive for the INVALID first run. This rerun is the first valid read, and has its own entry, `_ledger/2026-11-29-universe-depth-rerun.sexp`, in this PR.

## 5. What it implies next (options; the choice is the user's)

1. **Stop here (the PREREG's branch).** Record INCONCLUSIVE and keep the backtest universe at top-3000. Nothing in the why points at a cheap fix: depth only reshuffles a full shortlist.
2. **More seeds, under a new pre-registration.**
   - At a per-pair SD of 0.26, K=15 gives an SE of about 0.07. That is enough to tell +0.2 from 0 at about 3 SE.
   - It costs 20 more cells: 10 cloud sessions of about 7–9 h.
   - It still reads one market history.
   - Worth it only if the 3000-to-4000 margin feeds a decision (item 4).
3. **Gate before the cut.**
   - The why says depth would add shots only if the structural-stop gate ran before the top-20 cut.
   - That is the funnel's "gate-before-cap" idea, PARKED in #3631 because its residue was the empty-book state.
   - This read adds an argument for it (deep names that fail the gate still take slots, as with CLS in 2023), not a measurement.
   - Revive it only with a book argument.
4. **The backtest–live mismatch: worth a decision, no run needed.**
   - The weekly screen admits every US stock at or above $5 and an ADV floor: $1M on the record profile, $100k on live-size. By the depth audit's count, $1M ADV admits roughly 3,300–4,200 names a year, so the live screen is closer to U4's depth than to S3's. The record backtests top-3000.
   - This read says the 3000-to-4000 margin is not measurably different at K=5, so the mismatch is unlikely to matter much. It has not been shown to be zero.
   - The user may want the backtest and the screen to share one depth rule.
5. **Fix the defects below** (independent of the above): the pack's $100k scaling (D1), quarantining MDS (D2), SWAY's ticker reuse (D3), the stop-tie convention (D4), the audit's fill-vs-trigger basis (D5) and the local OGZPY split table (D7).

## 6. Defects found

**D1. The review pack scales SPY to $1M whatever the start NAV (pack defect).**
- **Specimen:** both packs.
  - The Overview chart is titled "Equity vs SPY (log scale, both start at $1M)", but NAV starts at $100k.
  - The Eras ratio chart ends at 0.17 (S3 k0) and 0.16 (U4 k0), against the bullets' 1.74× and 1.57×.
  - The Seeds chart is affected the same way.
- **Code:** in `dev/lib/review_pack/index.html`, `spyOnNavDates` (line 628) returns `1e6 * (last ?? base) / base`. It is used at lines 1010, 1033, 1444 and 1488.
- **Fix:** scale by `nav[0][1]`, and pin it with a $100k-start fixture in `trading/devtools/checks/review_pack_test.sh`.
- **Related:** signals sized at ≥ 10 % of start NAV fire on about 1 % of late NAV in a run that grows 8–14×.

**D2. MDS is a vendor splice in the deep band.**
- **Specimen:** MDS 2005-01-18 → 2005-01-25, in all five U4 seeds: −47.9 %, −3.4 NAV % each, and the worst trade in every U4 audit.
- **The bars:** on 2005-01-25 the bar is flat (open = high = low = close) at about half the prior close, on near-zero volume. Eleven zero-volume flat bars follow, then thin trading to 2017. The run's stop exit filled on the splice bar.
- **Effect:** MDS is not a top-5 contributor, so A2 does not bind. It understates U4 by about 0.035 log per seed.
- **Next:** check it in the warehouse vintage, since the local store is later, and quarantine it as DNGFF, HLAN, MDFI and SYNI were.

**D3. SWAY is a ticker reuse, exited stale.**
- **Specimen:** U4 k3 only: +32.47 %, +2.34 NAV %. `stale_held_symbols (NLC SWAY)`, and V16 is 2 in that cell.
- **What happened:** the stale force exit is on 2017-09-04, a holiday step. The local series lacks 2017-08-31 and 2017-09-01, then continues to 2020 at a much lower level.
- **Effect:** it overstates U4 k3 by up to about 0.02 log.

**D4. The stop-tie convention differs between the simulator and the pack.**
- **Specimens:** JBLU 2010-06-23 (U4 k0, k2, k4) and CAL 2015-01-21 (S3 k2).
- **The mismatch:** on those days the low equals the stop to the cent.
  - The simulator does not trigger, because it triggers only below the stop.
  - The pack's breach search does trigger, so it reports a breach 2 and 7 sessions before the exit.
- **Which is right:** a resting sell stop normally triggers on a print at its price, so the simulator's convention is the optimistic one.
- **Cost:** both later exits came at about the same level, so it is about nil here.
- **Needed:** a one-line decision on `<` against `<=`.

**D5. The trade-audit report marks split-in-hold trades unfaithful.**
- **Specimen:** in U4 k2's report, all 16 ✗ rows have a split, reverse split or spin-off inside the hold, per the run's `splits.csv`: WTRG 2003, TRMB 2003, ENB 2004, AVD 2005, OGZPY 2005, GD 2006, GMCR 2006, PFBC 2007, AAON 2007, TGI 2011, DUK 2012, FLO 2013, AAON 2013, OKE 2013, GPN 2014 and NEOG 2017.
- **The error:** their `fill_vs_trig` is about 1/factor − 1: −60 % for OGZPY's 2.5, −66 % for GMCR's 3:1, +200 % for DUK's 1:3. So the report's "97.1 % faithful" undercounts.
- **Class:** it is likely the same split-basis mix as V12 / `stop_fill_distance` (`project_path_stability_seeded_noise`).
- **Related pack flags:** fills outside the day's range for OKE 2013-09-18 and CBSH 2005-07-13, in both arms.
- **Checked:** the OGZPY and GMCR fills were walked and are inside their day's raw range.

**D6. U4's extra step is a holiday row (the first run's D5, now located).**
- **Specimen:** U4's equity curves have a 2019-01-01 row, and S3's do not. USAS, a name only in U4's union, supplies a zero-volume bar on New Year's Day.
- **Effect:** no trade falls on it, and NAV moves by interest only (+$42 on k0).
- **Class:** stale-fill risk (`project_saturday_stale_fill_defect`), harmless here.

**D7. The local store's OGZPY split table disagrees with the run's.**
- **The run:** `splits.csv` has a factor of 2.5 on 2006-04-18, which matches the −60 % close-to-close move.
- **The local store:** it lists 2 on 2006-04-19 and 2 on 2011-04-26.
- **Effect:** the run is self-consistent. Flag for the data agent, because any later re-fetch inherits the store's table.

**D8. NLC is a stale force exit (+18.31 %) in all ten cells.** It is shared by both arms and cancels in the pair. It was also in the first run's S3, U4 and P-100k.

**D9. A kit limitation, kept from the first run (its D7).** `entries.tsv` has rows only for Fridays with a placement. So this read cannot see:
- what U4 evaluated on 2020-09-18 (MSTR);
- what S3 k2 and k4 evaluated on 2020-06-12 (APPS).

**D10. Cosmetic.** The pack header reads "pack unknown · snapshot none (--no-container)", and one card's text overflows its box.

Also seen, not defects:
- **Thin deep-band names:** KSL 2007 had 9 zero-volume days in its hold, RML 2010 had 3, and FANUY 2015 had 2.
- **Fills far from the close:** CPRX 2019's entry was 0.79 of the close, and VHC 2011's 1.26, both inside their day's range.

## Appendix A. Not verified, and why

- **Bar vintage.** The A2 walk, the MDS, SWAY, TH and CAL checks and the OGZPY split comparison used the local bar store, `data/` in the main checkout. Its vintage is later than `data-20261123` (TH's file runs to 2026-11-27). The warehouse the run read (`v13pit-12710`) was not available here.
- **TH's 2026 move** (+116 % open from March to June 2026) could not be checked against news.
- **MDS:** the company behind the series was not identified, and it is unknown whether the warehouse carries the same splice.
- **Ulcer:** the CSV Ulcer recipe does not reproduce `actual.sexp`'s whole-run Ulcer, so period Ulcers compare only within the M2 table.
- **Dollar decomposition:** realised, unrealised, interest and dividends leave a remainder of −$5.9k to −$12.4k per seed in the final-NAV gap (commissions and other costs, not split out).
- **Unrealised gains:** per-position figures (such as TH's) are approximate; whole-cell totals are from `actual.sexp`.
- **Statistics:** the perturbation statistics (SD, SE, t-interval, leave-one-out medians, F ratio, correlation, power at the observed mean) were computed by hand from the ln values in §1.5.
- **Year-end PASS shape:** checked on Δ and sign count at every year-end, but on ΔDD only at end-2025.

## Appendix B. Sources for every quoted number

All paths are relative to this directory unless noted. K is 0–4. "Private" means the same path in `dayfine/trading-results`.

| figures | file |
|---|---|
| Final NAV, ln(final/initial), `universe_size`, `n_steps`, `stale_held_symbols`, round trips, win rate, CAGR, PF, Sharpe, realised P&L, interest, dividends | `results/kK/udr-<arm>-kK-s0-summary.sexp` |
| Max DD, Ulcer, unrealised P&L | `results/kK/udr-<arm>-kK-s0-actual.sexp` |
| Tripwire line, `HEAD=`/image, `BUILD_DONE`, `LIST CHECKS`, ABSENT, `RESULT`, `PAIR … V6 exit`, `LIVE` | `results/kK/chain-kK.log` |
| V6/V7/V13/V16/V18/V23 counts, audit join | `results/kK/udr-<arm>-kK-s0.validator.log` |
| V6 agreement | `results/kK/udr-U4-kK-s0.v6diff-S3.log` |
| Macro path identity | md5 of `results/kK/udr-<arm>-kK-s0-macro_trend.sexp` |
| `initial_cash`, `require_structural_stop`, `entry_ticket_macro_suspend` absent | `results/kK/udr-<arm>-kK-s0-params.sexp` |
| Band and list year per round trip; liveness; off-list check | `results/kK/udr-<arm>-kK-s0-depth.tsv` |
| Placed and skipped counts, skip reasons, shortlist composition by band, buying Fridays, the 2023-06-30 shortlists, OGZPY/GMCR/APPS/MSTR/ADMA/CLS decision rows | `results/kK/udr-<arm>-kK-s0-entries.tsv`; band from `trading/test_data/backtest_scenarios/pit-v13/composition/top-{3000,4000}-YYYY.sexp` |
| `No_structural_stop` per year and period, Fridays | `results/kK/udr-<arm>-kK-s0-nss.tsv` |
| Per-trade return, NAV %, doublers, ≤ $14 share, band NAV %, overlap decomposition, one-arm tickets, distributions, trims, 2000–08 and 2026 dollar splits | private `trades.csv` joined to `depth.tsv` on `position_id`; NAV at entry from private `equity_curve.csv`; raw entry from private `splits.csv` |
| Per-period ln, DD and Ulcer; year-end running Δ; 2026 H1 moves; DD to end-2025; the 2019-01-01 row | private `udr-<arm>-kK-s0-equity_curve.csv` |
| Open positions (TH, BATRA) and final marks | private `open_positions.csv`, `final_prices.csv` |
| Audit ✗ rows (D5), MDS worst trade | private `udr-U4-k2-s0-trade_audit_report.md` |
| Exposure by regime and period, pack bullets, D1, D4 lags | `.sweep-output/universe-depth-rerun/review-{S3,U4}/site/data/kK_{nav,trades}.json`, `spy.json`, `spy_warmup.json`; renders under `render/`; code `dev/lib/review_pack/index.html` |
| P-100k ln, DD, Ulcer, placements | `../nav-scale-participation-2026-11-23/results/kK/ns-P-100k-kK-s0-{summary.sexp,actual.sexp,entries.tsv}`; per-period ln from the private `ns-P-100k-kK-s0-equity_curve.csv` |
| Names absent from the v12 list in force; v12 membership of deep-band names | `trading/test_data/backtest_scenarios/pit-v12/composition/top-3000-YYYY.sexp` (list in force = latest 05-31 rebalance on or before the decision date) |
| ADV-scaling movers (GMCR) | `../adv-scaling-extent-2026-11-27/results/{repeat-movers,mixed-files,top-movers}.tsv` |
| Weekly screen floors | `dev/weekly-picks/weekly.sh`, `dev/weekly-picks/live-size-overrides.sexp` |
| Power table, per-pair SD 0.29 | `PREREG.md` |
| t-interval, SE, leave-one-out medians, F ratio, correlation, per-year scaling (26.48 years) | computed in this read from the ln values in §1.5 |
| Bar walk (A2), MDS, SWAY, TH, CAL, OGZPY local splits | local bar store (`data/` in the main checkout; later vintage, not committed); used to clear or flag, never for the verdict |
