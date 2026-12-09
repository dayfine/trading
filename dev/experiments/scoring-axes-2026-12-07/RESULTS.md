# Scoring axes (E1: RC, RG, RL13; E2: T4, T2; E0: score parts), K=5: result

**Sources.**
- **Pre-registration:** `PREREG.md` (6a2048f4a, #3788), unchanged since it was committed.
- **Addendum:** `../scoring-axes-akr-rerun-2026-12-07/PREREG.md` (c849d16f5, #3792), which reruns the three cells hit by
  the AKR dividend (#3790; fix #3791).
- **Run kits:** `README.md` in each directory.
- **Private files:** the long per-cell tables and every price-bearing file are in the private results repo at the same
  path.
  - Wave commits: k0 c988d4d, k1 0590288, k2 550ef7b, k3 fc95d52, k4 e44669b.
  - AKR rerun commits: k3 a0f62f9, k4 929a4de.
  - Review packs: `review-pack/<ARM>/site/` at 5dcac58..24b51eb (S3, RC, RG, RL13 from the wave; T2 and T4 mix the
    reruns with the wave's other seeds).
- **Universe:** the pit-v13 top-3000 yearly schedule with BASFY deleted from every list. It is broad; no cell uses sp500.
- **Authorship:** draft by `results-analyst`; numbers spot-checked by the dispatcher; reviewed by `qc-results`.

**Result: HARM for RC, RL13, T4 and T2. INCONCLUSIVE for RG. E0 finds no single part that carries the tier effect.**
- T2 is read on four valid seeds, because its k3 cell fails V6 (§1.1).
- T2 k3/k4 and T4 k4 are the AKR reruns. They are valid (§1.1).

| arm | lever | Δ = ln(NAV_arm / NAV_S3), k0..k4 | median Δ | negative | median ΔDD | median Δ_BW | SD of ln (S3 0.286) | row |
|---|---|---|---|---|---|---|---|---|
| RC | `w_positive_rs_flat` 20 | −0.615, −0.466, −0.344, +0.013, −0.033 | **−0.344** | 4/5 | +2.04 pp | −0.118 | 0.163 | **HARM** |
| RG | RC + `enable_rs_positive_declining` | −0.247, +0.013, −0.297, −0.212, +0.006 | **−0.212** | 3/5 | +5.37 pp | −0.094 | 0.320 | **INCONCLUSIVE** |
| RL13 | `rs_trend_lookback` 13 | −0.651, −0.607, −0.235, −0.445, −0.013 | **−0.445** | 5/5 | −1.22 pp | +0.060 | 0.260 | **HARM** |
| T4 | `score_tier_edges` (85 95 105) | −0.229, −0.583, −0.230, +0.202, −0.431 | **−0.230** | 4/5 | −5.67 pp | −0.101 | 0.318 | **HARM** |
| T2 | `score_tier_edges` (95) | −0.225, −0.285, −0.075, *+0.294 (dropped by V6)*, −0.498 | **−0.255** | 4/4 | −7.36 pp | −0.138 | 0.299 (five) / 0.329 (four) | **HARM** |

- **Size of the loss** (median, and range across seeds):
  - Final NAV against S3: RC 0.71× (0.54–1.01), RG 0.81× (0.74–1.01), RL13 0.64× (0.52–0.99), T4 0.79× (0.56–1.22),
    T2 0.78× (0.61–0.93).
  - CAGR given up: RC 1.40 pp, RG 0.86, RL13 1.79, T4 0.95, T2 1.05. S3's CAGR is 7.4–10.5 %.
- **Why, in one line per family** (§4).
  - **Shared cause:** the top-20 cut binds on 1,097 of 1,335 Fridays. In S3 it falls inside a score tie on 79.9 % of
    those Fridays, and fewer than one name is funded per Friday. Changing the ordering therefore redraws which few tail
    tickets get bought.
  - **RC:** moving flat RS up to rising's 20 points lets flat names in. They never doubled: 268 pooled added trips, and
    the only "doubler" is a phantom split. The cost is CLS 2023 on all four seeds where S3 held it, among other trades.
  - **RG:** is RC plus the gate. The gate wins back a median +0.047, but CLS is still lost on four seeds. Without that
    one event RG is near zero.
  - **RL13:** the 13-week lookback turns about 7 pp more of the placed longs into crossovers, and those win less often.
    The loss in the ordinary trades is negative on 5/5 seeds at every cutoff. It is partly offset by gained tail trades
    (SWIR on 5/5 seeds, APPS on 3).
  - **T4 and T2:** coarse tiers push the cut into a tie on 94–96 % of Fridays. Below the top tier, names are then drawn
    by hash instead of by score, and the ordered tail is lost: MMYT on 4/5 seeds, CLS, MSTR and APPS, plus the 2009–16
    winners for T2.
  - **T2's lower max drawdown** is the mirror image of its lower return. It is entirely the 2021–23 give-back of the
    MSTR/APPS positions it never bought. Its 2000–08 drawdown is deeper on every valid seed, and its exposure on
    SPY-DOWN days equals S3's.
- **Consequence, per the PREREG.**
  - The values RC (`w_positive_rs_flat` 20), RL13 (lookback 13), T4 (85 95 105) and T2 (95) close, do-not-revive.
    Their knobs stay at default off.
  - RG keeps its axis, default off.
  - The §4.8 preset is not licensed, because no part came back NO-HARM or better.
  - No default changes.

## 1. The rules, applied as written

### 1.1 Validity

**Builds and tripwires.**
- **Wave build:** SC_SHA 328be0825 on image `sha256:11be20ea9dd4` (every seed's `IMAGE_PIN`, `results/kK/chain-kK.log`).
- **AKR reruns:**
  - SC_SHA 623c6c592, which is main with the dividend cap (#3791), on image `sha256:d9c0b25faf65`.
  - The source guard accepted two `trading/` refactors through `SRC_ALLOW`: 0376f3916 (#3794) and a53fd4c56 (#3795).
    See the AKR `results/k3/chain-k3.log`.
  - **The user's word for `SRC_ALLOW`** (addendum "What changes" 3): on 2026-12-07 the user chose to split the
    `Entry_stop_check.check_fn` alias out of #3791 into its own refactor PR, an option whose text stated that the rerun
    kit would then need `SRC_ALLOW` for the refactor commit; the user then chose the make-room refactor (#3795) for the
    same PR. The decision is recorded in `dev/notes/next-session-priorities-2026-12-07.md` (deferred decision 1(b),
    whose text says the rerun kit then needs `SRC_ALLOW`) and `next-session-priorities-2026-12-08.md` ("12-07
    decisions (user)"). Between the two builds, the only `trading/` commits are #3794, #3795 and #3791. Both refactors
    are behaviour-free, and the tripwires below match on the rerun build, so they are no-ops on the control.
- **Every tripwire matched** (`TRIPWIRE MATCH` lines):

  | seed | tripwire cell | md5 |
  |---|---|---|
  | k0 | E0 | `30f9cf001f254d18cf46be787e8d882e` |
  | k1 | S3u | `9b029a8b…` |
  | k2 | S3u | `85726141…` |
  | k3 | S3 | `0711f5e3…` |
  | k4 | S3 | `14295077…` |
  | k3, k4 reruns | S3 | the same md5s |

  On k3/k4, the rerun S3 is byte-identical to the wave's S3.
- **Integrity:** all 30 verdict cells' private `trades.csv` match their public `trades.md5.txt`.
- **The new BASFY-free S3 references** (PREREG: "its md5 is recorded"):
  - **k0:** `30f9cf00…`, byte-identical to udr-S3-k0. The PREREG expected a difference; see §7 D10.
  - **k1:** `1545cb46e88e1dc4e46e233147918338`. It differs from udr-S3-k1 only in the `position_id` column: 0 of 557
    lines differ on the other columns.
  - **k2:** `5d5f77ad5e60608f471093e310447a3b`. This is a real path change: total return 660.04 % against udr's
    614.74 % (+0.06 log).
- **E0 parts gate:** PASS. All 406,256 top-N-view rows carry parts that sum to the score, for Fridays
  2000-01-07..2026-06-12 (`sa-E0-k0-s0.parts.log`).

**AKR reruns (addendum): valid. The cause of the FAIL is traced.** All three AKRCHECKs FAIL, and only on criterion 2
(`../scoring-axes-akr-rerun-2026-12-07/results/kK/sa-<arm>-kK-s0.akrcheck.log` and the `AKRCHECK` lines).
- **Criterion 1 passed in all three.** Before the cut the runs agree on 77 / 84 / 79 entries, 66 / 73 / 70 closed trips
  and 1,431 equity rows.
- **What criterion 2 reads.** It reads `trades.csv`'s trailing `dividends_received` column.
  - `trading/trading/backtest/lib/trades_stream.ml` (`_dividend_cell`) fills that column from `Trade_dividends.received`
    (`trade_dividends.ml`).
  - That function sums the raw `unadjusted_amount` with no plausibility cap.
  - The dividend cap (#3791) changed only the crediting path, so the column still shows 8,420,256.00 / 6,858,127.06 /
    7,455,038.12. These are byte-for-byte the originals' figures.
- **The NAV never received the phantom.**
  - `DividendIncomeTotal` (`summary.sexp`, line 78) is 57,248.29 / 36,154.43 / 38,541.50 in the reruns, against
    10,439,049.77 / 8,441,337.96 / 9,294,249.93 in the originals.
  - The equity curves move +$1,280 / +$994 / +$347 on 2005-06-28, against about +$8.42M / +$6.86M / +$7.46M in the
    originals.
- **The AKR round trip itself is identical** in rerun and original (same P&L), which is what a column that ignores the
  cap predicts.
- **No other wave cell was hit.** The addendum's claim that no other wave cell held a symbol across a row the cap
  skips rests on a read-only scan. That scan was not committed. The committed corroboration is that the 30 untouched
  cells credit $40,898.58–$74,467.30 of dividends each (`DividendIncomeTotal` in their `summary.sexp`). The three
  reruns' $36k–$57k sit at or just below that range, while the corrupted originals credited $8.4–10.4M.
- **Ruling.** The FAIL is a defect in the check's input column (issue #3799). It is not a defect in the cells, so the
  three cells are valid measurements.
- **The ruling carries weight.** Ruled invalid, T4 would read INCONCLUSIVE (median −0.230, 3/4 negative) and T2 INVALID.

**V6** (checked on every pair, `*.v6diff-S3.log`).
- All 25 wave pairs agree, and so do the T4-k4 and T2-k4 reruns.
- **The T2-k3 rerun DIFFERs** (`exit=1`): "V6 ELME 2020-02-11 (twin positions: ELME/ELMES) -- only in: arm".
  - The rerun bought both tickers of one company on 2020-02-11: score 50, the same quantity, both exited 2020-02-24 by
    laggard rotation.
  - Together they come to w ≈ −0.005, so the effect on the measure is immaterial. The rule is mechanical: "A V6-failing
    pair drops that seed from that arm's read".
  - The original T2-k3 agreed because its path diverged at 2005-06-28.
- **T2 therefore has four valid seeds.** The fixed seed-count reading applies: HARM needs 4/4 negative, and NO-HARM
  allows at most 2/4.
- Keeping k3 would not change T2's row: HARM, median −0.225, 4/5 negative.

### 1.2 Liveness: every arm is LIVE on every valid seed

| arm | `LIVE`: placed longs differing from S3, k0..k4 (≥ 30) | arm-specific proxy |
|---|---|---|
| RC | 237, 262, 250, 240, 219 | — |
| RG | 170, 135, 193, 154, 175 | `RGGATE` fired on 5/5: on 14/29, 14/29, 5/11, 82/200 and 5/11 Fridays before the first differing long |
| RL13 | 611, 628, 618, 617, 675 | `RLLABEL`: 76/367, 80/355, 77/367, 93/389, 84/356 shared longs relabelled |
| T4 | 395, 431, 421, 396, 414 | — |
| T2 | 721, 754, 774, [743], 764 | — |

Sources: `chain-kK.log` in both directories. The pooled RC − RG `long_breakout_admitted` is 44,236 / 44,337 / 44,199 /
44,176 / 44,261 rows: the gate removes about 40 admitted names per non-Bearish Friday.

### 1.3 Paired Δ, ΔDD, Δ_BW and the decision rows

- **Δ_k.** Each Δ_k is the difference of the two cells' `log_nav_ratio` on the chain `RESULT` lines. Recomputed from
  `summary.sexp` final NAVs, they agree to ±0.0001.
- **ΔDD_k** (pp, arm max DD − S3 max DD):

  | arm | k0..k4 | median |
  |---|---|---|
  | RC | −4.53, +2.77, −1.95, +7.41, +2.04 | +2.04 |
  | RG | +4.63, +5.48, −3.72, +8.41, +5.37 | +5.37 |
  | RL13 | −11.07, −6.27, −1.22, +2.26, +4.21 | −1.22 |
  | T4 | −8.79, −8.01, −5.67, +2.47, +1.46 | −5.67 |
  | T2 | −15.86, −10.25, −4.46, [+4.87], −1.25 | −7.36 (valid seeds) |

  S3's max DD is 43.01 / 38.15 / 32.11 / 29.56 / 26.13.
- **BW**: W1 = 2000-01-01→2003-06-30, W2 = 2007-10-01→2009-12-31, W3 = 2022-01-01→2023-12-31.

  | arm | Δ_BW k0..k4 | median | Δ_rest median | BW less W1 / W2 / W3 |
  |---|---|---|---|---|
  | RC | −0.152, −0.118, −0.011, −0.072, −0.120 | −0.118 (5/5 neg) | −0.333 | −0.107 / −0.118 / −0.013 |
  | RG | −0.097, −0.070, −0.012, −0.094, −0.125 | −0.094 (5/5 neg) | −0.118 | −0.101 / −0.105 / +0.019 |
  | RL13 | +0.047, +0.111, +0.111, +0.040, +0.060 | +0.060 (0/5 neg) | −0.485 | −0.014 / +0.095 / +0.087 |
  | T4 | −0.140, +0.021, −0.009, −0.101, −0.159 | −0.101 (4/5 neg) | −0.221 | −0.140 / −0.054 / +0.002 |
  | T2 | −0.180, −0.147, −0.128, [−0.485], −0.065 | −0.138 (4/4 neg) | −0.092 | −0.107 / −0.084 / −0.045 |

  W3 carries the BW loss for RC, RG and T4. It is the 2023 rebound picks; 2022 is about 0. W1 carries RL13's gain: W1 is
  +0.098, 0/5 negative.
- **The rows, checked in the PREREG's order.**
  - No arm is DEAD or INVALID.
  - No arm reaches PASS's return clauses.
  - **HARM** (median ≤ −0.20 and ≥ 4/5 negative, 4/4 on four seeds): RC −0.344, 4/5; RL13 −0.445, 5/5; T4 −0.230, 4/5;
    T2 −0.255, 4/4.
  - **RG** has median −0.212 but only 3/5 seeds negative (k1 +0.013, k4 +0.006), so it is not HARM. It fails NO-HARM on
    the median (< −0.10) and on ΔDD (+5.37 > +3). That leaves **INCONCLUSIVE**.

### 1.4 Tie-structure clause (RC, RG, T4, T2)

The cap is 1.5 × S3's SD (0.286) = 0.430.
- No arm exceeds it: RC 0.163, RG 0.320, T4 0.318, T2 0.299 over the five seeds as the addendum defines them (0.329 over
  the four valid seeds).
- RL13 adds no ties; its SD is 0.260.
- The clause caps nothing. It never touches HARM in any case.

### 1.5 Floor clause and trace test

**Definitions.**
- **w** is realised P&L ÷ the arm's NAV at entry. Open positions are valued at the final mark.
- **Net_k** is Σw(A) − Σw(D), where A is the arm's added trips and D the displaced ones, keyed by (symbol, decision
  date) against S3.
- **Shared trips** are those both cells took. Their Σw differs only through sizing.

| arm | Net_k, k0..k4 | shared SX − SS, k0..k4 |
|---|---|---|
| RC | −0.898, −0.910, −0.247, −0.130, −0.173 | +0.100, +0.340, −0.168, +0.089, +0.091 |
| RG | −0.337, −0.383, −0.164, −0.257, −0.008 | +0.038, +0.339, −0.209, −0.009, +0.004 |
| RL13 | −0.654, −0.549, −0.155, −0.151, +0.211 | −0.082, −0.120, +0.028, −0.353, −0.035 |
| T4 | −0.418, −0.793, −0.279, +0.198, −0.502 | −0.021, +0.223, −0.014, −0.048, +0.007 |
| T2 | −0.529, −0.628, −0.076, [+0.323], −0.493 | +0.020, +0.354, −0.051, [−0.003], −0.047 |

- **Seeds inside the 0.45-log floor:** RC k2, k3 and k4; all five RG seeds; RL13 k2, k3 (−0.445) and k4; T4 k0, k2, k3
  and k4; T2 k0, k1 and k2.
- **Untraced seeds inside the floor are reported as no effect** (description only): RC k3 (Δ +0.013, Net −0.130); RG k1
  (+0.013, Net −0.383) and RG k4 (+0.006, Net −0.008); RL13 k3 in the mirror sense (Net −0.151 > 0.5Δ = −0.222; the
  shared trips carry −0.353); RL13 k4 (−0.013, Net +0.211).
- Every other negative seed is accounted for by the arm's own trades, with Net ≤ 0.5Δ.
- **The clause moves no count.** HARM reads the raw Δ.
- **The trace test is a clause of PASS only, and is not reached.** For the record: T4 k3 is traced (Net +0.198 ≥
  0.5 × +0.202); T2 k3 is traced but dropped (+0.323 ≥ +0.147); RC k3, RG k1 and RG k4 are untraced.

### 1.6 Bar walk: the five largest-|w| names of A and of D, pooled over seeds

34 symbol/decision pairs across 25 names, walked against the bars (local store `data/<X>/<Y>/<SYM>/`; specimens in §7).

| arm | A's five (decision date) | finding | D's five | finding |
|---|---|---|---|---|
| RC | CORE (2014-05-16, 2014-05-09), FOSL (2010-08-13), DPM (2004-03-12), NAVBQ (2011-01-14), GPN (2002-04-19, 2014-08-29) | **CORE: confirmed defect** on k2 (#3109 phantom ×2; reports +205.6 %, true about +53 %). **DPM:** #3109 rescale on k3 (×1.105, no raw gap), plus a suspect crash two days later. FOSL, NAVBQ: exit at an open near the day's high (seen before). GPN 2014: entry shown on the post-split basis (E/C 0.49); return matches the adjusted close | APPS, NFLX, CLS, LAD, LGND | clean |
| RG | CORE, SK (2010-05-28), ARCH (2005-02-11), NAVBQ, GPN (2014-08-29) | **CORE: confirmed defect** (k2). SK: 8 zero-volume days of 180, suspect and unconfirmed, as in score-floor-2 | NFLX, CLS, LGND, FOSL, GPN | clean |
| RL13 | MDSO (2012-05-25), APPS (2020-06-12), SWIR (2003-06-27, 2014-08-29), ONDS (2025-08-15), CLS | clean (MDSO on the post-split basis, E/C 0.51, return matches the adjusted close) | MSTR (2005-08-19, 2020-09-18), ADMA (2023-08-18), NFLX, LAD, LGND | clean |
| T4 | FTAI (2023-05-12), LAD (2012-08-17), APKT (2010-07-09), ATI (2024-03-15, 2025-11-14), SCTL (2019-09-13) | **SCTL: confirmed defect** on k4. The 2019-11-22 spin-off (factor 1.115) is not credited (#3215 class); the trade reads +61.9 % against +78.3 % adjusted | APPS, MSTR, NFLX, CLS, MMYT | clean |
| T2 | FTAI, CBAY (2023-07-14), TWST (2020-09-18), IREN (2025-07-11), LAD | CBAY: exit on delisting at the acquisition (#2672 guard), explainable; the rest clean | APPS, MSTR (2004-10-29, 2005-08-19, 2020-09-18), NFLX, CLS, MMYT | clean |

**Bounds.** Two defects outside the walk set are bounded too: PNY, found by a scan of every applied split, and ERG,
found in the pack.

| defect | cell, side, row | first-order NAV effect | Δ_k → bounded | row |
|---|---|---|---|---|
| CORE 2014-06-27 phantom ×2 | RC k2, A, HARM | NAV +9.99 % that day against S3 +0.32 %; about −0.09 to −0.13 log counting the doubled quantity to the exit | −0.344 → about −0.44 to −0.47 | HARM stands, and gets more negative |
| CORE | RG k2, A, INCONCLUSIVE | NAV +9.74 % | −0.297 → about −0.39 to −0.43 | The cap is INCONCLUSIVE, which is where RG already is. The literal clause quarantines CORE and reruns RG k2. **No value of that cell can move RG's row:** HARM needs k1 or k4 negative; NO-HARM fails on ΔDD whatever k2 gives, since four seeds sit at ≥ +4.63 pp; PASS needs 4/5 positive. Rerun or waiver: a decision for the user (results PR) |
| DPM 2004-04-19 phantom ×1.105 | RC k3, A, HARM | +1.18 % that day against −0.18 %. Mostly lost in the crash two days later, so about 0 net. Up to +0.09 if the crash is bad data | +0.013 → about +0.00 to +0.10 | HARM stands; k3 stays the only positive seed |
| PNY 2004-11-01 phantom ×2 | T2 k2, A, HARM | +7.37 % that day against S3 −0.25 %; about −0.07 to −0.08 | −0.075 → about −0.15 | HARM stands |
| ERG 2005-05-03 one-bar print | T2 k0, A, HARM | the trip lost w −0.059 | −0.225 → about −0.165 | HARM stands: median −0.225, 4/4 with both T2 bounds |
| SCTL 2019-11-22 uncredited spin-off | T4 k4, A, HARM | NAV −2.05 % that day; uncredited value 2.08 % of NAV | −0.431 → about −0.410 | HARM stands |

### 1.7 Measures 1–8

Medians over seeds; T2 on its valid seeds. Periods: P1 = 2000–08, P2 = 2009–16, P3 = 2017–26.

**Measure 1, ln(final / initial).**

| | S3 | RC | RG | RL13 | T4 | T2 |
|---|---|---|---|---|---|---|
| whole run | 2.112 | 1.908 | 2.118 | 1.794 | 1.798 | 1.964 |

Paired Δ within each period:

| arm | P1 | P2 | P3 |
|---|---|---|---|
| RC | −0.045 (5/5 neg) | +0.047 (2/5) | −0.070 (5/5) |
| RG | −0.003 (3/5) | −0.063 (3/5) | −0.143 (4/5) |
| RL13 | +0.088 (1/5) | −0.249 (5/5) | −0.101 (3/5) |
| T4 | −0.041 (3/5) | −0.096 (3/5) | −0.033 (5/5) |
| T2 | −0.117 (4/4) | −0.213 (3/4) | +0.118 (1/4) |

**Measure 2, max DD and Ulcer.**

| | S3 | RC | RG | RL13 | T4 | T2 |
|---|---|---|---|---|---|---|
| max DD, whole run | 32.11 | 36.97 | 37.97 | 31.82 | 30.14 | 27.40 |
| max DD inside P1 (peak reset at period start) | 13.50 | 12.78 | 13.17 | **27.21** | 15.23 | **18.02** |
| max DD inside P2 | 24.04 | 22.35 | 23.34 | 21.03 | 23.31 | 22.79 |
| max DD inside P3 | 32.11 | 36.97 | 37.97 | 31.82 | 27.35 | **27.23** |
| Ulcer, whole run | 12.00 | 12.37 | 13.04 | **14.73** | 11.85 | 10.73 |
| Ulcer P1 / P2 / P3 | 6.0 / 9.5 / 16.9 | 6.4 / 9.2 / 18.3 | 6.2 / 9.0 / 18.9 | 14.7 / 8.2 / 17.9 | 6.8 / 8.4 / 15.1 | 8.2 / 8.5 / 13.9 |

- **Every S3 cell's deepest drawdown starts at the 2021 peak.**
- **RL13's 2004–05 drawdown** (peak 2004-04-12 on all five seeds) is 24.8–28.5 %, against S3's 11.8–15.0 % in P1. The
  whole-run max DD hides it.
- **T2's P1 drawdown is deeper on every valid seed** (paired +2.8 to +6.5 pp; median +5.25). Its P3 drawdown is
  shallower (−15.86, −10.84, −4.46, −1.48).

**Measure 3, entries and round trips.**

| | S3 | RC | RG | RL13 | T4 | T2 |
|---|---|---|---|---|---|---|
| placed longs, whole run (range) | 665–700 | 691–706 | 680–702 | 669–704 | 695–724 | 759–793 |
| placed by decision period, P1 / P2 / P3 | 161 / 220 / 303 | 162 / 229 / 309 | 162 / 222 / 308 | 159 / 219 / 302 | 165 / 237 / 312 | 186.5 / 256 / 333 |
| funded doublers (≥ +100 %), k0..k4 | 11, 8, 6, 7, 9 | 7, 6, 4\*, 6, 7 | 10, 8, 5\*, 6, 8 | 10, 8, 8, 8, 10 | 10, 8, 5, 7, 6 | 7, 7, 9\*, [6], 7 |
| win rate | 39.9 % | 41.3 % | 40.7 % | 38.8 % | 39.9 % | 39.4 % |
| median trip | −3.68 % | −3.29 % | −3.56 % | −4.03 % | −3.85 % | −3.36 % |

- \* includes a phantom: CORE on RC k2 and RG k2, PNY on T2 k2.
- Median score at entry is 95 in every cell.
- **Score mix of trips.** S3 is 11.5–13.2 % below 85 and 64.0–65.6 % at 95 or above. T2 is 36.4–40.1 % below 85 and only
  1.1–2.7 % at 85–94. T4 is 11.0–15.3 % below 85. RL13 is 8.4–10.2 % below 85.

**Measure 4, BW.** See §1.3.

**Measure 5, exposure** (RV2: by regime and by period). Mean invested % on macro Fridays: 930 Bullish, 169 Neutral, 236
Bearish.

| | all | Bull | Neut | Bear | P1 Bull/Neut/Bear | P2 Bull/Neut/Bear | P3 Bull/Neut/Bear | in BW / out |
|---|---|---|---|---|---|---|---|---|
| S3 | 53.4 | 64.3 | 41.1 | 18.9 | 62.7 / 30.7 / 15.9 | 63.8 / 55.6 / 24.5 | 66.5 / 40.8 / 20.6 | 21.0 / 67.0 |
| RC | 53.2 | 64.6 | 39.2 | 17.9 | 62.7 / 28.9 / 16.4 | 63.9 / 57.2 / 23.8 | 66.7 / 38.9 / 22.7 | 20.8 / 66.8 |
| RG | 53.2 | 65.0 | 38.8 | 18.8 | 62.4 / 29.8 / 16.7 | 64.3 / 55.8 / 24.3 | 66.5 / 39.0 / 22.6 | 20.9 / 67.2 |
| RL13 | 51.5 | 62.0 | 39.0 | 20.9 | 59.0 / 28.3 / 19.8 | 62.3 / 51.7 / 20.5 | 63.1 / 46.5 / 25.2 | 24.5 / 63.2 |
| T4 | 53.9 | 65.5 | 40.3 | 19.4 | 62.8 / 31.1 / 16.2 | 64.9 / 56.8 / 24.9 | 66.8 / 41.6 / 26.4 | 22.1 / 66.7 |
| T2 | 54.4 | 65.8 | 40.3 | 18.9 | 63.5 / 28.3 / 15.7 | 64.8 / 56.8 / 26.5 | 67.8 / 44.5 / 24.6 | 22.0 / 68.0 |

By SPY regime, using the pack's rule (weekly close against its 30-week MA and the MA's 4-week slope, lagged one week),
every trading day. There are 4,461 UP days (67.0 %), 885 MIXED (13.3 %) and 1,314 DOWN (19.7 %).

| | UP | MIXED | DOWN | P1 UP/MIX/DOWN | P2 | P3 |
|---|---|---|---|---|---|---|
| S3 | 64.4 | 43.9 | 21.5 | 57.5 / 40.6 / 14.9 | 65.3 / 46.1 / 36.0 | 68.6 / 43.2 / 22.9 |
| RC | 64.5 | 42.8 | 21.2 | 57.2 / 39.5 / 15.7 | 64.9 / 47.4 / 35.9 | 69.0 / 43.1 / 24.1 |
| RG | 64.9 | 43.2 | 21.3 | 57.2 / 41.0 / 14.8 | 65.7 / 46.5 / 35.3 | 68.6 / 42.5 / 23.6 |
| RL13 | 62.5 | 39.5 | 22.2 | 57.5 / 32.9 / 15.7 | 63.4 / 45.7 / 32.5 | 65.9 / 43.4 / 29.9 |
| T4 | 65.5 | 43.2 | 21.6 | 57.5 / 39.0 / 14.7 | 66.4 / 48.1 / 34.5 | 68.4 / 45.2 / 25.8 |
| T2 | 65.2 | 45.0 | 21.1 | 58.5 / 39.9 / 13.7 | 65.7 / 49.1 / 36.0 | 69.5 / 46.9 / 27.6 |

Where the paired Δ accrues, by the regime in force that day. Figures are medians; the parts do not sum to the median
total.

| arm | macro Bull / Neut / Bear | SPY UP / MIXED / DOWN | SPY by period (UP / MIX / DOWN) |
|---|---|---|---|
| RC | −0.286 / −0.028 / −0.023 | −0.376 / −0.055 / −0.024 | P1 −0.052/+0.046/−0.041 · P2 +0.002/+0.012/+0.010 · P3 −0.030/−0.050/−0.008 |
| RG | −0.250 / +0.058 / −0.018 | −0.136 / −0.025 / +0.035 | P1 +0.008/+0.004/+0.001 · P2 −0.052/−0.012/+0.044 · P3 −0.141/−0.012/+0.003 |
| RL13 | −0.571 / +0.068 / +0.002 | −0.456 / −0.005 / +0.017 | P1 −0.001/+0.043/+0.042 · P2 −0.250/+0.004/−0.034 · P3 −0.113/−0.077/+0.045 |
| T4 | −0.363 / +0.022 / −0.012 | −0.249 / −0.161 / +0.018 | P1 +0.008/−0.058/+0.006 · P2 −0.125/−0.062/−0.008 · P3 −0.037/−0.038/+0.034 |
| T2 | −0.300 / +0.133 / −0.152 | −0.185 / −0.124 / +0.049 | P1 −0.062/−0.087/−0.016 · P2 −0.253/−0.027/+0.022 · P3 +0.075/−0.032/+0.048 |

- Every arm loses mainly on UP days. None loses on SPY-DOWN days.
- T2's macro-Bearish loss (−0.152) sits in P1 (−0.096). In SPY terms it falls on MIXED days, not on DOWN days.

**Measure 6, cascade.** `EXTRACT` lines and the private `cascade.tsv`.
- In every cell, `long_grade_admitted` is below 20 on 236 Fridays and 0 on 236 Fridays. These are exactly the 236
  Bearish Fridays.
- RG is the exception at 238 below 20; the two extra Fridays are Neutral (the gate).
- On every non-Bearish Friday the top-20 view is full. No arm touches the bear brake.

**Measure 7, cohorts by period.** Pooled n and Σw for A and D, then the median per-seed Net.

| arm | P1 | P2 | P3 |
|---|---|---|---|
| RC | A 72 −0.07, D 73 +0.13; Net −0.041 (4/5 neg) | A 184 +0.60, D 138 +1.19; −0.021 (3/5) | A 270 −0.21, D 237 +1.36; −0.200 (5/5) |
| RG | +0.005 (1/5) | −0.078 (4/5) | −0.210 (5/5) |
| RL13 | A 308 +1.22, D 315 +0.25; +0.178 (0/5) | A 399 +1.34, D 389 +3.37; −0.270 (5/5) | −0.014 (3/5) |
| T4 | −0.012 (3/5) | −0.083 (3/5) | −0.206 (5/5) |
| T2 | A 340 +0.02, D 269 +0.53; −0.087 (4/4) | A 488 +1.98, D 366 +2.98; −0.275 (3/4) | +0.010 (2/4) |

The same split by decision date inside and outside BW, as pooled Net:

| arm | inside BW | outside BW |
|---|---|---|
| RC | −1.06 | −1.30 |
| RG | −0.87 | −0.28 |
| RL13 | +1.00 | −2.30 |
| T4 | −0.93 | −0.86 |
| T2 | −0.84 | −0.89 |

The inside-BW tickets are those decided in the windows: CLS 2023-06-30, MMYT 2023-10-06, ODSY 2009-10-30, and for RL13
SWIR 2003-06-27. They pay after the windows close.

**Measure 8, `No_structural_stop` skips.** S3 totals 5,490 / 6,855 / 8,245 in P1 / P2 / P3 (≈ 610 / 857 / 870 a year).
The arms move this by at most 1.7 % (T2: 5,423 / 6,740 / 8,088). The arms reorder the same list; they do not change how
much of it is unbuyable.

### 1.8 Added descriptions

- **SDs:** see §1.4.
- **RS mix of placed longs** (crossover / rising / flat, %, `EXTRACT` lines):

  | | crossover | rising | flat |
  |---|---|---|---|
  | S3 | 67.9–70.0 | 28.5–29.6 | 0.7–1.6 |
  | RC | 63.5–64.1 | 25.7–26.3 | 8.9–10.2 |
  | RG | 65.5–67.2 | 27.5–28.8 | 4.3–5.1 |
  | RL13 | 75.3–77.6 | 19.0–22.0 | 1.8–2.6 |
  | T4 | 61.6–65.1 | 29.6–31.6 | 3.7–5.4 |
  | T2 | 47.4–52.9 | 33.1–37.0 | 9.7–11.4 |

  - T2 also places 6–10 Bearish_crossover and 13–19 Negative_improving longs per seed. S3 places 0 and 1–5.
  - RL13's crossover share is 7–8 pp above S3's: this is the RL confound.
- **RG's gate:** see §1.2 (pooled RC − RG of about 44.2k admitted rows per seed).
- **Cut-in-a-tie share.** From E0's candidate log, re-keyed under each arm's edges, over 1,097 binding Fridays: S3
  79.9 %, T4 94.2 %, T2 96.0 %. The plan said 84 % for S3. The 20th score is 95 or above on 43.7 % of Fridays.
- **T2's BW read first** (E2 asked for it).
  - Δ_BW −0.138 (4/4 negative); W1 −0.011, W2 −0.046, W3 −0.061.
  - Invested in BW: 22.0 % against S3 21.0 %.
  - On SPY-DOWN days the accrual is +0.049. The window loss is on the rebound legs: the 2023 picks, and MIXED weeks in
    W1.

### 1.9 E0 read (one seed, no verdict)

Source: the private `sa-E0-k0-s0-topn.tsv`, 406,257 lines (md5 `98623b53bc6c4cc34cb2b3c73a19d747`, now in k0's
`private-manifest.md5`). Long rows only, `Not_reached` excluded. "Buyable" means funded, skipped for cash or sizing, or
walk-buyable.

- **Tier gradient.** Higher-score tiers are less often buyable, and the gradient holds within a Friday, by half and by
  regime.

  | | <85 | 85–94 | 95–104 | ≥105 |
  |---|---|---|---|---|
  | buyable share, all view rows | 8.06 % | 6.12 % | 4.32 % | 3.87 % |
  | buyable share, top 20 | 9.11 % | 7.81 % | 5.21 % | 3.94 % |
  | funded share, top 20 | 5.35 % | 3.61 % | 2.94 % | 2.43 % |

  Within-Friday (Mantel–Haenszel) difference of each tier against <85:

  | | ≥105 | 95–104 | 85–94 |
  |---|---|---|---|
  | all rows | −3.68 pp | −3.19 pp | −1.48 pp |
  | H1 (to 2012) | −4.13 | −3.84 | −1.59 |
  | H2 | −3.40 | −2.65 | −1.39 |
  | Bullish | −3.38 | −2.97 | −1.30 |
  | Neutral | −6.02 | −4.48 | −2.41 |
- **Holding parts fixed**, within Friday. Each cell is the gradient of ≥105 / 95–104 / 85–94 against <85, in pp.

  | held fixed | all rows | top 20 only |
  |---|---|---|
  | nothing | −3.68 / −3.19 / −1.48 | −4.41 / −3.84 / −1.95 |
  | stage | −0.18 / −1.53 / −0.37 | −1.01 / −4.51 / −1.81 |
  | RS | −1.10 / −1.43 / −0.87 | +0.28 / −1.77 / −0.95 |
  | supply | −3.68 / −3.33 / −2.01 | −4.77 / −3.78 / −2.09 |
  | stage + RS | −1.42 / −2.49 / −1.78 | +0.23 / −4.93 / −1.31 |
  | every part | 0 rows (the score is exactly its parts) | — |

- **Per-part contrasts**, within Friday: breakout against no stage part −6.33 pp; early against none −2.05; crossover
  against rising −3.99; rising against flat −4.25 (only −0.42 in Neutral weeks, so unstable); supply 30 against 20–29
  −5.79; strong volume against adequate +1.01; sector +0.39.
- **Composition from <85 to ≥105:** breakout 4.8 → 55.9 %; no stage part 63.8 → 0 %; crossover 8.1 → 95.7 %; supply 30
  85.5 → 93.6 %.
- **Output: no single part.** Stage freshness comes closest on all rows, and RS crossover is comparable. Neither one
  removes the 95–104 gradient in the top 20, where the cap acts. Supply carries none of the gradient.
- **The eight checks.**
  1. Estimand: buyable share of view rows, which is the governor's input, not P&L.
  2. Distributions by tier, half and regime, with row counts.
  3. Magnitude: about half as many buyable names per slot at ≥105.
  4. Conditioning: on reaching the view, on S3 k0's path.
  5. Surface: four tiers and five part families.
  6. Pairing: within-Friday.
  7. Uncertainty: one seed; the top-20 held-part cells are small (108–1,555 rows), so those figures are imprecise.
  8. V6: not applicable (no arm pair); E0's tripwire equals udr-S3-k0.

### 1.10 Between arms (description only)

| comparison | k0..k4 | median |
|---|---|---|
| RG − RC (the gate alone) | +0.369, +0.479, +0.047, −0.225, +0.039 | +0.047 (4/5 positive) |
| T2 − T4 | +0.004, +0.298, +0.155, [+0.092], −0.067 | +0.080 (valid) |
| RL13 − RC | −0.036, −0.141, +0.110, −0.458, +0.020 | −0.036 |

## 2. Review-pack look (RV1, RV3)

**What was checked.**
- Packs: private results repo `dev/experiments/scoring-axes-2026-12-07/review-pack/<ARM>/site/` (S3 5dcac58, RC a62941f,
  RG 4435c75, RL13 9cdf0da, T2 08fc3a8, T4 24b51eb). T2 and T4 mix the reruns with the wave's other seeds.
- Every rendered image of all six packs was read (`top.png` and every `part-N.png`; 27–28 per pack). Odd rows were traced
  to artifacts.
- **KPIs:** every pack shows k0. Its KPI strip matches `actual.sexp`, and its seed tables compound to the KPI returns: S3
  +1,304 %, RC +659 %, RG +998 %, RL13 +632 %, T4 +1,017 %, T2 +1,021 %. The windows span 2000–2026.
- No mojibake, NaN or undefined appeared.

**Signal bullets: confirm, refine or reject.**

| bullet (pack) | read |
|---|---|
| Eras vs SPY, ending S3 1.74×, RC 0.94×, RG 1.36×, RL13 0.91×, T4 1.39×, T2 1.39× | **Confirm.** Each ratio to S3 equals exp(Δ_k0): 0.54, 0.78, 0.52, 0.80, 0.80 |
| Eroded eras from holdings lagging on UP days at 53–64 % invested (2021–23, 2025–26 in every pack; 2017–19 in RL13) | **Confirm.** These are shared record-config features, not arm effects. P3 UP-day exposure is 65.9–70.1 % in every cell |
| T2 "eroded 2019–26: cash through rebounds" | **Refine.** That is against SPY. Against S3, T2 gains on DOWN days (median +0.049; k0 +0.262) and loses on UP and MIXED days |
| Concentrated open gain at NAV peaks: S3 MSTR 32.3 % + APPS 23.1 % (2021-02-09, 43.0 % DD); RG 32.6 % + 23.0 % (47.6 %); RC MSTR 38.9 %; T4 MSTR 38.8 % (34.2 %); RL13 APPS 30.3 % (31.9 %); T2 ENPH 23.5 % (2019-08-21); ADMA/MMYT/CLS 17.9–28.8 % at the 2024 peaks | **Confirm.** This is the P3 max-DD mechanism of §4.4 |
| RL13 SWIR 36.6 % of peak NAV at 2004-04-12, 28.1 % drawdown | **Confirm.** It is RL13's P1 drawdown (§1.7), the round trip of its W1-decided SWIR ticket |
| Entry geometry D4 / D5 / D1 (GME, APPF, UPWK, EXTR; SKYT, WIFI, INOD; DXCM, PEGA, MSTR) | **Confirm as shared.** The same specimens appear in all six packs, so they are not arm effects |
| Gate reopens: 14 per pack; 2009-05 sat out; 2025-05 invested and lagged | **Confirm, shared (macro gate).** RL13 shows a pack defect: Neutral weeks are counted as "closed" although entries are allowed |
| Seed-spread bullets | **Confirm.** They match the SDs in §1.4 |
| "Ten trades made $1.06M of $797k" (RG k0); "$607k of $466k" (RL13 k0) | **Confirm.** This is the fat tail |
| "0 fills on a no-bar day" | **Reject (pack defect).** V13 flags NLC's 2011-12-06 exit, which has no bar, in S3, RC, RG and RL13 |
| T2 "V6 twin positions, k3: ELME/ELMES" | **Confirm.** It is the reason k3 is dropped (§1.1) |
| T2/T4 "largest trades held by some seeds": AKR $8.42M (T2 k3/k4), $6.86M (T4 k4) | **Reject as a trade.** It is the uncapped `dividends_received` column (#3799), not NAV |
| RC/RG "largest trades": CORE 2014-05-28, 18.4–18.5 %, k2 only | **Reject.** Phantom split (§1.6) |
| T2 ERG-wein-197: filled at 4.4× the prior close, −78.2 % the next day | **Traced:** a one-bar vendor print (§7 D5). No pack signal flagged it; it needs a detector |
| T4 NXY "+100 % after exit" | **Traced:** the vendor dates the split 2007-05-08, but the raw close halves on 2007-05-16. Exit was 2007-05-07 and no cell held the stock across the step. A pack artifact (§7 D6) |
| RS-positive check fails on 3–4 trips (WEX 2013-07-08, FFIV, JJSF, CVLG) | **Shared, not an arm defect.** Admission does not hard-gate RS sign |
| Stop breached before the exit day: RG 1, RL13 2, T4 2, T2 3 (CAL 2015, VRAYQ 2018) | **Known class** (#3075, late stops). Small dollars |
| Bearish-macro fills: S3 16, RC 14, RG 17, RL13 16, T4 15, T2 17 | **Confirm, shared.** These are resting tickets |
| Other pack defects seen | see §7 D8–D9 |

**Patterns found by eye that need a detector (RV3).**
- A fill at 3× or more the prior close followed by an exit at half the fill or less within two days (ERG).
- A trip whose `dividends_received` is 50 % or more of its position value (AKR).
- An after-exit return computed across an adjusted step that has no raw step (NXY).

## 3. Verdict, calibrated

**The rows stand as written.** RC HARM, RL13 HARM, T4 HARM and T2 HARM (four valid seeds), RG INCONCLUSIVE. E0: no single
part. No bound in §1.6 moves a row. Every phantom split (CORE, PNY, DPM) made its arm look better, not worse. The ERG
one-bar print and the SCTL uncredited spin-off made their arms look worse, and bounding them out moves no row either.

**What the design can claim.**
- On this history (one market path; K=5 is a consistency check, not five samples), the four values cost the tail
  tickets that S3's fine ordering catches. On these seeds that is 0.2–0.45 log.
- HARM is the PREREG's *decision* to close those values, do-not-revive.
- It does not claim that RS representation or score tiers are wrong in general; anything about untested values (RL8,
  other edge sets, the gate without the flat lift); or that the effect sizes are expectations.

**How firm each row is.**
- **The shared control drew high.** S3 k0 is the highest of all 30 cells. S3's seeds sit at the 74th percentile of the
  25 arm cells (Mann–Whitney U = 92 against 62.5 expected, z ≈ 1.64). A lucky control pushes every arm toward HARM
  together.
  - Unpaired medians (arm − S3 median): RC −0.20, RG +0.01, RL13 −0.32, T4 −0.31, T2 −0.15.
  - The direction agrees for RL13, T4 and RC; T2 is weaker.
  - The traces in §4 are arm-specific, which is the reason to believe the direction.
- **Leave one seed out.** RL13 stays HARM under every drop. RC and T4 stay HARM only when their positive seed is dropped;
  otherwise they are 3/4, so INCONCLUSIVE, which is inherent in a 4/5 result. T2 has no spare seed: one more drop makes
  it INVALID.
- **Leave one year out** (description). RL13 stays HARM on 26 of 27 single-year drops (only 2024, the ADMA year, fails:
  −0.164, 4/5 negative). RC holds on 23/27 (2004, 2012, 2023 and 2024 fail). T4 holds on 23/27 (2006, 2010, 2020 and
  2024 fail). T2 holds on 17/27: no single year carries it, and ten single years each lift it above −0.20, 2010 most
  (−0.112). RG, in the other direction, would read HARM on 7 of 27 drops.
- **Rulings that carry weight.**
  - AKR validity: without it T4 is INCONCLUSIVE and T2 INVALID.
  - T2's V6 drop: with k3 kept, T2 is still HARM (−0.225, 4/5). With k3 kept *and* the ERG print bounded out, it would
    be INCONCLUSIVE (−0.165). T2's HARM is the least robust of the four.
- **Multiplicity.** At zero effect, HARM's shape appears about 6 % of the time per arm, the mirror of the PREREG's PASS
  figure. The arms are correlated through the control, so four HARMs are not four independent events. The most weight
  goes to RL13 and RC/T4, the least to T2.

## 4. Why

### 4.1 The shared mechanism: a binding cut that is mostly a tie draw over a list that is mostly unbuyable

- On every non-Bearish Friday the top-20 view is full (measure 6).
- 91–96 % of top-20 rows are not buyable: E0's buyable shares are 3.9–9.1 %.
- S3 funds 665–700 longs over 1,099 such Fridays, about 0.6 a week.
- The cut falls inside a score tie on 79.9 % of binding Fridays, and `Seeded` orders ties by an FNV hash of (seed, date,
  ticker).
- Any change to the ordering redraws which one or two names are bought each week.
- Twenty-six years of NAV rest on a handful of tickets per seed that double or better (6–11 per S3 seed). So each arm's
  result is mostly which of those tickets its ordering keeps.
- The arms differ in *which* tickets, and in what their other admissions earn.

### 4.2 RC and RG: the flat lift admits names that never double

RC raises `Positive_flat` from 10 to 20 points, tying it with rising.
- **The flat names come in.** Flat rises from 0.7–1.6 % to 8.9–10.2 % of placed longs.
- **They win often but never big.** RC's added flat trips, pooled, are 268 trips: Σw +0.363, win rate 45.1 %, and one
  "doubler", CORE k2, which is the phantom. RG's added flat trips are 131 trips, Σw +0.637, and again CORE is the only
  doubler.
- **What they displace.** RC's displaced trips held 12 doubler instances: CLS ×4, LAD ×3, SK ×2, APPS, NFLX and LGND.
- **The tail carries RC's Net.** Trips at +100 % or more net −0.861, −0.691, −0.057, −0.242, −0.409: negative on 5/5
  seeds at the 100 % cutoff, 5/5 at 50 % and 4/5 at 200 %. The ordinary trades are mixed: −0.036, −0.219, −0.190,
  +0.112, +0.235.
- **RG.** The gate removes about 44k admitted Positive_declining rows. It wins back a median +0.047 against RC, but CLS
  2023 is still lost on all four seeds where S3 held it.
  - The CLS trip is exactly −0.242 of the tail on k0, k1, k3 and k4.
  - With D's top trip removed, RG's Net is −0.095, −0.101, −0.009, −0.015, +0.234.
- **By period,** RC's and RG's loss is P3-heavy: per-seed P3 Net −0.200 and −0.210, 5/5 negative.

### 4.3 RL13: more crossovers, a lower hit rate, a loss in the ordinary trades, and SWIR

- **The 13-week window labels more names Bullish_crossover** (+7–8 pp of placed longs). The crossover part is worth 30
  points, so this re-scores the list.
- **Hit rate.** RL13's added crossover trips win 35.8 % over 1,113 trips, against 39.7 % over 866 displaced ones. Its
  median trip is the worst of any cell (−4.03 %).
- **Ordinary trades (below the tail cutoff), A − D:** negative on 5/5 seeds at every cutoff. At 100 %: −0.309, −0.498,
  −0.759, −0.393, −0.519. The cohorts are 245–277 trips per seed, above the ~230 a P&L cohort needs.
- **The tail is mixed** (−0.345, −0.051, +0.604, +0.242, +0.731). RL13 gains SWIR on 5/5 seeds (decided 2003-06-27
  inside W1; w +0.276), APPS on k1, k2 and k4, and CLS on k2. It loses MSTR on k0/k1 and ADMA on k0, k2, k3 and k4.
- **SWIR explains RL13's W1 gain and its 2004–05 drawdown.** At SWIR's peak RL13 led S3 by about +0.50 log (2004-04-12)
  and gave most of it back by 2005-04-29.
- **The rest:** P2 bleeds −0.249 (5/5), and RL13 is less invested on UP days (62.5 % against 64.4 %).

### 4.4 T4 and T2: redrawing the cut loses the ordered tail; T2's drawdown

**How the tiers work.** All names in a tier share a key and are drawn by hash. T2: names at 95 or above form one tier,
and everything below 95 forms another. T4 keeps 85–94 as its own tier.

**What that does to two specific tickets.**
- **MMYT, decided 2023-10-06.** S3 ranked it at 80, above a 17-way tie at 70, and it was the only funded name that
  Friday. Under T4/T2 it competes with about 65–69 names for 14–18 slots. Both lost it on k0–k3.
- **CLS, decided 2023-06-30.** CLS was S3 k0's 20th name; it won a three-way draw at 91. The list that Friday had 3 names
  at 105+, 15 at 95–104, 21 at 85–94 and 211 below 85. Under T2, two slots go to 232 names below 95, and T2 lost CLS on
  all four seeds where S3 had it. T4 kept it on three of those seeds; the hash order is shared within a seed and date,
  so these are not independent lotteries.

**The tail, A − D at the 100 % cutoff.** T4: −0.484, −0.311, −0.141, −0.076, −0.489 (5/5 at 100 %, 4/5 at 50 %, weaker
at 200 %). T2: −1.149, −0.487, +0.416, −0.279 (3 of 4 valid seeds at every cutoff; k2 reverses, and k2 holds the PNY
phantom).

**T2's loss is broader than the 2020/2023 monsters.** Its P1 and P2 entries net −0.087 (4/4) and −0.275 (3/4). The
displaced 2009–16 winners are ODSY (k0/k1/k4), NFLX (k1), FOSL (k1/k2/k4), LAD, LGND (k1) and PEGA 2016 (all four valid
seeds). In P3 the monster losses are offset, so the P3 period Δ is +0.118.

**T2 loosens the exposure governor only slightly** (E0: lower tiers are more buyable). It places 13 % more longs;
below-85 trips rise from 11–13 % to 36–40 %; exposure rises by about 1 pp on UP and MIXED days. The extra admissions do
not pay, and T2 funds a few Bearish_crossover and Negative_improving longs that S3 never does. Below 95, T2's key no
longer orders names by RS at all, which edges against spine item 7 (selection by RS).

**T2's lower max drawdown (ΔDD −7.36 pp) is the mirror of its lower return, not a brake.**
- All of it is in P3. S3's 2021-02-09 peak held MSTR and APPS (32.3 % + 23.1 % of peak NAV in S3 k0), and the 2021–23
  give-back made S3's deepest drawdowns: 43.0 / 38.2 / 32.1 %.
- T2 lost MSTR on k0/k1 and APPS on k0. Its P3 drawdowns are 15.9 and 10.8 pp shallower on exactly those seeds.
- Elsewhere T2 is worse: P1 drawdowns +2.8 to +6.5 pp; 2007-10..2009 window drawdowns 13.0–17.3 % against S3's
  9.8–11.7 % on the valid seeds; 2008 calendar returns −6.6 / −10.0 / −6.7 % on k1/k2/k4 against S3's −2.2 / −2.6 /
  −3.4 %.
- Its exposure on SPY-DOWN days equals S3's (21.1 against 21.5 %), because the macro gate, not the score, sets bear
  exposure.

### 4.5 Traced events, end to end

1. **CLS, decided 2023-06-30, entered 2023-07-03, exited 2024-08-12; trip +231 %, w +0.242.** In S3 k0 (= E0) CLS was
   the 20th admitted name, one of three tied at 91 behind 19 names at 92 or above. 18 of the 20 were skipped
   `No_structural_stop`, and only CLS and HPE were funded. RC/RG: flat names lifted by 10 points push in above it (CRDO
   and WNC entered the top 20 and were skipped `No_structural_stop`), and CLS dropped out. T2: CLS falls into a 232-name
   tier with 2 slots. Lost on all four S3-holding seeds in RC, RG and T2, and on k4 in T4. It is −0.242 of each such
   seed's Net, and it pays inside W3 and 2024.
2. **MMYT, decided 2023-10-06 in a Neutral week, entered 2023-10-26, stop exit 2025-02-25; trip +154.5 %, w
   +0.227–0.232.** 69 long candidates; the cut fell in a 17-way tie at 70. MMYT, at 80 with a rising RS, was the only
   funded name, though 11 dropped names were buyable. T4 and T2 lost it on k0–k3. It is the score-floor-2 reopen winner,
   redrawn here instead of removed.
3. **SWIR, decided 2003-06-27, entered 2003-06-30, stop exit 2004-04-29; trip +281.7 %, w +0.276, RL13 only, all five
   seeds.** At RL13 k0's 2004-04-12 NAV peak it was 36.6 % of NAV, and the book then fell 28.1 % by 2005-04-29. It
   accounts for RL13's +0.098 W1 / +0.088 P1 gain and its +14.6 pp P1 drawdown.
4. **CORE, decided 2014-05-16, entered 2014-05-28 (RC k2, RG k2; flat RS, score 85).** On 2014-06-27 the adjusted close
   steps ×2 while the raw close is flat, and the cell applies a split factor of 2.0 (`<cell>-splits.csv`). NAV jumps
   +9.99 % (RC) and +9.74 % (RG), against S3's +0.32 %. The trip reports +205.6 % against a true return of about +53 %
   (#3109).
5. **ERG, decided 2005-04-08, filled 2005-05-03 (T2 k0, score 60).** The bar store has a single bar about 4.4× the
   adjacent closes, on about 100× normal volume. The rested ticket filled at that open, stopped out the next day at
   −78.2 % (w −0.059), and no other cell bought it. A one-bar vendor print, the same class as BASFY (#3775).
6. **AKR, decided 2005-05-25, held to 2005-09-26 (T2 k3/k4, T4 k4).** The reruns credit $57k / $36k / $39k of dividends
   in total, with no NAV jump on 2005-06-28. `trades.csv` and the packs still show $8.42M / $6.86M / $7.46M on the trip
   (#3799, §1.1).

### 4.6 Perturbations

- **Cutoffs at 50 / 100 / 200 %.** RC's tail loss is stable (5/5, 5/5, 4/5). RG's tail is CLS: 4/5 at 100 % and 200 %,
  5/5 at 50 %. RL13's loss in ordinary trades is 5/5 at all three cutoffs. T4's tail is 5/5 at 100 %, 4/5 at 50 %, and
  3/5 at 200 % with two seeds at zero. T2 is 3/4 at all three.
- **Removing the single top A and top D trip:** RL13 stays 5/5 negative. T2 stays 4/4 (−0.325, −0.847, −0.030,
  −0.461). T4 is 4/5. RC flips k3 and k4 positive with D's top trip removed; its result rests on named tail events.
- **Cohort size.** The tail cohorts are 0–6 trips per seed: named events, not cohorts with evaluable P&L. Only RL13's
  ordinary-trade cohort (245–277 per seed) is large enough to read as a P&L cohort.

## 5. How it fits what we know

- **The edge is the fat tail: confirmed.** Every HARM traces to a handful of tail tickets per seed (RC, RG, T4, T2) or to
  a loss in ordinary trades that the added tail does not repay (RL13).
- **Seeded path noise: confirmed and extended.** The gate-1 tie cut decides the draw. S3's cut sits in a tie on 79.9 % of
  binding Fridays; T4/T2 raise that to 94–96 %, and that is the redraw. Most untraced seeds are within ±0.02. The exception is RL13
  k3 (−0.445, RL13's median seed), which is untraced in the mirror sense: its shared trips carry −0.353 (§1.5).
- **Score floor (#3772, #3776): refined.** Score floors at 85 or above *removed* the sub-85 reopen re-admissions (MMYT,
  ODSY). T4/T2 keep that tier but *randomize* it, and lose the same events (MMYT on 4/5 seeds, ODSY on 3 T2 seeds).
- **The scoring-axes note's expectations (#3782): contradicted.** "E1 NO-HARM or INCONCLUSIVE near zero": RC and RL13 are
  HARM. "RG ≈ RC": the median gap is +0.047, but the range is −0.225 to +0.479. "T4 near NO-HARM": it is HARM. "T2's
  risk is in the bear windows": partly; the Δ_BW clause fails (−0.138), but the loss sits on UP and MIXED days and in
  2000–16 entries, and SPY-DOWN days are +0.049. The step the note called noise (rising/flat, 23 %/week flips) is the
  step that keeps flat names out, and flat names do not double.
- **The note's figures do not reproduce under these definitions.** The 84 % cut-in-a-tie share comes out at 79.9 %. The
  "14.9 % below 85 against 4.6 % at 105+" buyable shares come out at 9.11 % against 3.94 % in the top 20, or 8.06 %
  against 3.87 % over all view rows. The note's figures were not used in any rule.
- **Gate-before-cap / stale-E ("the gate is the bear brake"): consistent.** Bearish-Friday exposure is 17.9–20.9 % and
  `long_grade_admitted` is 0 on all 236 Bearish Fridays in every cell. None of these levers touches the brake.
- **#3109: three more live specimens.** CORE, PNY and DPM, all in arm cells and none in S3. The guard
  `raw_confirm_min_share` (#3297) is still default off.
- **Ledger.** This adds four rejects and one inconclusive to the family of changes that reorder the top 20: score floor
  1/2 (HARM ×5, INCONCLUSIVE ×1), gate-before-cap (HARM), universe depth (INCONCLUSIVE). No member has improved on S3's
  ordering.

## 6. What it implies next (options; the choice is the user's)

1. **Stop the scoring-axes line here.** No E1/E2 value came back NO-HARM, E0 names no single part to key on, and the §4.8
   preset is not licensed. The mechanism (§4.1) predicts that any reordering at a cut that is already a tie draw 80 % of
   the time redraws the tail. Coarser keys make it worse, because they discard RS ordering.
2. **If the RS-label correctness motive still matters:** the one untested E1 cell with a book argument is the gate alone
   (S3 + `enable_rs_positive_declining`, flat left at 10; book §4.4/§4.8 "eliminate declining RS"). Evidence: RG − RC is
   a median +0.047, 4/5 positive, and RG's own loss traces to RC's flat lift displacing CLS. Expect a near-zero, noisy
   read (pair SD about 0.29). It costs about 10 cloud cell-hours and needs its own pre-registration.
3. **Not next.** More tier-edge sets (same mechanism; E0 offers no single part to key on). RS lookbacks longer than 4
   weeks while the crossover window is tied to the label: RL13's loss is the crossover inflation; decoupling the two
   would be a build, and it is low priority.
4. **Defect work, independent of the strategy question.** Decide whether to promote the #3109 raw-confirm guard (three
   phantoms in 25 arm cells). Add a one-bar-print detector (ERG, BASFY). Cap `dividends_received` (#3799). Credit
   spin-offs (#3215; SCTL is a fresh specimen). The pack items in §7.

## 7. Defects found

| # | defect | specimen and location |
|---|---|---|
| D1 | `trades.csv` `dividends_received` ignores the dividend cap; AKRCHECK criterion 2 false FAIL; pack "largest trades" and Div $ show the phantom | AKR trip in rerun `sa-T2-k3-s0-trades.csv` (8,420,256.00) against `DividendIncomeTotal` 57,248.29 (`summary.sexp`:78). Code: `trade_dividends.ml` `received`, written by `trades_stream.ml` `_dividend_cell`. Issue #3799 |
| D2 | Two tickers for one company held at once | ELME/ELMES 2020-02-11→02-24, T2 k3 rerun (`sa-T2-k3-s0.v6diff-S3.log`) |
| D3 | #3109 phantom split rescales (adjusted step with no raw gap) | CORE 2014-06-27 ×2 (RC k2, RG k2); PNY 2004-11-01 ×2 (T2 k2); DPM 2004-04-19 ×1.10526 (RC k3). `<cell>-splits.csv`; bars `data/C/E/CORE`, `data/P/Y/PNY`, `data/D/M/DPM` |
| D4 | Suspect: DPM bars fall about 78 % on 2004-04-21 and stay down, the adjusted close collapses too, and volume does not rise (unrecorded split or splice) | `data/D/M/DPM/data.csv`; RC k3 trip −79.3 % |
| D5 | One-bar vendor print about 4.4× the neighbours on about 100× volume | ERG 2005-05-03 (`data/E/G/ERG/data.csv`); T2 k0 ERG-wein-197, w −0.059 |
| D6 | Vendor split date 8 days before the raw step: split 2007-05-08 ×2 in `splits.csv`, raw halves 2007-05-16 | NXY; T4/S3 k0 exit 2007-05-07; T4 pack "+100 % after exit" |
| D7 | Spin-off not credited (#3215 class) | SCTL 2019-11-22, factor 1.115; T4 k4 NAV −2.05 % that day; trip +61.9 % against +78.3 % adjusted |
| D8 | #3760: SPY plotted from $1M against NAV from $100k | all six packs (equity chart, Eras end labels 10× low) |
| D9 | Pack defects | NLC no-bar exit against "0 no-bar fills"; n/a drawn as 0 (R4/R5, n/a cards "$0k", ODSY "13 wk after 0 %"); stop-width all-clear against check 11 (27–31 fails); Opened column omits open positions; "Best exits" caption; 2026 hindsight rows; reopen table counts Neutral as closed (RL13); broken or clipped macro card (RC, RL13, T4); T2 loss-cutting 5 % row = 6 % row; T2 PBR-A stop basis (50 % below E labelled 0.1 %); SUPR_old2 1,562.77× volume (T4, RL13); ISCO factor-150 basis (RL13) |
| D10 | PREREG expectation wrong: BASFY-free S3 equals udr-S3 on k0, differs only in `position_id` on k1, and has a real +0.06 path change on k2 | §1.1 |
| D11 | E0's `topn.tsv` was missing from k0's `private-manifest.md5` (fixed in this PR) | `results/k0/private-manifest.md5` |
| D12 | Suspect, unconfirmed: SK has 8 zero-volume days of 180 (as in score-floor-2) | RG A k1, RC/T2 D |

## 8. Sources

Paths are relative to `dev/experiments/`. "Private" means the trading-results repo at the same path and the commit
given in the header.

| figures | file |
|---|---|
| Δ, log NAV, total return, max DD per cell; tripwires; LIVE, RGGATE, RLLABEL; EXTRACT (placed, skips, cascade < 20 / = 0, RS mix); image pins; SC_SHA; SRC_ALLOW; AKRCHECK | `scoring-axes-2026-12-07/results/kK/chain-kK.log`; `scoring-axes-akr-rerun-2026-12-07/results/kK/chain-kK.log` |
| final NAV, CAGR, max DD, Ulcer, Sharpe, Calmar, DividendIncomeTotal | `…/results/kK/sa-<cell>-kK-s0-summary.sexp` (reruns from the AKR directory) |
| V6 per pair; the ELME/ELMES twin | `…/results/kK/sa-<arm>-kK-s0.v6diff-S3.log` |
| AKRCHECK counts and the AKR dividend figures | `scoring-axes-akr-rerun-2026-12-07/results/kK/sa-<arm>-kK-s0.akrcheck.log` |
| E0 parts gate | `scoring-axes-2026-12-07/results/k0/sa-E0-k0-s0.parts.log` |
| `No_structural_stop` per year and period | `…/results/kK/sa-<cell>-kK-s0-nss.tsv` |
| trades md5 | `…/results/kK/sa-<cell>-kK-s0-trades.md5.txt` |
| w, Net, cohorts A/D/shared, measures 3 and 7, doublers, tails, perturbations, monster events | private `…/results/kK/sa-<cell>-kK-s0-trades.csv`, joined on `position_id` to private `…-entries.tsv` (manifest) |
| placed longs by period, RS labels of placed longs, liveness joins | private `…-entries.tsv` |
| Δ_BW, period Δ, leave-one-year-out, drawdowns by period and window, Ulcer by period, exposure, regime accrual, 2008 returns, NAV on event days | private `…-equity_curve.csv` |
| macro regime per Friday | private `…-macro_trend.sexp` (manifest) |
| cascade counts | private `…-cascade.tsv` (manifest) |
| applied split factors (CORE, PNY, DPM) | private `…-splits.csv` |
| E0 shares, gradients, held-part strata, composition, cut-in-a-tie, CLS/MMYT Friday lists | private `scoring-axes-2026-12-07/results/k0/sa-E0-k0-s0-topn.tsv` (manifest) |
| bar specimens (CORE, PNY, DPM, ERG, NXY, SCTL, SK, SPY regime) | local bar store `data/<X>/<Y>/<SYM>/{data,splits,dividends}.csv` |
| BASFY-free S3 against udr-S3 (k1 id-only, k2 path) | private `universe-depth-rerun-2026-11-26/results/kK/udr-S3-kK-s0-trades.csv` |
| pack bullets and pack defects | private `scoring-axes-2026-12-07/review-pack/<ARM>/site/` |
| code cited for D1 | `trading/trading/backtest/lib/trade_dividends.ml`, `trades_stream.ml` |
