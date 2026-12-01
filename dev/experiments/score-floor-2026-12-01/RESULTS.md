# Score floor (buy only score ≥ 95 / ≥ 96), K=5: result

The run kit is in `README.md`, the pre-registration in `PREREG.md` (1033bbf10, #3769). Draft by `results-analyst`; reviewed by
`qc-results`. Price-bearing files and the review packs are in the private results repo at the same path (commit 106d2bf).

**Result: HARM, both arms.**
- **F95** (score ≥ 95): the paired Δ = ln(F95/S3) is −0.962, −0.767, −0.497, −0.360 and −0.462 on k0 to k4. The median is
  **−0.497**: F95 ends at 0.61× S3's NAV (range 0.38–0.70×) and gives up 2.0 pp of CAGR (range 1.5–3.9). It is below S3 on all
  five seeds.
- **F96** (score ≥ 96): −1.622, −1.255, −0.976, −0.855 and −1.024. The median is **−1.024**: 0.36× S3's NAV (range 0.20–0.43×)
  and 4.1 pp of CAGR (range 3.4–6.6). It is below S3 on all five seeds.
- **Drawdown.** Max drawdown falls on the median (−2.07 pp for F95, −3.32 pp for F96). That is only because S3's two deepest
  2021–23 drawdowns (k0 43 %, k1 38 %) are not repeated. Ulcer is level, and time under water is longer (§4.8).
- **Where the loss sits.** It is outside the bear-and-reopen windows: Δ_BW median −0.136 (F95) and −0.049 (F96), against a
  Δ_rest of −0.448 and −1.053.

**Why.** At the record configuration the score does not rank payoff, and a floor above 90 deletes a whole class of entries by
construction.
- **The excluded class.** A long scores at most 90 unless it is a Stage 1→2 breakout or in its first four weeks of Stage 2.
  The later-Stage-2 names that the virgin-crossing arm re-admits therefore never reach 95. In S3 they are 15 % of round trips.
  They earn the highest mean w per trip (+0.87 % of NAV, against +0.37 % for early Stage 2 and +0.12 % for breakouts), and they
  hold 14 of S3's 41 doublers.
- **Shorter lists, idle cash.** With that class and most early-Stage-2 names gone, the list is shorter than 20 on 57 % (F95)
  and 87 % (F96) of the Fridays S3 could buy on. The book holds 4.0 / 2.7 positions instead of 5.2. Invested share, F95 / F96
  against S3:
  - Bullish tapes: 50 % / 35 % against 64 %.
  - Neutral tapes: 25 % / 16 % against 42 %.
  - Bearish tapes: 13 % / 7 % against 18 %.
  - By period: §4.1.

  Nearly all of the median loss accrues on Bullish-read days (F95 −0.484 of −0.497; F96 −0.999 of −1.024).
- **What the freed cash buys.** It goes mostly to names S3 had skipped for cash (94 % of F95's added trips). They earn no more
  per trip than what the floor removed, and there are fewer than half as many.
- **Signatures named by the PREREG.**
  - **Fewer tail draws.** Cohort D holds 5 doublers per seed to cohort A's 1, and D's ten largest trips carry all of D's Σw.
  - **Idle cash.** Bullish exposure is lower, and T-bill interest is 13–14 % (F95) and 23 % (F96) of final NAV, against
    8–10 %.
  - **Not a lost brake.** The floor tightens the brake. That helps in 2000–03 (+0.04 / +0.07, 5/5), but it costs at the 2009
    and 2023 reopens, where S3's sub-floor entries (ODSY, CLS, MMYT) were among its largest winners.

**Consequence, per the PREREG.**
- Each arm closes. Do not revive a floor at 95 or 96 without a new mechanism argument.
- One floor value is a point, not a surface (mechanism-validation-rigor check 5). The structural fact in §4.2 holds for every
  floor above 90, but it is a fact about the score, not a measured effect at those floors.
- `min_score_override` stays as a screener ablation axis (default `None`).
- No live-picks change.

## 1. The rule, applied as written (PREREG at 1033bbf10, unchanged since)

The PREREG's "Evidence before this run" figures (the C3-based cut scores, the 60 % / 88 % binding share, the S3 trip shares)
are context only. The rule uses none of them, and no number in this read comes from them: measure 6 and the doubler counts
are re-measured on this run's own artifacts (§1.7, §4.2).

### 1.1 Validity

| check | k0 | k1 | k2 | k3 | k4 | source |
|---|---|---|---|---|---|---|
| S3 tripwire (trades.csv md5 = udr-S3) | MATCH, 573 lines | MATCH, 557 | MATCH, 571 | MATCH, 588 | MATCH, 585 | `results/kK/chain-kK.log` |
| V6, F95 vs S3 / F96 vs S3 | exit 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | 0 / 0 | `chain-kK.log` PAIR lines, `*.v6diff-S3.log` |
| LIVE F95: differing placed longs (S3-only / F95-only) | 377 (266 / 111) | 375 (270 / 105) | 379 (275 / 104) | 372 (281 / 91) | 388 (281 / 107) | `chain-kK.log` LIVE lines |
| LIVE F96 (S3-only / F96-only) | 540 (440 / 100) | 520 (425 / 95) | 515 (431 / 84) | 537 (450 / 87) | 546 (448 / 98) | same |
| floor line in `params.sexp` (absent in S3) | (95) / (96) | same | same | same | same | `chain-kK.log` FLOOR lines; `sf-<arm>-kK-s0-params.sexp` |
| validators (3 cells) | exit 0 | exit 0 | exit 0 | exit 0 | exit 0 | `*.validator.log` |

- **Seeds and liveness.** All five seeds are valid for both arms, so the four-valid-seed clause does not apply. Both arms are
  live on 5/5 seeds. The LIVE counts measure divergence and are not how often the floor acts; that is measure 6 (§1.7).
- **Universe.** Every cell uses the PIT `pit-v13` top-3000 schedule; nothing here rests on sp500. The same four names are
  ABSENT in every cell (DNGFF, HLAN, MDFI, SYNI; `sf-<arm>-kK-absent.txt`). PREFLIGHT_OK reports a universe_size of 9,583 on
  every seed.
- **One build, one image.** All fifteen cells built from SC_SHA 1033bbf10. They ran on `ghcr.io/dayfine/trading-ci:latest`,
  pinned at `sha256:11be20ea9dd4` (IMAGE_PIN lines). That digest differs from gate-before-cap's (`3f6295d1efe4`; k3
  `5e93d624a7a6`). The S3 tripwire matched on every seed, so the control reproduces on this image.
- **Session record.**
  - `chain-k1.log` records `ABORT: pull-dir v13pit-12710` at 06:41:36Z and a relaunch at 06:41:47Z, before any cell ran.
  - `chain-k0.log` starts at 07:55:24Z, 47–77 minutes after the other four seeds (k1–k4 started at 06:38 / 06:48 / 06:58 /
    07:08Z). The dispatcher's record says k0's first session aborted on an R2 download before any cell ran; that session's
    log is not committed.
  - Either way no cell had run, and the tripwire matched afterwards. All five seeds are valid.
- **Runtime**, reported and not judged (RESULT lines): S3 6,309–8,304 s, F95 5,982–8,181 s, F96 5,898–7,791 s.

### 1.2 Paired Δ, ΔDD and the decision row

**F95 vs S3**

| seed | S3 ln(final/initial) | F95 | Δ | F95/S3 final NAV | S3 max DD % | F95 max DD % | ΔDD pp | S3 Ulcer | F95 Ulcer |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 2.6422 | 1.6798 | −0.9624 | 0.38 | 43.01 | 31.36 | −11.64 | 14.69 | 12.03 |
| k1 | 2.2591 | 1.4924 | −0.7667 | 0.46 | 38.15 | 31.96 | −6.19 | 13.61 | 12.39 |
| k2 | 1.9667 | 1.4694 | −0.4974 | 0.61 | 32.10 | 30.03 | −2.07 | 11.46 | 11.75 |
| k3 | 1.8519 | 1.4915 | −0.3604 | 0.70 | 29.56 | 32.33 | +2.77 | 12.03 | 12.52 |
| k4 | 2.0492 | 1.5871 | −0.4621 | 0.63 | 26.16 | 31.23 | +5.08 | 10.68 | 12.05 |
| **median** | 2.0492 | 1.4924 | **−0.4974** | 0.61 | 32.10 | 31.36 | **−2.07** | 12.03 | 12.05 |

**F96 vs S3**

| seed | S3 ln(final/initial) | F96 | Δ | F96/S3 final NAV | S3 max DD % | F96 max DD % | ΔDD pp | S3 Ulcer | F96 Ulcer |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 2.6422 | 1.0205 | −1.6217 | 0.20 | 43.01 | 27.66 | −15.35 | 14.69 | 12.16 |
| k1 | 2.2591 | 1.0045 | −1.2545 | 0.29 | 38.15 | 27.75 | −10.40 | 13.61 | 12.32 |
| k2 | 1.9667 | 0.9913 | −0.9755 | 0.38 | 32.10 | 28.77 | −3.32 | 11.46 | 12.70 |
| k3 | 1.8519 | 0.9974 | −0.8545 | 0.43 | 29.56 | 29.83 | +0.28 | 12.03 | 12.88 |
| k4 | 2.0492 | 1.0255 | −1.0237 | 0.36 | 26.16 | 26.91 | +0.75 | 10.68 | 12.07 |
| **median** | 2.0492 | 1.0045 | **−1.0237** | 0.36 | 32.10 | 27.75 | **−3.32** | 12.03 | 12.32 |

- **Sources.** `results/kK/sf-<arm>-kK-s0-summary.sexp`. log_nav is cross-checked against the RESULT lines; differences of the
  four-decimal RESULT values agree to ±0.0001 (k2 F95 −0.4973, k1 F96 −1.2546).
- **CAGR, k0..k4.** S3 10.49 / 8.90 / 7.71 / 7.24 / 8.04; F95 6.55 / 5.80 / 5.70 / 5.79 / 6.17; F96 3.93 / 3.86 / 3.81 /
  3.84 / 3.95.

**The decision row is HARM for both arms.**
- F95: median Δ −0.497 ≤ −0.20, and 5/5 seeds negative.
- F96: median Δ −1.024 ≤ −0.20, and 5/5 seeds negative.
- Neither PASS row can apply, since PASS needs a median of at least +0.20.

**The result does not depend on the end date.**
- The HARM shape holds at every year-end from 2010 to 2026 for both arms (17 of the 27 year-ends), with 5/5 negative from
  2010.
- Before 2010, F95's median is about level (−0.09 to +0.04) and F96's is slightly ahead (+0.01 to +0.08). The cost starts
  with the 2009–10 reopen.
- Largest single-year changes (median):
  - 2010: −0.270 (F95, 0/5) and −0.289 (F96).
  - F96: 2013 −0.238, 2023 −0.192, 2024 −0.341.
  - F95: 2023 −0.193.
  - 2020 is positive for both (+0.159, +0.192; trace 4.5d).

### 1.3 Bear-and-reopen windows (BW), Δ_rest, leave-one-window-out

The window convention follows gate-before-cap RESULTS §1.3:
- Δ for a window is the change in ln(NAV_F/NAV_S3) from the last close before the window starts to the last close on or
  before it ends. W1 starts from the initial $100k.
- The source is the private `equity_curve.csv`; all three arms have identical date sets.

**F95**

| seed | 2000-01→2003-06 | 2007-10→2009-12 | 2022-01→2023-12 | Δ_BW | Δ_rest | without W1 | without W2 | without W3 |
|---|---|---|---|---|---|---|---|---|
| k0 | +0.037 | −0.080 | −0.173 | −0.216 | −0.747 | −0.253 | −0.136 | −0.043 |
| k1 | +0.037 | −0.027 | −0.132 | −0.121 | −0.645 | −0.158 | −0.095 | +0.011 |
| k2 | +0.037 | −0.082 | −0.004 | −0.049 | −0.448 | −0.086 | +0.033 | −0.045 |
| k3 | +0.014 | +0.004 | −0.154 | −0.136 | −0.224 | −0.150 | −0.141 | +0.018 |
| k4 | +0.026 | −0.059 | −0.127 | −0.160 | −0.302 | −0.185 | −0.101 | −0.033 |
| **median** | +0.037 | −0.059 | −0.132 | **−0.136** | **−0.448** | −0.158 | −0.101 | −0.033 |

**F96**

| seed | 2000-01→2003-06 | 2007-10→2009-12 | 2022-01→2023-12 | Δ_BW | Δ_rest | without W1 | without W2 | without W3 |
|---|---|---|---|---|---|---|---|---|
| k0 | +0.047 | −0.056 | −0.126 | −0.135 | −1.487 | −0.182 | −0.079 | −0.009 |
| k1 | +0.115 | −0.013 | −0.083 | +0.019 | −1.274 | −0.096 | +0.033 | +0.102 |
| k2 | +0.098 | −0.061 | +0.041 | +0.077 | −1.053 | −0.021 | +0.139 | +0.037 |
| k3 | +0.006 | +0.027 | −0.104 | −0.071 | −0.784 | −0.077 | −0.098 | +0.033 |
| k4 | +0.072 | −0.048 | −0.073 | −0.049 | −0.975 | −0.122 | −0.001 | +0.024 |
| **median** | +0.072 | −0.048 | −0.083 | **−0.049** | **−1.053** | −0.096 | −0.001 | +0.033 |

- **Window signs.** W1 is positive on 5/5 seeds in both arms. W2 is negative on 4/5 in both. W3 is negative on 5/5 for F95
  and 4/5 for F96.
- **Δ_rest is negative on 5/5 in both arms** and carries most of each Δ.
- **Leave-one-out.** The leave-one-out columns are description only: whichever window is dropped, the median Δ_BW stays
  between −0.16 and +0.03.
- **PASS clause on Δ_BW (moot under HARM).** F95's median Δ_BW (−0.136) would fail the PASS clause (≥ −0.10); F96's
  (−0.049) would meet it.
- **Entry date versus NAV accrual.** In NAV terms the windows are small. By entry date, though, the floor's cost sits largely
  in entries made inside W2 and W3, whose gains accrue after the windows close (§4.3).

### 1.4 Floor clause

- F95 k3 (−0.360) is the only |Δ| under 0.45; every other |Δ| in either arm is at least 0.46.
- The clause makes an untraced Δ inside the floor description only, and says that HARM reads the raw Δ. F95's count is
  therefore 5/5 negative either way.
- In the mirror sense k3's Δ is accounted for by the floor's own trades: Net −0.614 ≤ 0.5Δ, and the sub-floor trips of
  cohort D alone carry +0.940.

### 1.5 Trace test

**Method.**
- w = realized P&L ÷ the arm's own NAV on the entry date.
- Inputs: private `trades.csv` and `equity_curve.csv`, joined on position_id to `entries.tsv`.
- Open positions are marked at the final price, with their position_id taken from the private `trade_audit.sexp.gz`: S3 4–6,
  F95 5–6, F96 6 per seed, every one mapped.

**F95**

| seed | Δ | Σ_A, F95-only trips (n; open part) | Σ_D, displaced S3 trips (n; open part) | Net = Σ_A − Σ_D | D entries scored < 95: n (share; Σw) | traced? |
|---|---|---|---|---|---|---|
| k0 | −0.962 | +0.168 (93; +0.057) | +1.464 (227; +0.000) | −1.295 | 206 (91 %; +1.494) | no |
| k1 | −0.767 | +0.402 (88; −0.001) | +1.668 (220; +0.024) | −1.266 | 191 (87 %; +1.656) | no |
| k2 | −0.497 | +0.314 (89; +0.009) | +0.886 (225; +0.033) | −0.572 | 198 (88 %; +0.810) | no |
| k3 | −0.360 | +0.299 (74; +0.057) | +0.913 (233; +0.000) | −0.614 | 208 (89 %; +0.940) | no |
| k4 | −0.462 | +0.482 (87; −0.001) | +1.162 (234; +0.087) | −0.680 | 208 (89 %; +1.135) | no |

**F96**

| seed | Δ | Σ_A, F96-only trips (n; open part) | Σ_D, displaced S3 trips (n; open part) | Net = Σ_A − Σ_D | D entries scored < 96: n (share; Σw) | traced? |
|---|---|---|---|---|---|---|
| k0 | −1.622 | +0.128 (91; +0.045) | +2.211 (375; +0.000) | −2.083 | 363 (97 %; +2.242) | no |
| k1 | −1.255 | +0.436 (83; +0.020) | +2.022 (349; +0.033) | −1.586 | 337 (97 %; +2.066) | no |
| k2 | −0.976 | +0.482 (76; +0.044) | +1.574 (356; +0.033) | −1.092 | 347 (97 %; +1.593) | no |
| k3 | −0.855 | +0.242 (77; +0.045) | +1.328 (375; +0.000) | −1.086 | 368 (98 %; +1.348) | no |
| k4 | −1.024 | +0.539 (83; +0.020) | +1.822 (379; +0.096) | −1.283 | 365 (96 %; +1.858) | no |

- **No seed is traced (0/5 in each arm),** because "Δ_k > 0" fails on every seed. The PREREG makes the trace a clause of PASS
  only ("it never turns a HARM or an INCONCLUSIVE into anything else, and a negative Δ is read without it"). It does not
  touch either HARM.
- **Mirror check, description only.** Net ≤ 0.5Δ on 5/5 seeds in both arms, and |Net| exceeds |Δ| on every seed. The
  difference is mostly the T-bill interest the idle cash earns (§4.4).
- **PREREG-required count.** 87–91 % (F95) and 96–98 % (F96) of cohort D's entries scored below the arm's floor. These are
  the trips most directly attributable to it, and they carry all of D's Σw. The at-or-above-floor rest of D (7–29 trips per
  seed) nets −0.04 to +0.08.

