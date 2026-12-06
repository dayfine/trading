# Score floor 2 (buy only score ≥ 85 / 86 / 90 / 91), K=5: result
The long per-cell tables (`entries.tsv`, `cascade.tsv`, `macro_trend.sexp`) are in the private results repo at the same path; `private-manifest.md5` lists their md5s. The run kit is in `README.md`, the pre-registration in `PREREG.md` (e74bc1681, #3773). Draft by `results-analyst`; reviewed by
`qc-results`. Price-bearing files and the F-arm review packs are in the private results repo at the same path (commit a5940ff).
S3's `trades.csv` is byte-identical to the first score-floor run's S3 and to udr-S3 on every seed. S3's review pack is
therefore the first run's (results repo 106d2bf, `dev/experiments/score-floor-2026-12-01/review-pack/S3/site/`).
**Result: HARM for F85, F90 and F91; INCONCLUSIVE for F86.** F85 and F86 use the BASFY rerun cells for k3/k4 (§1.9);
F90 and F91 stand on the original cells (rerun PREREG, "Arms not rerun").
| arm (score floor) | Δ = ln(F/S3), k0 to k4 | median Δ | final NAV vs S3 (range) | CAGR given up (range) | seeds above S3 |
|---|---|---|---|---|---|
| F85 (≥ 85) | −0.437, −0.593, −0.383, −0.291, −0.424 | **−0.424** | 0.65× (0.55–0.75×) | 1.7 pp (1.2–2.4) | 0/5 |
| F86 (≥ 86) | −0.360, −0.203, −0.147, −0.041, −0.191 | **−0.191** | 0.83× (0.70–0.96×) | 0.8 pp (0.2–1.5) | 0/5 |
| F90 (≥ 90) | −0.617, −0.437, −0.477, −0.242, −0.409 | **−0.437** | 0.65× (0.54–0.78×) | 1.8 pp (1.0–2.6) | 0/5 |
| F91 (≥ 91) | −0.898, −0.566, −0.531, −0.218, −0.354 | **−0.531** | 0.59× (0.41–0.80×) | 2.1 pp (0.9–3.7) | 0/5 |
- **F86's median clears neither row.** HARM needs ≤ −0.20 with ≥ 4/5 negative: F86 is 5/5 negative, but its median,
  −0.191, is 0.009 log above the line. PASS needs ≥ +0.20.
- **Superseded k3/k4 values** (original cells, whose S3 carries the BASFY bad print, §7 D1): F85 −0.281 / −0.478 (median
  −0.437); F86 +0.003 / −0.128 (median −0.147, 1/5 positive).
- **The curve, description only** (with the first run's arms). Median Δ at floors 85 / 86 / 90 / 91 / 95 / 96 is −0.424 /
  −0.191 / −0.437 / −0.531 / −0.497 / −1.024. Of the 30 same-seed pairs at the six tested floors, none is above S3; the
  one level pair of the original read (F86 k3 +0.003) was the BASFY-flattered cell.
- **Drawdown.** Median ΔDD is −1.58 pp (F85), +5.79 (F86), +4.83 (F90) and +4.01 (F91).
  - Every cell's deepest drawdown starts at the 2021 peak.
  - F86, F90 and F91 hold APPS into that peak on all five seeds; S3 holds it on two.
  - They also hold fewer, larger positions (§4.9).
- **Where the loss sits.** In NAV terms it is mostly outside the bear-and-reopen windows.
  - Δ_BW median: −0.160 / −0.116 / −0.084 / −0.070 (F85 / F86 / F90 / F91).
  - Δ_rest median: −0.256 / −0.076 / −0.389 / −0.453 (F86's was −0.028 on the original k3/k4).
  - By decision date (§1.3, rerun basis), the tickets decided inside the 2009 and 2022–23 windows carry −0.40 to −0.47 of each arm's Net. Their
    gains accrue after the windows close (§1.3).
**Why.** Every floor tested removes the whole tier below 85, where the record's reopen winners sit. The cash it frees buys
tickets S3 could not fund, and those earn about nothing per trip.
- **The tier below 85.** In S3 it is 64–78 round trips per seed.
  - It has the highest win rate (50 %) and the only positive median trip (+0.03 % of NAV).
  - Its mean w (+0.92 %) is level with the two small in-between tiers (86–89, 91–94). It is far above the 85, 90, 95 and
    ≥ 96 tiers (+0.04 to +0.40 %).
  - It holds 12 of S3's 41 pooled doublers.
  - 72 % of it is re-admissions: names more than four weeks into Stage 2. The score gives these no stage points, so they
    score 60–80.
  - About 80 % of the re-admission class's Σw sits below 85. Every floor tested therefore removes it, not only floors above
    90 (this refines the first read; §5).
- **At the reopens.** S3 holds two of these names on every seed, and no floor holds them on any seed:
  - ODSY (decided 2009-10-30, score 70), worth w +0.135.
  - MMYT (2023-10-06, score 80), worth w +0.227 to +0.232.
  On those Fridays the floors' lists had 1–6 names, and they placed nothing (§4.5).
- **What replaces it.** 86–90 % of each arm's added trips (cohort A) are tickets S3 could not fund. Either S3 skipped them
  for cash, or they came on a Friday when S3, about 95 % invested, recorded no long at all.
  | pooled per-trip quality | median trip | win rate | doubler rate |
  |---|---|---|---|
  | cohort A (added trips) | −0.43 to −0.52 % of NAV | 33–38 % | 0.6–1.4 % |
  | cohort D, below the floor | −0.10 to +0.03 % | 43–50 % | 1.6–3.4 % |
  Details in §4.3.
- **Less exposure where it pays.** Mean invested share, median over seeds (S3/F85/F86 on the rerun basis, identical at
  one decimal to the original cells; F90/F91 original cells):
  | tape | S3 | F85 | F86 | F90 | F91 |
  |---|---|---|---|---|---|
  | Bullish | 63.8 % | 60.2 % | 57.5 % | 55.4 % | 53.0 % |
  | Neutral | 42.1 % | 34.4 % | 31.4 % | 28.8 % | 27.9 % |
  | Bearish | 17.6 % | 16.8 % | 16.0 % | 15.6 % | 16.2 % |
  By period: §4.1. The paired loss accrues on Bullish and Neutral days, not on Bearish days (−0.041 to +0.015):
  | arm | Bullish days | Neutral days |
  |---|---|---|
  | F85 | −0.277 | −0.167 |
  | F86 | −0.063 | −0.144 (−0.149 on the originals) |
  | F90 | −0.356 | −0.107 |
  | F91 | −0.415 | −0.120 |
- **Signatures named by the PREREG.**
  - **Fewer tail draws:** yes, in every arm (§4.2, §4.3).
  - **Idle cash:** yes. T-bill interest is 10–14 % of final NAV against S3's 8–10 %. The book holds 4.2–4.9 positions (original cells)
    against 5.2.
  - **Not a lost brake.**
    - W1 is 0 to +0.05.
    - Bearish days inside the windows are slightly positive (+0.005 to +0.035).
    - The windows cost on their Bullish-read reopen legs (−0.074 to −0.138, 0/5 in every arm).
**The brief's three questions.**
- **Why F85 is below F86.** ln(F86/F85) is +0.077 to +0.389, positive on 5/5 seeds.
  - F85 is F86 plus the score-85 tier. That tier earns about nothing: 236 S3 trips pooled on the rerun basis (238 on the originals), mean w +0.09 % (+0.04 %), no doubler.
  - In F85, the 85-tier positions hold the cash when three tickets arrive: APPS (2020-06-12, score 101), INVX (2005-08-26,
    score 88) and HLIT (2003-09-26, score 88).
  - Without those three tickets, F86 is below F85 on all five seeds (§4.6).
  - This is one event set repeated across seeds. It is not a property of score 85 measured five times.
- **90 against 91.** The difference is MSTR (decided 2020-09-18, score 90, a re-admission with every component at its
  maximum).
  - The tie seed reaches MSTR on k0/k1 only, in every arm that admits it.
  - ln(F91/F90) is −0.281 and −0.128 on those two seeds, and −0.055 / +0.024 / +0.055 on the others.
- **Mass points.** Scores 85, 90 and 95 hold 42 % of S3's placed longs.
  - A floor at one of them deletes whole component recipes.
  - Between them, a floor removes about 3 % (86–89) or 5 % (91–94) of S3's trips. Their outcome is a handful of single
    draws: INVX, PEGA and HLIT at 88; MSTR at 90.
  - The score is a sum of a few categorical parts, so a floor filters recipes rather than grading quality (§4.2).
**Consequence, per the PREREG.**
- **F85, F90 and F91 close.** Do not revive them at those values without a new mechanism argument. Signature: tail draws and
  idle cash, not a lost brake.
- **F86 closes as a backtest lever,** keep-as-axis.
- **The axis is not proposed for closing.** The PREREG allows that proposal only after four HARMs here plus the first run's
  two. This run has three HARMs.
  - `min_score_override` stays at its default, `None`.
  - Values below 85, and the points between the tested floors, stay untested.
  - No live-picks change.
- **F86 is measured, not bounded.** The BASFY bound of §1.6 reached F86's HARM line, so k3/k4 were rerun with BASFY
  quarantined, as the PREREG's bar-walk clause requires (§1.9). On the rerun F86 is 5/5 negative with median −0.191:
  INCONCLUSIVE, 0.009 log from HARM, which is far inside path noise.
## 1. The rule, applied as written (PREREG at e74bc1681, unchanged since)
The PREREG's expectation tables are context only:
- C3's bound shares;
- S3's tier table from the first run.
The rule uses neither of them. Every number below is re-measured on this run's own artifacts.
### 1.1 Validity
| check | k0 | k1 | k2 | k3 | k4 | source |
|---|---|---|---|---|---|---|
| S3 tripwire (trades.csv md5 = udr-S3) | MATCH, 573 lines | MATCH, 557 | MATCH, 571 | MATCH, 588 | MATCH, 585 | `results/kK/chain-kK.log` |
| V6, each of F85 / F86 / F90 / F91 vs S3 | exit 0 ×4 | 0 ×4 | 0 ×4 | 0 ×4 | 0 ×4 | PAIR lines; `sf2-<arm>-kK-s0.v6diff-S3.log` ("V6 \| 0 \| 0 \| agree") |
| LIVE F85: differing placed longs (S3-only / F85-only) | 215 (131 / 84) | 173 (107 / 66) | 179 (115 / 64) | 223 (143 / 80) | 236 (137 / 99) | LIVE lines |
| LIVE F86 | 283 (193 / 90) | 277 (186 / 91) | 279 (191 / 88) | 283 (205 / 78) | 330 (223 / 107) | same |
| LIVE F90 | 287 (196 / 91) | 287 (201 / 86) | 296 (206 / 90) | 295 (218 / 77) | 331 (227 / 104) | same |
| LIVE F91 | 357 (244 / 113) | 344 (243 / 101) | 348 (249 / 99) | 338 (252 / 86) | 368 (261 / 107) | same |
| floor line in `params.sexp` (absent in S3) | (85) (86) (90) (91) | same | same | same | same | FLOOR lines; `sf2-<arm>-kK-s0-params.sexp` |
| validators (5 cells) | exit 0 | exit 0 | exit 0 | exit 0 | exit 0 | `sf2-<arm>-kK-s0.validator.log` |
- **Seeds and liveness.**
  - All five seeds are valid for all four arms, so the four-valid-seed clause does not apply.
  - Every arm is live on 5/5 seeds.
  - LIVE measures divergence; how often the floor acts is measure 6 (§1.7).
- **Universe.**
  - Every cell uses the PIT `pit-v13` top-3000 schedule; nothing here rests on sp500.
  - PREFLIGHT_OK reports universe_size 9,583 (n_symbols 9,598) on every seed.
  - The same four names are ABSENT in every cell: DNGFF, HLAN, MDFI, SYNI (`sf2-<arm>-kK-absent.txt`).
- **One build, one image.**
  - All 25 cells built from SC_SHA e74bc1681.
  - They ran on the image pinned at `sha256:11be20ea9dd4` (IMAGE_PIN lines), the same digest as the first run.
  - Inputs: warehouse v13pit-12710, corpact-2026-11-23.
- **Relaunches (the brief asked for these).** Each seed's chain was relaunched in-session at least once. Every relaunch
  behaves the same way:
  - same HEAD;
  - "IMAGE pinned … no pull";
  - every guard re-passed except the tripwire, which logs `SKIP tripwire … (done)`: its earlier MATCH was carried over,
    not re-run;
  - finished cells skipped;
  - the in-progress cell restarted from zero.
  No RESULT line is duplicated. The flock means the earlier process had died. The sessions started on 12-01 at 18:50:38Z
  (k0), 19:03:08Z (k1), 19:17:55Z (k2), 19:32:12Z (k3) and 19:47:45Z (k4).
  | seed | cell restarted | start of the interrupted cell (UTC) | relaunched (12-02, UTC) | finished (12-02, UTC) | cell wall |
  |---|---|---|---|---|---|
  | k0 | F86 | 12-01 23:40:11 | 00:45:21 and 01:35:40 | 03:18:52 | 5,964 s |
  | k1 | F90 | 12-02 00:47:32 | 01:19:52 | 03:32:16 | 7,678 s |
  | k2 | F90 | 12-02 01:54:43 | 02:21:51 | 04:15:56 | 6,539 s |
  | k3 | F86 | 12-02 00:10:09 | 01:03:20 | 02:53:40 | 6,362 s |
  | k4 | F86 | 12-02 00:36:11 | 01:02:25 | 02:49:24 | 6,175 s |
  A restarted cell ran whole on the same SC and image, so all five are valid.
- **Runtime**, reported and not judged (RESULT lines): S3 6,518–7,826 s, F85 6,323–7,602 s, F86 5,964–7,078 s, F90
  5,847–7,678 s, F91 6,024–7,573 s.
### 1.2 Paired Δ, ΔDD and the decision row
**F85 vs S3**
| seed | S3 ln(final/initial) | F85 | Δ | F85/S3 final NAV | S3 max DD % | F85 max DD % | ΔDD pp | S3 Ulcer | F85 Ulcer |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 2.6422 | 2.2049 | −0.4373 | 0.65 | 43.01 | 42.22 | −0.79 | 14.69 | 14.97 |
| k1 | 2.2591 | 1.6665 | −0.5925 | 0.55 | 38.15 | 33.44 | −4.71 | 13.61 | 13.14 |
| k2 | 1.9667 | 1.5839 | −0.3829 | 0.68 | 32.10 | 30.52 | −1.58 | 11.46 | 11.59 |
| k3 (rerun) | 1.8957 | 1.6046 | −0.2911 | 0.75 | 29.56 | 24.99 | −4.57 | 12.00 | 11.19 |
| k4 (rerun) | 2.1120 | 1.6881 | −0.4239 | 0.65 | 26.13 | 25.00 | −1.13 | 10.73 | 10.76 |
| **median** | 2.1120 | 1.6881 | **−0.4239** | 0.65 | 32.10 | 30.52 | **−1.58** | 12.00 | 11.59 |
| ~~k3 original~~ (superseded: BASFY) | 1.8519 | 1.5708 | −0.2811 | 0.75 | 29.56 | 24.99 | −4.57 | 12.03 | 11.18 |
| ~~k4 original~~ (superseded: BASFY) | 2.0492 | 1.5709 | −0.4783 | 0.62 | 26.16 | 26.09 | −0.07 | 10.68 | 11.00 |
| ~~original median~~ | 2.0492 | 1.5839 | −0.4373 | 0.65 | 32.10 | 30.52 | −1.58 | 12.03 | 11.59 |
**F86 vs S3**
| seed | S3 | F86 | Δ | F86/S3 | S3 max DD | F86 max DD | ΔDD | S3 Ulcer | F86 Ulcer |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 2.6422 | 2.2819 | −0.3603 | 0.70 | 43.01 | 42.41 | −0.60 | 14.69 | 15.17 |
| k1 | 2.2591 | 2.0559 | −0.2032 | 0.82 | 38.15 | 42.58 | +4.43 | 13.61 | 15.62 |
| k2 | 1.9667 | 1.8195 | −0.1472 | 0.86 | 32.10 | 37.89 | +5.79 | 11.46 | 14.07 |
| k3 (rerun) | 1.8957 | 1.8544 | −0.0412 | 0.96 | 29.56 | 36.26 | +6.70 | 12.00 | 13.75 |
| k4 (rerun) | 2.1120 | 1.9213 | −0.1906 | 0.83 | 26.13 | 34.65 | +8.52 | 10.73 | 13.05 |
| **median** | 2.1120 | 1.9213 | **−0.1906** | 0.83 | 32.10 | 37.89 | **+5.79** | 12.00 | 14.07 |
| ~~k3 original~~ (superseded: BASFY) | 1.8519 | 1.8544 | +0.0026 | 1.00 | 29.56 | 36.26 | +6.70 | 12.03 | 13.75 |
| ~~k4 original~~ (superseded: BASFY) | 2.0492 | 1.9213 | −0.1279 | 0.88 | 26.16 | 34.65 | +8.49 | 10.68 | 13.05 |
| ~~original median~~ | 2.0492 | 1.9213 | −0.1472 | 0.86 | 32.10 | 37.89 | +5.79 | 12.03 | 14.07 |

F86's own cells are byte-identical between the original and the rerun on k3 and k4 (QCHECK, §1.9): F86 never held
BASFY, so only the S3 side of the pair moved.
**F90 vs S3**
| seed | S3 | F90 | Δ | F90/S3 | S3 max DD | F90 max DD | ΔDD | S3 Ulcer | F90 Ulcer |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 2.6422 | 2.0250 | −0.6172 | 0.54 | 43.01 | 43.30 | +0.29 | 14.69 | 15.51 |
| k1 | 2.2591 | 1.8219 | −0.4372 | 0.65 | 38.15 | 42.98 | +4.83 | 13.61 | 15.82 |
| k2 | 1.9667 | 1.4899 | −0.4768 | 0.62 | 32.10 | 37.86 | +5.76 | 11.46 | 13.82 |
| k3 | 1.8519 | 1.6097 | −0.2422 | 0.78 | 29.56 | 34.27 | +4.71 | 12.03 | 13.31 |
| k4 | 2.0492 | 1.6404 | −0.4088 | 0.66 | 26.16 | 33.91 | +7.75 | 10.68 | 13.02 |
| **median** | 2.0492 | 1.6404 | **−0.4372** | 0.65 | 32.10 | 37.86 | **+4.83** | 12.03 | 13.82 |
**F91 vs S3**
| seed | S3 | F91 | Δ | F91/S3 | S3 max DD | F91 max DD | ΔDD | S3 Ulcer | F91 Ulcer |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 2.6422 | 1.7439 | −0.8982 | 0.41 | 43.01 | 32.63 | −10.38 | 14.69 | 12.55 |
| k1 | 2.2591 | 1.6935 | −0.5655 | 0.57 | 38.15 | 33.23 | −4.92 | 13.61 | 12.75 |
| k2 | 1.9667 | 1.4353 | −0.5314 | 0.59 | 32.10 | 36.65 | +4.55 | 11.46 | 13.75 |
| k3 | 1.8519 | 1.6338 | −0.2181 | 0.80 | 29.56 | 33.57 | +4.01 | 12.03 | 12.99 |
| k4 | 2.0492 | 1.6952 | −0.3541 | 0.70 | 26.16 | 32.38 | +6.22 | 10.68 | 12.65 |
| **median** | 2.0492 | 1.6935 | **−0.5314** | 0.59 | 32.10 | 33.23 | **+4.01** | 12.03 | 12.75 |
- **Sources.** `results/kK/sf2-<arm>-kK-s0-summary.sexp`. log_nav is cross-checked against the RESULT lines; they agree to
  ±0.0001. F85/F86 k3/k4 rows: `../score-floor-2-basfy-rerun-2026-12-05/results/kK/sf2q-<arm>-kK-s0-summary.sexp`.
- **CAGR, k0..k4.**
  | arm | k0 | k1 | k2 | k3 | k4 |
  |---|---|---|---|---|---|
  | S3 (k3/k4 rerun for the F85/F86 pairs) | 10.49 | 8.90 | 7.71 | 7.42 (orig 7.24) | 8.30 (orig 8.04) |
  | F85 | 8.68 | 6.49 | 6.16 | 6.24 (orig 6.11) | 6.58 (orig 6.11) |
  | F86 | 9.00 | 8.07 | 7.11 | 7.25 | 7.52 |
  | F90 | 7.94 | 7.12 | 5.79 | 6.26 | 6.39 |
  | F91 | 6.81 | 6.60 | 5.57 | 6.36 | 6.61 |
- **Median Sharpe / Calmar** (F85/F86 pairs on the rerun S3): S3 0.50 / 0.24; F85 0.38 / 0.21; F86 0.44 / 0.20. On the original S3 (the F90/F91 pairs): S3 0.48 / 0.24; F90 0.38 / 0.18; F91 0.40 / 0.20.
**The decision rows.**
- **F85: HARM.** Median −0.424 ≤ −0.20, and 5/5 seeds negative (on the originals: −0.437, 5/5).
- **F90: HARM.** Median −0.437, 5/5 negative.
- **F91: HARM.** Median −0.531, 5/5 negative.
- **F86: INCONCLUSIVE.**
  - The median of −0.191 is above −0.20, so HARM fails, although 5/5 seeds are negative (on the originals: −0.147, 4/5).
  - PASS fails on every return clause: the median is below +0.20, and no seed is positive.
  - PASS would also fail on ΔDD (+5.79 pp > +3), Δ_BW (−0.116 < −0.10) and the trace test (0/5 on the originals).
**End date.** These are year-end medians of Δ; "HARM-shaped" means a median ≤ −0.20 with at least 4/5 seeds negative. F85 and F86 are re-measured with the rerun k3/k4 (private `sf2q-*-equity_curve.csv`); every statement below holds on both bases.
- **F85.**
  - About level through 2009 (−0.06 to 0.00).
  - HARM-shaped at 13 year-ends: 2010–18, 2020 and 2023–25.
  - 2019 and 2021–22 sit at −0.18 to −0.20.
- **F86.**
  - Ahead through 2009, 5/5: +0.01 in 2000, rising to +0.20 in 2008; 2009 +0.14.
  - Behind from 2010 (−0.09 to −0.17). The exceptions are 2020 (+0.06, 3/5) and 2022 (+0.01, 3/5).
  - Never HARM-shaped.
- **F90.** +0.01 to +0.05 through 2009; HARM-shaped at every year-end from 2010 to 2025 (−0.23 to −0.50).
- **F91.**
  - +0.03 to +0.04 in 2000–02; −0.02 to −0.08 from 2003 to 2009.
  - HARM-shaped at every year-end from 2010 to 2025 (−0.31 to −0.56).
- **In every arm, the cost starts with the 2009–10 reopen.** 2010 alone moves the median by −0.23 to −0.27 (F85 −0.06 →
  −0.30; F86 +0.14 → −0.09; F90 +0.01 → −0.26; F91 −0.08 → −0.31).
**Cross-seed pairings (25 per arm, description).** F is above S3 in 3 of 25 pairings (F85, rerun S3), 6 (F86, rerun S3; 9 on the originals), 2 (F90) and 0 (F91).
F91's best seed (1.7439) is below S3's worst (1.8519). The first run had 0 for both F95 and F96.
### 1.3 Bear-and-reopen windows (BW), Δ_rest, leave-one-window-out
**Convention.** This is the convention of score-floor `RESULTS.md` §1.3, which follows gate-before-cap RESULTS §1.3.
- A window's Δ is the change in ln(NAV_F/NAV_S3) from the last close before the window starts to the last close on or
  before it ends.
- W1 starts from the initial $100k.
- Δ_rest = Δ − Δ_BW.
- The source is the private `equity_curve.csv`. All five arms have identical date sets.
- The same code reproduces the first read's F95/F96 window figures exactly.
**F85**
| seed | 2000-01→2003-06 | 2007-10→2009-12 | 2022-01→2023-12 | Δ_BW | Δ_rest | without W1 | without W2 | without W3 |
|---|---|---|---|---|---|---|---|---|
| k0 | +0.000 | −0.042 | −0.139 | −0.181 | −0.256 | −0.181 | −0.139 | −0.042 |
| k1 | +0.000 | −0.045 | −0.115 | −0.160 | −0.433 | −0.160 | −0.115 | −0.045 |
| k2 | +0.000 | −0.056 | −0.107 | −0.164 | −0.219 | −0.164 | −0.107 | −0.056 |
| k3 (rerun) | +0.000 | −0.036 | −0.114 | −0.150 | −0.141 | −0.150 | −0.114 | −0.036 |
| k4 (rerun) | +0.000 | −0.053 | −0.098 | −0.151 | −0.272 | −0.151 | −0.098 | −0.053 |
| **median** | +0.000 | −0.045 | −0.114 | **−0.160** | **−0.256** | −0.160 | −0.114 | −0.045 |
| ~~k3 original~~ (BASFY) | +0.000 | −0.036 | −0.114 | −0.149 | −0.132 | −0.149 | −0.114 | −0.036 |
| ~~k4 original~~ (BASFY) | +0.000 | −0.053 | −0.104 | −0.157 | −0.321 | −0.157 | −0.104 | −0.053 |
**F86**
| seed | W1 | W2 | W3 | Δ_BW | Δ_rest | without W1 | without W2 | without W3 |
|---|---|---|---|---|---|---|---|---|
| k0 | +0.023 | −0.040 | −0.117 | −0.134 | −0.226 | −0.157 | −0.094 | −0.017 |
| k1 | +0.023 | −0.007 | −0.092 | −0.076 | −0.128 | −0.099 | −0.068 | +0.016 |
| k2 | +0.024 | −0.068 | −0.075 | −0.120 | −0.028 | −0.143 | −0.052 | −0.044 |
| k3 (rerun) | +0.000 | +0.023 | −0.139 | −0.116 | +0.075 | −0.116 | −0.139 | +0.023 |
| k4 (rerun) | +0.012 | −0.039 | −0.087 | −0.115 | −0.076 | −0.127 | −0.076 | −0.028 |
| **median** | +0.023 | −0.039 | −0.092 | **−0.116** | **−0.076** | −0.127 | −0.076 | −0.017 |
| ~~k3 original~~ (BASFY) | +0.000 | +0.023 | −0.138 | −0.116 | +0.118 | −0.116 | −0.138 | +0.023 |
| ~~k4 original~~ (BASFY) | +0.012 | −0.039 | −0.087 | −0.114 | −0.014 | −0.126 | −0.075 | −0.027 |
| ~~original median~~ | +0.023 | −0.039 | −0.092 | −0.116 | −0.028 | −0.126 | −0.075 | −0.017 |
**F90**
| seed | W1 | W2 | W3 | Δ_BW | Δ_rest | without W1 | without W2 | without W3 |
|---|---|---|---|---|---|---|---|---|
| k0 | +0.049 | −0.029 | −0.118 | −0.099 | −0.519 | −0.148 | −0.069 | +0.020 |
| k1 | +0.049 | +0.002 | −0.093 | −0.042 | −0.395 | −0.091 | −0.044 | +0.051 |
| k2 | +0.049 | −0.060 | −0.077 | −0.088 | −0.389 | −0.137 | −0.028 | −0.011 |
| k3 | +0.025 | +0.033 | −0.110 | −0.052 | −0.190 | −0.078 | −0.085 | +0.058 |
| k4 | +0.038 | −0.034 | −0.088 | −0.084 | −0.324 | −0.122 | −0.051 | +0.004 |
| **median** | +0.049 | −0.029 | −0.093 | **−0.084** | **−0.389** | −0.122 | −0.051 | +0.020 |
**F91**
| seed | W1 | W2 | W3 | Δ_BW | Δ_rest | without W1 | without W2 | without W3 |
|---|---|---|---|---|---|---|---|---|
| k0 | +0.039 | −0.034 | −0.107 | −0.102 | −0.796 | −0.141 | −0.068 | +0.005 |
| k1 | +0.039 | −0.010 | −0.066 | −0.036 | −0.529 | −0.076 | −0.027 | +0.029 |
| k2 | +0.039 | −0.059 | −0.059 | −0.078 | −0.453 | −0.117 | −0.020 | −0.020 |
| k3 | +0.015 | +0.021 | −0.089 | −0.052 | −0.166 | −0.068 | −0.073 | +0.037 |
| k4 | +0.028 | −0.042 | −0.055 | −0.070 | −0.284 | −0.098 | −0.028 | −0.015 |
| **median** | +0.039 | −0.034 | −0.066 | **−0.070** | **−0.453** | −0.098 | −0.028 | +0.005 |
- **Window signs.**
  | arm | W1 | W2 negative | W3 negative | Δ_rest negative |
  |---|---|---|---|---|
  | F85 | exactly 0 on every seed | 5/5 | 5/5 | 5/5 |
  | F86 | positive 4/5 (k3 0.000) | 4/5 | 5/5 | 4/5 |
  | F90 | positive 5/5 | 3/5 | 5/5 | 5/5 |
  | F91 | positive 5/5 | 4/5 | 5/5 | 5/5 |
  F85's W1 is exactly zero because its placed entries equal S3's until after W1 ends. The first differences are k0 NVR on
  2003-08-22 and k3 FICO on 2003-08-29.
- **Leave-one-out (description only).** Dropping any one window leaves the median Δ_BW between −0.160 and +0.020 in every
  arm.
- **PASS clause on Δ_BW (moot, since no arm meets PASS's return clauses).** F85 (−0.160) and F86 (−0.116) would fail it;
  F90 (−0.084) and F91 (−0.070) would meet it.
- **Entry date against NAV accrual.** Net is Σ_A − Σ_D (§1.5); the median of each slice is taken by the decision date of the
  trips.
  | arm | W1 | W2 | W3 | outside the windows |
  |---|---|---|---|---|
  | F85 (rerun k3/k4) | 0.000 | −0.164 | −0.298 | −0.151 |
  | F86 (rerun k3/k4) | +0.022 | −0.147 | −0.292 | +0.135 |
  | F90 | +0.045 | −0.138 | −0.288 | −0.187 |
  | F91 | +0.034 | −0.137 | −0.263 | −0.211 |
  - In NAV terms the windows are small. By decision date, W2 and W3 carry −0.40 to −0.47 of Net in every arm, almost
    identically across seeds.
  - Most of it is ODSY (W2) and MMYT (W3), whose gains accrue after the windows close (§4.5).
  - Outside the windows, F86's Net is positive on 3/5 seeds (both bases). On the original cells F85's W3 was −0.305 and F86's outside +0.190.
### 1.4 Floor clause
- **Seeds inside the 0.45-log single-cell floor:**
  - F85 k0, k2, k3 and k4 (−0.437, −0.383, −0.291, −0.424; rerun k3/k4; on the originals k4 −0.478 was outside);
  - all five F86 seeds;
  - F90 k1, k3 and k4 (−0.437, −0.242, −0.409);
  - F91 k3 and k4 (−0.218, −0.354).
- **The clause moves no count.** It makes an untraced Δ inside the floor description only, and HARM reads the raw Δ. The
  counts the rule uses are therefore unchanged: 0/5 positive for F85, F86 (rerun; 1/5 on the originals), F90 and F91.
- **Mirror sense.** Every negative Δ is accounted for by the floor's own trades: Net ≤ 0.5Δ on every negative seed of every
  arm (§1.5, rerun basis).
- **F86 k3 on the original cells was the exception.** Δ was +0.003 and Net −0.098, traced in neither sense and reported as no effect. On the rerun Δ is −0.041; Net is −0.158 (§1.5), so the seed is now accounted for in the mirror sense like every other negative seed.
### 1.5 Trace test
**Method.**
- w = realised P&L ÷ the arm's own NAV on the entry date.
- Inputs: private `trades.csv` and `equity_curve.csv`, joined on position_id to `entries.tsv`.
- Cohorts A (F-only) and D (S3-only) are keyed on (symbol, decision date).
- Open positions are marked at the final price, keyed by the audit's position_id.
**Rerun basis (the PREREG's rows; k0–k2 original pairs, k3/k4 the §1.9 rerun pairs).** Same method and code as below;
private `sf2q-<arm>-kK-s0-{trades.csv,equity_curve.csv,entries.tsv,open_positions.csv,final_prices.csv,trade_audit.sexp.gz}`
(results repo acdba58 / 95d4d14). Only the k3/k4 rows change; k0–k2 are the rows in the tables below.
| arm, seed | Δ | Σ_A (n; open) | Σ_D (n; open) | Net | D entries below the floor: n (share; Σw) | traced? |
|---|---|---|---|---|---|---|
| F85 k3 | −0.291 | +0.304 (60; +0.033) | +0.863 (109; +0.000) | −0.559 | 72 (66 %; +0.573) | no |
| F85 k4 | −0.424 | −0.025 (70; +0.000) | +0.596 (110; +0.063) | −0.621 | 78 (71 %; +0.619) | no |
| F86 k3 | −0.041 | +0.478 (64; +0.024) | +0.636 (160; +0.000) | −0.158 | 121 (76 %; +0.685) | no |
| F86 k4 | −0.191 | +0.550 (85; +0.000) | +0.853 (183; +0.120) | −0.304 | 123 (67 %; +0.696) | no |
- **No seed is traced in F85 or F86** (0/5 each): every Δ is negative. Net ≤ 0.5Δ on every seed of both arms, so the
  mirror sense holds on all ten. |Net| ≥ |Δ| on every rerun seed; F86 k2 (original pair) stays the one exception.
- **Cohort D by S3's score tier on k3/k4 (rerun):** below 85 72 / 78 (Σw +0.573 / +0.619, identical to the originals);
  85, in D for F86, 49 / 45 (Σw +0.112 / +0.077; the originals' 50 / 46 included BASFY at −0.055 / −0.057).
- **Re-admission class in F85's D, k3/k4 (rerun):** 53 / 61, Σw +0.517 / +0.570.
- The F90 and F91 tables stay on the original cells, as the rerun PREREG says.
**Original cells, every seed** (F85 and F86 k3/k4 rows superseded by the block above):
**F85**
| seed | Δ | Σ_A, F85-only trips (n; open part) | Σ_D, displaced S3 trips (n; open part) | Net = Σ_A − Σ_D | D entries scored < 85: n (share; Σw) | traced? |
|---|---|---|---|---|---|---|
| k0 | −0.437 | +0.098 (67; +0.033) | +0.721 (100; +0.000) | −0.623 | 68 (68 %; +0.740) | no |
| k1 | −0.593 | −0.255 (55; −0.001) | +0.818 (84; +0.024) | −1.073 | 64 (76 %; +0.780) | no |
| k2 | −0.383 | +0.030 (56; +0.000) | +0.461 (88; +0.033) | −0.430 | 69 (78 %; +0.514) | no |
| k3 | −0.281 | +0.328 (65; +0.033) | +0.867 (109; +0.000) | −0.539 | 72 (66 %; +0.573) | no |
| k4 | −0.478 | −0.086 (74; +0.000) | +0.602 (116; +0.063) | −0.688 | 78 (67 %; +0.619) | no |
**F86**
| seed | Δ | Σ_A (n; open) | Σ_D (n; open) | Net | D entries scored < 86: n (share; Σw) | traced? |
|---|---|---|---|---|---|---|
| k0 | −0.360 | +0.323 (73; +0.024) | +0.803 (160; +0.000) | −0.479 | 118 (74 %; +0.699) | no |
| k1 | −0.203 | +0.405 (69; +0.000) | +0.895 (149; +0.057) | −0.490 | 109 (73 %; +0.764) | no |
| k2 | −0.147 | +0.575 (73; +0.022) | +0.710 (155; +0.033) | −0.135 | 116 (75 %; +0.600) | no |
| k3 | +0.003 | +0.482 (65; +0.024) | +0.580 (161; +0.000) | −0.098 | 122 (76 %; +0.630) | no |
| k4 | −0.128 | +0.536 (85; +0.000) | +0.785 (185; +0.120) | −0.249 | 124 (67 %; +0.621) | no |
**F90**
| seed | Δ | Σ_A (n; open) | Σ_D (n; open) | Net | D entries scored < 90: n (share; Σw) | traced? |
|---|---|---|---|---|---|---|
| k0 | −0.617 | +0.074 (75; +0.024) | +0.875 (164; +0.000) | −0.801 | 134 (82 %; +0.843) | no |
| k1 | −0.437 | +0.188 (71; +0.000) | +0.989 (161; +0.057) | −0.801 | 125 (78 %; +0.924) | no |
| k2 | −0.477 | +0.317 (75; +0.000) | +0.837 (168; +0.033) | −0.520 | 132 (79 %; +0.739) | no |
| k3 | −0.242 | +0.318 (64; +0.024) | +0.763 (174; +0.000) | −0.445 | 137 (79 %; +0.783) | no |
| k4 | −0.409 | +0.320 (83; +0.000) | +0.913 (188; +0.120) | −0.593 | 140 (74 %; +0.782) | no |
**F91**
| seed | Δ | Σ_A (n; open) | Σ_D (n; open) | Net | D entries scored < 91: n (share; Σw) | traced? |
|---|---|---|---|---|---|---|
| k0 | −0.898 | +0.037 (92; +0.033) | +1.197 (207; +0.000) | −1.160 | 179 (86 %; +1.192) | no |
| k1 | −0.566 | +0.198 (83; −0.001) | +1.246 (195; +0.024) | −1.048 | 165 (85 %; +1.209) | no |
| k2 | −0.531 | +0.341 (82; +0.009) | +0.895 (204; +0.033) | −0.554 | 173 (85 %; +0.734) | no |
| k3 | −0.218 | +0.352 (73; +0.057) | +0.725 (209; +0.000) | −0.372 | 178 (85 %; +0.765) | no |
| k4 | −0.354 | +0.293 (85; −0.001) | +0.808 (222; +0.087) | −0.515 | 183 (82 %; +0.712) | no |
- **No seed is traced: 0/5 in every arm.** "Δ_k > 0" fails on every seed except F86 k3, where Net (−0.098) is below 0.5Δ.
  The trace is a clause of PASS only, so it touches no HARM.
- **Mirror check (description only).**
  - Net ≤ 0.5Δ on every negative seed.
  - |Net| ≥ |Δ| on every seed except F86 k2 (−0.135 against −0.147) and F86 k3.
  - The remainder is unfilled tickets, matched-pair differences, and the interest and compounding on the floors' idle cash
    (§4.4).
- **Cohort D by S3's score tier** (PREREG addition; k0..k4):
  | S3 score tier | in D for | trips per seed | Σw per seed |
  |---|---|---|---|
  | below 85 | every arm (identical) | 68 / 64 / 69 / 72 / 78 | +0.740 / +0.780 / +0.514 / +0.573 / +0.619 |
  | 85 | F86, F90, F91 | 50 / 45 / 47 / 50 / 46 | −0.041 / −0.016 / +0.086 / +0.057 / +0.002 |
  | 86–89 | F90, F91 | 16 / 16 / 16 / 15 / 16 | +0.144 / +0.161 / +0.139 / +0.153 / +0.161 |
  | 90 | F91 | 45 / 40 / 41 / 41 / 43 | +0.348 / +0.285 / −0.005 / −0.018 / −0.070 |
  D's at-or-above-floor part is small except where a ≥ 91 doubler is seed-varying, e.g. APPS in F85 k3's D.
- **Re-admission-class entries in D** (stage points 0, from `cascade_rationale`; the PREREG asks for F90 and F91):
  - F90: 50 / 52 / 50 / 53 / 62, of which 3 / 2 / 4 / 3 / 4 at score 90.
  - F91: 85 / 84 / 78 / 82 / 93, of which 38 / 34 / 32 / 32 / 35 at score 90 (Σw +0.369 / +0.312 / +0.038 / +0.018 /
    −0.020).
  - F85, for comparison: 52 / 51 / 49 / 53 / 61, Σw +0.709 / +0.733 / +0.525 / +0.517 / +0.577.
### 1.6 Walk of the five largest-|w| names in cohorts A and D
**Scope.**
- The union of the five largest-|w| trips of A and of D, per arm and seed, is 51 trips on 50 names.
- Each was checked against the local bar store:
  - entry and exit fills inside the day's raw range;
  - trade return against adjusted-close return;
  - one-day moves above 40 %;
  - zero-volume days in the hold.
| name (cohort; arm, seeds) | result |
|---|---|
| APPS, BFH, CCJ, DY, ELLI, FCNCA, GASS, GDI1, GEF, HLIT, HOSS, HURN, IDXX, JBLU, JNS, LAD, MMYT, MPC, MSTR, NFLX, ONIT, OTEX, PEGA, RPRX, SGEN, SKX, SLH, STEC_old1, TIBX, TLND, TREX, TWLO, UHAL, VCYT, WTTR | Clean. |
| INVX (A; F86), FOSL (A), NAVBQ (A), WING | Trade return above the adjusted close-to-close (INVX +93.3 % against +75.9 %; FOSL +82.8 % against +71.8 %; NAVBQ +47.1 % against +35.4 %). In each case the exit filled at the open, mostly by laggard rotation, near the day's high. WING (+50.8 % against +62.4 %) is the other way: the adjusted series includes five dividends, one of them the 2018-02-08 special. |
| ATML (D; S3 k2), OKLO (A; F91 k2) | ATML: the stop exit filled at 0.942× the close (+81.0 % against +97.5 %). OKLO: the entry filled at 0.915× the close, inside the day's range (+23.8 % against +12.5 %). |
| BMCH (D; F86/F90/F91 k2), ODSY (D), OPSW | Delisting exits, dated the day after the last bar at the last close (#2672 guard). BMCH's last two bars (2021-01-04/05) are zero-volume merger stubs. |
| OKE (A; F90 k0, F91 k2) | The spin-off is applied as split factor 1.14286 against the store's 1.1422 (2014-02-03). The entry is carried in the post-adjustment basis (0.852× the close). V13 display class. |
| BKE (A; F90 k2; also in F86's A on k2–k4) | Known defect #3174. Decided 2021-11-26, score 101. The trade returns −20.5 % against adjusted −4.1 %: a special dividend went ex on the exit day and the stop sold at the open on the dividend drop. `ex_dividend_stop_adjust` defaults to false and is not set in this run's params. |
| KSL (A; F85 k1) | The stop exit filled 0.06 % below the day's low (fill/low 0.9994). Immaterial (w −1.3 %); §7 D6. |
| SK (D, every arm; k0/k2–k4) | 8 zero-volume days in the hold. The first read's D1 class (suspect series, not confirmed). |
| SUPR_old2 (A; F85 k1) | 36 zero-volume days in the hold. The first read's D2 class. |
| **BASFY (D for F86/F90/F91 on k3/k4; shared by F85 and S3)** | **Confirmed data defect** (§7 D1). The store carries a one-bar print on 2017-10-06 at 0.25× the prior close, reversed ×3.994 the next day. The trade (decided 2017-08-25, score 85, entered 2017-09-08) stopped out on that bar at −74.0 %, w −5.54 / −5.68 % in S3 k3/k4. |
**Cap clause (A side).**
- BKE sits in F90 k2's A five and carries a known, filed defect.
- Read as a confirmed defect, the clause caps F90 at INCONCLUSIVE. That is an upper bound and cannot lift a HARM.
- Bounded anyway: removing BKE's w moves F90 k2 from −0.477 to −0.457 and leaves the median at −0.437.
- SUPR_old2 (suspect, unconfirmed) and KSL (an immaterial fill artefact) sit in F85's A, whose row is HARM.
**Bounding checks for D.** The adjustment is taken to first order with log compounding: ln((1 + w′)/(1 + w)) on S3's side.
- **SK** (unconfirmed; S3's w +0.080 to +0.082 on k0/k2/k3/k4, removed):
  | arm | Δ, k0..k4 | median | negative seeds | row |
  |---|---|---|---|---|
  | F85 | −0.356 / −0.593 / −0.301 / −0.200 / −0.398 | −0.356 | 5/5 | still HARM |
  | F86 | −0.279 / −0.203 / −0.065 / +0.084 / −0.048 | −0.065 | 4/5 | still INCONCLUSIVE |
  | F90 | −0.536 / −0.437 / −0.395 / −0.161 / −0.329 | −0.395 | 5/5 | still HARM |
  | F91 | −0.817 / −0.566 / −0.449 / −0.137 / −0.274 | −0.449 | 5/5 | still HARM |
  No row moves.
- **BASFY** (confirmed).
  - It is in D for F86, F90 and F91 on k3/k4. S3's loss there is fake, so repairing it raises S3 and lowers those arms' Δ.
  - It leaves F85 alone, because F85 holds the same trade.
  - On a clean bar the position would have run on. Relative to the entry close, the adjusted path is:
    | date | 2017-10-05 | 2017-12-29 | 2018-01-19 (high) | 2018-06-29 | 2018-12-31 |
    |---|---|---|---|---|---|
    | path | 1.045 | 1.083 | 1.183 | 0.978 | 0.719 |
  - Position size at entry: 7.49 % of NAV in S3 k3 (257 × 101.45 on $348,201) and 7.68 % in S3 k4 (332 × 101.45 on
    $438,659), from the private `trades.csv` and `equity_curve.csv`. (The first draft said "about 7.5 %" for both.)
  - The clean exits bracket: the entry stop of 88.25 (−13 %) gives w′ ≈ −1.0 %; the highest close (1.1832× entry,
    2018-01-19) gives w′ = +1.37 % (k3) / +1.41 % (k4). The flat exit is therefore not the lower end; it is shown because
    the low end only moves F86 further from HARM.
  | arm | S3 corrected at w′ = 0 (flat exit) | at the high-close exit (w′ +1.37 / +1.41 %) | row |
  |---|---|---|---|
  | F86 | k3 −0.054, k4 −0.186; median −0.186, 5/5 negative | k3 −0.068, k4 −0.2004; median −0.2004, 5/5 negative | the bound crosses the HARM line |
  | F90 | median −0.466 | — | HARM |
  | F91 | median −0.531 | — | HARM |
- **Reading (corrected after qc-results).**
  - The rule asks for a rerun "only if the bound could move the verdict row." At the high-close exit the bound puts F86's
    median at −0.2004 with 5/5 negative, which is the HARM row. So the bound could move the row, and the clause requires
    the rerun before the verdict is written.
  - The first draft skipped the rerun by arguing that no stop achieves the high-close exit and by offsetting the bound with
    BKE and SK. Neither argument is in the PREREG, and neither BKE (#3174, the record's own ex-dividend stop behaviour)
    nor SK (unconfirmed) is a confirmed D-side bar defect. That reading is withdrawn.
  - The rerun was run with BASFY quarantined on k3/k4 (§1.9). F86's row is written from it: median −0.191, 5/5 negative,
    INCONCLUSIVE. The realized correction (S3 +0.044 / +0.063 log on k3 / k4) is a new path, not the bound.
### 1.7 Measures 1–8 (per arm, median over seeds; S3 / F85 / F86 / F90 / F91)
**Rerun basis, S3 / F85 / F86** (k3/k4 from §1.9; same code as the table below). Rows not listed are unchanged:
| measure | whole run | 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|---|
| ln(end/start) | 2.112 / 1.667 / 1.921 | 0.371 / 0.352 / 0.566 | 1.033 / 0.696 / 0.676 | 0.755 / 0.568 / 0.680 |
| Δ vs S3 (seeds positive) | −0.424 (0) / −0.191 (0) | −0.019 (1) / +0.195 (5) | −0.238 / −0.341 (0 each) | −0.119 (1) / −0.045 (1) |
| closed round trips | 572 / 538 / 495 | 143 / 140 / 121 | 180 / 166 / 150 | 250 / 232 / 226 |
| win % per round trip | 39.8 / 38.2 / 38.0 | 44.1 / 44.2 / 47.1 | 47.8 / 43.2 / 42.0 | 31.6 / 30.7 / 29.9 |
| median return per trip % | −3.83 / −4.02 / −4.07 | −2.28 / −2.33 / −2.10 | −1.68 / −3.60 / −3.31 | −4.93 / −5.31 / −5.31 |
| `No_structural_stop` skips per year | 763 / 708 / 657 | 610 / 597 / 544 | 857 / 768 / 712 | 824 / 761 / 715 |
- Unchanged on the rerun basis: max DD and Ulcer by period, placed longs per year, funded doublers (and doublers by seed),
  median score at entry. F86's whole-run ln is unchanged because its cells are byte-identical.
- **Measure 6** (rerun): F85's list < 20 on 223–225 open Fridays (Bullish 177–179, Neutral 46); "S3 placed, F85 none"
  53–75 (40–55, 13–20). F86: 400–403 and 95–115 (74–87, 20–28). List medians, list = 0 and cap binding unchanged.
- **Measure 7** (rerun; median n, Σw, doublers): F85 shared 473; A 60, +0.030, 0 (inside BW 3, −0.012; outside 56,
  +0.041); D unchanged. F86 A 73, +0.478, 1 (outside 69, +0.512); D 160, +0.803, 2 (inside 23, +0.395; outside 137, +0.408).
  Net by decision window, median: F85 W2 −0.164, W3 −0.298, outside −0.151; F86 W1 +0.022, W2 −0.147, W3 −0.292, outside
  +0.135 (3/5 positive). Net by entry year: unchanged at two decimals except F85 2018 +0.06 and F86 2017 −0.06.
- **Measure 5** (rerun; exposure by regime, from the rerun packs' `kK_nav.json`, §2): S3 / F85 / F86 invested share by
  read in force, whole run, Bullish 63.8 / 60.2 / 57.5, Neutral 42.1 / 34.4 / 31.4, Bearish 17.6 / 16.8 / 16.0; inside BW
  Bearish 13.9 / 13.9 / 14.2, outside BW 34.3 / 28.9 / 24.9. Every cell equals the original at one decimal except F85
  2017–26 (all days 56.0, was 56.3; Bullish 62.4, was 62.5). Positions held 5.16 / 4.88 / 4.54, unchanged (§4.1).
- T-bill interest as % of final NAV (rerun): S3 8.0–10.1, F85 10.3–13.4, F86 10.2–12.4. HHI unchanged.
**Original cells, every seed and arm** (F90/F91 stand on these; S3/F85/F86 superseded where the block above differs):
| measure | whole run | 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|---|
| ln(end/start) | 2.049 / 1.584 / 1.921 / 1.640 / 1.694 | 0.371 / 0.352 / 0.566 / 0.405 / 0.334 | 1.033 / 0.696 / 0.676 / 0.610 / 0.643 | 0.732 / 0.534 / 0.680 / 0.643 / 0.708 |
| Δ vs S3 (seeds positive) | −0.437 (0) / −0.147 (1) / −0.437 (0) / −0.531 (0) | −0.019 (1) / +0.195 (5) / +0.048 (5) / −0.037 (0) | −0.238 / −0.341 / −0.389 / −0.375 (0 each) | −0.119 (1) / −0.011 (2) / −0.090 (1) / +0.025 (3) |
| max DD % | 32.1 / 30.5 / 37.9 / 37.9 / 33.2 | 13.5 / 12.7 / 15.3 / 13.2 / 12.8 | 24.0 / 24.9 / 24.8 / 26.9 / 26.6 | 32.1 / 30.5 / 37.9 / 37.9 / 33.2 |
| Ulcer | 12.0 / 11.6 / 14.1 / 13.8 / 12.8 | 6.0 / 5.9 / 6.5 / 6.2 / 6.4 | 9.5 / 11.0 / 11.8 / 12.2 / 11.9 | 16.9 / 15.6 / 20.3 / 19.6 / 17.2 |
| placed longs per year | 25.7 / 23.8 / 21.5 / 21.1 / 20.1 | 17.8 / 17.4 / 14.9 / 14.1 / 12.8 | 27.4 / 24.5 / 21.5 / 21.0 / 19.9 | 31.9 / 29.4 / 28.0 / 28.1 / 26.8 |
| closed round trips | 572 / 540 / 495 / 490 / 461 | 143 / 140 / 121 / 114 / 104 | 180 / 166 / 150 / 148 / 141 | 250 / 234 / 226 / 227 / 215 |
| funded doublers | 8 / 6 / 7 / 7 / 7 | 1 each | 3 / 2 / 2 / 2 / 2 | 4 / 3 / 4 / 4 / 4 |
| win % per round trip | 39.8 / 38.2 / 38.0 / 37.6 / 37.4 | 44.1 / 44.2 / 47.1 / 45.6 / 42.7 | 47.8 / 43.2 / 42.0 / 42.3 / 42.6 | 31.6 / 30.2 / 29.9 / 30.4 / 31.6 |
| median return per trip % | −3.83 / −4.02 / −4.07 / −4.23 / −4.42 | −2.28 / −2.33 / −2.10 / −2.38 / −4.24 | −1.68 / −3.60 / −3.31 / −3.24 / −3.33 | −5.06 / −5.31 / −5.31 / −5.35 / −5.70 |
| median score at entry | 95 / 95 / 95 / 95 / 100 | | | 95 / 98 / 98 / 99 / 100 |
| `No_structural_stop` skips per year (measure 8) | 763 / 708 / 657 / 646 / 587 | 610 / 597 / 544 / 534 / 498 | 857 / 768 / 712 / 700 / 633 | 824 / 760 / 715 / 703 / 629 |
- **Doublers by seed, k0..k4.**
  | arm | k0 | k1 | k2 | k3 | k4 |
  |---|---|---|---|---|---|
  | S3 | 11 | 8 | 6 | 7 | 9 |
  | F85 | 8 | 7 | 5 | 5 | 6 |
  | F86 | 8 | 8 | 6 | 6 | 7 |
  | F90 | 8 | 8 | 6 | 6 | 7 |
  | F91 | 7 | 7 | 6 | 6 | 7 |
- **Measure 5** (exposure by regime, inside and outside BW): §4.1.
- **Measure 6, the floor's reach** (`cascade.tsv`). 1,099 Fridays on which the macro gate allowed buying (1,335 Fridays in
  all: 930 Bullish, 169 Neutral, 236 Bearish).
  | arm | Fridays with list < 20 (Bullish, Neutral) | share of open Fridays | PREREG expectation (C3 k0) | list = 0 | median list (p10–p90) | S3 placed, arm placed none (Bullish, Neutral) | cap binds (> 20 pass) |
  |---|---|---|---|---|---|---|---|
  | S3 | — | — | — | 0 | 303 (140–489) | — | 1,097 |
  | F85 | 224–225 (179, 46) | 20.4 % | 23.4 % | 0 | 36 (13–86) | 53–76 (40–56, 13–20) | 856–857 |
  | F86 | 400–403 (323–326, 77) | 36.6 % | 41.5 % | 1 | 25 (9–56) | 95–114 (74–86, 20–28) | 669–670 |
  | F90 | 437–439 (355–357, 82) | 39.9 % | 44.8 % | 1 | 24 (8–54) | 98–119 (76–91, 21–28) | 632–634 |
  | F91 | 568–569 (471–472, 97) | 51.7 % | 56.0 % | 3 | 19 (6–46) | 130–145 (107–114, 22–31) | 496–500 |
  | (F95, first run) | 621–624 | 56.7 % | | 6 | 17 | 151–167 | 436–440 |
  | (F96, first run) | 954 | 86.8 % | | 29 | 8 | 267–282 | 129 |
  The measured shares run 3–5 pp below the PREREG's C3-based expectation. The jumps are the same: 85→86 adds 16 pp and
  90→91 adds 12 pp, on the cut scores 85 and 90.
- **Measure 7, cohorts by position_id** (median n, Σw, doublers).
  | arm | shared | A all | A inside BW | A outside BW | D all | D inside BW | D outside BW |
  |---|---|---|---|---|---|---|---|
  | F85 | 472 | 65, +0.030, 0 | 4, −0.023, 0 | 61, +0.041, 0 | 100, +0.721, 3 | 16, +0.444, 1 | 84, +0.272, 2 |
  | F86 | 407 | 73, +0.482, 1 | 4, −0.023, 0 | 69, +0.516, 1 | 160, +0.785, 2 | 23, +0.395, 1 | 137, +0.370, 1 |
  | F90 | 400 | 75, +0.317, 1 | 4, −0.023, 0 | 71, +0.327, 1 | 168, +0.875, 2 | 26, +0.363, 1 | 142, +0.512, 1 |
  | F91 | 366 | 83, +0.293, 1 | 4, −0.023, 0 | 79, +0.317, 1 | 207, +0.895, 3 | 28, +0.361, 1 | 179, +0.577, 2 |
  - Inside the windows the floors add almost nothing (4 trips), while D holds 16–28 trips worth +0.36 to +0.44.
  - Net by entry year: 2009 −0.15 to −0.16 in every arm; 2023 −0.28 to −0.30; 2020 +0.26 (F86, F90); 2005 +0.16 (F86).
### 1.8 Known confounds, as they played out
- **Path, not score.** 86–90 % of every arm's A are tickets S3 could not fund (§4.3). The cohort split is mostly cash path.
- **The floor moves the cap.** Measure 6: the arm's list is shorter than 20 on 20–52 % of open Fridays.
- **Score ties and the tie seed.** MSTR at 90 is reached on k0/k1 only, in every arm that admits it (§4.5e). The tie seed is
  what decides 90 against 91.
- **One market history.**
  - The two reopen tickets that carry most of each Δ (ODSY, MMYT) are in D on every seed with near-identical w.
  - So 5/5 is consistency across tie orders, not across histories.
- **Nested arms on one control.** Each kink in the curve is a named set of trips (§4.6), not an independent estimate.
- **Points chosen after the first read.** As the PREREG says, between-arm reads carry no verdict.
- **BW is inherited** from gate-before-cap; nothing in this run was tuned to it.
### 1.9 BASFY rerun (k3/k4, BASFY quarantined)
**Why.** qc-results on #3776 found that §1.6's own bound reached F86's HARM line (median −0.2004 at the high-close exit),
so the PREREG's bar-walk clause required a rerun of the affected seeds with the name quarantined before F86's row was
written. Kit and addendum: `../score-floor-2-basfy-rerun-2026-12-05/` (`PREREG.md`, `chain.sh`, `make_specs.sh`,
`qlists.md5.txt`, `orig.md5.txt`). Each rerun cell is the original spec with BASFY removed from every `universe_schedule`
list; nothing else changes. Same source (`git diff --quiet e74bc1681 HEAD -- trading/`) and the same pinned image
`sha256:11be20ea9dd4`. Six cells: S3, F85, F86 on k3 and k4 (`sf2q-<arm>-kK`).

**QCHECK** (replaces the tripwire; `results/kK/sf2q-<arm>-kK-s0.qcheck.log` in the rerun kit):
```
QCHECK PASS sf2q-S3-k3-s0: Fm=2017-09-15 (on or after the BASFY decision 2017-08-25), Ef=2017-09-08; identical before 2017-09-08: 4606 equity rows, 348 closed trips, 357 entries identical; trips orig-only 223, here-only 223
QCHECK PASS sf2q-F85-k3-s0: Fm=2017-10-27 (on or after the BASFY decision 2017-08-25), Ef=2017-09-08; identical before 2017-09-08: 4606 equity rows, 317 closed trips, 327 entries identical; trips orig-only 210, here-only 208
QCHECK PASS sf2q-F86-k3-s0: Fm=none (none), Ef=none; identical whole run (every round trip less position_id, and equity_curve.csv byte-identical); trips orig-only 0, here-only 0
QCHECK PASS sf2q-S3-k4-s0: Fm=2017-08-25 (a BASFY Friday), Ef=2017-09-08; identical before 2017-08-25: 4596 equity rows, 343 closed trips, 350 entries identical; trips orig-only 228, here-only 226
QCHECK PASS sf2q-F85-k4-s0: Fm=2017-08-25 (a BASFY Friday), Ef=2017-09-08; identical before 2017-08-25: 4596 equity rows, 323 closed trips, 331 entries identical; trips orig-only 217, here-only 216
QCHECK PASS sf2q-F86-k4-s0: Fm=none (none), Ef=none; identical whole run (every round trip less position_id, and equity_curve.csv byte-identical); trips orig-only 0, here-only 0
```
- All six PASS. S3 and F85 are identical to their originals before 2017-09-08 (k3) and 2017-08-25 (k4); F86 is identical
  for the whole run on both seeds, because F86 never held BASFY. So the rerun moves only the S3 side of F86's pairs.
- **PAIR / LIVE** (chain logs): V6 exit 0 on all four F pairs (`sf2q-<arm>-kK-s0.v6diff-S3.log`: "V6 | 0 | 0 | agree").
  LIVE: F85 k3 215 (142 / 73), k4 223 (132 / 91); F86 k3 281 (205 / 76), k4 330 (223 / 107). All ≥ 30.
- Validators exit 0 on all six cells; universe_size 9,582 (BASFY removed); the same four names ABSENT.

**Results** (`sf2q-<arm>-kK-s0-summary.sexp`; RESULT lines agree):
| cell | final NAV | ln(NAV/100k) | max DD % | Δ vs S3 | ΔDD pp | Δ_BW | Δ_rest |
|---|---|---|---|---|---|---|---|
| S3 k3 | 665,693.73 | 1.8957 | 29.56 | — | — | — | — |
| F85 k3 | 497,571.80 | 1.6046 | 24.99 | −0.2911 | −4.57 | −0.150 | −0.141 |
| F86 k3 | 638,806.81 | 1.8544 | 36.26 | −0.0412 | +6.70 | −0.116 | +0.075 |
| S3 k4 | 826,443.08 | 2.1120 | 26.13 | — | — | — | — |
| F85 k4 | 540,899.86 | 1.6881 | 25.00 | −0.4239 | −1.13 | −0.151 | −0.272 |
| F86 k4 | 682,992.13 | 1.9213 | 34.65 | −0.1906 | +8.52 | −0.115 | −0.076 |
Δ_BW from the private `equity_curve.csv` with §1.3's code, which reproduces the original cells' figures exactly.

**The rows, per the rerun PREREG** (k0–k2 original pairs, k3/k4 rerun pairs):
- **F85:** −0.437, −0.593, −0.383, −0.291, −0.424; median −0.424, 5/5 negative → **HARM** (unchanged row). Median ΔDD
  −1.58 pp, Δ_BW −0.160.
- **F86:** −0.360, −0.203, −0.147, −0.041, −0.191; median −0.191, 5/5 negative → HARM fails on the median (needs ≤ −0.20)
  → **INCONCLUSIVE**. Median ΔDD +5.79 pp, Δ_BW −0.116; PASS fails on every clause.
- **F90 and F91 were not rerun.** In their pairs the only BASFY position is S3's fake −74 % exit, which raises their k3/k4
  Δ; correcting it can only lower them. Their k0–k2 already fix the medians at ≤ −0.437 (F90) and ≤ −0.531 (F91), and
  their original k3/k4 are negative. The bound cannot move either row, so the clause does not call for a rerun.
- No further defect was found by this revision's pack read (§2) that would enter the bound.

**Restated on the rerun basis.** As the rerun PREREG asks, the trace (§1.5), measures 1–8 (§1.7), the window and
entry-date reads (§1.3) and the §4 descriptions are restated for F85 and F86 with k3/k4 from these cells. They use the same
analysis code as the original read, which reproduces every original figure it was checked against, and read only the
committed public files and the private halves in `dayfine/trading-results` (acdba58, 95d4d14). Each section's "Rerun
basis" block gives the restated figures; the original tables follow it. Figures read from the pack's `kK_nav.json` or
`kK_peaks.json` (invested share, positions held, Friday-only exposure, Friday state in the traces, open gain at peaks)
come from the rerun packs for S3 and F85 (§2, results repo 832c3b5); F86's rerun cells are byte-identical to its
originals, so its original pack (a5940ff) serves both bases. Nothing restated moves a row: the trace is a PASS clause only, and no
restated description reverses an original reading.
- **Bar walk of the rerun cohorts** (same code, five largest-|w| trips of A and D per arm and seed: 39 trips on 39 names):
  no new defect. BASFY is gone; every flagged name is a known class from §1.6 (ATML, BMCH, FOSL, INVX, KSL, NAVBQ, ODSY,
  OPSW, SK, SUPR_old2, WING). The SK bound on the rerun basis: F85 median −0.344 (5/5 negative), F86 −0.110 (4/5); no row
  moves.
## 2. Review packs (RV1, RV3)
**Scope.**
- The packs are for the **original** cells (k0..k4 of each F arm, rendered at results repo a5940ff,
  `dev/experiments/score-floor-2-2026-12-01/review-pack/{F85,F86,F90,F91}/site/`). The BASFY rerun cells have their own
  packs, read below under "Rerun packs".
- Every image was read: top plus every part. F85 top + 27 parts, F86 top + 26, F90 top + 26, F91 top + 25 (including F91
  parts 24–25, missing from the first draft). No render failures; every image md5 distinct. The read was done by an
  image-reading sub-agent in the dispatcher's session; its notes are summarised here.
- `inline.html` is 49.3 / 47.1 / 46.8 / 45.1 MB (F85 / F86 / F90 / F91). Headers read run e74bc1681, pack 1ddcfae2d. The
  pack's `kK_nav.json` agrees with the private equity curve within $0.50 on all 6,659 days.

**Bad bars (#3775).**
- No new BASFY-style one-bar spike in any pack.
- V13 (entry price outside the day's bar) lists the same names in every arm: WTRG 2003-11-21, PH 2007-04-04, OKE
  2013-09-18, NEOG 2017-09-05, HCSG 2010-10-05, GGG 2000-11-16, CBSH 2005-07-13 (F91 lists only PH, OKE, NEOG, HCSG).
  The entry/bar ratios are later-split-basis shapes, not spikes (PH 58.98 vs ~88, 2:3; NEOG 52.79 vs ~69.7, 3:4; GGG
  24.33 vs ~36.3, 2:3; HCSG 15.74 vs ~23.3, 2:3; WTRG 20.18 vs ~25, 4:5). This is the known V13 split-basis display
  class (OKE is the spin-off case of §1.6), not a new defect. The pack's "Prices" note says it excludes these from flags,
  yet V13 still lists them: a pack inconsistency. NLC (no bar on its exit date, F85 and F86) is the known V16 case (§7).
- SATL (2026-04-01 → 2026-06-24, in the give-backs of F85, F86 and F90: peak open +88 %, exit −12.0 %, grade D, yet
  faithfulness A / 100.0) was the one candidate shape for a spike. Checked against the bar store
  (`data/S/L/SATL/data.csv`, 2026-03-25 → 2026-06-26): no close-to-close move beyond ×1.3 or ×0.77; the high is 12.00 on
  2026-05-26 on 15.1 M shares. A real round trip; clean.
- The V7 lists (19–28 hits) are short-history names (WDR, TRW1, TRNO, TOELY, MTRJY, MSTR, MNT, MHX, LULU, LENXQ), not bad
  bars. V9, V10, V14, V18, V21, V22 and V23 counts are similar across arms (§7).

**What the remaining parts showed, per arm.**
- **F85.** Headline +807 % vs SPY +706 %, CAGR 8.7 %, max DD −42.2 %, 538 trades. NAV peaks are concentrated: MSTR 32.8 %
  and APPS 23.2 % at 2021-02-09, ADMA 26.7 % at 2024-11-11. 14 reopens (2009-05 sat out, 2011-11 lagged, 2025-05
  invested and lagged). Flat stretch k0 2021-02-09 → 2024-11-08, 1,368 days at −42.2 %. Faithfulness scorecard: bear
  defense 68.3, selection 99.6, volume 83.9, stop/risk 90.5, riding winners 86.1, portfolio 100, recovery 63.1; the
  per-trade table (parts 15–26) runs F to A with no anomaly. Trade overlap 378 in every seed; largest seed-varying trades
  APPS, MSTR, CLS, LGND, BMCH. Consistent with the bullets below and §4.
- **F86.** +880 %, CAGR 9.0 %, max DD −42.4 %, 492 trades. At the 2004-02-18 peak HLIT carries $22,657 of open gain (the
  TRMB "n/a" is D4). 64 of 262 stop exits filled more than 0.5 % beyond the stop; worst three years 2017–19 (+16.0 % vs
  +52.4 %). Winners ADMA, MSTR, CLS, APPS; give-backs SATL (above) and OKLO. Conformance R2 84.2 %, R6 92.1 %, R8 88.8 %.
  Failing checks: screen-week volume 71/492, stop within 15 % 26/492, macro week 10/492, fill at/above trigger 10/10 (the
  V13 names). Scorecard bear defense 65.7, recovery 53.6. Overlap 369 / 193 / 70; seed-varying MSTR, CLS, LGND, SKX,
  IART.
- **F90.** +658 %, CAGR 7.9 %, max DD −43.3 %, 490 trades; ten eras ending eroded 2025–26 at 0.94× SPY. Trail never raised
  on 69 k0 trades; fill-week volume under 2× on 446/490; 65 of 261 stop exits more than 0.5 % beyond. Yearly 2020 +66.6 %,
  2022 −18.6 %, 2024 +44.3 %. Winners ADMA, MSTR, CLS, APPS; losers TGOPY, FN. V13 pairs as listed above. Flat stretch k0
  1,367 days at −43.3 %. Scorecard bear 65.5, selection 99.6, recovery 53.6. Overlap 366 / 190 / 63.
- **F91.** +472 %, CAGR 6.8 %, max DD −32.6 %, 471 trades. Eras built 2000–02, eroded 2003–06, built 2007–08, eroded
  2009–19 (to 0.99×), built 2020, eroded 2021–26 (to 0.71×). Peaks APPS 32.6 % (2021-03-12), CLS/ADMA 2024, no MSTR.
  Initial stop under 2 % on 11 trades; fill-week volume under 2× on 430/471; 63 of 262 stop exits beyond 0.5 %. Yearly
  2020 +50.4 %, 2022 −18.8 %, 2024 +35.1 %, 2025 −4.7 %. Conformance R1 100 %, R2 82.9 %, R6 92.4 %, R8 88.6 %. Hindsight
  "All" top-5 124.04; hard-stop actual $335k vs 8 % $339k / 15 % $336k. Grades k0 A357/B18/C91/D1/F4; scorecard bear 68.4,
  selection 100, recovery 48.8; per-trade table F to A with no anomaly. Parts 24–25: seeds chart and yearly-by-seed
  (spreads 2013 15.5, 2023 12.1, 2024 23.5); overlap 350 / 172 / 51; seed-varying CLS, LGND, SKX, IART, TREX.
- Nothing in the parts read in this revision contradicts a bullet below or §4, and none of it is a new defect that would
  enter the BASFY bound.

**Cosmetic pack issues (all four packs unless stated).**
- SPY scaling: "both start at $1M" while NAV starts at $100k, so Eras ratio charts read 10× low (D3, #3760).
- Seeds chart: k0 and k3 share one colour (orange), and the y-axis prints raw values such as 28000000.00.
- The Trade overlap card and its tables are clipped at the right edge.
- The missed-winners miss-reason text is clipped on the right (F90, F91).
- The screener-score Q2 label reads "95.00–95.00" (F86, F90).
- Hindsight "Top-5 / net %" outliers where net P&L is near zero: F91 1,304 (2000), 2,349 (2007), 1,934 (2015); F86 and
  F90 about −4,400 to −5,400 for 2024.
- Peak-gain basis guard looks past the peak (D4): F86 k0 TRMB "n/a" at 2004-02-18; also NEOG, WING/MTW, PH.

**Rerun packs (S3 and F85, seeds k3 and k4).**
- **Built and committed.** `chain.sh pack S3` and `pack F85` (host-only, `--no-container`, from the private halves at
  acdba58 / 95d4d14), pushed to results repo 832c3b5 at
  `dev/experiments/score-floor-2-basfy-rerun-2026-12-05/review-pack/{S3,F85}/site/`. Headers read run 2983bfa89, pack
  7aac70fd3. F86 has no rerun pack: its sf2q cells are byte-identical to its sf2 cells (QCHECK, `cmp`), so the original F86
  pack (a5940ff) is its pack on both bases. Each pack's `kK_nav.json` agrees with the rerun equity curve within $0.50.
- **Read in full, by the dispatcher's session (no sub-agent):** S3 top + 27 parts, F85 top + 26 parts, every image opened.
  The standard S3 render left parts 10–13 and 26–27 blank: a capture failure on the 39,364 px page, not missing data. Those
  sections (validator, diagnostics, faithfulness, seeds, review agenda) were re-captured from the same `inline.html` with the
  sections already read hidden, and read. The F85 render (38,146 px) had no blank part.
- **Bad bars.** None new. BASFY is absent from both packs (2017's worst trade is IRWD −$4k in S3 k3, STRP −$4k in F85 k3).
  No daily NAV move exceeds ±8 % on any rerun seed (largest +7.9 %, F85 k3 on 2024-08-09). The worst post-2017 trip is
  TGOPY −22.1 %; the best are APPS +526 %, ADMA +300 % and CLS +231 %, the known winners of every arm. V13 lists the same
  split-basis names as the original packs (WTRG, PH, OKE, NEOG, HCSG, GGG, CBSH) plus FLO 2013-01-03 (16.54 against a
  23.82–24.82 bar, 2:3, a later-split basis), all before the 2017 divergence; NLC is the known V16 case. Nothing enters
  the BASFY bound, and no verdict row can move.
- **What differs from the original S3 / F85 packs** (k3 / k4):
  - S3: +566 % / +726 % against +537 % / +676 %; max DD 29.6 % / 26.1 % (unchanged / 26.2 %); 587 / 582 trades (k4 was
    584). The NAV ratios match the measured BASFY effect (+0.044 / +0.063 log).
  - F85: +398 % / +441 %; max DD 25.0 % / 25.0 %; 538 / 551 trades.
  - Peak composition: S3 k3 2021-04-12 APPS $199,964 (33.6 % of peak NAV), down 29.6 % to 2023-10-27; S3 k3 2024-12-11
    ADMA 19.2 % and MMYT 15.9 %, down 24.5 % to 2026-06-23 (still below). F85 k3 2024-07-16 CLS 22.2 %, ADMA 15.0 %, and
    2024-11-11 ADMA 26.8 %, down 22.4 % (still below).
  - F85 eras: built 2008 to 2.01×, eroded 2017–26 from 1.33× to 0.62× ("mostly in cash through rebounds", DOWN days
    +6.6 % vs +84.9 % at 16 % invested; UP days +93.6 % vs +170.0 % at 64 % invested). Worst three years 2019–21, +39.9 %
    against +99.9 %. Average invested 49 % of NAV and 4.8 positions (S3: 52 %, 5.1).
  - Seeds: S3's k3-only trades are led by APPS $123k, F85's k4-only by LGND $26k and BMCH $26k; trade overlap 453 / 263
    (S3) and 450 / 189 (F85).
- **Oddities, all present in the original packs:**
  - SUPR_old2 2015-02-20 tops the breakout-volume quartile at 1,562.77×, the known zero-volume base (D2).
  - JBLU 2010-06-14 is F85's one stop exit filled 2–5 days after the breach (−15.4 %, −$2k), the same trip as in every
    original F85 seed.
  - The "Concentrated gains at NAV peak" bullets read n/a for MTW (S3 k3, 2018-01-26) and PH, WING, MTW (F85 k3): the D4
    basis guard.
  - HUB 2021-10-15 (S3 k3, F85 k4; +$1.5k) prints its levels on a reverse-split price scale (25,631.9 and 31,500). The
    trade is small, and the same trip is on the original S3 k0.
- **Cosmetic:** the same as the original packs (below): SPY scaled to $1M against a $100k NAV (D3); raw y-axis labels
  (`28000000.00`); the trade-overlap card and the missed-winners reasons clipped on the right. New: the standard render
  of the S3 page blanks on capture.
- **Signal bullets (RV3) of the rerun packs, where they differ from the originals:**
  1. S3 k3 tiles +566 %, CAGR 7.4 %, DD −29.6 %, Sharpe 0.44, 587 trades, win 39.9 %, PF 1.44, 12 of 27 years beating SPY.
     *Confirmed* (`summary.sexp` k3, 565.69 %). F85 k3 +398 %, CAGR 6.2 %, DD −25.0 %, Sharpe 0.38, 538 trades, win
     38.5 %, PF 1.33, 9 of 27 years. *Confirmed*.
  2. S3 "eroded 2009–2019 (1.93→1.07×) mostly in cash through rebounds", "eroded 2025–26 (1.26→0.83×): holdings lagged",
     ends 0.83× SPY. *Confirmed*; it is S3's own path and no floor reading rests on it.
  3. F85 "eroded 2017–2026 (1.33→0.62×)", ending 0.62× SPY. *Refined:* the cash share of that leg is the floor's (F85
     invested 56.0 % against S3's 60.2 % over 2017–26, §4.1), and ln(F85/S3) over 2017–26 is −0.119 on the rerun basis
     (§1.7).
  4. S3 and F85 seed spreads +566 / +726 % and +398 / +441 %. *Confirmed*; the remaining seeds are on the original cells.
  5. "Ten trades made $419k of the $263k realised total" (F85 k3). *Confirmed* as the fat-tail shape of §4.2.
  6. Reopen table, 14 reopens, 2009-05 sat out, 2025-05 invested and lagged: unchanged from the originals.

**Signal bullets (RV3), read from the k0 packs of the original cells.**
**S3 bullets.**
- S3 is byte-identical to sf-S3 and udr-S3. Its bullets are addressed in `../universe-depth-rerun-2026-11-26/RESULTS.md`
  §RV3 and `../score-floor-2026-12-01/RESULTS.md` §2; none changes.
**F85 bullets** (k0 pack; Confirmed / Refined / Not traced):
1. **Tiles.** +807 % (SPY TR +706 %), CAGR 8.7 %, max DD −42.2 %, Calmar 0.21, Sharpe 0.50, vol 14.3 %, 538 trades
   (19.6/yr), win 39.2 %, PF 1.54, average hold 87 days, beats SPY in 11 of 27 years. *Confirmed* (summary.sexp k0:
   806.90 %, 8.68, 42.22, 0.21, 0.50).
2. **Seed spread** +807 / +429 / +387 / +381 / +381 %. *Confirmed*.
3. **"Eroded 2009–12 (2.14→1.47×): cash through rebounds,** DOWN days +2.4 % against +27.4 % at 32 % invested." *Confirmed*.
   - Against S3, F85's median moves −0.29 over 2009–12.
   - F85 is less invested than S3 in 2009–16 in every regime: Bullish 58.0 against 63.8 %, Neutral 41.1 against 55.8 %
     (§4.1).
4. **"Eroded 2021–26 (1.79→1.12×): holdings lagged,** UP days +39.3 % against +100.4 % at 60 %, not an exposure effect."
   *Refined*.
   - Paired against S3, the stretch costs −0.24.
   - Most of it falls in 2023–24 (year-end −0.11 and −0.13), when S3's MMYT (D on every seed) ran.
   - The SPY-relative erosion is otherwise shared with S3.
5. **Concentrated gains.** MSTR 32.8 % and APPS 23.2 % of peak NAV at the 2021-02-09 peak, then −42.2 % to 2022-09-30.
   ADMA 26.7 % at the 2024-11-11 peak, then −21.7 % to 2026-06-23. *Confirmed* (`k0_peaks.json`; S3 k0 holds the same pair).
   - The "gave back open gains after the 2024-11-11 peak" bullet carries dollar figures and is not quoted.
6. **Worst three-year stretch** 2023–25 (+46.5 % against SPY +85.5 %). *Confirmed*: the stretch where MMYT sits in D.
7. **Reopens.**
   - 2009-05 sat out: 0 entries, −1.4 % against +19.1 %. *Confirmed*; F85's list on 2009-10-30 had 2 names (§4.5a).
   - 2011-11: lagged, 5 entries.
   - 2025-05: invested and lagged, 12 entries, +0.9 % against +16.6 %.
8. **Concentration.** Ten trades made 1.52× the realised total; the 136 A-grade trades made 2.54×; interest is 0.16× the
   realised trade P&L. *Confirmed* in direction: interest is a larger share in every F arm (§4.1).
9. **Book.** Average invested 50 %, about 4.9 positions. *Confirmed* (k0; the medians over seeds are 49.3 % and 4.88).
10. **Largest seed-varying trades.**
    - APPS 2020-06-15 (37.0 % impact, k0 only), MSTR 2020-10-12 (k0/k1), CLS (not k2), LGND (not k3), BMCH 2020-08-11
      (k2/k4).
    - 2020 by seed: +70.0 / +26.4 / +17.3 / +10.8 / +20.3 %.
    - *Confirmed*: F85 holds APPS on k0 only, because its score-85 positions hold the cash on k1–k4 (§4.5c).
11. **Pre-existing classes** (k0..k4 where given). These scale with entries, and none bears on the verdict.
    - Initial stop < 2 % below E: 10 / 11 / 11 / 13 / 11.
    - E ≥ 10 % below the decision close: 11 / 12 / 11 / 11 / 12.
    - Trail never raised (basis factor ≥ 1.05): 78 / 80 / 76 / 81 / 77.
    - Fill-week volume < 2×: 491 of 538. Filled from above: 87.
    - 4 % fallback stop: 0.
    - Stop exits more than 0.5 % beyond the stop: 76 of 283.
    - Sold at an open after the stop day: 1.
    - D/F losers that then moved ≥ 15 %: 129.
    - Saturday fills: 0. V13: 7 (6 skipped).
**F86 bullets** (k0 pack):
1. **Tiles.** +880 %, CAGR 9.0 %, max DD −42.4 %, Calmar 0.21, Sharpe 0.51, vol 14.6 %, 492 trades (17.9/yr), win 39.0 %,
   PF 1.59, average hold 88 days, 11 of 27 years. *Confirmed* (879.51 %, 9.00, 42.41, 0.21, 0.51).
2. **Seed spread** +880 / +681 / +517 / +539 / +583 %. *Confirmed*.
3. **Built 2000–02 (→1.73×), eroded 2003–05 (→1.50×), built 2006–08 (→2.56×).** *Refined*. Paired against S3, F86 gains
   +0.08 over 2003–05 and +0.10 over 2006–08. Those are HLIT (2003-09) and INVX (2005-08), the score-88 trips F86 alone buys
   (§4.5d).
4. **"Eroded 2009–12 (→1.72×): cash,** DOWN +1.1 % against +27.4 % at 25 %." *Confirmed*.
   - −0.35 paired over 2009–12.
   - The year table puts 2009 at 2 % invested (−1.6 % against +26.4 %).
   - 2010 at 43 % (+3.8 % against +15.1 %; 27 entries opened).
5. **"Eroded 2017–19 (→1.32×): holdings lagged,** UP +12.9 % against +27.2 % at 67 %, not exposure." *Not traced to the
   floor*: paired against S3 the change is about 0; the erosion is shared with S3.
   - The worst three-year stretch, 2017–19 (+16.0 % against +52.4 %), is the same case.
6. **Built 2020 (→1.86×).** *Confirmed*: +0.21 paired. F86 holds APPS on every seed; S3 on two.
   - Year table 2020: +67.4 % against +18.3 % at 62 % invested.
   - 2020 by seed: +67.4 / +62.0 / +43.9 / +44.1 / +48.0 %.
7. **Concentrated gains.**
   - HLIT 15.1 % of peak NAV at the 2004-02-18 peak, then −15.3 % to 2004-05-07. *Confirmed*: HLIT is in F86's A on every
     seed.
   - MSTR 32.7 % and APPS 23.2 % at the 2021-02-09 peak, then −42.4 % to 2022-09-30. ADMA 26.4 % at 2024-11-08, then
     −20.0 %. *Confirmed*.
8. **Reopen table (14 reopens).**
   - 2003-05-02: 5/12 entries, +18.1 % against +13.8 %.
   - 2009-05-01: sat out.
   - 2010-08-06: 8/15 entries, +22.2 % against +17.9 %, ahead.
   - 2011-11-04: lagged.
   - 2020-06-05: 7/13 entries, +53.4 % against +16.8 %, ahead.
   - 2025-05-30: invested and lagged.
   - *Confirmed* as description; the 2009 row is the reopen where ODSY sits in D.
9. **Year table.** 2023: +10.8 % against +26.2 % at 30 % invested, 2.7 positions. *Confirmed*: the MMYT year (§4.5b).
   2024: +44.3 %, 82 %.
10. **Seeds card.** 369 / 193 / 70 (in every seed / in some / in one only); 263 trades held by some seeds but not all.
    *Refined*: with open positions, 372 / 195 / 71; mean pairwise Jaccard 0.763 against S3's 0.645 (§4.8).
11. **Largest seed-varying trades.** MSTR 2020-10-12 (32.1 %, k0/k1), CLS 2023-07-03 (24.2 %, not k2), LGND 2012-12-17
    (15.5 %, not k3), SKX 2014-03-10 (k2 only), IART 2001-06-11 (k0/k3). *Confirmed*: S3's seed-varying set too.
12. **Missed winners.** Owned share 1.0 / 1.6 / 1.6 % by forward-return bucket. Description.
13. **Concentration.** Ten trades 1.42× the realised total; the 126 A-grade trades 2.44×; interest 0.15×.
    **Book.** 48 % invested, about 4.6 positions. *Confirmed* (median 46.9 %, 4.54).
14. **Pre-existing classes.**
    - Initial stop < 2 %: 11 / 10 / 10 / 13 / 10.
    - E ≥ 10 % below: 9 / 9 / 9 / 9 / 10.
    - Trail never raised: 69 / 66 / 67 / 67 / 64.
    - Fill-week < 2×: 444 of 492. Filled from above: 82.
    - Fallback: 0.
    - Stop exits > 0.5 % beyond: 64 of 262.
    - Sold at an open after the stop day: 2.
    - D/F losers ≥ 15 %: 116.
    - Saturday: 0. V13: 8 (4 skipped).
**F90 bullets** (k0 pack):
1. **Tiles.** +658 %, CAGR 7.9 %, max DD −43.3 %, Calmar 0.18, Sharpe 0.47, vol 14.0 %, 490 trades, win 39.4 %, PF 1.54,
   10 of 27 years. *Confirmed* (657.58 %, 7.94, 43.30, 0.18, 0.47).
2. **Seed spread** +658 / +518 / +344 / +400 / +416 %. *Confirmed*.
3. **Built 2007–08 (→2.27×); "eroded 2009–12 (→1.48×): cash,** DOWN −3.6 % against +27.4 % at 16 %." *Confirmed*: −0.37
   paired over 2009–12.
4. **Eroded 2017–19 (→1.04×) and 2025–26 (→0.94×), holdings lagged.** *Not traced to the floor* beyond −0.06 over 2017–19.
   - The ratio ends at 0.94× after a 2.27× peak, so "trails SPY" over the whole window depends on the end date.
5. **Concentrated gains.** MSTR 32.7 % and APPS 23.3 % at 2021-02-09, then −43.3 % to 2022-09-30; ADMA 26.4 % at
   2024-11-08. *Confirmed*.
6. **Reopens.** 2009-05 sat out (+0.0 % against +19.1 %); 2011-11 (4 entries, −1.3 %); 2025-05 (12 entries, +0.8 %).
   Description.
7. **Worst three-year stretch** 2017–19 (+11.0 % against +52.4 %). Mostly shared with S3.
8. **Seeds card** 366 / 190 / 63; 253 held by some seeds. *Refined*: 369 / 192 / 63 with open positions.
9. **Concentration.** Ten trades 1.51×; the 128 A-grade trades 2.57×; interest 0.16×.
   **Book.** 46 %, about 4.6 positions. *Confirmed* (44.9 %, 4.47).
10. **Pre-existing classes.**
    - Initial stop < 2 %: 12 / 11 / 11 / 14 / 11.
    - E ≥ 10 % below: 10 / 9 / 9 / 9 / 10.
    - Trail never raised: 69 / 67 / 67 / 67 / 64.
    - Fill-week < 2×: 446 of 490. Filled from above: 81.
    - Stop exits > 0.5 % beyond: 65 of 261.
    - Sold at an open after the stop day: 2.
    - D/F losers: 112.
    - V13: 7 (6 skipped).
**F91 bullets** (k0 pack):
1. **Tiles.** +472 %, CAGR 6.8 %, max DD −32.6 %, Calmar 0.21, Sharpe 0.42, vol 12.7 %, 471 trades, win 38.2 %, PF 1.44,
   11 of 27 years. *Confirmed* (471.98 %, 6.81, 32.63, 0.21, 0.42).
2. **Seed spread** +472 / +444 / +320 / +412 / +445 %. *Confirmed*. It is the tightest of the four arms (SD 0.121; §4.8).
3. **Eras (part-3).**
   | era | ratio vs SPY | UP days (F91 / SPY · invested) | MIXED | DOWN |
   |---|---|---|---|---|
   | built 2000–02 | → 1.76× | | | |
   | eroded 2003–06 | → 1.28× | | | |
   | built 2007–08 | → 2.03× | | | |
   | eroded 2009–19 | → 0.99× | +129 / +146 % · 58 % | −6 / +15 % · 31 % | +1 / +58 % · 16 % |
   | built 2020 | → 1.25× | | | |
   | eroded 2021–26 | → 0.71× | +28 / +100 % · 56 % | | −3 / +30 % · 17 % |
   - *Confirmed*: paired, −0.51 over 2009–19 and +0.23 in 2020.
   - *Refined*: −0.21 over 2021–26.
4. **Concentrated gains.**
   - APPS 32.6 % at the 2021-03-12 peak, then −32.6 % to 2022-09-30, with no MSTR. *Confirmed*: F91 cannot buy a 90. This
     is why its k0/k1 max DD is shallower (§4.9).
   - CLS 22.6 % and ADMA 15.3 % at the 2024-07-16 peak; ADMA 27.3 % at 2024-11-11.
5. **Reopen table (part-3, 14 reopens).**
   - 2009-05-01: 0/0 entries, sat out.
   - 2010-08-06: 8/15 entries, +20.5 % against +17.9 %, ahead.
   - 2011-11-04: 4/7 entries, lagged.
   - 2020-06-05: 7/11 entries, +42.1 % against +16.8 %, ahead.
   - 2022-11-25: 1/1 entries in 26 weeks, +0.8 % against +5.3 %.
   - 2025-05-30: 12/18 entries, invested and lagged.
   - *Confirmed*: the 2009 and 2022-11 rows are the reopen starvation of §4.5. One entry in 26 weeks after the 2022 reopen
     is the list-length effect.
6. **Worst three-year stretch** 2017–19 (+8.9 % against +52.4 %). Mostly shared with S3.
7. **Concentration.** Ten trades 1.59×; the 121 A-grade trades 2.97×; interest 0.21× (the largest of the four).
   **Book.** 44 %, about 4.3 positions. *Confirmed* (43.3 %, 4.21).
8. **Missed winners (part-3).** 16,203 bar-store symbols scanned, 22,209 qualifying weekly episodes. Description.
9. **Pre-existing classes.**
   - Initial stop < 2 %: 11 / 12 / 12 / 12 / 11.
   - E ≥ 10 % below: 8 / 8 / 8 / 8 / 9.
   - Trail never raised: 61 / 57 / 57 / 59 / 54.
   - Fill-week < 2×: 430 of 471. Filled from above: 70.
   - Stop exits > 0.5 % beyond: 63 of 262.
   - Sold at an open after the stop day: 3.
   - D/F losers: 114.
   - V13: 4 (6 skipped).
## 3. Verdict
**HARM for F85, F90 and F91; INCONCLUSIVE for F86** (F85/F86 k3/k4 from the BASFY rerun, §1.9).
| arm | median Δ (final NAV vs S3) | seeds negative | CAGR given up | HARM-shaped |
|---|---|---|---|---|
| F85 | −0.424 (0.65×) | 5/5 | 1.7 pp | 13 year-ends from 2010 |
| F90 | −0.437 (0.65×) | 5/5 | 1.8 pp | every year-end 2010–25 |
| F91 | −0.531 (0.59×) | 5/5 | 2.1 pp | every year-end 2010–25 |
| F86 | −0.191 (0.83×) | 5/5 | 0.8 pp | never (median 0.009 log above the HARM line) |
- Over 26 years those losses are economically large. F86's is smaller but not nil: 0.83× S3's final NAV at the median, below S3 on 5/5 seeds.
- F86 sits inside the 0.45 single-cell floor on every seed.
**What this design can claim.** At the record configuration (live size 100k, pit-v13 top-3000, 2000–2026), a strict
screener floor at 85, 90 or 91 costs return. The cost is attributed (§4):
- **Every floor ≥ 85 removes the tier below 85.**
  - In S3 that tier is mostly re-admissions scored 60–80.
  - It holds 12 of 41 doublers and the record's largest reopen winners.
- **The freed cash buys S3's cash-skips,** which earn about nothing per trip.
- **The shorter list leaves Bullish and Neutral tapes under-invested.**
The HARM rows survive several checks (§4.7):
- the SK bound and the BASFY rerun (§1.6, §1.9);
- every end date from 2010;
- removing the top two winners from both cohorts.
**What it cannot claim.**
- **That the floor curve has a shape.** The kinks between 85, 86, 90 and 91 are named trips repeated across seeds (§4.6),
  and the PREREG makes them description only.
- **That score 85 is a harmful tier.** Its own trips net about zero. F85's extra cost over F86 is cash crowd-out on three
  tickets, not something in the tier.
- **That F86 is neutral.**
  - Its median is −0.191 with 5/5 seeds negative, 0.009 log short of the HARM line. The original cells read −0.147
    (1/5 level), flattered by the BASFY print in S3 (§1.6, §1.9).
  - The floor clause makes every F86 seed "no effect" at single-cell resolution.
- **Anything about floors below 85 or between the tested points.** Six points are not a surface (check 5).
- **Significance beyond "5/5 on one history".** The reopen tickets that carry the HARMs (ODSY, MMYT) are the same events on
  every seed.
**Consequence (PREREG).**
- **F85, F90, F91 (HARM):** close; do-not-revive at those values without a new mechanism argument. Signature: tail draws and
  idle cash, not a lost brake.
- **F86 (INCONCLUSIVE):** closes as a backtest lever, keep-as-axis.
- **The axis.** Three HARMs is not the PREREG's four, so the read does not propose closing the axis from 85 to 96.
  `min_score_override` stays (default `None`). No live-picks change.
- **Multiplicity** does not bear on a HARM, and no arm reached PASS's return shape.
## 4. Why the floors lose
**Basis of this section.** The rerun PREREG restates §4 for F85 and F86 with k3/k4 from the BASFY rerun (§1.9). Each
subsection opens with a "Rerun basis" block computed with the same code as the original figures; tables after it are the
original cells (F90/F91 stand on them). Figures from the pack's `kK_nav.json` (daily invested share and position count)
and `kK_peaks.json` (open gain at each peak) read the rerun packs for S3 and F85 k3/k4 (§2, results repo 832c3b5) and
F86's original pack, whose cells are byte-identical. The rerun packs' `kK_nav.json` agrees with the rerun equity curves
within $0.50 on every day.
### 4.1 The book: fewer positions, less exposure in Bullish and Neutral tapes
**Rerun basis.**
- **Invested share, positions held, the Friday-only perturbation** (rerun packs): every S3 / F85 / F86 median in the table
  below is unchanged at one decimal except F85 2017–26, all days 56.0 (was 56.3) and Bullish 62.4 (was 62.5). Positions
  held 5.16 / 4.88 / 4.54 and the Friday-only read (Bullish 64.2 / 60.4 / 57.6, Neutral 40.7 / 33.3 / 30.7, Bearish
  18.4 / 17.8 / 16.9) are unchanged. S3 and F85 differ from their originals only from 2017-08-25 (k4) / 2017-09-08 (k3) on
  (QCHECK), and k3/k4 are not the median seeds of most cells.
- **Position HHI** is unchanged; **T-bill interest as % of final NAV:** S3 8.0–10.1; F85 10.3–13.4; F86 10.2–12.4.
- **Where ln(F/S3) accrues** (equity curves only, so restated; rows that change):
  | arm | slice | Bullish | Neutral | Bearish |
  |---|---|---|---|---|
  | F85 | whole | −0.277 (0) | −0.167 (0) | −0.011 (2) |
  | | 2017–26 | −0.103 (1) | −0.033 (1) | +0.023 (5) |
  | | outside BW | −0.135 (0) | −0.117 (0) | −0.009 (2) |
  | F86 | whole | −0.063 (1) | −0.144 (0) | +0.015 (3) |
  | | 2017–26 | −0.032 (1) | −0.026 (1) | +0.012 (4) |
  | | outside BW | +0.061 (3) | −0.107 (0) | −0.026 (2) |
  Every other F85/F86 cell of the accrual table is unchanged. The readings below (not a brake; 2009–16 Bullish the largest
  slice; F86's edge 2000–08 Bullish) hold on both bases.
**Original cells.**
**Method.**
- Each day takes the latest Friday macro read strictly before it: 4,642 Bullish, 848 Neutral and 1,169 Bearish days.
- Invested share is from the pack's `kK_nav.json`.
- Figures are the median over seeds of the mean invested %, in the order S3 / F85 / F86 / F90 / F91.
| slice (Bullish / Neutral / Bearish days) | all days | Bullish | Neutral | Bearish |
|---|---|---|---|---|
| whole run (4,642 / 848 / 1,169) | 52.9 / 49.3 / 46.9 / 44.9 / 43.3 | 63.8 / 60.2 / 57.5 / 55.4 / 53.0 | 42.1 / 34.4 / 31.4 / 28.8 / 27.9 | 17.6 / 16.8 / 16.0 / 15.6 / 16.2 |
| 2000–08 (1,071 / 375 / 817) | 39.7 / 38.5 / 36.6 / 34.2 / 32.2 | 61.6 / 60.2 / 56.9 / 51.7 / 46.1 | 31.0 / 29.9 / 29.8 / 28.0 / 28.3 | 15.3 / 15.5 / 15.4 / 14.7 / 15.5 |
| 2009–16 (1,603 / 221 / 190) | 59.7 / 52.6 / 48.8 / 46.7 / 46.3 | 63.8 / 58.0 / 54.7 / 52.9 / 52.3 | 55.8 / 41.1 / 32.8 / 27.5 / 26.6 | 22.4 / 21.8 / 17.8 / 18.6 / 18.6 |
| 2017–26 (1,968 / 252 / 162) | 60.2 / 56.3 / 54.2 / 54.0 / 52.3 | 65.7 / 62.5 / 60.3 / 59.6 / 58.0 | 44.3 / 33.1 / 31.5 / 31.4 / 31.1 | 19.9 / 15.9 / 15.9 / 15.4 / 16.8 |
| inside BW (554 / 415 / 977) | 21.1 / 18.5 / 18.0 / 17.4 / 18.1 | 32.6 / 25.6 / 23.2 / 22.6 / 21.0 | 24.1 / 22.0 / 22.0 / 21.7 / 21.8 | 13.9 / 13.9 / 14.2 / 13.9 / 14.3 |
| outside BW (4,088 / 433 / 192) | 66.2 / 61.9 / 58.6 / 56.3 / 53.9 | 68.4 / 65.3 / 62.2 / 60.0 / 57.3 | 58.7 / 44.8 / 39.7 / 35.6 / 34.0 | 34.3 / 28.9 / 24.9 / 24.9 / 25.4 |
- **Positions held:** 5.16 / 4.88 / 4.54 / 4.47 / 4.21.
- **Position HHI:** S3 0.24–0.28; F85 0.26–0.31; F86 0.28–0.33; F90 0.29–0.34; F91 0.31–0.35.
- **T-bill interest as % of final NAV:** S3 8.0–10.2; F85 10.3–13.4; F86 10.2–12.4; F90 10.7–14.0; F91 11.9–14.1.
- **Perturbation: classify each Friday by its own read.** The picture is the same.
  - Bullish 64.2 / 60.4 / 57.6 / 55.5 / 53.0.
  - Neutral 40.7 / 33.3 / 30.7 / 28.2 / 27.1.
  - Bearish 18.4 / 17.8 / 16.9 / 16.4 / 17.3.
- **The shortfall is largest in Neutral tapes and in 2009–16.** In 2009–16 Neutral, the floors hold 26.6–41.1 % against S3's
  55.8 %.
**Where ln(F/S3) accrues**, by the day's read (median over seeds of the summed daily change; seeds positive in brackets):
| arm | slice | Bullish | Neutral | Bearish |
|---|---|---|---|---|
| F85 | whole | −0.277 (0) | −0.167 (0) | −0.012 (2) |
| | 2000–08 / 2009–16 / 2017–26 | −0.000 / −0.138 / −0.128 | −0.001 / −0.082 / −0.033 | −0.009 / −0.019 / +0.020 |
| | inside / outside BW | −0.138 (0) / −0.145 (0) | −0.048 (0) / −0.117 (0) | +0.005 (4) / −0.022 (2) |
| F86 | whole | −0.063 (2) | −0.149 (0) | +0.015 (3) |
| | 2000–08 / 2009–16 / 2017–26 | +0.184 (5) / −0.182 / −0.020 | −0.001 / −0.105 / −0.026 | +0.028 (5) / −0.043 / +0.012 |
| | inside / outside BW | −0.117 (0) / +0.080 (3) | −0.016 (1) / −0.112 (0) | +0.027 (4) / −0.026 (2) |
| F90 | whole | −0.356 (0) | −0.107 (0) | −0.010 (2) |
| | 2000–08 / 2009–16 / 2017–26 | −0.020 / −0.215 / −0.065 | +0.047 (5) / −0.111 / −0.042 | +0.020 (5) / −0.067 / +0.012 (5) |
| | inside / outside BW | −0.096 (0) / −0.261 (1) | −0.001 (2) / −0.088 (0) | +0.035 (5) / −0.048 (0) |
| F91 | whole | −0.415 (0) | −0.120 (0) | −0.041 (1) |
| | 2000–08 / 2009–16 / 2017–26 | −0.063 / −0.202 / +0.040 (3) | +0.018 (5) / −0.100 / −0.066 | −0.013 / −0.063 / +0.013 (4) |
| | inside / outside BW | −0.074 (0) / −0.325 (1) | −0.012 (1) / −0.108 (0) | +0.005 (3) / −0.055 (0) |
- **Not a brake.** Inside the windows, Bearish days are the floors' only consistently positive slice (+0.005 to +0.035). The
  Bullish-read reopen legs inside the same windows cost −0.074 to −0.138, 0/5 in every arm.
- **2009–16 Bullish is the largest single slice in every arm:** −0.138 to −0.215.
- **F86's edge is 2000–08 Bullish** (+0.184, 5/5): HLIT and INVX.
### 4.2 What the floor removes: the tier below 85, and the score does not order payoff
**Rerun basis** (S3 k3/k4 from the rerun; same code). S3's tier table changes only where BASFY sat:
| tier | trips per seed | pooled n | mean w | mean, top 5 % trimmed | median w | win | doublers (rate) |
|---|---|---|---|---|---|---|---|
| 85 | 45–50 | 236 | +0.092 % | −0.116 % | −0.182 % | 40.7 % | 0 |
| 91–94 | 25–30 | 134 | +1.059 % | −0.038 % | −0.846 % | 32.8 % | 7 (5.2 %) |
| 95 | 146–160 | 767 | +0.398 % | −0.059 % | −0.211 % | 43.8 % | 8 (1.0 %) |
| ≥ 96 | 213–227 | 1,113 | +0.183 % | −0.216 % | −0.555 % | 35.8 % | 12 (1.1 %) |
- The other tiers (below 85, 86–89, 90) are identical. The reading is unchanged: the tier below 85 has the only positive
  median and the highest win rate, with 12 of 41 doublers; payoff is not monotone in score.
- **The 85 tier by seed:** −0.08 / −0.04 / +0.18 / +0.23 / +0.17 % (lowest on k0/k1; second or third lowest on k2–k4). In
  2017–26 it is −0.03 % (n 64). With 0 doublers in 236 trips, the chance of none at a 1 % rate is about 0.09.
- **Mass points** (3,403 audit records): 85 8.2 %, 90 7.2 %, 95 26.8 %, 120 2.6 %; the others unchanged. The 85 recipes are
  39.0 / 30.9 / 19.1 % (89 %); the third (adequate volume + crossover + neutral sector) has mean w +0.43 %.
- **S3's doublers and which floors hold them:** unchanged for F85 and F86 (the table below).
**Original cells.**
**S3's long round trips by score at entry** (pooled over five seeds; private `trades.csv`, `screener_score_at_entry`):
| tier | trips per seed | pooled n | mean w | mean, top 5 % trimmed | median w | win | doublers (rate) |
|---|---|---|---|---|---|---|---|
| below 85 | 64–78 | 351 | +0.919 % | +0.158 % | +0.029 % | 50.1 % | 12 (3.4 %) |
| 85 | 45–50 | 238 | +0.037 % | −0.173 % | −0.249 % | 39.9 % | 0 |
| 86–89 | 15–16 | 79 | +0.959 % | +0.426 % | −0.013 % | 40.5 % | 0 |
| 90 | 40–45 | 210 | +0.257 % | −0.180 % | −0.171 % | 37.1 % | 2 (1.0 %) |
| 91–94 | 25–30 | 133 | +1.071 % | −0.035 % | −0.846 % | 33.1 % | 7 (5.3 %) |
| 95 | 146–160 | 769 | +0.399 % | −0.056 % | −0.206 % | 44.0 % | 8 (1.0 %) |
| ≥ 96 | 213–227 | 1,112 | +0.182 % | −0.217 % | −0.555 % | 35.7 % | 12 (1.1 %) |
- **Payoff is not monotone in score.**
  - The means are carried by doublers.
  - The tier below 85 has the only positive median and the highest win rate. It holds 12 of the 41 doublers.
  - The 85, 90, 95 and ≥ 96 tiers sit at +0.04 to +0.40 % mean.
  - The small 86–89 and 91–94 tiers have the highest means, but on 79 and 133 trips.
- **The 85 tier is not stably the worst.**
  - Mean w by seed: −0.08 / −0.04 / +0.18 / +0.11 / +0.00 %. It ranks lowest on k0/k1, and second or third lowest on
    k2–k4, where the 90 tier is below it.
  - Win 36–48 %.
  - By period: 2000–08 +0.06 % (n 100), 2009–16 +0.24 % (72), 2017–26 −0.22 % (66).
  - Without BASFY (§7 D1) its mean is +0.085 % (236 trips, win 40.3 %).
  - With 0 doublers in 238 trips, against about 2.4 expected at a 1 % rate, the chance of none is about 0.09.
- **What the tier below 85 is:** 251 later-Stage-2 re-admissions, 84 early Stage 2 and 16 breakouts.
  - The re-admissions below 85 (scores 60 / 70 / 80) are 50.2 trips per seed: mean w +1.174 %, win 51.4 %, all 12 doublers,
    Σw +0.589 per seed.
  - The class's score-90 part is 34.2 trips per seed: +0.420 %, 2 doublers, Σw +0.144 per seed.
  - So about 80 % of the re-admission class's Σw sits below 85.
  - The first read's "any floor above 90 removes the class" is therefore a lower bound on what a floor removes: every floor
    tested here removes most of the class already.
**Mass points.** S3's placed longs (3,401 pooled audit records):
| score | 95 | 105 | 85 | 80 | 110 | 90 | 100 | 101 | 91 | 120 | 70 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| share | 26.9 % | 11.2 % | 8.3 % | 7.8 % | 7.3 % | 7.1 % | 4.6 % | 4.3 % | 3.4 % | 2.5 % | 2.1 % |
The score adds a few categorical parts:
- stage: 30 for a breakout, 15 for early Stage 2, 0 for later Stage 2;
- volume: Strong 20 / Adequate 10;
- RS: crossover 30 / rising 20 / flat 10;
- overhead supply: 0–30, but 30 for virgin ground;
- sector: ±10.
Most names are virgin (supply 30), so scores land on multiples of 5 and 10.
- **Score 85 is 100 % early Stage 2 and 94 % virgin.** Three recipes make up 90 % of it:
  - strong volume + RS rising + neutral sector: 39 %, mean w −0.17 %, win 36 %;
  - adequate volume + RS rising + strong sector: 31 %, +0.26 %;
  - adequate volume + RS crossover + neutral sector: 20 %, +0.17 %.
- **Score 95 is the same three recipes plus one 10-point step:**
  - strong volume + crossover + neutral sector: 42 %;
  - strong volume + rising + strong sector: 32 %, holding all 8 of the 95 tier's doublers;
  - adequate volume + crossover + strong sector: 26 %.
  A floor at 85, 90 or 95 therefore deletes recipes.
- **86–89 is the 95 doubler recipe with 7 points of overhead supply:** early + strong volume + RS rising + strong sector +
  supply 23 = 88 (PEGA, INVX, HLIT). A floor between mass points filters on fractional overhead supply. It moves 3–5 % of
  trips, whose outcome is a few single draws.
- **Score 90 is 81 % maxed re-admissions:** strong volume, crossover, strong sector, supply 30, no stage points. Mean w
  +0.42 %, 2 doublers (MSTR is one).
**S3's doublers, and which floors hold them** (on the seeds where S3 holds them):
| doubler | S3 score | seeds | held by |
|---|---|---|---|
| TIBX 2010-07-09 | 70, later | k0/k4 | no floor |
| NFLX 2010-02-12 | 80 | k1 | no floor |
| SK 2010-05-28 | 80 | k0/k2–k4 | no floor |
| MMYT 2023-10-06 | 80 | k0–k4 | no floor |
| MSTR 2020-09-18 | 90 | k0/k1 | F85, F86, F90 (2/2); not F91 |
| LAD 2012-08-10, CLS 2023-06-30 | 91 | | every floor |
| LGND 2012-12-14, ADMA 2023-08-18 | 95 | | every floor |
| BGO 2003-07-11 | 96 | | every floor |
| DXCM 2019-07-05 | 110 | | every floor |
| APPS 2020-06-12 | 101 | k0/k3 | F85 on k0 only; the others 2/2 |
The F arms also gain doublers S3 lacks:
- LAD on k2/k3 and ADMA on k1, in every arm;
- APPS on k1/k2/k4, in F86, F90 and F91.
### 4.3 What the freed cash buys
**Rerun basis** (F85 and F86; same code):
| arm | S3 recorded no long that Friday | S3 skipped it for `Insufficient_cash` | twin | S3 already held it | S3 walked other names | other |
|---|---|---|---|---|---|---|
| F85 (308) | 144 (Σw +0.727) | 125 (−0.282) | 23 (−0.166) | 13 (−0.097) | 3 (−0.030) | — |
| F86 (364) | 167 (+1.909) | 147 (+0.402) | 26 (−0.008) | 19 (+0.076) | 3 (−0.030) | Share_class_held 2 (−0.018) |
- **86–87 % of F85's and F86's A are tickets S3 could not fund** (87–90 % across all four arms on the originals).
- **On the Fridays S3 recorded no long** (rerun packs; p10 / p50 / p90): S3 was 87.0 / 94.6 / 99.1 % invested beside
  F85's A and 82.8 / 94.5 / 99.0 % beside F86's, with 8.5–9 positions at the median; F85 held 42.1 / 81.9 / 91.2 % and
  F86 41.0 / 78.8 / 90.3 %. Within 0.4 pp of the originals; F85's own median moves 82.3 → 81.9.
- **A against the part of D below the floor:** F85 A 308, +0.050 %, −0.446 %, 34.1 %, 2 (0.6 %) against D 351 (unchanged),
  ahead 5/5 / 5/5 / 5/5. F86 A 364, +0.640 %, −0.465 %, 38.2 %, 5 (1.4 %) against D 587, +0.587 %, −0.045 %, 46.3 %,
  12 (2.0 %), ahead 2/5 / 5/5 / 5/5.
- **A by score tier:** F85 ≥ 96 128 (−0.23 %), 95 88 (−0.06 %), 85 33 (+0.01 %), 90 31 (−0.21 %), 91–94 23 (+2.24 %),
  86–89 5. F86 ≥ 96 154 (+0.56 %), 95 110 (+0.16 %), 86–89 28 (+3.29 %), 91–94 35 (+1.47 %), 90 37 (−0.40 %).
  Doublers in the ≥ 96 tier: F85 11, F86 15 (unchanged).
**Original cells.**
**Cohort A by S3's own outcome on the same ticket** (pooled over five seeds):
| arm | S3 recorded no long that Friday | S3 skipped it for `Insufficient_cash` | S3 placed it within 8 weeks (twin) | S3 already held it | S3 walked other names | other |
|---|---|---|---|---|---|---|
| F85 (317) | 151 (Σw +0.717) | 127 (−0.309) | 23 (−0.166) | 13 (−0.097) | 3 (−0.030) | — |
| F86 (365) | 169 (+1.907) | 147 (+0.409) | 25 (−0.023) | 19 (+0.076) | 3 (−0.030) | Share_class_held 2 (−0.018) |
| F90 (368) | 185 (+1.322) | 146 (−0.092) | 24 (−0.024) | 9 (+0.052) | 3 (−0.030) | Adv_participation_cap 1 (−0.012) |
| F91 (415) | 223 (+1.468) | 148 (−0.213) | 25 (−0.004) | 14 (+0.016) | 4 (−0.035) | Adv_participation_cap 1 (−0.012) |
- **87–90 % of every arm's A are tickets S3 could not fund.** These are the cash-skips plus the Fridays with no long.
  - On those Fridays S3 was 83.0–89.5 / 94.5–95.7 / 99.1–99.2 % invested (p10 / p50 / p90), with 9 positions at the
    median.
  - The F arm on the same Fridays held 40.1–42.9 / 78.8–82.3 / 89.5–91.2 %.
- **A against the part of D below the floor** (pooled per-trip w):
  | arm | A: n, mean, median, win, doublers | D below floor: n, mean, median, win, doublers | D ahead of A per seed (mean / median / win) |
  |---|---|---|---|
  | F85 | 317, +0.037 %, −0.427 %, 34.4 %, 2 (0.6 %) | 351, +0.919 %, +0.029 %, 50.1 %, 12 (3.4 %) | 5/5, 5/5, 5/5 |
  | F86 | 365, +0.636 %, −0.464 %, 38.1 %, 5 (1.4 %) | 589, +0.563 %, −0.045 %, 46.0 %, 12 (2.0 %) | 2/5, 5/5, 5/5 |
  | F90 | 368, +0.331 %, −0.465 %, 34.5 %, 5 (1.4 %) | 668, +0.610 %, −0.045 %, 45.4 %, 12 (1.8 %) | 5/5, 5/5, 5/5 |
  | F91 | 415, +0.294 %, −0.518 %, 33.0 %, 5 (1.2 %) | 878, +0.525 %, −0.102 %, 43.4 %, 14 (1.6 %) | 4/5, 5/5, 5/5 |
  - On medians and win rates, D's sub-floor trips beat A on every seed in every arm.
  - Only F86's A mean (APPS, INVX, HLIT) beats it, on 3 of 5 seeds.
- **A by score tier** (pooled n; mean w):
  - **F85.**
    - ≥ 96: 134 (42 %; −0.24 %, −0.065 per seed).
    - 95: 90 (28 %; −0.06 %).
    - 85: 33 (+0.02 %).
    - 90: 31 (−0.21 %).
    - 91–94: 24 (+2.13 %).
    - 86–89: 5.
  - **F86.**
    - ≥ 96: 156 (+0.56 %; includes APPS).
    - 95: 108 (+0.15 %).
    - 86–89: 28 (+3.29 %; +0.184 per seed).
    - 91–94: 36 (+1.42 %).
    - 90: 37 (−0.40 %).
  - **F90.** ≥ 96: 174 (+0.48 %); 95: 115 (+0.01 %); 91–94: 43 (+1.24 %); 90: 36 (−0.43 %).
  - **F91.** ≥ 96: 225 (+0.30 %); 95: 141 (−0.02 %); 91–94: 49 (+1.19 %).
- **Doublers in the ≥ 96 tier:** 15 in each of F86, F90 and F91, against 11 in F85. That is APPS, held on more seeds.
### 4.4 Two ways of counting the same loss
**Rerun basis**, k3 / k4 (k0–k2 below are unchanged):
| arm | Net | S3-only unfilled | F-only unfilled | matched pairs | residual |
|---|---|---|---|---|---|
| F85 | −0.559 / −0.621 | +0.042 / +0.005 | +0.004 / +0.055 | +0.062 / +0.037 | +0.160 / +0.101 |
| F86 | −0.158 / −0.304 | +0.015 / +0.007 | +0.003 / +0.089 | +0.064 / +0.035 | +0.035 / −0.018 |
**Original cells.**
Δ = Net + (S3 trips the F arm placed but could not fill) + (F trips S3 placed but could not fill) + (matched-pair
differences) + residual. The residual is interest on idle cash and compounding.
| F85 | Net | S3-only unfilled | F-only unfilled | matched pairs | residual |
|---|---|---|---|---|---|
| k0 | −0.623 | −0.004 | +0.041 | +0.042 | +0.106 |
| k1 | −1.073 | −0.016 | +0.398 | −0.006 | +0.105 |
| k2 | −0.430 | −0.010 | −0.006 | +0.028 | +0.036 |
| k3 | −0.539 | +0.028 | +0.004 | +0.062 | +0.163 |
| k4 | −0.688 | +0.010 | +0.059 | +0.039 | +0.101 |
- **Residuals in the other arms:**
  | arm | k0 | k1 | k2 | k3 | k4 |
  |---|---|---|---|---|---|
  | F86 | +0.068 | −0.030 | −0.075 | +0.031 | −0.022 |
  | F90 | +0.118 | +0.015 | −0.020 | +0.076 | +0.032 |
  | F91 | +0.203 | +0.108 | −0.020 | +0.063 | +0.017 |
- **The k1 "F-only unfilled" figure is ADMA in every arm** (+0.35 to +0.40; F86 +0.348). S3 k1's fill was rejected for cash,
  and every F arm filled it. It is the floors' one clean win from idle cash, and it is common to every arm.
### 4.5 Traces
**Rerun basis.**
- **ODSY (2009-10-30), INVX (2005-08-26), HLIT (2003-09-26), PEGA (2016-10-28):** before 2017-08-25 every S3 and F85 rerun
  cell is identical to its original, and F86 is identical throughout (QCHECK, §1.9), so these traces are unchanged,
  invested share included.
- **MMYT, APPS, MSTR (2020–23):** the lists, placements and skips on k3/k4 are the same on the rerun cells as in the
  tables below (`cascade.tsv`, `entries.tsv`): MMYT placed by S3 on every seed and by no floor; APPS placed by S3 on k3
  only, skipped for cash by F85 on k3/k4, placed by F86; MSTR placed only on k0/k1. **Invested and positions on k3/k4
  (rerun packs):** equal to the originals at one decimal except S3 at APPS, 77.8 / 98.8 % (was 77.6 / 98.9), and F85 at
  MSTR, 57.1 / 67.1 % (was 57.0 / 67.2); position counts are unchanged. The APPS table below carries the rerun values;
  F86's are exact on either basis.
- **BASFY (f):** not in any rerun cell.
**Original cells.**
Friday state is from `cascade.tsv`, `entries.tsv` and the pack's `kK_nav.json`; w is from the private trades.csv.
**a. ODSY, decided 2009-10-30 (Bullish read).**
| arm | list | placed | invested | positions |
|---|---|---|---|---|
| S3 | 50 | CMD, ODSY, TTDKY on every seed | 21.4–36.0 % | 2–3 |
| F85 | 2 | none | 21.3–21.5 % | 2 |
| F86 | 2 | none | 0 % | none |
| F90, F91 | 1 | none | 0 % | none |
- ODSY scored 70 as a later-Stage-2 re-admission.
- It is worth w +0.135 on every S3 seed. It exits by delisting (#2672 guard).
- It is the largest single piece of W2's entry-window Net (−0.137 to −0.164) in every arm.
**b. MMYT, decided 2023-10-06 (Neutral read).**
| arm | list | placed | invested | positions |
|---|---|---|---|---|
| S3 | 71 | MMYT on every seed (with ONTO on k1–k3, LKNCY on k2) | 46.5–63.1 % | 5–6 |
| F85 | 6 | none | 27.7–44.7 % | 3–4 |
| F86, F90, F91 | 4 | none | 27.3–44.7 % | 3–4 |
- MMYT scored 80 as a re-admission: strong volume 20, RS rising 20, supply 30, strong sector 10, no stage points.
- It returned +155 %, w +0.227 to +0.232 on every S3 seed.
- With ODSY, it is most of the −0.40 to −0.47 the windows carry by decision date.
**c. APPS, decided 2020-06-12 (Bullish), score 101.** This is the F85-against-F86 lever.
| arm | list | placed | invested | positions |
|---|---|---|---|---|
| S3 | 205–206 | APPS + DECK on k0/k3; DECK on k1, where APPS was skipped for `Insufficient_cash`; nothing on k2/k4 | 77.8–98.8 % | 7–9 |
| F85 | 54 | APPS on k0; DECK on k1–k4 (APPS skipped for cash) | 85.0–92.3 % | 8–9 |
| F86 | 35 | APPS + DECK on every seed | 68.4–76.6 % | 6–7 |
| F90 | 30 | APPS + DECK on every seed | 61.6–69.8 % | 5–6 |
| F91 | 27 | APPS + DECK on every seed | 61.4–69.9 % | 5–6 |
- S3's k2/k4 have no `entries.tsv` row for APPS (97.9–98.8 % invested, 9 positions). The first read's trace 4.5d calls
  them cash skips.
- F85 is holding TEAM on every seed (score 85, decided 2020-05-01, w +0.82 %) and AKAM on k0/k4 (score 85).
- APPS returned +526 %, w +37.0 %.
**d. INVX, decided 2005-08-26 (Bullish), score 88** (early 15 + strong volume 20 + RS rising 20 + supply 23 + strong sector
10).
| arm | list | placed | invested | positions |
|---|---|---|---|---|
| S3 | 217–218 | BEXP + SSP on k0; nothing on k1–k4 | 77.7–94.5 % | 9–11 |
| F85 | 28 | the same as S3; it holds PEET and EGP (both score 85) | | |
| F86 | 18 | BEXP, INVX, SSP on every seed | 61.3–69.2 % | 7–8 |
| F90 | 16 | BEXP + SSP only (88 is below its floor) | | |
| F91 | 15 | BEXP + SSP only | | |
INVX returned +93.3 %, w +12.4 % on every F86 seed.
- **HLIT, 2003-09-26, score 88:** S3 and F85 held BHE (85) and skipped HLIT for cash; F86 bought it. Return +50.8 %, w
  +7.1 %.
- **PEGA, 2016-10-28, score 88:** bought by S3, F85 and F86, not by F90 or F91. w +11.0 %.
**e. MSTR, decided 2020-09-18 (Bullish), score 90** (a maxed re-admission).
- Lists: S3 350, F85 26, F86 25, F90 24, F91 12.
- S3, F85, F86 and F90 placed MSTR on k0/k1 only.
- On k2–k4 no arm reached it that Friday. S3's `entries.tsv` has no row; the seeded tie order among the 90s fell short.
- S3 and F90 then refused it on 2020-10-09 for `No_structural_stop`.
- F91 placed nothing.
- The 90 tier's Σw in F91's D is +0.278 / +0.217 on k0/k1 and −0.078 / −0.101 / −0.088 on k2–k4. MSTR is the whole 90/91
  boundary.
**f. BASFY, decided 2017-08-25, score 85 (a data defect).**
- S3 and F85 hold it on k3/k4; F86, F90 and F91 cannot (85 is below their floors).
- It stopped out on the 2017-10-06 bad print at −74.0 %, w −5.5 to −5.7 % (§7 D1).
- It is a fake loss in the control that flatters F86/F90/F91 on k3/k4 (S3 rerun: +0.044 / +0.063 log; §1.6, §1.9).
### 4.6 Between floors (description only)
**Rerun basis.** ln(F86/F85) on k3 / k4 is +0.250 / +0.233 (originals +0.284 / +0.350): +0.077 / +0.389 / +0.236 / +0.250 /
+0.233, median +0.236, 5/5 positive. ln(F90/F86) and ln(F91/F90) stay on the original cells (rerun PREREG).
- F86 against F85, k3 / k4: Net +0.404 / +0.338; F86-only trips +0.528 / +0.501; F85-only trips +0.124 / +0.163, of which
  score 85 +0.102 / +0.091.
- Crowd-out split, k3 / k4: F86-only trips F85 lost while holding a score-85 position about +0.65 / +0.60; while holding
  none about −0.12 / −0.10.
- Net without APPS: +0.034 / −0.033. Without APPS, INVX and HLIT: −0.161 / −0.228. The gap still reverses on 5/5.
**Original cells.**
| comparison | k0 | k1 | k2 | k3 | k4 | median | positive |
|---|---|---|---|---|---|---|---|
| ln(F86/F85) | +0.077 | +0.389 | +0.236 | +0.284 | +0.350 | +0.284 | 5/5 |
| ln(F90/F86) | −0.257 | −0.234 | −0.330 | −0.245 | −0.281 | −0.257 | 0/5 |
| ln(F91/F90) | −0.281 | −0.128 | −0.055 | +0.024 | +0.055 | −0.055 | 2/5 |
| ln(F95/F91), across runs | −0.064 | −0.201 | +0.034 | −0.142 | −0.108 | −0.108 | 1/5 |
**F86 against F85.**
- Per seed, k0..k4:
  - Net: +0.132 / +0.546 / +0.275 / +0.446 / +0.453.
  - F86-only trips: +0.127 / +0.605 / +0.515 / +0.535 / +0.531.
  - F85-only trips: −0.005 / +0.059 / +0.240 / +0.089 / +0.078. Their score-85 part is −0.032 / −0.044 / +0.108 / +0.029 /
    +0.024.
- **Crowd-out split.**
  - F86-only trips that F85 lost while holding a score-85 position sum to about +0.22 / +0.62 / +0.59 / +0.66 / +0.63.
  - Those it lost while holding none sum to about −0.09 / −0.02 / −0.08 / −0.13 / −0.10.
- **Perturbation.**
  - Net without APPS: +0.132 / +0.176 / −0.095 / +0.076 / +0.083.
  - Without APPS, INVX and HLIT: about −0.06 / −0.02 / −0.29 / −0.12 / −0.11.
  - So F85's gap to F86 is three tickets the 85 tier's positions crowd out.
**F90 against F86.**
- Net: −0.318 / −0.299 / −0.352 / −0.339 / −0.345.
- The 86–89 tier in F86-only trips: +0.367 / +0.335 / +0.307 / +0.332 / +0.327.
  - INVX, PEGA and HLIT together are about +0.305 on every seed.
  - JNS (2014-10-10), IDXX (2018-02-09) and NLC (2011-08-05), all at score 89, are most of the rest.
- F90-only trips net about zero (−0.02 to +0.08).
- The 0/5 is one event set repeated.
**F91 against F90.**
- Net: −0.325 / −0.239 / −0.064 / +0.077 / +0.062.
- The difference is MSTR on k0/k1 (§4.5e).
**The curve's kinks are named trips.** F85 = F90 at −0.437 is a coincidence of two different sets: the 85 tier's crowd-out
in one, the 86–89 winners' absence in the other.
### 4.7 Perturbations
**Rerun basis** (F85 and F86; same code):
- Two reopen tickets removed from S3 (log-compounded): F85 −0.091 (1/5 positive), F86 +0.143 (4/5).
- Symmetric tail removal: F85 −0.168 (1/5, k3 +0.029), F86 −0.237 (1/5, k3 +0.036).
- SK removed: F85 median −0.344 (5/5 negative), F86 −0.110 (4/5). No row moves.
- Exposure by each Friday's own read (rerun packs): S3 / F85 / F86 Bullish 64.2 / 60.4 / 57.6, Neutral 40.7 / 33.3 / 30.7,
  Bearish 18.4 / 17.8 / 16.9, unchanged from the originals.
**Original cells.**
1. **The two reopen tickets** (asymmetric: ODSY and MMYT removed from S3 only; log-compounded).
   - F85 −0.104 (1/5 positive), F86 +0.184 (4/5), F90 −0.101 (1/5), F91 −0.200 (1/5).
   - Two tickets decided at the 2009 and 2023 reopens carry each HARM row and more than F86's whole gap.
2. **Symmetric tail removal** (the two largest winners of A and of D removed on every seed).
   - Medians: F85 −0.208, F86 −0.237, F90 −0.425, F91 −0.426.
   - Positive seeds: F85 1/5 (k3 +0.039), F86 1/5 (k3 +0.079), F90 0/5, F91 0/5.
   - With the tails cut from both sides, every floor still loses. The tail sets the magnitude, not the sign.
3. **F86 against F85 without APPS, INVX and HLIT:** reverses on 5/5 (§4.6).
4. **Exposure by each Friday's own read:** the same picture (§4.1).
5. **End date:** HARM-shaped every year-end 2010–25 for F90 and F91, 13 year-ends for F85; F86 never (§1.2).
6. **Cross-seed pairings** above S3: F85 3/25, F86 6/25 (9/25 on the original S3), F90 2/25, F91 0/25 (§1.2).
7. **Defect bounds and the BASFY rerun:** SK and BKE bounded (§1.6); BASFY rerun on k3/k4 (§1.9). No HARM row moves.
8. **BW leave-one-out:** median Δ_BW stays within −0.160 to +0.020 (§1.3).
### 4.8 Seeds
**Rerun basis.** SD of ln(final/initial): S3 0.296, F85 0.258, F86 0.188. Trade overlap: S3 349 / 330 / 182, Jaccard
0.644; F85 381 / 254 / 92, 0.724; F86 unchanged.
**Original cells.**
- **SD of ln(final/initial):** S3 0.311; F85 0.274; F86 0.188; F90 0.209; F91 0.121. The first run had F95 0.088 and F96
  0.015.
- **Trade overlap** (symbol + entry date, open positions included):
  | arm | in every seed | in some | in one only | mean pairwise Jaccard |
  |---|---|---|---|---|
  | S3 | 349 | 329 | 183 | 0.645 |
  | F85 | 381 | 254 | 93 | 0.723 |
  | F86 | 372 | 195 | 71 | 0.763 |
  | F90 | 369 | 192 | 63 | 0.767 |
  | F91 | 354 | 173 | 53 | 0.784 |
- **Why the seeds converge.** A shorter list leaves the tie seed less to reorder, so the floors converge across seeds as the
  floor rises.
- The seed-varying trades that remain (MSTR, CLS, LGND, SKX, IART) are S3's own.
### 4.9 The drawdown picture: deeper where APPS is held into 2021, longer under water
**Rerun basis.**
- **Depths** (equity curve): S3 k3 29.6 %, 2021-04-12→2023-10-27; S3 k4 26.1 %, 2021-11-17→2022-11-17; F85 k3 25.0 %,
  2021-06-01→2023-10-27; F85 k4 25.0 %, 2021-06-01→2022-11-17. F86 unchanged. **Open gain at the peak** (rerun packs'
  `kK_peaks.json`, % of peak NAV): S3 k3 APPS 33.6, ADNT 5.3, AN 5.1; S3 k4 VICR 6.6, ON 2.8; F85 k3 ADNT 10.0, AN 8.4,
  CCJ 7.8; F85 k4 ADNT 10.7, AN 9.2, FCNCA 4.7. The same names and shares as the originals (S3 k3 is identical; S3 k4's
  depth is 26.1 against 26.2, F85 k4's 25.0 against 26.1).
- **F86 on k3 / k4 against the rerun S3:** F86 starts 2021-04-12 ahead by +0.118 / +0.376 log (originals +0.162 / +0.439)
  and falls 36.3 / 34.6 % to 2022-11-17 against S3's 29.1 / 21.6 %. On k3 F86's new trips in 2021-01→2022-11 still lose:
  A −0.103 (BKE, HOPE, LNTH, ARDX, HPE) against D +0.004.
- **Time under water** (medians; from `equity_curve.csv`, which on the original cells reproduces the pack-based figures
  within 0.1 pp): longest stretch below a prior peak S3 1,084 days, F85 1,169, F86 1,337; share of days more than 10 %
  below the peak 32.2 / 35.5 / 37.2 %.
**Original cells.**
| arm | k0 | k1 | k2 | k3 | k4 |
|---|---|---|---|---|---|
| S3 | 43.0 %, 2021-02-09→2023-05-04; MSTR 32.3, APPS 23.1 | 38.2 %, →2023-10-27; MSTR 39.1 | 32.1 %, 2021-06-01→2023-10-27; ADNT 9.9 | 29.6 %, 2021-04-12→2023-10-27; APPS 33.6 | 26.2 %, 2021-11-17→2022-11-17; VICR 6.6 |
| F85 | 42.2 %, 2021-02-09→2022-09-30; MSTR 32.8, APPS 23.2 | 33.4 %; MSTR 38.4 | 30.5 %, 2021-06-01→2023-10-27; ADNT ~10 | 25.0 %, 2021-06-01→2023-10-27; ADNT ~10 | 26.1 %, 2021-06-01→2022-11-17; ADNT ~10 |
| F86 | 42.4 %; MSTR 32.7, APPS 23.2 | 42.6 %; MSTR 32.6, APPS 23.4 | 37.9 %, 2021-03-12→2023-10-27; APPS 32.2 | 36.3 %, 2021-04-12→2022-11-17; APPS 33.3 | 34.6 %; APPS 33.2 |
| F90 | 43.3 %; MSTR 32.7, APPS 23.3 | 43.0 %; MSTR 32.6, APPS 23.5 | 37.9 %; APPS 32.3 | 34.3 %; APPS 33.4 | 33.9 %; APPS 33.3 |
| F91 | 32.6 %, 2021-03-12→2022-09-30; APPS 32.6 | 33.2 %; APPS 32.7 | 36.6 %, 2021-02-09→2023-10-27; APPS 34.6 | 33.6 %, 2021-02-09→2022-11-17; APPS 34.9 | 32.4 %; APPS 32.7 |
Figures after each depth are open gain at the peak, as % of peak NAV (`kK_peaks.json`). Every cell's max drawdown starts in
2021.
- **ΔDD is about which seeds hold APPS and MSTR at the 2021 peak.**
  - F86, F90 and F91 hold APPS on 5/5 seeds; S3 on 2/5; F85 on 1/5.
  - MSTR adds to it on k0/k1 in every arm except F91. That is why F91 is shallower than S3 on k0/k1 (−10.38, −4.92 pp) and
    deeper on k2–k4.
- **F86 on k2/k4** (no APPS in S3).
  - F86 starts 2021-04-12 ahead by +0.195 / +0.439 log. It falls 34.9 / 34.6 % to 2022-11-17, against S3's 21.5 / 21.6 %.
  - Trips decided in 2021-01→2022-11 net only −0.017 / −0.003 (A −0.050 / −0.074, D −0.033 / −0.071).
  - The rest is APPS's open gain given back.
- **F86 on k3** (both hold APPS).
  - F86's new trips in the window lose: A −0.103 (BKE −1.97 %, HOPE, LNTH, ARDX, HPE) against D +0.004.
  - The free cash was spent into the 2022 decline.
- **Concentration.** Fewer positions (4.2–4.9 against 5.2) and a higher HHI make a single give-back a larger share of NAV.
- **Time under water** (medians):
  - longest stretch below a prior peak: S3 1,084 days, F85 1,169, F86 1,337, F90 1,337, F91 1,215;
  - share of days more than 10 % below the peak: 32.2 / 35.4 / 37.2 / 34.8 / 34.4 %.
## 5. How it fits what we know
- **Law 1, the edge is the fat tail** (`dev/notes/tail-admission-review-2026-11-30.md`). *Confirmed.* Each row is carried by
  a handful of trips: ODSY and MMYT on S3's side; APPS, INVX and HLIT on F86's (§4.7).
- **Law 2, ranking cannot find monsters.** *Confirmed and sharpened.*
  - The score does not order payoff at the record weights (§4.2).
  - The tier below 85 has the only positive median and 29 % of S3's doublers.
- **Law 3, path noise.** All five F86 Δs lie inside the 0.45 floor, and the neighbour reads are single event sets.
- **Law 5, the pre-stop-gate cap is the bear brake.** *Not engaged.* The floor is not the cap. It neither adds a brake (W1 0
  to +0.05) nor removes one: Bearish days are about level.
- **Law 6, crowd-out through cash.** *Confirmed in a new place.*
  - In F85 the score-85 positions crowd out APPS, INVX and HLIT.
  - S3's full book crowds out the same APPS, which the floors' idle cash buys back.
- **Law 7, name-level screens over-predict.** The "95 recipe with supply 23" in 86–89 is 79 trips with 0 doublers and three
  winners. Record it; do not build on it.
- **Law 10, basis defects can fake tail edge.** BASFY is the data-side twin: a bad print fakes a tail loss in the control
  (§7 D1).
- **The first read** (#3772, `memory/project_score_floor_run`). *Refined.*
  - (a) "Any floor > 90 removes the virgin re-admission class": about 80 % of that class's Σw sits below 85, so every floor
    ≥ 85 removes it.
  - (b) "Per-trip payoff falls with score": the means are not monotone and are carried by doublers. The robust statement is
    that the tier below 85 is no worse than any tier at or above 85 on mean, median or win rate.
  - (c) The seed spread collapses less here: SD 0.12–0.27 against F95's 0.09.
- **PREREG expectations.**
  - "If the below-85 tier carries the loss, the four arms land close together": partly. F85 = F90, and F91 is 0.09 lower.
    F86 escapes through three tickets.
  - "F91 near F95 and below F90": yes (−0.531, −0.497, −0.437).
  - "If shorter lists leave cash idle, F86/F90 fall below F85": no. F90 is level with F85 and F86 is above it, because F85's
    85-tier positions are what hold its cash.
- **Tail-admission review §5, "reserve-only-for-A+"** (A+ = score ≥ 85). *Contradicted as framed.*
  - The sub-85 names outside A+ hold 12 of 41 doublers and the reopen winners.
  - A reserve that starves them would repeat this run's loss through sizing.
  - This is a flag on the framing, not a test of a reserve lever.
- **`project_recovery_reentry_gap`.** *Consistent.* The record earns at the reopens on low-score re-admissions, and anything
  that thins the list there costs.
- **Ledger.**
  - **2026-07-19 virgin-crossing (Reject; "real role is as ENABLER").** *Consistent*: the class it enables is where the value
    sits.
  - **2026-05-14 m5-5** listed a score floor among exhausted single levers. That reading was on sp500, so it is consistent in
    direction but not evidence (`universe-discipline.md`).
## 6. What it implies next (options; the choice is the user's)
1. **Stop the score-floor programme here.** The evidence favours this.
   - Six points are closed: 85, 90, 91, 95 and 96 as HARM; 86 keep-as-axis.
   - The mechanism (every floor ≥ 85 removes the reopen re-admissions; between mass points it filters single draws) predicts
     harm for the untested values. Testing them would be mapping, not a lever.
   - The knob stays at `None`.
2. **F86's row is settled.** The PREREG's bar-walk rerun (BASFY quarantined on k3/k4, §1.9) was run; F86 reads
   INCONCLUSIVE at median −0.191, 5/5 negative. Path noise (law 3) means the rerun is itself one draw; nothing further is
   proposed for this row.
3. **Repair the store for BASFY (filed as #3775, kind/finding).**
   - It sits in the shared control (S3 = the record at live size) on k3/k4 and understates those seeds by 0.044 / 0.063 log (rerun, §1.9).
   - Earlier reads whose variant lacked BASFY carry that bias in the variant's favour on k3/k4: udr-U4 and sf F95/F96.
   - gbc-C3 holds BASFY, so it cancels there.
   - No earlier verdict changes sign, because the corrections push away from PASS.
   - A bar-store or validator guard for one-bar reversals of ×0.25 / ×4 near a split date would catch the class.
4. **Do not pursue "reserve-only-for-A+" as framed** (§5). Any reserve lever would need a mechanism argument for how it
   spares the sub-85 reopen re-admissions.
5. **Nothing on the ranking axis.** The tier table says the score does not order payoff. A re-weighting is a re-order, and
   re-orders reach the book through about 5 % of swaps (law 4). This run gives no lever there.
## 7. Defects found
- **D1. BASFY: a confirmed one-bar bad print (new).**
  - **The store** (`data/B/Y/BASFY/data.csv`):
    - On 2017-10-06 the close and adjusted close fall to 0.25× the prior bar, then rise ×3.994 the next day.
    - Volume that day is 1.6–3.5× the neighbouring days'.
    - `splits.csv` records 2.0 on 2008-07-02 and 4.0 on 2017-10-17. The bar looks like the 4:1 split printed eleven days
      early.
  - **The trade.**
    - Decided 2017-08-25, score 85, entered 2017-09-08, stopped out 2017-10-06 at −74.0 %.
    - w −5.54 / −5.68 % in S3 k3/k4 and −5.56 / −5.62 % in F85 k3/k4.
    - It is in D for F86, F90 and F91 on k3/k4.
  - **Effect.** S3 k3/k4 were 0.044 / 0.063 log low (measured by the rerun, §1.9). F86's median on the rerun is −0.191.
  - **Registry.** Filed as #3775 (kind/finding). It affects the record's k3/k4 in udr, gbc and sf as well.
- **D2. SK and SUPR_old2: the first read's suspect zero-volume class (D1, D2), recurring.**
  - SK (D, every arm, k0/k2–k4): 8 zero-volume days in the hold. Bounded in §1.6.
  - SUPR_old2 (A, F85 k1): 36 zero-volume days in the hold. Immaterial.
- **D3. The pack's SPY scaling is off by 10×** (#3760; udr D1, gbc D4, sf D3). All four packs show it.
- **D4. The pack's peak-gain basis guard looks past the peak** (sf D4). Specimens:
  - TRMB, F86 k0, 2004-02-18 (split 2004-03-05);
  - NEOG, F86 k1, 2017-11-30;
  - WING/MTW, F85, 2018-01-26;
  - PH, 2007-10-12.
  Cosmetic.
- **D5. Session record.**
  - **Relaunches.** Five in-session relaunches, one per seed: F86 on k0 (twice), k3 and k4; F90 on k1 and k2 (§1.1). All
    clean.
  - **The pack read.** The first draft read 18 images (render worktree removed, image readers rate-limited). This revision
    reads every image of all four packs, F91 parts 24–25 included (§2).
- **D6. KSL: a stop fill below the bar's low (F85 k1, A).**
  - Fill/low is 0.9994, and w is −1.3 %.
  - Immaterial, but a fill outside the bar's range. It was not traced to the fill code or checked against the validator set.
- **Known, not new.**
  - **BKE:** #3174, the ex-dividend stop, fixed behind `ex_dividend_stop_adjust` (off by default). It is in F90 k2's A five
    and F86's A on k2–k4, worth about +0.02 per seed in the arms' favour once fixed.
  - **NLC 2011-08-11, V16 `stale_force_exit`:** one per cell in S3, F85 and F86. NLC scored 89, so F90 and F91 do not hold
    it.
- **Not defects.**
  - BMCH, ODSY, OPSW: delisting exits under the #2672 guard.
  - OKE: V13 spin-off display.
  - INVX, FOSL, NAVBQ, WING, ATML, OKLO: trade-vs-adjusted gaps explained by fills and dividends.
- **Pre-existing classes that scale with entry count** (ranges over k0..k4; private `sf2-<arm>-kK-s0-validator.sexp.md`).
  Every cell reports 2 failing invariants (V7, V13); every audit join matches fully. S3's counts match the first read.
  | check | S3 | F85 | F86 | F90 | F91 |
  |---|---|---|---|---|---|
  | V7 | 22–32 | 27–28 | 21–24 | 20–24 | 17–20 |
  | V9 | 126–135 | 113–121 | 108–112 | 102–108 | 103–112 |
  | V10 | 3–5 | 4–5 | 4–6 | 5–6 | 4–5 |
  | V13 | 7–8 | 7–9 | 8–9 | 7–8 | 4–5 |
  | V14 | 18–21 | 15–20 | 16–19 | 14–19 | 13–17 |
  | V16 | 1 | 1 | 1 | 0 | 0 |
  | V18 | 8–13 | 7–11 | 7–9 | 6–7 | 5–7 |
  | V21 | 55–65 | 51–55 | 49–55 | 46–52 | 42–50 |
  | V22 | 65–75 | 60–68 | 57–62 | 58–62 | 49–58 |
  | V23 | 15–17 | 12–14 | 10–11 | 11–12 | 10–12 |
## 8. Sources
| figures | file |
|---|---|
| log_nav, return, max DD, wall time; tripwire, V6, LIVE, FLOOR, image pin, relaunch record | `results/kK/chain-kK.log` |
| final NAV, max DD, Ulcer, Sharpe, Calmar, CAGR, interest, concentration | `results/kK/sf2-<arm>-kK-s0-summary.sexp` |
| V6 per pair | `results/kK/sf2-<arm>-kK-s0.v6diff-S3.log` |
| placed per year, LIVE join, cohort join, S3's outcome on a ticket | private `results/kK/sf2-<arm>-kK-s0-entries.tsv` |
| floor reach (measure 6), list lengths, cap binding, Friday lists in traces | private `results/kK/sf2-<arm>-kK-s0-cascade.tsv` |
| `No_structural_stop` per year | `results/kK/sf2-<arm>-kK-s0-nss.tsv` |
| macro read per Friday | private `results/kK/sf2-<arm>-kK-s0-macro_trend.sexp` |
| floor line | `results/kK/sf2-<arm>-kK-s0-params.sexp` |
| ABSENT names | `results/kK/sf2-<arm>-kK-absent.txt` |
| Δ_BW, period ln, yearly Δ, regime-day accrual, drawdown episodes, time under water, NAV at entry | private `results/kK/sf2-<arm>-kK-s0-equity_curve.csv` (a5940ff) |
| w, cohorts, measures 3 and 7, score tiers, doublers, perturbations | private `results/kK/sf2-<arm>-kK-s0-trades.csv` joined to `entries.tsv` on position_id |
| open positions | private `open_positions.csv`, `final_prices.csv`; position_id from private `trade_audit.sexp.gz` |
| score components, re-admission class, recipes | private `trade_audit.sexp.gz` (`cascade_rationale`, `cascade_summaries`, `ticket_lifecycle`) |
| validator counts | private `sf2-<arm>-kK-s0-validator.sexp.md`; exits in `sf2-<arm>-kK-s0.validator.log` |
| exposure, positions, HHI, Friday state in traces | private `review-pack/<arm>/site/data/kK_nav.json` (a5940ff); S3/F85 k3/k4 rerun: `score-floor-2-basfy-rerun-2026-12-05/review-pack/{S3,F85}/site/data/kK_{nav,peaks}.json` (832c3b5) |
| peak-gain attributions, n/a | private `review-pack/<arm>/site/data/kK_peaks.json`; `dev/lib/review_pack/peak_gain.awk` |
| pack bullets | private `review-pack/{F85,F86,F90,F91}/site/` (a5940ff); S3: `../score-floor-2026-12-01/review-pack/S3/site/` (106d2bf) |
| first-run F95/F96 figures | `../score-floor-2026-12-01/RESULTS.md`; `results/kK/sf-<arm>-kK-s0-summary.sexp` |
| BASFY, SK, SUPR_old2, KSL bars | local store `data/<X>/<Y>/<SYM>/{data,splits,dividends}.csv` |
| BASFY rerun (§1.9): RESULT, QCHECK, PAIR, LIVE; summaries; V6 | `../score-floor-2-basfy-rerun-2026-12-05/results/kK/` (`chain-kK.log`, `sf2q-<arm>-kK-s0-summary.sexp`, `.qcheck.log`, `.v6diff-S3.log`); equity curves private (results repo acdba58 k3, 95d4d14 k4) |
| pack read (§2) | private `review-pack/{F85,F86,F90,F91}/site/` (a5940ff); SATL bars `data/S/L/SATL/data.csv` |