### 1.6 Walk of the five largest-|w| names in cohorts A and D

**Scope.** The PREREG walks the five largest-|w| names of cohort A and of cohort D, for each F arm and seed.
- The union is 23 trips of 22 names; no losing trip reaches any top five.
- Each trip was checked against the local bar store:
  - entry and exit fills inside their day's raw range;
  - trade return against adjusted-close return;
  - one-day moves above 40 %;
  - zero-volume days in the hold.

| name (cohort; arm, seeds) | result |
|---|---|
| ADMA (D; F96 k0/k2–k4), APPS (A; both arms, k1/k2/k4), CLS (D), FCNCA (A), FOSL (D), GDI1 (A), LAD 2012-08-21 (A; F95) and LAD 2012-08-13 (D), LGND (D; F96), LOMA (A; F96), MMYT (D), MSTR (D), NFLX (D; k1), PEGA (D), RGLD (A), SKX (A), TLND (A) | Clean: fills inside their ranges, no unexplained day above 40 %, no zero-volume day. |
| NAVBQ (A; F95 k4) | Clean. Trade return +47.1 % against adjusted-close +35.4 %, explained by the fills against the closes. |
| SAGE (A; F96) | Clean. One ×1.70 day on 2017-12-07 on heavy volume: a real event. |
| ODSY (D), OPSW (A; F95 k3) | Delisting exits dated the day after the last bar, at the last close: the #2672 guard, not a defect. |
| OKE (A; F95 k2) | The ONE Gas spin-off is applied as a split with factor 1.14286, against 1.1422 in the store's `splits.csv` (2014-02-03). Entry is carried in the post-adjustment basis. V13 display class; no P&L effect. |
| **SK (D; top five on k2/k3, in D on k0/k4 too)** | **Suspect series, not confirmed** (§7, D1). 23 zero-volume days in 2010–11 (8 in the hold) and 182 consecutive identical OHLCV rows in its history. Meanwhile pit-v13 ranks it 431 / 472 / 238 by ADV in 2009 / 2010 / 2011. |

**Cap clause.** No confirmed defect sits among cohort A's five in either arm, so the clause does not apply. It also could not
lift a HARM.

**Bounding check for D (SK).**
- SK is unconfirmed but bounded anyway.
- Its w is removed on the seeds where S3 held it (k0, k2, k3, k4; w +0.080 to +0.082). The Δ then become:
  - F95: −0.881, −0.767, −0.415, −0.279, −0.382 (median −0.415, 5/5 negative).
  - F96: −1.540, −1.255, −0.893, −0.773, −0.943 (median −0.943, 5/5 negative).
- Neither arm can leave its row, so no rerun is due.

### 1.7 Measures 1–8 (per arm, median over seeds; S3 / F95 / F96)

| measure | whole run | 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|---|
| 1. ln(final/initial) | 2.049 / 1.492 / 1.005 | 0.371 / 0.326 / 0.422 | 1.033 / 0.545 / 0.161 | 0.732 / 0.655 / 0.422 |
| 1. paired Δ, F95 (seeds positive) | −0.497 (0/5) | −0.045 (0/5) | −0.472 (0/5) | −0.078 (2/5) |
| 1. paired Δ, F96 | −1.024 (0/5) | +0.051 (4/5) | −0.877 (0/5) | −0.333 (0/5) |
| 2. max DD % (within period) | 32.1 / 31.4 / 27.8 | 13.5 / 13.8 / 11.0 | 24.0 / 19.0 / 12.9 | 32.1 / 31.4 / 27.8 |
| 2. Ulcer | 12.03 / 12.05 / 12.32 (summary) | 6.0 / 7.1 / 4.8 | 9.6 / 9.1 / 6.1 | 16.9 / 17.0 / 17.7 |
| 3. placed longs per year | 25.7 / 19.2 / 12.6 | 17.8 / 12.2 / 7.3 | 27.4 / 19.4 / 11.8 | 31.9 / 25.5 / 18.3 |
| 3. closed round trips | 572 / 447 / 298 | 143 / 100 / 61 | 180 / 137 / 86 | 250 / 206 / 151 |
| 3. funded doublers (closed, ≥ +100 %) | 8 / 5 / 3 | 1 / 1 / 1 | 3 / 1 / 0 | 4 / 3 / 2 |
| 3. win rate % | 39.8 / 38.3 / 35.8 | 44.1 / 41.9 / 47.5 | 47.8 / 42.3 / 36.8 | 31.6 / 32.7 / 30.5 |
| 3. median return per round trip % | −3.83 / −4.28 / −4.81 | −2.28 / −4.23 / −1.90 | −1.68 / −3.18 / −3.68 | −5.06 / −5.34 / −6.36 |
| 3. median `screener_score_at_entry` | 95 / 100 / 105 | 95 / 99 / 105 | 95 / 100 / 105 | 95 / 101 / 105 |
| 8. `No_structural_stop` skips per year | 763 / 564 / 348 | 610 / 481 / 307 | 857 / 607 / 362 | 824 / 604 / 374 |

- **Method for per-period max DD and Ulcer.** The peak resets at each period start, computed from all rows of
  `equity_curve.csv` (gate-before-cap §1.7 method). S3's figures equal gate-before-cap's.
- **Per-period figures hide F96's 2007–2015 stretch under water.** That is why F96's per-period Ulcer is below S3's in 2000–08
  and 2009–16 while its whole-run Ulcer is above it (§4.8).
- **Doublers by seed (closed):** S3 11, 8, 6, 7, 9; F95 6, 6, 5, 5, 5; F96 3, 3, 3, 3, 3.
- **Measure 3's score** is `screener_score_at_entry` on the round trips in the private trades.csv.
- **Where the other measures are:** measure 4 is §1.3, measure 5 is §4.1, measure 7 is §4.3.

**Measure 6, the floor's reach** (per seed, from `cascade.tsv`).
- There are 1,335 screening Fridays: 930 read Bullish, 169 Neutral and 236 Bearish.
- On Bearish Fridays, `long_grade_admitted` is 0 in every arm (the macro gate).

| per seed | S3 | F95 | F96 |
|---|---|---|---|
| open Fridays with `long_grade_admitted` < 20 and below S3's top-N | — (more than 20 pass on 1,097 of 1,099) | 621–624 of 1,099 (57 %): Bullish 520–523, Neutral 101 | 954 (87 %): Bullish 807, Neutral 147 |
| open Fridays with `long_grade_admitted` = 0 | 0 | 6 (Bullish 4, Neutral 2) | 29 (Bullish 17, Neutral 12) |
| median `long_grade_admitted` on open Fridays (p10–p90) | — | 17 (5–43) | 8 (2–22) |
| Fridays S3 placed a long and the arm placed none | — | 151–167 (Bullish 119–131, Neutral 28–36) | 267–282 (Bullish 219–228, Neutral 44–54) |

### 1.8 Known confounds, as they played out

- **Path effects.** Most of cohort D is the floor's own exclusion: 87–98 % of D scored below the floor and carries all of D's
  Σw. Most of cohort A is path: 94 % of F95's A trips are S3 cash skips (§4.3). Dropping twins does not change the sign
  (§4.6).
- **The floor also moves the cap.** It binds on 57 % (F95) and 87 % (F96) of open Fridays (measure 6). The PREREG names this
  confound; here it is the mechanism (§4.1).
- **Score ties and the tie seed.** The floor collapses the seed spread (§4.7).
- **One market history.** 5/5 is a consistency check, not significance. Every one of the 25 cross-seed pairings is also
  negative for each arm (§4.6).
- **BW overlap.** The windows are inherited from cap 40 and gate-before-cap, not fitted to this run.
- **Power.** The PREREG's figures describe the PASS shape, so they do not bear on a HARM.

## 2. Review packs (RV1, RV3)

**Scope.**
- Pack sites are committed privately at `dev/experiments/score-floor-2026-12-01/review-pack/{S3,F95,F96}/site/` (results repo
  commit 106d2bf) and were rendered locally.
- All 77 images were read: S3 top + 27 parts, F95 top + 25, F96 top + 22.
- The pack's `kK_nav.json` agrees with the private equity curve to within $0.50 on all 6,659 days of every arm-seed.

**What looked wrong.**
- **SPY scaling (D3).** All three packs say "both start at $1M" (#3760), but NAV starts at $100k. The Eras ratio charts
  therefore read 10× low:
  - S3 ends at 0.17 on the chart, against the bullet's 1.74×.
  - F95 ends at 0.07, against 0.67×.
  - F96 ends at 0.03, against 0.34×.
- **F96 k0 peak gain (D4).** The bullet reads "Concentrated gains at NAV peak 2018-01-26: n/a for 1 position". The position
  is WING. The pack's basis guard nulled it for a special dividend that went ex after the peak.
- **F95 breakout volume (D2).** The breakout-volume Q4 upper bound is 1,562.77, from SUPR_old2.
- **No repeat of gbc's D3.** No two parts share an md5 in any pack. `inline.html` is 49 / 42 / 34 MB.

**S3 bullets.** S3's `trades.csv` is byte-identical to udr-S3 (and gbc-S3) on all seeds. Its bullets are therefore the
udr-S3 bullets, addressed in `../universe-depth-rerun-2026-11-26/RESULTS.md` §RV3, and none changes. One S3 card bears on this
run:
- The screener-score quartile card puts Q4 (scores 101–120) as the only quartile with negative net, with an average trade of
  +2.7 % against Q3's +7.4 %.
- *Confirmed* by §4.2's tier table.

**F95 bullets** (k0 pack; confirmed / refined / not traced):
1. Headline: +436 %, CAGR 6.6 %, max DD −31.4 %, Sharpe 0.41, 452 trades, PF 1.42, beats SPY in 11 of 27 years. *Confirmed*
   (§1.2).
2. Seed spread +335 % to +436 %. *Confirmed*: 1.47–1.68 log, about a quarter of S3's range (§4.7).
3. "Eroded 2009–2012 (1.99→1.26×): mostly in cash through rebounds (17 % invested), also in cash while the market rose
   (30 %)". *Confirmed*.
   - 2009–16 carries −0.472 of the −0.497 median Δ.
   - In 2010, F95 was 18 % invested on non-Bearish days against S3's 76 % (§4.1, trace 4.5b).
4. 2010-08 gate reopen: 6 of 13 entries, +3.5 % against SPY +17.9 % (S3's pack: +17.8 %). *Confirmed*. F95's 2010 median list
   was 12.5 names against S3's 200.5.
5. Year table: 2009 1 % invested, 2010 19 % (−3.5 %), 2023 18 %. *Confirmed* (§4.1).
6. Average invested 42 %, 4.2 positions. *Confirmed* (k0; the medians over seeds are 40.4 % and 4.0).
7. Worst three-year stretch 2023–2025. *Confirmed*: every F95 seed's max-DD trough is 2023-10-27.
8. Screener-score card: Q1 is all score 95, and Q4 (105–120) is the lowest quartile. *Confirmed*: inside F95 the 95 tier
   out-earns the ≥ 96 tier (§4.2).
9. Breakout-volume Q4 bound 1,562.77. *Confirmed* as a data residue (SUPR_old2, D2).
10. Trade-overlap card 354 / 138 / 39 (S3: 346 / 326 / 182), yearly spread about 0. *Confirmed* (§4.7).
11. V13 includes HCSG 2010-10-05 (3:2 split basis). Pre-existing V13 display class (§7).
12. Eras vs SPY: built 2000–02, eroded 2003–07, built 2008, eroded 2009–12, built 2013–15, eroded 2016–19, built 2020,
    eroded 2021–26; the ratio ends at 0.67×. *Confirmed*, and placed against the paired read. Each leg's Δ vs S3 is taken
    year-end to year-end from the private `equity_curve.csv` (median over seeds, seeds positive):
    - 2003–07, "mostly in cash through rebounds" at 16 % invested: Δ −0.066 (0/5). *Confirmed*: the macro gate's cash, which
      S3's pack also shows for 2003–05. The floor adds a small paired loss on top.
    - 2009–12: Δ −0.401 (0/5). This is item 3.
    - 2016–19, "holdings lagged … not an exposure effect": Δ −0.096 (1/5). *Refined*: the pack's phrase is about SPY. Against
      S3 the leg is small, and 2016 belongs to the 2009–16 period where the loss sits.
    - 2021–26, "holdings lagged … not an exposure effect": Δ −0.250 (0/5). *Refined*: this is a second paired loss site.
      Within 2017–26 it is offset by 2017–20, where F95 gains on 4/5 seeds, so the period nets to −0.078 (2/5). Against S3 it
      is partly exposure: F95 is 56.7 % invested on 2017–26 Bullish days against S3's 65.7 % (§4.1).
13. Concentrated open gain before a drawdown: APPS at the 2021-03-12 peak (32.5 % of peak NAV, then −31.4 % to 2023-10-27),
    and ADMA at the 2024-11-26 peak (27.8 %, then −19.4 % to 2026-03-20). *Confirmed*: these are the names S3 k0 holds at
    the same peaks (udr §RV3 item 4). F95 holds APPS at the 2021 peak on 5/5 seeds against S3's 2/5, and ADMA at the 2024
    peak on 5/5 against S3's 4/5. That is why every F95 seed's max DD runs from a 2021-02/03 peak to 2023-10-27 (§4.8). How
    much of the 2021–26 paired loss is APPS's give-back is not traced.
14. Gate reopen episodes, the 2009-05 "sat out the recovery" part (0 entries in 13 weeks). *Confirmed and shared*: S3 also
    made 0 entries in those 13 weeks. Every arm held no position from 2009-04-30 to 2009-07-31, so NAV moved only by
    interest, and Δ vs S3 over the window is 0.000 on every seed in both arms. The 2009 cost starts after it: from August to
    December 2009 S3 entered 10–11 names (k0, k2) against F95's 1, Δ reaches −0.041 to −0.045 by the 2009 year-end, and
    the bulk follows in 2010–12 (items 3–4). The 2010-08 and 2011-11 reopens are item 4 and §4.1. 2025-05 (12 entries,
    invested and lagged) is the shared macro-path class that udr §RV3 item 9 records for S3.
15. Ten trades made 1.53× the realised total (S3 k0: 1.28×), and the 115 A-grade trades made about 3.0× it. *Confirmed*:
    the fat tail (`project_edge_is_the_fat_tail`), more concentrated with fewer trades.

**F96 bullets** (k0 pack):
1. Headline: +177 %, CAGR 3.9 %, max DD −27.7 %, Sharpe 0.24, 298 trades, PF 1.22, beats SPY in 7 of 27 years. *Confirmed*.
2. "Eroded 2009–2019 (2.11→0.61×): mostly in cash while the market rose (33 % invested)". *Confirmed*: 2009–16 Δ is −0.877
   (0/5), and Bullish-day exposure in 2009–16 is 29 % against S3's 64 %.
3. Flat stretches 2007-10-18 → 2015-04-29 (2,750 days) and 2021-03-12 → still below at the end (1,931 days). *Confirmed*
   (§4.8).
4. Biggest loser AMST −39.3 %. *Confirmed*. It is a NAV-scale interaction, not a defect (trace 4.5f).
5. Concentrated gains at the 2018-01-26 peak are n/a for one position. *Refined*: the position is WING, and the null is the
   pack's basis guard (D4). Moves no rule quantity.
6. Screen-week volume failures: 22 of 298 (F95 73 / 452; S3 98 / 572). *Confirmed*, descriptive.
7. Faithfulness grade A on 253–255 of 298 trades (85 %), against S3's 74 %. *Confirmed*. The stricter floor makes entries more
   textbook and the book poorer (§5).
8. Trade-overlap card 289 / 15 / 2; the seed-specific trades are all small losers. *Confirmed* (§4.7).
9. Eras vs SPY: built 2000–02, eroded 2003–07, built 2008, eroded 2009–19, built 2020, eroded 2021–26; the ratio ends at
   0.34×. *Confirmed*, placed against the paired read as for F95:
   - 2003–07, cash through rebounds at 12 % invested: Δ −0.041 (2/5). *Confirmed*: this is the shared macro gate, and the
     paired loss is near zero.
   - 2009–19 is item 2.
   - 2021–26, "holdings lagged while the market rose" at 41 % invested: Δ −0.438 (0/5). *Refined*: against S3 this is a real
     loss, and it is exposure as much as picks. F96 is 41.7 % invested on 2017–26 Bullish days against S3's 65.7 % (§4.1).
10. Concentrated open gain before a drawdown: APPS at the 2021-03-12 peak (32.5 % of peak NAV, then −27.7 % to 2025-03-04).
    *Confirmed*: F96 holds APPS at that peak on 5/5 seeds against S3's 2/5. Every F96 seed's max DD runs from a 2021-02/03
    peak to 2025-03-04 (k3: 2025-05-13; §4.8).
11. Gate reopen episodes: 2009-05 "sat out the recovery". *Confirmed and shared*, exactly as F95 item 14: no arm held a
    position, Δ over the window is 0.000, and from August to December 2009 F96 entered 1 name against S3's 10–11. The 2010-08
    reopen (5 entries in 13 weeks, +0.0 %) is the F96 counterpart of F95 item 4. 2011-11 and 2025-05 are the shared
    macro-path class.
12. Worst three-year stretch 2023–2025, −0.5 % while SPY made +85.5 %. *Confirmed* as a paired loss: Δ over 2023–25 is
    −0.557 (0/5), close to 2009–12's −0.530. F96 holds ADMA at the 2024-11-26 peak on 0/5 seeds against S3's 4/5, and its
    2017–26 Bullish exposure is 41.7 % against 65.7 %. Both fit the loss; the split between them is not traced.
13. Ten trades made 2.6× the realised total (F95 1.53×, S3 1.28×), and the 68 A-grade trades made about 4.8× it. Cash
    interest is 0.82× the realised trade P&L. *Confirmed*: the fat tail, more concentrated still. Idle cash earns almost as
    much as the trading does (interest is 23 % of final NAV, §4.1).

**Pre-existing classes, both F arms** (k0 counts, F95 / F96 / S3). S3's pack prints the same bullets, which udr §RV3 items
6–8 cover. Each count scales with the number of entries, and nothing here is new from the floor:
- initial stop under 2 % below E: 12 / 13 / 13 trades;
- E 10 % or more below the decision close: 7 / 7 / 13;
- trail never raised with basis factor ≥ 1.05 (#2982): 66 / 40 / 85;
- fill-week volume under 2×: 414 of 452 / 279 of 298 / 525 of 572;
- filled from above: 62 / 50 / 111;
- 4 % fallback stop: 0 / 0 / 0 (`require_structural_stop true`);
- stop exits filled more than 0.5 % beyond the stop: 60 of 247 / 37 of 176 / 76 of 295 (24 / 21 / 26 %); D/F losers that
  then moved ≥ 15 % the trade's way: 107 / 73 / 131;
- Saturday fills: 0 / 0 / 0.

The one difference is "2 sold at an open after the day the stop traded" in each F arm, against 0 in S3. It is *not traced*:
two trades per arm, and it moves no rule quantity.

**Seen by eye, not flagged by the pack:** the near-identical F96 seed panels (the tie collapse, §4.7). SK's flat,
zero-volume bars (D1) were found in the bar walk, not in the pack.

## 3. Verdict

**HARM, both arms.**
- F95: median −0.497 log (0.61× final NAV), 5/5 negative.
- F96: median −1.024 (0.36×), 5/5 negative.
- Both are HARM-shaped at every year-end from 2010.
- Economic in size: −2.0 and −4.1 pp of CAGR over 26 years.

**What this design can claim.** At the record configuration (live size 100k, pit-v13 top-3000, 2000–2026), a strict screener
floor at score 95 or 96 costs return. The cost is attributed (§4):
- The floor removes the virgin re-admission class and most early-Stage-2 entries, which carry the tail.
- The shortened list leaves cash idle in Bullish tapes.

It survives the twin windows, D's sub-floor split, SK's removal, every end date from 2010, and every cross-seed pairing
(§4.6).

**What it cannot claim.**
- **That every score floor harms.** Two points were tested (check 5). What extends beyond them is a structural fact about
  the score: any floor above 90 excludes the re-admission class (§4.2).
- **That the score carries no information.** Per-trip payoff falls with score here, but that is measured at one weight set
  with the re-admission arm on.
- **A clean split between "fewer tail draws" and "idle cash".** They are one event: the excluded trips were the tail, and the
  arm had nothing to buy in their place. The count/quality split in §4.3 depends on which mean it is taken at.
- **Significance beyond "5/5 on one history".**
- **Anything about other book sizes.** Sizing, cash and position caps were held at the record's values; AMST (trace 4.5f)
  shows the ADV cap interacting with NAV.

**Consequence (PREREG HARM row).**
- Close both arms. Do not revive a floor at 95 or 96 without a new mechanism argument.
- Signatures: fewer tail draws and idle cash, not a lost brake.
- `min_score_override` stays (default `None`; screener ablation axis).
- The picks are unchanged.

## 4. Why the floors lose

### 4.1 The book: same position size, fewer positions, less exposure in every tape

**Sizing.** Every ticket is sized to the same risk: the median position is 8.5–8.7 % of NAV for S3 and F95, and 9.1–9.2 % for
F96. The floor changes how many positions the book holds, not how big they are. The average book holds 5.2 / 4.0 / 2.7
positions (S3 / F95 / F96).

**Exposure** (median over seeds of each seed's mean invested %, S3 / F95 / F96):
- Every trading day is classified by the latest Friday read before it, as in gate-before-cap §4.1.
- Sources: private review-pack `kK_nav.json` and `macro_trend.sexp`. Day counts are Bullish / Neutral / Bearish.

| slice (days) | all | Bullish | Neutral | Bearish |
|---|---|---|---|---|
| whole run (6,659: 4,642 / 848 / 1,169) | 52.9 / 40.4 / 27.8 | 63.8 / 50.2 / 35.3 | 42.1 / 25.2 / 16.4 | 17.6 / 12.5 / 6.5 |
| 2000–08 (2,263: 1,071 / 375 / 817) | 39.7 / 28.4 / 20.3 | 61.6 / 44.8 / 33.5 | 31.0 / 21.9 / 15.9 | 15.3 / 9.3 / 5.0 |
| 2009–16 (2,014: 1,603 / 221 / 190) | 59.7 / 42.5 / 25.9 | 63.8 / 46.9 / 29.1 | 55.8 / 26.0 / 15.2 | 22.4 / 23.4 / 11.2 |
| 2017–26 (2,382: 1,968 / 252 / 162) | 60.2 / 51.4 / 36.8 | 65.7 / 56.7 / 41.7 | 44.3 / 29.9 / 18.0 | 19.9 / 16.8 / 8.5 |
| inside BW (1,946: 554 / 415 / 977) | 21.1 / 12.8 / 7.1 | 32.6 / 16.4 / 9.8 | 24.1 / 16.3 / 9.5 | 13.9 / 9.1 / 4.7 |
| outside BW (4,713: 4,088 / 433 / 192) | 66.2 / 51.8 / 36.4 | 68.4 / 54.8 / 38.8 | 58.7 / 33.3 / 22.9 | 34.3 / 29.7 / 15.9 |

The floors cut exposure in almost every regime and period; 2009–16 Bearish (190 days) is the one cell where F95 is level with
S3. The largest absolute cut is in Bullish tapes (−14 / −29 pp), where most of the run's days and nearly all its gains are.

**Where the paired loss accrues.**
- Daily changes of ln(NAV_F/NAV_S3) are summed by the read in force.
- Values are medians over seeds; the number of positive seeds is in brackets.

| slice | F95 Bullish | F95 Neutral | F95 Bearish | F96 Bullish | F96 Neutral | F96 Bearish |
|---|---|---|---|---|---|---|
| whole run | −0.484 (0/5) | −0.050 (1/5) | −0.050 (1/5) | −0.999 (0/5) | −0.076 (1/5) | −0.009 (2/5) |
| 2000–08 | −0.033 (0/5) | +0.009 (3/5) | −0.032 (1/5) | +0.024 (3/5) | +0.028 (4/5) | +0.010 (3/5) |
| 2009–16 | −0.366 (0/5) | −0.069 (0/5) | −0.036 (0/5) | −0.745 (0/5) | −0.073 (0/5) | −0.038 (0/5) |
| 2017–26 | −0.115 (2/5) | −0.013 (2/5) | +0.017 (5/5) | −0.364 (0/5) | −0.009 (2/5) | +0.024 (5/5) |
| inside BW | −0.150 (0/5) | +0.007 (5/5) | −0.023 (2/5) | −0.132 (0/5) | +0.036 (5/5) | +0.034 (5/5) |
| outside BW | −0.401 (0/5) | −0.053 (1/5) | −0.033 (1/5) | −0.940 (0/5) | −0.113 (0/5) | −0.044 (1/5) |

- **Bullish-read days carry nearly all of the median Δ.** The loss is concentrated in 2009–16.
- **The brake exists and is small.** Inside BW on Neutral and Bearish days, F96 gains on 5/5 seeds, and F95 on Neutral days
  (5/5). It is worth a few hundredths of a log.
- **Perturbation.** Classifying Fridays only, each by its own read, gives the same picture. S3 / F95 / F96: Bullish 64.2 /
  50.3 / 35.2, Neutral 40.7 / 24.7 / 16.4, Bearish 18.4 / 13.3 / 7.2.
- **Idle cash earns T-bill interest.** `cash_interest_total` is 8.0–10.2 % of final NAV for S3, 12.9–14.3 % for F95 and
  22.8–23.5 % for F96 (summary).
- **Concentration rises.** Position HHI is 0.24–0.28 / 0.32–0.35 / 0.44.

**Two years that show it.**
- Non-Bearish Fridays only.
- "List" is the median `long_grade_admitted`; the other columns are averages over seeds.
- Sources: `cascade.tsv`, `entries.tsv`, `kK_nav.json`.

| year | arm | list | longs placed | Fridays with no placement | invested |
|---|---|---|---|---|---|
| 2010 | S3 | 200.5 | 38.2 | 24.0 | 76.4 % |
| 2010 | F95 | 12.5 | 19.2 | 33.2 | 18.1 % |
| 2010 | F96 | 7.0 | 11.0 | 40.0 | 10.1 % |
| 2023 | S3 | 187 | 26.2 | 30.4 | 42.9 % |
| 2023 | F95 | 14 | 13.8 | 39.2 | 18.3 % |
| 2023 | F96 | 6 | 7.0 | 44.0 | 6.5 % |

### 4.2 What the floor removes: the re-admission class by construction, and the score does not rank payoff

**How the long score is built.** It comes from `trading/analysis/weinstein/screener/lib/screener_scoring.ml`
(`default_scoring_weights`, `_stage_long_signal`), with continuous overhead supply armed at 30 by
`weinstein_strategy_config_defaults.ml` (`bundle_w_overhead_supply`):
- Stage points:
  - 30 for a Stage 1→2 breakout;
  - 15 for the first four weeks of Stage 2;
  - nothing for a later Stage 2 name (the continuation weight is 0).
- Volume: up to 20.
- RS: 30 for a crossover, 20 for rising, 10 for positive.
- Overhead supply: up to 30.
- Sector: ±10.

**The consequence.** A later-Stage-2 name scores at most 20 + 30 + 30 + 10 = **90**.
- At the record configuration, such names are bought only through the virgin-crossing re-admission arm
  (`virgin_crossing_readmission = true`, `weinstein_strategy_config.ml:243`; continuation buys off).
- **Any floor above 90 excludes that whole class.**
- At 96, an early-Stage-2 name also needs the RS crossover, because with RS only rising its maximum is 95.

**S3's round trips by stage class** (pooled over five seeds; w in % of NAV at entry; components from `cascade_rationale` in
the private `trade_audit.sexp.gz`):

| class (score range) | trips per seed (share) | mean w | median w | win rate | doublers (rate) |
|---|---|---|---|---|---|
| Stage 1→2 breakout (80–120) | 133 (23 %) | +0.121 % | −0.606 % | 35.3 % | 10 (1.5 %) |
| early Stage 2 (65–105) | 361 (62 %) | +0.369 % | −0.349 % | 40.1 % | 17 (0.9 %) |
| later Stage 2, virgin re-admission (60–90) | 84 (15 %) | **+0.868 %** | −0.045 % | 47.6 % | 14 (3.3 %) |

- **The floor changes the mix, not the quality within a class.** Within-class payoff is about the same in the F arms (F95
  breakouts +0.205 %, early +0.382 %; F96 +0.186 %, +0.345 %). The mix moves toward the poorest class: F95's trips are 32 %
  breakouts and 68 % early, F96's 54 % and 46 %.
- **Perturbed.** The re-admission-minus-early gap is positive on 5/5 seeds. It survives dropping the top 5 trips or the top
  5 %, and it holds on medians.
- **By period** (mean w, re-admission / early / breakout):
  - 2000–08: +0.16 / +0.19 / +0.11 %.
  - 2009–16: +1.02 / +0.74 / +0.00 %.
  - 2017–26: +0.66 / +0.20 / +0.20 %.

  The class is richest in the 2009–16 bull, where the floors lose most.
- **What the floor removes, by class** (cohort D below the floor, per seed):
  - Re-admissions: 78–93 trips, Σw +0.50 to +1.05, 2–4 doublers. They are 49–70 % of D's sub-floor Σw for F95.
  - Early Stage 2 below the floor: F95 103–116 trips (Σw +0.35 to +0.66); F96 248–275 trips (+0.89 to +1.34).
  - The few sub-floor breakouts (4–11 per seed) net slightly negative (−0.03 to −0.06). This is the only place the score
    excludes the right trades.

**S3's round trips by score tier:**

| score | mean w | win rate | trips per seed |
|---|---|---|---|
| below 80 | +1.066 % | 55.6 % | 20 |
| 80–89 | +0.486 % | 43.8 % | 116 |
| 90–94 | +0.520 % | 35.3 % | 68 |
| 95 | +0.461 % | 43.9 % | 157 |
| 96–99 | +0.089 % | 23.5 % | 16 |
| 100 and up | +0.160 % | 36.5 % | 208 |

- **Mean w falls with score.** The ≥ 96 tiers earn about a third of the per-trip w of the tiers below them.
  - S3's 41 doublers: 21 entered below 95, 8 at exactly 95, 12 at 96 or above.
  - 35–36 % of S3's placed longs score below 95, and 61–63 % below 96.
- **What separates sub-95 trips** is the stage points (42 % of them are re-admissions, none of the ≥ 95 trips are) and the RS
  crossover (50 % against 79 %). It is not overhead supply (virgin 67 % against 79 %).
- **The S3 doublers F95 loses** (S3's entry score and class):
  - NFLX 2010: 80, re-admission (k1 only).
  - SK 2010: 80, re-admission (D1).
  - TIBX 2010: 70, re-admission.
  - MSTR 2020: 90, re-admission.
  - MMYT 2023: 80, re-admission.
  - CLS 2023: 91, early.
  - LAD 2012: 91, early. On k0/k1/k3, F95 buys LAD's twin a week later at 95.

  Five of the seven are re-admissions that cannot score above 90.
- **The doublers F95 keeps:** BGO (96), LGND (95), DXCM (110), APPS (101), ADMA (95). F96 also loses LGND and ADMA, both
  at 95.

**F96 vs F95, description only (PREREG).**
- Δ = ln(NAV_F96/NAV_F95) is −0.659, −0.488, −0.478, −0.494 and −0.562: median −0.494, 5/5 negative.
- By period: +0.096 in 2000–08 (5/5), −0.384 in 2009–16 (0/5), −0.233 in 2017–26 (0/5).
- The score-95 tier's own round trips in F95: 181–196 per seed (about 42 % of F95's trips), Σw +0.69 to +0.92, 2–3 doublers,
  win rate 41–44 %.
- F95's ≥ 96 trips: 258–267 per seed, Σw +0.62 to +0.72, 3 doublers, win rate 34–36 %.
- The tier F96 removes out-earns the tier it keeps, in total and on fewer trips. S3's own 95 tier: 146–160 trips, Σw +0.41
  to +0.78.

### 4.3 What the freed cash buys, and the two cohorts

**Cohort A's trips, by what S3 did with the same ticket** (pooled over five seeds; private `trade_audit.sexp.gz`):

| S3's outcome on the ticket | F95: trips (Σw; mean w) | F96: trips (Σw; mean w) |
|---|---|---|
| walked and skipped for cash (`Insufficient_cash`) | 404 (+1.487; +0.368 %) | 384 (+1.900; +0.495 %) |
| beyond S3's top-20 cut, never walked | 21 (+0.242; +1.150 %) | 19 (+0.132) |
| `Share_class_held` | 4 (−0.039) | — |
| `Adv_participation_cap` | 2 (−0.024) | 7 (−0.205; −2.93 %; 5 are AMST) |

94 % of F95's added trips are tickets S3 walked and could not fund. The cash the floor frees goes to names S3 was crowding
out, and they are ordinary trades.

**Quality: cohort A against the sub-floor part of D** (pooled over five seeds):

| | F95 A | F95 D below 95 | F96 A | F96 D below 96 |
|---|---|---|---|---|
| trips | 431 | 1,011 | 410 | 1,780 |
| mean w | +0.387 % | +0.597 % | +0.445 % | +0.512 % |
| win rate | 34.6 % | 42.0 % | 38.8 % | 42.9 % |
| doubler rate | 1.4 % | 2.1 % | 0.7 % | 1.6 % |

- **Higher-quality picks: not found.**
  - Per seed, D's median w and win rate are above A's on 5/5 seeds in both arms.
  - Mean w is higher in D on 4/5 (F95) and 3/5 (F96) seeds, and on 3/5 in both arms after trimming each cohort's top 5 %.
  - The doubler rate is higher in D on 3/5 seeds plus a tie (F95) and on 4/5 (F96).
- **Count carries more than quality.** D's sub-floor part has 2.2–2.8× (F95) and 4.0–4.8× (F96) as many trips as A. Split
  Net (less the at-or-above-floor rest of D) into a count term and a quality term:
  - Count term at D's mean, (n_A − n_D)·m_D: F95 −0.82 / −0.89 / −0.45 / −0.61 / −0.66; F96 −1.68 / −1.56 / −1.24 / −1.07 /
    −1.44.
  - The count term is negative on every seed at either cohort's mean.
  - The quality term is as large as or larger than the count term on k0 and k1, the seeds where S3 drew the most doublers.
    Elsewhere it is small.
  - Taken at A's mean the shares shift, so the split is indicative only.

**Measure 7, cohorts by entry date** (median over seeds; n, Σw, doublers):

| | all | entered inside BW | entered outside BW |
|---|---|---|---|
| F95 shared (F side; S3 side) | 365, +1.064, 4 (349, +0.973) | — | — |
| F95 A | 88, +0.314, 1 | 4, −0.023, 0 | 84, +0.335 |
| F95 D | 227, +1.162, 5 | 35, +0.567, 2 | 192, +0.596, 3 |
| F96 shared (F side; S3 side) | 222, +0.348 (212, +0.347) | — | — |
| F96 A | 83, +0.436, 1 | 4, −0.043, 0 | 79, +0.479 |
| F96 D | 375, +1.822, 6 | 54, +0.768, 3 | 319, +1.084, 4 |

**Net = Σ_A − Σ_D by the window the entry was made in:**

| seed | F95 W1 | W2 | W3 | outside BW | F96 W1 | W2 | W3 | outside BW |
|---|---|---|---|---|---|---|---|---|
| k0 | +0.029 | −0.129 | −0.489 | −0.706 | +0.024 | −0.129 | −0.739 | −1.239 |
| k1 | +0.029 | −0.130 | −0.472 | −0.693 | +0.098 | −0.130 | −0.452 | −1.103 |
| k2 | +0.029 | −0.131 | −0.208 | −0.261 | +0.079 | −0.131 | −0.470 | −0.571 |
| k3 | +0.007 | −0.128 | −0.464 | −0.029 | −0.013 | −0.120 | −0.731 | −0.224 |
| k4 | +0.019 | −0.128 | −0.491 | −0.079 | +0.054 | −0.128 | −0.737 | −0.472 |

- **Entries made inside the windows carry about half of Net:** F95 −0.31 to −0.60, F96 −0.48 to −0.86.
  - W2: ODSY, decided 2009-10-30, on every seed.
  - W3: the 2023 reopen. CLS (2023-06-30) and MMYT (2023-10-06), plus ADMA (2023-08-18, score 95) for F96.

  Their gains accrue after the windows close, which is why the NAV-based Δ_BW (§1.3) is small and Δ_rest large.
- **W1 is the one window where the floor's restraint pays** (−0.013 to +0.098; positive on 9 of 10 arm-seeds).
- **Net by entry year** (median; other years small):
  - F95: 2009 −0.14, 2010 −0.20, 2012 −0.07, 2016 −0.12, 2018 +0.10, 2020 +0.07, 2023 −0.51.
  - F96: 2009 −0.14, 2010 −0.27, 2012 −0.42, 2016 −0.16, 2018 +0.10, 2020 +0.10, 2023 −0.78.
- **Tail versus body.**
  - D's ten largest trips carry all of D's Σw; F95's remainder is −0.02 to −0.14.
  - A's ten largest exceed A's total; the remainder is −0.2 to −0.4.

### 4.4 Two ways of counting the same loss

**By cohort**, first order in w units: Δ = Net + the two placed-but-unfilled columns + matched pairs + residual.

**F95**

| seed | Δ | Net (A − D) | S3 trips F95 placed but could not fill | F95 trips S3 placed but could not fill | matched pairs | residual: interest, dividends, costs, compounding |
|---|---|---|---|---|---|---|
| k0 | −0.962 | −1.295 | −0.030 | +0.017 | +0.067 | +0.278 |
| k1 | −0.767 | −1.266 | −0.035 | +0.349 | +0.003 | +0.182 |
| k2 | −0.497 | −0.572 | +0.002 | −0.001 | +0.036 | +0.038 |
| k3 | −0.360 | −0.614 | +0.009 | +0.026 | +0.080 | +0.138 |
| k4 | −0.462 | −0.680 | −0.002 | +0.047 | +0.057 | +0.115 |

**F96**

| seed | Δ | Net (A − D) | S3 trips F96 placed but could not fill | F96 trips S3 placed but could not fill | matched pairs | residual |
|---|---|---|---|---|---|---|
| k0 | −1.622 | −2.083 | −0.000 | −0.013 | +0.011 | +0.463 |
| k1 | −1.255 | −1.586 | −0.000 | +0.008 | −0.006 | +0.330 |
| k2 | −0.976 | −1.092 | −0.028 | −0.019 | −0.002 | +0.166 |
| k3 | −0.855 | −1.086 | −0.000 | −0.024 | +0.003 | +0.253 |
| k4 | −1.024 | −1.283 | −0.000 | +0.010 | −0.003 | +0.253 |

- **The residual is positive on every seed**, 7–23 % of the cohort loss. It includes the T-bill interest on the idle cash
  (§4.1).
- **F95 k1's +0.349** is ADMA (w +32.7 %) and LACO (+2.2 %).
  - S3 k1's ADMA ticket was rejected at fill for cash after 17 days resting, about 1.5 % short.
  - F95 k1 filled it.

**By outcome distribution** (per seed, open positions marked):

| per seed | losers | average loss, % NAV | winners | average win, % NAV | Σ losers | Σ winners |
|---|---|---|---|---|---|---|
| S3 | 338–355 | −0.80 to −0.84 | 223–236 | 2.06–2.38 | −2.74 to −2.98 | +4.81 to +5.62 |
| F95 | 276–281 | −0.81 to −0.84 | 166–177 | 2.10–2.27 | −2.28 to −2.35 | +3.70 to +3.92 |
| F96 | 192–195 | −0.85 to −0.86 | 109–112 | 2.18–2.24 | −1.64 to −1.67 | +2.44 |

Every arm loses and wins the same per trade. The floors keep 0.80× (F95) and 0.56× (F96) of S3's losers, but only 0.75× and
0.48× of its winners. That asymmetry is the loss.

### 4.5 Traces

Friday state comes from `cascade.tsv`, `entries.tsv` and the pack's `kK_nav.json`; w per seed comes from the private
trades.csv.

**a. MMYT, decided 2023-10-06 (Neutral read).**
- S3: the list had 71 names. S3 placed MMYT on all five seeds, at 46.5–63.1 % invested with 5–6 positions.
- F95: the list had 2 names and it placed none (27 % invested, 3 positions).
- F96: the list had 2 names and it placed none (8.7 % invested, 1 position).
- MMYT scored 80 as a re-admission: strong volume 20, RS rising 20, supply 30, strong sector 10, no stage points.
- It returned +155 %, worth w +22.7 to +23.2 % on every S3 seed. With CLS (+24.2 %), it is most of each arm's 2023-entry Net
  (−0.51, −0.78).

**b. NFLX, decided 2010-02-12 (Bullish).**
- S3: the list had 113 names. k1 placed JJSF and NFLX; the other seeds placed JJSF only, because the tie order never reached
  NFLX. S3 was 51.7 % invested with 5 positions.
- F95: the list had 5 names; it placed none and was 0 % invested.
- F96: the list had 1 name; it placed none and was 0 % invested.
- NFLX scored 80 as a re-admission (strong volume, RS crossover, supply 30, neutral sector). It returned +239 %, w +28.2 %,
  on k1 only.

**c. ADMA, decided 2023-08-18 (Bullish).** Score exactly 95: early 15, strong volume 20, RS rising 20, supply 30, strong
sector 10.
- S3 placed ADMA and R on all seeds, at 44–57 % invested. The ticket rested four months and filled 2023-12-19, worth w +26.9
  to +29.2 % on k0/k2–k4. On k1, S3's fill was rejected for cash.
- F95 (a list of 20) placed ADMA and R and filled ADMA on every seed (w +32.7 %).
- F96 (a list of 10) placed R only. ADMA is the largest single 95-tier trip, and the largest piece of F96 vs F95.

**d. APPS, decided 2020-06-12.** Score 101: early, strong volume, RS crossover, supply 26, strong sector.
- S3 placed it on k0 and k3 (78.7 / 77.6 % invested). S3 skipped it for cash on k1 (84.7 % invested, 8 positions) and on k2
  and k4 (97.9–98.9 %, 9 positions).
- F95 placed APPS and DECK on all seeds (55.7–70.6 % invested). F96 did likewise (33.1 %).
- APPS returned +526 %, w +37.0 %.
- This is the one place the floor's idle cash pays, and it is why 2020 is positive for both arms.

**e. SK, decided 2010-05-28.**
- S3 placed it on k0/k2/k3/k4 at 73 % invested; k1 skipped it for cash.
- F95's list had 4 names (16.4 % invested); F96's had 2.
- SK scored 80 as a re-admission, returned +104.7 % (a doubler), w +8.0 to +8.2 %.
- Its bars are suspect (D1); §1.6 bounds it.

**f. AMST, decided 2024-12-27, score 109.**
- S3 and F95 skipped it on every seed for `Adv_participation_cap`.
- F96's NAV was smaller, and the cap scales with NAV, so F96 placed it.
- It filled 2025-01-02 with E at 0.88 of the decision close (the pre-existing "E ≥ 10 % below the decision close" class).
- It exited 2025-01-07 at −39.3 %, w −3.6 % on every F96 seed: F96's biggest loser.
- A capacity interaction, not a defect.

### 4.6 Perturbations

1. **Cohort join key.** Dropping twins (the symbol placed by the other arm within ±28 / ±56 / ±182 days) leaves Net negative
   on 5/5 at every window.
   - F95 at ±28: −1.286, −1.297, −0.577, −0.615, −0.675.
   - F96 at ±28: −2.098, −1.611, −1.102, −1.089, −1.289.
   - ±56 and ±182 move each value by ≤ 0.02.
2. **A against D's sub-floor part.** D's median w and win rate are above A's on 5/5 seeds in both arms (§4.3).
3. **Class split.** Re-admission minus early is positive on 5/5, robust to trimming and holds on medians (§4.2).
4. **Exposure classification.** Using each Friday's own read gives the same picture (§4.1).
5. **End date.** The HARM shape holds at every year-end from 2010 (§1.2).
6. **Cross-seed pairing.** F95's best seed (1.680) is below S3's worst (1.852), and F96's best (1.026) is far below. All 25
   cross-seed pairings are negative for each arm, so the HARM does not depend on which S3 path a seed draws.
7. **SK removed** (§1.6): HARM holds in both arms.
8. **BW leave-one-out** (§1.3): dropping any one window leaves the windows small against Δ_rest.

### 4.7 Why the F arms barely move with the seed

The tie seed orders names that tie at the top-20 cut. It matters only where the cut lands inside a tie or the walk runs out
of cash, and with a short list both are rare:

| per seed | S3 | F95 | F96 |
|---|---|---|---|
| Fridays the cut binds (more than 20 pass) | 1,097 | ~438 | 129 |
| Fridays with a cash skip | 184–207 | 78–91 | 16–18 |
| placed-ticket Jaccard across seeds | 0.635 | 0.807 | 0.965 |
| seed-specific round trips (Σw) | 224–254 (+0.80 to +1.80) | 95–108 (+0.002 to +0.264) | 12–13 (−0.06 to −0.10) |
| SD of ln(final/initial) across seeds (range) | 0.311 (0.790) | 0.088 (0.210) | 0.015 (0.034) |

- **Where the seed-specific placements fall.** They sit on cut-binding or cash-skip Fridays: all of S3's, 89–101 of F95's
  101–121, and 11–13 of F96's 12–14.
- **What this means.** The seed spread is a property of long lists at the cut. The floor removes it, and with it the draws of
  large winners that the seeds produce.
- **Consequence for the read.** The paired Δ's spread across seeds is almost entirely S3's.

### 4.8 The drawdown picture: shallower worst case, longer under water

- **The median max DD falls (−2.07, −3.32 pp), but only on the seeds where S3's 2021–23 drawdown was deepest.**
  - S3 k0: 43.0 %, 2021-02-09 → 2023-05-04.
  - S3 k1: 38.2 %, 2021-02-09 → 2023-10-27.
  - On k3/k4, F95's max DD is deeper than S3's (+2.77, +5.08 pp).
  - Every F95 seed peaks in 2021-02/03 and troughs on 2023-10-27.
  - Every F96 seed peaks in 2021-02/03 and troughs on 2025-03-04 (k3: 2025-05-13).
- **Ulcer is level** (12.03 / 12.05 / 12.32).
- **Time under water is longer** (medians, private equity_curve.csv):
  - Longest stretch below a prior peak: 1,084 days for S3; 1,256 for F95 (2021-03-12 → 2024-08-19); 2,750 for F96
    (2007-10-18 → 2015-04-29).
  - Share of days more than 10 % below the running peak: 32.2 % / 41.3 % / 46.4 %.
- **A lower worst drawdown bought with less exposure is not a smoother ride.** F96 did not regain its 2007 peak until 2015,
  through the whole 2009–14 bull.

## 5. How it fits what we know

- **Confirms "the edge is the fat tail"** (`project_edge_is_the_fat_tail`; tail-admission review law 1). The floor is a lever
  that touches winners: D's ten largest trips carry all of D's Σw. Five of the seven S3 doublers F95 loses are re-admissions
  that cannot score above 90.
- **Confirms law 2 ("ranking cannot find monsters") and extends it to a hard floor.** The earlier tests were orderings:
  - tiebreaks (06-29 / 06-30);
  - the early-Stage-2 reweight (ledger 2026-06-10, REJECT);
  - the price-weight re-rank (2026-11-30 addendum, CLOSE).

  A floor fails at both points, for the same reason.
- **Refines the cascade inversion** (`dev/notes/cascade-selection-inversion-2026-06-10.md`; the `max_score_override` note in
  `screener.mli`, which cites a top-quintile win rate of 28.6 % on 5y Cell E).
  - On the 26y K=5 record, per-trip mean w falls with score (§4.2).
  - The richest class is one that neither the 06-10 reweight nor any tiebreak touched: the virgin re-admissions.
  - The 06-10 finding that the breakout premium earns the tail still holds against early Stage 2 (doubler rate 1.5 % against
    0.9 %). The re-admission class beats both (3.3 %).
- **First portfolio-level read of what the virgin-crossing re-admission arm admits at the record config.**
  - Ledger context: 2026-07-19 REJECT standalone, "real role is as ENABLER"; bundle 2026-07-20, promoted 07-23.
  - The class is 15 % of S3's trips, has the highest mean w, and holds a third of the doublers.
  - Descriptive only: the floor removes more than that class.
- **Mirrors gate-before-cap** (#3758, "the pre-gate cap is the bear brake"; law 5). Loosening the brake cost −0.58 in BW.
  Tightening it gains only +0.04 / +0.07 in W1 and gives up the reopen winners of W2 and W3. msd-12 had the same shape
  ("tightens the brake, pays for it in the tail").
- **Mirrors law 6 (crowd-out through cash).** Freeing cash by admitting fewer names does not buy better ones: 94 % of F95's
  added trips are S3's own cash skips, and they earn no more per trip.
- **Refines law 3 and `project_path_stability_seeded_noise`.** The 26y path noise lives in long lists at the cut, and a short
  list collapses it (seed SD 0.088 / 0.015 against 0.311). A lever that looks stable across seeds may only have starved the
  draws.
- **Relates to law 9 and `project_nav_scale_participation`.** AMST is the NAV-scaled ADV cap acting in reverse: the smaller
  F96 book passed a name the larger books' cap blocked.
- **Relates to `project_arc_faithful_costs_the_tail_at_scale`.** F96's entries are the most book-faithful by the pack's grade
  (85 % A against 74 %), and F96 is the poorest arm.
- **Relates to `project_stale_order_fills_are_not_an_edge`.** ADMA's four-month resting fill is one of the trades that flips
  between arms on cash (trace 4.5c).
- **Path-noise floor** (untraced < 0.2 log = one draw): every |Δ| except F95 k3 is ≥ 0.46, and all are attributed.
- **Universe discipline.** The 2026-05-14 m5-5 single-lever row, the #1087 sweep and the 2026-05-12 score-ceiling arm
  (`max_score_override` 79) all ran on sp500 and are not evidence. This broad run is the first measurement of a score floor.
- **No memory or ledger entry is contradicted.** The PREREG's "less exposure in weak tapes could help" was right in W1 and
  wrong at the reopens.

## 6. What it implies next (options)

1. **Close both arms per the HARM row.**
   - No floor at 95 or 96 without a new mechanism argument.
   - The knob stays at its default `None`, and the picks are unchanged.
2. **Record two facts for anyone proposing a score floor or a grade-keyed rule at the record weights.**
   - Any floor above 90 deletes the virgin re-admission class (§4.2).
   - Per-trip payoff falls with score.

   A floor from 91 to 94 starts from that loss. A floor at or below 90 would mostly bind on the below-80 tier, the best per
   trip. Neither has a mechanism argument in this read.
3. **Do not reopen reweighting or re-ranking off this result.**
   - The ledger has closed both: the 06-10 reweight (REJECT) and the 11-30 price-weight re-rank (CLOSE); laws 2 and 4.
   - "Rank re-admissions first" is a re-order, and it meets law 4's arithmetic: about 5 % of swaps reach the book.
4. **Keep any future "protect monster entries" sizing design off score and grade.** This is the open item in tail-admission
   §5 ("reserve-only-for-A+"). At the record config the score runs against per-trip payoff.
5. **A score ceiling (`max_score_override`) is not recommended.** It is the tempting inverse of §4.2, but:
   - Its only screen was on sp500 (entry-caps-2026-05-12, "do not promote"), which is not evidence.
   - It would remove 12 of S3's 41 doublers, including APPS, DXCM and BGO: the same tail tax from the other end (law 1).
   - It would turn away the textbook Stage 1→2 breakout with volume and an RS crossover, which fails the spine check (W1:
     spine items 3 and 7).
6. **Stop on the score/ranking axis.** This is the honest default: nothing here argues for a third floor value.
7. **Hygiene, independent of the verdict.**
   - Check SK and SUPR_old2 for quarantine (D1, D2).
   - Add a detector for zero-volume days on a name the PIT list ranks inside the top 3000 by ADV.
   - Pack fixes: #3760, and D4's window.

## 7. Defects found

- **D1. SK: a suspect bar series (not confirmed).**
  - The trade: S3 k0/k2/k3/k4, in cohort D of both arms. Decided 2010-05-28, filled 2010-06-01, exited 2011-02-14
    (`laggard_rotation`), +104.7 %, w +0.080 to +0.082, score 80.
  - The store: 23 zero-volume days in 2010–11 (8 inside the hold), 182 consecutive identical OHLCV rows elsewhere in its
    history, a US calendar and an empty `splits.csv`.
  - The PIT list: pit-v13 carries SK as NYSE common stock ranked 431 / 472 / 238 by ADV in 2009 / 2010 / 2011. Zero-volume
    days contradict that.
  - V7 flags "Virgin_territory but only 241 weekly bars".
  - It is the same class as universe-depth D3 (PLZL) and the PREREG's known residue (HSBA, SBER, VPI, LDG).
  - Bounded in §1.6: it cannot move either verdict.
- **D2. SUPR_old2: the same suspect class, immaterial.**
  - The store: 184 and 181 zero-volume days in 2014 and 2015, and flat round-number bars. pit-v13 ranks it 1,217 (2014) and
    2,452 (2015).
  - The trade: decided 2014-10-24, filled 2015-02-20 (a four-month resting ticket), exited 2015-05-26 by `liquidity_exit`,
    +14.9 %, score 95. Its `entry_volume_ratio` of 1,562.77 is the F95 pack's breakout-volume Q4 bound.
  - Placed by S3 k3/k4 and F95 k0/k1/k3/k4, w about +0.015 to +0.018.
  - FIEE carries a 1,557.73 volume ratio in an unplaced audit record: the same class.
- **D3. The pack's SPY scaling is off by 10×** (#3760; udr D1, gbc D4). The packs say "both start at $1M", but NAV starts at
  $100k, so the Eras ratio reads 10× low in all three packs.
- **D4. The pack's peak-gain basis guard looks past the peak.**
  - The rule: `dev/lib/review_pack/peak_gain.awk` nulls a position's open gain when the adjustment factor moves by more than
    5 % anywhere from entry to exit, rather than from entry to the peak.
  - The specimen: F96 k0 `WING-wein-200` (held 2017-08-08 → 2018-07-30) shows n/a at the 2018-01-26 peak. A special dividend
    went ex on 2018-02-08, after the peak, moving the factor ×1.070.
  - Conservative by its header comment; cosmetic.
- **D5. Session record.** The aborted first k0 session's log is not committed, and the committed `chain-k1.log` carries an
  in-session ABORT and relaunch (§1.1). No cell had run, so this is record-keeping only.
- **Not defects.**
  - ODSY and OPSW: delisting exits dated the day after the last bar, at the last close (#2672 guard).
  - OKE: the spin-off applied as split factor 1.14286 against the store's 1.1422 (V13 display class).
  - AMST: the ADV-cap interaction (NAV-scaled by design, law 9).
  - NAVBQ: the trade-vs-adjusted gap (fills).
  - HCSG 2010-10-05 in F95's V13: a 3:2 split-basis display.
- **Pre-existing classes that scale with entry count** (ranges over k0..k4, S3 / F95 / F96; private `validator.sexp.md`).
  S3's counts match gate-before-cap's.

  | check | S3 | F95 | F96 |
  |---|---|---|---|
  | V7 | 22–32 | 16–18 | 13–14 |
  | V9 | 126–135 | 98–104 | 77–81 |
  | V10 | 3–5 | 4 | 4 |
  | V13 | 7–8 | 4–5 | 4 |
  | V14 | 18–21 | 12–14 | 7 |
  | V16 | 1 | 0 | 0 |
  | V18 | 8–13 | 6–8 | 5 |
  | V21 | 55–65 | 43–47 | 42–44 |
  | V22 | 65–75 | 48–56 | 35–37 |
  | V23 | 15–17 | 11–12 | 4 |

## 8. Sources

| figures | file |
|---|---|
| log_nav, return, max DD, wall time; tripwire, V6, LIVE, FLOOR, image pin, abort record | `results/kK/chain-kK.log` |
| final NAV, max DD, Ulcer, Sharpe, Calmar, CAGR, interest, concentration | `results/kK/sf-<arm>-kK-s0-summary.sexp` |
| placed per year, LIVE join, cohort join | `results/kK/sf-<arm>-kK-s0-entries.tsv` |
| floor reach (measure 6), list lengths, cut binding | `results/kK/sf-<arm>-kK-s0-cascade.tsv` |
| `No_structural_stop` per year | `results/kK/sf-<arm>-kK-s0-nss.tsv` |
| macro read per Friday | `results/kK/sf-<arm>-kK-s0-macro_trend.sexp` |
| floor line | `results/kK/sf-<arm>-kK-s0-params.sexp` |
| ABSENT names | `results/kK/sf-<arm>-kK-absent.txt` |
| Δ_BW, period ln, yearly Δ, regime-day Δ, drawdown episodes, time under water, per-period Ulcer, NAV at entry | private `results/kK/sf-<arm>-kK-s0-equity_curve.csv` |
| w, cohorts, measures 3 and 7, winners and losers, score tiers, doublers | private `results/kK/sf-<arm>-kK-s0-trades.csv` joined to `entries.tsv` on position_id |
| open positions | private `open_positions.csv`, `final_prices.csv`; position_id from private `trade_audit.sexp.gz` |
| score components, S3's decision on a ticket, skip and cancel reasons | private `trade_audit.sexp.gz` (`cascade_rationale`, `cascade_summaries`, `ticket_lifecycle`) |
| validator counts | private `sf-<arm>-kK-s0-validator.sexp.md` |
| exposure, positions held, Friday state in traces | private `review-pack/<arm>/site/data/kK_nav.json` (results repo commit 106d2bf) |
| peak-gain n/a | private `review-pack/F96/site/data/k0_peaks.json`; `dev/lib/review_pack/peak_gain.awk` |
| score construction | `trading/analysis/weinstein/screener/lib/screener_scoring.ml`; `trading/trading/weinstein/strategy/lib/weinstein_strategy_config_defaults.ml`; `weinstein_strategy_config.ml:243` |
| bar walk | local store `data/<X>/<Y>/<SYM>/{data,splits,dividends}.csv`; `trading/test_data/backtest_scenarios/pit-v13/composition/top-3000-YYYY.sexp` |
