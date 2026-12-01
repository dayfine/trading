# Gate-before-cap (cap after the stop gate), K=5: result

The run kit is in `README.md`, the pre-registration in `PREREG.md` (d0083593d, #3755). Draft by `results-analyst`; reviewed by
`qc-results`. Price-bearing files are in the private results repo at the same path.

**Result: HARM.**
- The paired Δ = ln(C3/S3) is −1.775, −0.932, −0.760, −0.629 and −0.693 on k0 to k4. The median is **−0.760**: C3 ends at
  0.47× S3's NAV (range 0.17–0.53×) and gives up 3.1 pp of CAGR (range 2.5–7.2). C3 is below S3 on all five seeds.
- Max drawdown rises by a median **+17.28 pp**.
- About three quarters of the median loss is in the pre-registered bear-and-reopen windows: Δ_BW median −0.583, against
  −0.177 for the rest of the run.

**Why.** The 20-name cap before the stop gate starves the walk in weak tapes, and that scarcity was the record's brake on
exposure.
- With the cap after the gate, the book is 76 % invested against 53 %. On Neutral reads it is 77 % against 42 %.
- In 2000–08, the C3-only entries made on Neutral Fridays lose on 5/5 seeds.
- In bullish tapes the extra entries make money, but they use the cash that S3's later winners need: ODSY is skipped for
  cash on 5/5 seeds; APPS, ADMA, MMYT and MSTR are skipped or lose their fill on most seeds.
- Every losing trade costs about 0.8 % of NAV in both arms. C3 has 1.8× the losing trades and only 1.5× the winning ones.

**Consequence, per the PREREG.** Close the line and do not revive it without a new mechanism argument. Record that the cap
acts as a brake. The flag stays default-off until removed under experiment-flag-discipline Rule 4 (do-not-revive: eligible after 3 unused sessions).

## 1. The rule, applied as written (PREREG at d0083593d, unchanged since)

### 1.1 Validity

| check | k0 | k1 | k2 | k3 | k4 | source |
|---|---|---|---|---|---|---|
| S3 tripwire (trades.csv md5 = udr-S3) | MATCH, 573 lines | MATCH, 557 | MATCH, 571 | MATCH, 588 | MATCH, 585 | `results/kK/chain-kK.log` |
| V6, C3 vs S3 | exit 0 | exit 0 | exit 0 | exit 0 | exit 0 | `chain-kK.log` PAIR line, `*.v6diff-S3.log` |
| LIVE: C3 long entries S3 did not place (≥ 30) | 991 | 1,002 | 993 | 1,005 | 953 | `chain-kK.log` LIVE line |
| validators | exit 0 | exit 0 | exit 0 | exit 0 | exit 0 | `*.validator.log` |

- All five seeds are valid, and the "four valid seeds" clause does not apply.
- Both arms use the PIT `pit-v13` top-3000 schedule (`universe_path`, `universe_schedule` in `specs/`). Nothing here rests
  on sp500.
- **Deviation from "One build".** All ten cells built from SC_SHA d0083593d. k3's first attempt failed its build on
  `trading-ci:latest`, whose digest had moved to `886851cbc0f1`. Both k3 cells then ran on `trading-ci-matchers:99a0352`
  (`sha256:5e93d624a7a6`); the other seeds ran on `trading-ci:latest` `sha256:3f6295d1efe4`. The k3 S3 tripwire still
  matched, and both k3 cells share that image, so the k3 pair is same-build.

### 1.2 Paired Δ, ΔDD and the decision row

| seed | S3 ln(final/initial) | C3 | Δ | C3/S3 final NAV | S3 max DD % | C3 max DD % | ΔDD pp | S3 Ulcer | C3 Ulcer |
|---|---|---|---|---|---|---|---|---|---|
| k0 | 2.6422 | 0.8675 | −1.7746 | 0.17 | 43.01 | 50.25 | +7.24 | 14.69 | 25.19 |
| k1 | 2.2591 | 1.3274 | −0.9316 | 0.39 | 38.15 | 46.54 | +8.39 | 13.61 | 21.02 |
| k2 | 1.9667 | 1.2067 | −0.7601 | 0.47 | 32.10 | 51.92 | +19.83 | 11.46 | 24.72 |
| k3 | 1.8519 | 1.2227 | −0.6292 | 0.53 | 29.56 | 46.84 | +17.28 | 12.03 | 20.60 |
| k4 | 2.0492 | 1.3567 | −0.6925 | 0.50 | 26.16 | 46.33 | +20.17 | 10.68 | 22.72 |
| **median** | 2.0492 | 1.2227 | **−0.7601** | 0.47 | 32.10 | 46.84 | **+17.28** | 12.03 | 22.72 |

Source: `results/kK/gbc-<arm>-kK-s0-summary.sexp`, log_nav cross-checked against the RESULT lines.

The decision row is **HARM**: the median Δ is ≤ −0.20 and 5/5 seeds are negative. Neither PASS row can apply, because both
need a median of at least +0.20.

**The result does not depend on the end date.** The HARM shape (median ≤ −0.20, at least 4/5 negative) holds at every
year-end from 2008 to 2026, and at 22 of the 27 year-ends in all. The median ln(C3/S3) is negative at every year-end.

### 1.3 Bear-and-reopen windows (BW), Δ_rest, leave-one-window-out

Δ for a window is the change in ln(NAV_C3/NAV_S3) from the last close before the window starts to the last close on or
before it ends (private `equity_curve.csv`; both arms have identical date sets).

| seed | 2000-01→2003-06 | 2007-10→2009-12 | 2022-01→2023-12 | Δ_BW | Δ_rest | without W1 | without W2 | without W3 |
|---|---|---|---|---|---|---|---|---|
| k0 | −0.388 | −0.213 | −0.044 | −0.645 | −1.130 | −0.257 | −0.432 | −0.601 |
| k1 | −0.271 | −0.131 | −0.011 | −0.414 | −0.518 | −0.142 | −0.283 | −0.402 |
| k2 | −0.234 | −0.356 | +0.007 | −0.583 | −0.177 | −0.349 | −0.227 | −0.590 |
| k3 | −0.356 | −0.191 | +0.050 | −0.497 | −0.133 | −0.140 | −0.306 | −0.547 |
| k4 | −0.284 | −0.299 | −0.130 | −0.713 | +0.020 | −0.429 | −0.414 | −0.583 |
| **median** | −0.284 | −0.213 | −0.011 | **−0.583** | **−0.177** | −0.257 | −0.306 | −0.583 |

- W1 and W2 are negative on 5/5 seeds. W3 (2022–23) is about zero.
- The leave-one-out columns are description only. Whichever window is dropped, the median Δ_BW stays at or below −0.26.

### 1.4 Floor clause

Every |Δ| is at least 0.629, so no seed falls inside the 0.45-log single-cell floor and the clause does not apply.

### 1.5 Trace test

w = realized P&L ÷ the arm's own NAV on the entry date. Inputs: private `trades.csv` and `equity_curve.csv`, joined on
position_id to `entries.tsv`. Open positions are marked at the final price, with their position_id taken from the private
`trade_audit.sexp.gz` (4–7 per arm-seed, every one mapped).

| seed | Δ | Σ_A, C3-only trips (n; open part) | Σ_D, displaced S3 trips (n; open part) | Net = Σ_A − Σ_D | traced? |
|---|---|---|---|---|---|
| k0 | −1.775 | +0.133 (702; +0.079) | +1.348 (263; +0.063) | −1.215 | no |
| k1 | −0.932 | +0.658 (710; +0.000) | +1.392 (259; +0.123) | −0.734 | no |
| k2 | −0.760 | +0.764 (734; +0.118) | +1.031 (278; +0.033) | −0.267 | no |
| k3 | −0.629 | +0.727 (728; +0.129) | +0.845 (269; +0.063) | −0.118 | no |
| k4 | −0.693 | +0.023 (679; +0.045) | +0.399 (268; +0.096) | −0.376 | no |

- **No seed is traced (0/5),** because "Δ_k > 0" fails on every seed. Net is also negative on 5/5.
- **Rule reading (for qc-results).** The PREREG says "If the threshold is met but the trace fails, the verdict is
  INCONCLUSIVE." As defined, the trace can pass only when at least three seeds are positive, so it can never pass under a
  HARM (which needs at least 4/5 negative); if "the threshold" also meant HARM's, the HARM row could never be reached. This
  read takes the trace as gating PASS and PAYS-WITH-RISK only, which is its stated purpose ("netting the displaced cohort
  is what lets the test fail" for a positive arm). HARM is not affected by it.
- **Mirror check, description only.** The cohorts carry at least half the loss (Net ≤ 0.5Δ) on 3/5 seeds (k0, k1, k4).
  Adding the S3 trips whose C3 copy of the same ticket was placed but rejected at fill for cash (§4.3), it holds on 5/5.
- **How often the lever acts.** C3-only placements on Fridays when S3 placed no long:

  | seed | placed | filled | Σw |
  |---|---|---|---|
  | k0 | 673 | 478 | −0.191 |
  | k1 | 684 | 490 | +0.266 |
  | k2 | 675 | 496 | +0.721 |
  | k3 | 653 | 477 | +0.842 |
  | k4 | 642 | 469 | +0.027 |
  | median | 673 | 478 | +0.266 |

  That is about 25 placements a year per seed.

### 1.6 Walk of the five largest-w names in cohort A

The union over seeds is 14 trips. Each was checked against the local bar store: entry and exit fills inside their day's raw
range; trade return against adjusted-close return; one-day moves above 40 %; zero-volume days.

| name (seed) | result |
|---|---|
| NFLX (k0), FOSL (k0), ACLS (k0), DNLI (k0), GLNG (k0), MSTR (k1), ARCH (k1), CLS (k2), IREN (k2), LAD (k2), NIO (k4), WAL (k4) | Clean: fills inside their ranges, no day above 40 %, no zero-volume day. Gaps between trade return and adjusted-close return are explained by fills against the closes. |
| CVH (k4) | Entry price outside the entry day's raw range, at 0.661 of the close: `trades.csv` carries it in the post-split basis (3:2 split 2004-02-02, in the run's applied-split list). Trade return +63.7 % = adjusted-close return +63.8 %. V13 display class; no P&L effect. |
| **KSWS (k2 `KSWS-wein-1756`, k3 `KSWS-wein-1748`)** | **Confirmed defect** (§7, D1). The run did not apply a 2:1 split dated 2003-12-29 that is in the store; also a suspected vendor splice on 2003-09-10 (a 2.26× one-day close). |

**The cap clause (rule reading, for qc-results).** "A confirmed bar defect in one of those 5 caps the verdict at
INCONCLUSIVE and quarantines the name." The precedent (universe-depth A2) lists "a store-vs-warehouse disagreement" and "a
vendor splice", so KSWS qualifies. "Caps" bounds the verdict from above; HARM is below INCONCLUSIVE in order of merit, so
HARM stands.
- **Bounding check.** On k2/k3, C3's NAV moved +18.9 % / +18.8 % on 2003-09-10 and −15.0 % / −14.7 % on 2003-12-29: net
  about +0.01 log. If only the split is the defect (the September jump real), C3 would gain about +0.16 log on k2/k3; the
  seeds would read −1.775, −0.932, −0.60, −0.47, −0.693: median −0.69, 5/5 negative.
- A KSWS-quarantined rerun of k2/k3 could leave HARM only if both seeds turned positive, each by more than +0.6 log, against
  a defect worth at most about 0.17 log at first order. If qc-results reads the clause as binding on HARM, that rerun is
  four cells, about 13 cloud-hours.

### 1.7 Measures 1–6 (per arm, median over seeds)

| measure | whole run | 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|---|
| 1. ln(final/initial), S3 → C3 | 2.049 → 1.223 | 0.371 → 0.084 | 1.033 → 0.619 | 0.732 → 0.718 |
| 1. paired Δ by period (seeds positive) | −0.760 (0/5) | −0.265 (0/5) | −0.393 (0/5) | −0.038 (2/5) |
| 2. max DD %, S3 → C3 (within period) | 32.1 → 46.8 | 13.5 → 46.5 | 24.0 → 27.3 | 32.1 → 38.9 |
| 2. Ulcer, S3 → C3 | 12.03 → 22.72 (summary) | 6.0 → 25.5 | 9.6 → 12.6 | 16.9 → 19.3 |
| 3. placed longs per year | 25.7 → 50.9 | 17.8 → 44.1 | 27.4 → 53.6 | 31.9 → 55.2 |
| 3. closed round trips | 572 → 959 | 143 → 291 | 180 → 300 | 250 → 371 |
| 3. funded doublers (closed, ≥ +100 %) | 8 → 10 | 1 → 3 | 3 → 3 | 4 → 4 |
| 3. win rate % | 39.8 → 36.5 | 44.1 → 34.2 | 47.8 → 42.6 | 31.6 → 33.4 |
| 3. median return per round trip % | −3.83 → −4.00 | −2.28 → −4.88 | −1.68 → −2.24 | −5.06 → −4.14 |
| 6. `No_structural_stop` skips per year | ~763 → ~8,900 | 610 → ~8,010 | ~857 → ~10,170 | ~824 → ~8,690 |

- Per-period max DD and Ulcer reset the peak at each period start, computed from all rows of `equity_curve.csv`; by this
  method whole-run Ulcer comes out 1.8–2.0 % above the summary's, so the whole-run figure quoted is the summary's.
- Doublers by seed: S3 11, 8, 6, 7, 9; C3 10, 9, 11, 10, 12.
- Measure 4 is §1.3.
- **Measure 5, entries on Fridays when S3 held no long position** (S3's count from the pack's `kK_nav.json`; NAV % = Σw ×
  100):

  | seed | S3 placed (NAV %) | C3 placed (NAV %) | of which C3-only (NAV %) |
  |---|---|---|---|
  | k0 | 11 (+10.2) | 143 (+2.3) | 135 (−9.1) |
  | k1 | 11 (+7.6) | 147 (−7.1) | 141 (−5.9) |
  | k2 | 13 (+2.4) | 158 (+13.4) | 147 (+9.8) |
  | k3 | 11 (+7.9) | 169 (+18.2) | 158 (+9.8) |
  | k4 | 11 (+3.6) | 185 (−7.2) | 176 (−12.7) |
  | median | 11 (+7.6) | 158 (+2.3) | 147 (−5.9) |

- Runtime, reported and not judged: C3 wall time 14,272–15,115 s against 7,662–8,544 s for S3.

### 1.8 Confound: assembly gates versus the stop gate

From S3's weekly decision record (`cascade_summaries` in the audit), each C3-only round trip sorted by what S3 did with the
same symbol on the same Friday:

| what S3 did | trips per seed |
|---|---|
| neither walked nor held the name | 624–674 |
| already held the name | 11–21 |
| walked it and skipped it for cash | 41–46 |
| walked it and skipped `No_structural_stop` | 0 |

"Not walked" mixes names ranked below S3's 20-name cut with names dropped at S3's assembly gates (declining MA, liquidity,
recency, delisted). These artifacts cannot separate the two, so this read credits "cap after the pre-walk gates", as the
PREREG states. `entries.tsv` skipped rows come only from Fridays with a placement, so every "what did the other arm do" join
here uses the decision record instead.

## 2. Review packs (RV1, RV3)

Pack sites committed privately to the results repo at `dev/experiments/gate-before-cap-2026-11-30/review-pack/{S3,C3}/site/` (commit 33591ee); rendered locally; all S3 parts and all C3 parts were read. The
pack's `kK_nav.json` agrees with the private equity curve to within $0.50 a day.

**What looked wrong.**
- **22 of C3's 34 rendered parts are one identical blank image** (D3). The C3 site data is intact; exposure, NAV and year
  series were read from the JSON instead.
- Both packs say "both start at $1M" (D4).

**S3 bullets.** S3's `trades.csv` is byte-identical to udr-S3 on all seeds, so its bullets are the udr-S3 bullets, addressed
in `../universe-depth-rerun-2026-11-26/RESULTS.md` §RV3; none changes.

**C3 bullets** (confirmed / refined / not traced):
1. Eras vs SPY, ratio ends 0.30× after peaking 1.20×: *confirmed*. S3 ends at 1.74×. C3 "built" against SPY in 2000–02 only
   because SPY fell further; against S3 it lost ground there (W1 −0.284).
2. Eroded 2003–2006 mostly in cash: *refined*. C3 was 72–87 % invested in 2003–2006 (yearly medians); 2003 and 2005 are C3's
   only years ahead of S3 on 5/5 seeds.
3. Eroded 2009, holdings lagged at 80 % invested: *confirmed* (trace 4.5c). 2009 is negative vs S3 on 5/5 (median −0.103).
4. Eroded 2015–2019: *refined*. 2015 negative on 5/5 (−0.043); 2016–2019 mixed and small.
5. Eroded 2021–2026: *refined*. Yearly medians vs S3 run −0.20 to +0.11, seed-dispersed (§4.3).
6. Gave back after the 2024-12-04 peak with 11 positions: *confirmed*; S3 typically holds 5–7.
7. Concentrated open gain before the 2011 drawdown (NFLX, FOSL): *confirmed*; both C3-only winners, both clean in §1.6.
8. 2018-07-13 peak, one position: *not traced*; moves no rule quantity.
9. Concentrated before the 2024-07-16 drawdown (CLS): *confirmed*; held by both arms.
10. Initial stop under 2 % below E, 20–24 per seed: *confirmed*, pre-existing class (S3 12–16); BED (D2) and KSWS (D1) are
    among them.
11. E ≥ 10 % below the decision close, 24–31 per seed: *confirmed*, pre-existing class (S3 11–13).
12. Trail never raised, basis factor ≥ 1.05, 136–149: *confirmed*, #2982 class (S3 81–88).
13. Fill-week volume under 2×, 880 of 959: *confirmed*; 92 %, same share as S3.
14. Filled from above, 203: *confirmed*; 21 % vs 19 %.
15. Gate reopens 2006-08, 2009-05 (19 entries in 13 weeks, −13.4 % vs SPY +19.1 %), 2025-05: *confirmed*; S3 sat out 2009-05
    (trace 4.5c). Contradicts the reopen-screen evidence (§5).
16. Worst three-year stretch 2023–2025: *confirmed* (S3: 2017–2019).
17. Ten trades made more than the realised total: *confirmed*. C3's top ten sum to w 1.46–1.68; the rest is negative on all
    five seeds (−0.48 to −0.05). For S3 the rest is +0.16 to +0.77.
18. 0 of 959 used the 4 % fallback stop: *confirmed*.
19. 134 of 487 stop exits gapped > 0.5 %, 3 sold at a later open: *refined / partly not traced*. Gapped share 27.5 % vs 25.8 %
    for S3; the 3 late sells are not visible in `trades.csv` and their flag table is among the blank parts (D3). Not used.
20. Average invested 77 %, ~7.5 positions: *confirmed* (§4.1).
21. 0 fills on a no-bar day; V13 7 violations: *confirmed*, pre-existing (S3 8).
22. Seed spread +138 % to +288 %: *confirmed*; 0.87–1.36 log, narrower than S3's.

**Seen by eye, not flagged by the pack:** the blank parts (D3); the KSWS one-day NAV moves (+18.9 %, −15.0 %) on k2/k3. A
detector would flag any one-day NAV move above 10 % from a single position with no matching adjusted-close move or split row.

## 3. Verdict

**HARM.** Consistent across seeds (5/5), economic in size (median −0.76 log, 0.47× final NAV), and present at every
year-end since 2008.

**What this design can claim.** At the record configuration on one market history, moving the 20-long cap from before the
stop gate to after the pre-walk gates costs return and adds drawdown. The cost is attributed to named mechanisms (§4) and is not
a path artefact: the cohort split survives the perturbations in §4.6.

**What it cannot claim.** That a cap after the gate is harmful at other book sizes or position counts (sizing and cash are
held at the record's values); that the gate itself helps (not varied); that the cost separates between the stop gate and the
assembly gates (§1.8); significance beyond "5/5 on one history".

**Consequence (PREREG HARM row).** Close; do not revive without a new mechanism argument; record that the cap acts as a
brake. `cap_longs_after_stop_gate` stays default-off until removed (experiment-flag-discipline Rule 4). The live-picks question in `next-session-priorities-2026-11-29.md`
("should the live list fill from beyond the cap?"): the picks keep the cap before the gate.

## 4. Why C3 loses

### 4.1 The book: same position size, more positions, much more exposure in weak tapes

- Size at entry is the same in both arms, 9.3–9.7 % of NAV. 235–260 tickets per seed were placed and filled by both arms on
  the same Friday; their dates, size and w match (Σw differs by −0.012 to +0.023 per seed).
- The count changes: C3 holds about 7.5 positions against 5.2; concentration (HHI) 0.17 on all seeds against 0.24–0.28.

Invested % of NAV (positions held), S3 → C3, median over seeds; macro read = latest Friday read before the day.

| period | Bullish | Neutral | Bearish | all days |
|---|---|---|---|---|
| 2000–08 (1,071 / 375 / 817 days) | 61.6 → 86.4 (6.4 → 9.1) | 31.0 → 77.4 (3.0 → 7.5) | 15.3 → 38.0 (1.3 → 3.5) | 39.7 → 67.3 (4.0 → 6.7) |
| 2009–16 (1,603 / 221 / 190) | 63.8 → 84.8 (6.2 → 8.5) | 55.8 → 78.3 (4.9 → 7.7) | 22.4 → 26.2 (2.3 → 2.5) | 59.7 → 79.1 (5.8 → 7.8) |
| 2017–26 (1,968 / 252 / 162) | 65.7 → 85.2 (6.3 → 8.4) | 44.3 → 73.8 (4.4 → 7.3) | 19.9 → 53.2 (2.0 → 5.5) | 60.2 → 82.0 (5.8 → 8.1) |
| whole run (4,642 / 848 / 1,169) | 63.8 → 85.4 (6.3 → 8.6) | 42.1 → 77.0 (4.0 → 7.4) | 17.6 → 38.4 (1.6 → 3.6) | 52.9 → 76.0 (5.2 → 7.5) |

**How the brake works.** On weak-tape Fridays, S3's 20 highest-ranked names almost all lack a structural stop, so S3 buys
nothing and holds cash. C3 walks past them until it finds passers. Spring 2009, k0, 19 Fridays 2009-04-17 → 2009-08-28: S3
walked 377 candidates, all skipped `No_structural_stop`, placed none; C3 walked 5,718 and placed 33. Cash is the only other
book-level brake on longs, so in S3 candidate scarcity was governing exposure. C3 earned 14–32 % of S3's cash interest.

Daily change in ln(C3/S3), summed by macro read and period (median over seeds; seeds positive):

| | Bullish | Neutral | Bearish |
|---|---|---|---|
| 2000–08 | +0.167 (4/5) | −0.322 (0/5) | −0.144 (0/5) |
| 2009–16 | −0.188 (0/5) | −0.049 (1/5) | −0.001 (2/5) |
| 2017–26 | +0.006 (3/5) | −0.066 (0/5) | +0.022 (3/5) |
| whole run (4,807 / 873 / 1,213 days) | −0.069 (2/5) | **−0.484 (0/5)** | −0.217 (1/5) |

Three regimes: 2000–08, with the brake removed C3 loses in Neutral and Bearish tapes and partly recovers in Bullish ones;
2009–16, C3 crowds out S3's bullish-tape winners (§4.3); 2017–26, which seed draws the large winners decides it, median ≈ 0.

### 4.2 Where the extra entries land

| | 2000–08 | 2009–16 | 2017–26 |
|---|---|---|---|
| placed longs per year (median), S3 → C3 | 17.8 → 44.1 | 27.4 → 53.6 | 31.9 → 55.2 |
| Bullish Fridays: C3-only trips per seed, Σw (seeds positive), win rate | 114, +0.289 (4/5), 38 % | 184, +0.289 (5/5), 42 % | 219, +0.164 (4/5), 33 % |
| Neutral Fridays: C3-only trips per seed, Σw (seeds positive), win rate | **114, −0.309 (0/5), 24 %** | 43, +0.011 (3/5), 49 % | 50, +0.017 (3/5), 34 % |

- No long was placed on a Bearish Friday in either arm.
- 23–26 % of C3's placements are on Neutral Fridays, against 15–17 % for S3.
- Yearly medians in the bear years:

  | year | C3 placed | S3 placed | C3 invested % | S3 invested % |
  |---|---|---|---|---|
  | 2001 | 38 | 1 | 49.9 | 10.3 |
  | 2002 | 16 | 4 | 43.4 | 2.5 |
  | 2008 | 14 | 1 | 31.9 | 20.4 |
  | 2009 | 56 | 11 | 49.4 | 11.8 |

- Inside the BW windows C3 made 111–117 trips with 82–89 stop-outs in W1 and 59–70 trips with 37–46 stop-outs in W2; S3
  made 18–23 and 12–16 trips.

### 4.3 What the extra entries displace: cash

Each S3 round trip sorted by what C3 did with the same ticket (C3's decision record and ticket cancel reasons):

| what C3 did with S3's ticket | trips per seed | Σw (S3's), per seed |
|---|---|---|
| placed and filled it: the same trade (pairs match within ±0.023) | 235–260 | n/a |
| placed it, fill rejected for cash (`entry_fill_rejected_by_portfolio`) | 56–61 | +0.61, +0.43, +0.20, +0.42, +0.09 |
| cohort D, walk skip `Insufficient_cash` | 232–254 | +1.23, +0.94, +0.85, +0.81, +0.32 |
| cohort D, not in C3's walk (held already, or another candidate set) | 16–26 | +0.04 to +0.45 |

- About 90 % of cohort D is displaced for cash. With the fill rejections, the S3 trips C3 could not afford sum to w +1.84,
  +1.37, +1.05, +1.22, +0.41 (median +1.22); everything C3 bought instead sums to +0.13, +0.66, +0.76, +0.73, +0.02
  (median +0.66).
- C3 rejects 243–274 fills per seed for cash, against S3's 37–44. Resting tickets do not reserve cash
  (`reserve_cash_for_resting_tickets` off), so a full book turns a placed ticket into a rejected fill.

S3's named large winners in C3:

| S3 ticket | k0 | k1 | k2 | k3 | k4 |
|---|---|---|---|---|---|
| ODSY 2009-10-30 (S3 w 0.135, all seeds) | cash skip | cash skip | cash skip | cash skip | cash skip |
| APPS 2020-06-12 (S3 w 0.371 on k0, k3) | cash skip | cash skip* | cash skip* | cash skip | cash skip* |
| ADMA 2023-08-18 (S3 w 0.27–0.29) | cash skip | C3 filled +300 %* | cash skip | cash skip | both filled |
| MMYT 2023-10-06 (S3 w 0.23, all seeds) | fill rejected | both filled | fill rejected | fill rejected | both filled |
| MSTR 2020-09-18 (S3 w 0.32–0.33 on k0, k1) | fill rejected | C3 held MSTR from a 2020-02-14 ticket | same | same | fill rejected* |

\* S3 had no trip on that ticket on this seed.

ODSY is displaced on every seed; the others depend on the path, which is why the seeds spread (k0, −1.77, loses all five).
In k1–k3 C3 owns MSTR anyway (+322 %, w 0.29–0.32) through a ticket that rested seven months from 2020-02-14 — the
stale-fill class, which flatters C3.

### 4.4 Two ways of counting the same loss

**By cohort, first order in w units:**

| seed | Δ | Net (A − D) | S3 trips C3 placed but could not fill | matched pairs | other shared trips | residual: interest, dividends, costs, compounding |
|---|---|---|---|---|---|---|
| k0 | −1.775 | −1.215 | −0.603 | −0.007 | −0.033 | +0.083 |
| k1 | −0.932 | −0.734 | −0.418 | −0.012 | +0.248 | −0.016 |
| k2 | −0.760 | −0.267 | −0.218 | −0.012 | −0.029 | −0.234 |
| k3 | −0.629 | −0.118 | −0.427 | −0.003 | +0.020 | −0.101 |
| k4 | −0.693 | −0.376 | −0.111 | +0.023 | −0.014 | −0.214 |

**By outcome distribution.** Both arms lose the same per losing trade, because every ticket is sized to the same risk. C3
has 1.7–1.8× the losers and 1.5–1.6× the winners, and its average winner is smaller.

| per seed | losers | average loss, % NAV | winners | average win, % NAV | Σ losers | Σ winners |
|---|---|---|---|---|---|---|
| S3 | 338–355 | −0.80 to −0.84 | 223–236 | 2.06–2.38 | −2.74 to −2.98 | +4.81 to +5.62 |
| C3 | 587–627 | −0.79 to −0.85 | 354–366 | 1.69–1.84 | −4.95 to −4.97 | +5.98 to +6.56 |

Doubler w is about level (median difference −0.05; k0 −0.74). The consistent cost is the body of the distribution: more
stop-outs at about 0.8 % of NAV each, concentrated in weak tapes. The large-winner crowd-out is real but seed-dependent.

### 4.5 Traces (k0, the extreme seed; recurrence noted)

**a. APPS, 2020-06-12.** C3 held 8 positions, 89.6 % invested, two C3-only (PTGX, placed 2020-06-05, later −12.7 %; CLX,
from a 2019-08-16 ticket filled 2020-02-10). C3 skipped APPS for `Insufficient_cash`. S3, 78.7 % invested with 7 positions,
bought it: +525.6 %, w 0.371, the single largest item in k0's Δ. k3 repeats it (C3 96.8 % invested; the skip is in the
decision record, not `entries.tsv`, because C3 placed nothing that Friday).

**b. MSTR, 2020-09-18.** Both arms placed the same ticket. When it triggered on 2020-10-12, C3 held 8 positions (79.3 %
invested), six C3-only (DNLI, TGTX, PSHZF, STNE, CCS, INSM; Σw +0.26). The fill was rejected and the ticket cancelled after
three weeks. S3 rode it +303 % (w 0.322). Six decent C3-only trades were worth less than the one large winner they crowded
out.

**c. The 2009 reopen, then ODSY.** Macro Bearish → Neutral 2009-04-17 → Bullish 2009-05-01. S3 placed nothing until
2009-09-04: every name it walked lacked a structural stop. Between 2009-04-17 and 2009-09-25 C3 placed 32 C3-only longs: 17
stopped out, many within 1–5 days; RAX +49 % was the best; Σw −0.060 while SPY rallied about 19 %. On 2009-10-30 C3 was
88.8 % invested in 7 positions, five from that cohort, and skipped ODSY for cash. S3, at 21.5 % invested, bought ODSY:
+94.85 %, w 0.135. C3 skips that ticket for cash on all five seeds.

**d. January 2000.** S3 held nothing; macro Neutral. C3 placed eight C3-only longs 2000-01-07 → 2000-01-21 (CHRS1, CCCG,
ARA_old, FDC_old, DXC, GSTRF, GMGC, IGEN_old); all eight stopped out within days or weeks at −9 to −15 % (≈ −1 % of NAV
each). By early February C3 was 97–98 % invested with 9 positions. C3's max drawdown on k0, k1, k3, k4 is this episode
(2000-03-10 → a 2003 trough, 46–50 %); on k2 it is 2007-10-05 → 2011-12-19 (51.9 %). S3's is the 2021 → 2022/23 give-back
on every seed.

**e. ACLS, then ADMA: the lever working, and its price.** On 2022-12-16 (Neutral, S3 holding 0–1 positions) C3 bought ACLS
from beyond S3's cut: +96.4 %, w 0.11, on k0, k1, k3, k4 — the gain the gate-funnel screen pointed at. On 2023-08-18 ACLS was
still in k0 C3's 84.4 %-invested book of six, three C3-only, and ADMA was skipped for cash. S3 bought it: +300 %, w 0.269.

### 4.6 Perturbations

1. **Cohort join key.** Dropping "twins" (symbol placed by the other arm within ±28, ±56 or ±182 days, or held across the
   decision date; about 40–53 per cohort per seed, balanced) leaves Net negative on 5/5 at every window.
2. **The Neutral split.** C3-only Neutral-Friday trips sum negative on 5/5 by the decision Friday's read (−0.18 to −0.42),
   by the next Friday's read (−0.12 to −0.36), and dropping the largest or smallest trip. By the previous Friday's read it is
   mixed (3/5). The robust form is Neutral *inside the BW windows*: −0.27 to −0.41, 5/5; outside BW, Neutral entries are flat
   (+0.13 to −0.04). The label alone is not the mechanism; entering Neutral tapes during bear markets and their reopens is.
3. **Window choice.** BW leave-one-out median stays ≤ −0.26 (§1.3).
4. **End date.** HARM holds at every year-end from 2008 (§1.2).

### 4.7 Two checks

- **C3's high 2000–02 exposure is real.** `kK_nav.json` matches the private equity curve within $0.50 a day. Yearly medians:
  2000 68.9 % vs 31.2 %; 2001 49.9 % vs 10.3 %; 2002 43.4 % vs 2.5 %. C3 placed a median 51, 38, 16 longs in those years
  against 18, 1, 4.
- **No long was placed on a Bearish Friday**, in either arm or any seed. C3 had 45–53 fills in weeks with a Bearish read in
  force (S3 15–17): tickets placed on Neutral or Bullish Fridays that filled after the read turned, equal to the V23 counts.
  `entry_ticket_macro_suspend` is off by default, so this is documented behaviour; their Σw is −0.005 to +0.068. C3's 38 %
  invested in Bearish weeks is mostly positions bought before the read turned; the macro gate blocks buys and does not force
  sales, which is faithful to the book.

## 5. How it fits what we know

- **Confirms the stale-E cap K=5 result** (−0.819, 0/5, max DD +18.7 pp, "the gate is the bear brake", 70 % invested, 7.5
  positions). This run has nearly the same shape and size: −0.760, 0/5, +17.3 pp, 76 %, 7.5. A second, independent "admit
  more longs" lever hits the same wall.
- **Confirms cap 40 (#3667, −0.451)**, whose loss sat in 2000–02, 2008 and 2022–23.
- **Confirms the universe-depth rerun** (#3751, "depth displaces; the cap sits before the stop gate"). Here displacement is
  measured directly: about 90 % of displaced S3 trips are C3 cash skips. The udr N3 arm (no structural stop required) had the
  same HARM shape (−1.091, +16.2 pp).
- **Refines "the edge is the fat tail" and "record gap is concentration".** The large-winner crowd-out is real but level in
  the median; the consistent cost is the extra stop-outs. In this configuration concentration is protected by scarcity.
- **Contradicts the evidence this run was pre-registered on.** The gate funnel (#3631) saw beyond-cap gain on empty-book
  Fridays; at portfolio level, C3-only entries on S3's empty-book Fridays sum to −5.9 NAV % (median). The multi-Friday reopen
  screen said PROCEED (16 fills, first-5 buyable names doubled 25 %); in the BW windows C3's own entries doubled 2–3 times in
  about 115 trips (W1) and never in about 65 (W2). The screen's estimand was name-level forward return with no capital path:
  it cannot see that each fill takes cash a later winner needs, or that 0.8 %-of-NAV stop-outs pile up in a weak tape. A
  name-level screen of "more buyable names" is not evidence for a lever that admits more names.
- **Path-noise floor** (untraced < 0.2 log = one draw): every |Δ| here is ≥ 0.63 and attributed to named events.
- **Ledger.** Admission levers keyed on a regime label have lost before (deteriorating gate: rejected; index-stage veto:
  axis only; macro-suspend: dilutes). Turning this brake into an explicit "Neutral blocks longs" label falls in that class.

## 6. What it implies next (options)

1. **Close per the HARM row.** Do not revive cap-after-gate without a new mechanism argument. The pre-gate cap is a brake in
   bear and reopen tapes. The flag stays default-off; the live picks keep the cap before the gate.
2. **Treat "admit more longs at fixed size" as closed as a class at the record configuration.** Stale-E cap, cap 40, depth
   (U4) and no-structural-stop (N3) came out HARM-shaped or INCONCLUSIVE; this one adds a measured mechanism (§4.3, §4.4).
   Any future admission lever needs a cash and capacity argument up front.
3. **Stop on this axis** (the honest default). An explicit Neutral-tape exposure brake has a poor ledger record as a label;
   at most a descriptive screen first.
4. **Data and pack hygiene**, independent of the verdict: quarantine BED, fix or quarantine KSWS (D1, D2); make the pack
   renderer fail loudly on blank parts (D3).
5. **Procedural, only if qc-results reads the §1.6 cap as binding on HARM:** rerun k2/k3 with KSWS quarantined (four cells,
   ~13 cloud-hours). It cannot change the verdict unless both seeds turn positive.

## 7. Defects found

- **D1. KSWS: a split the run did not apply, and a suspected splice.** C3 k2 `KSWS-wein-1756` and k3 `KSWS-wein-1748`,
  decided 2003-05-02, held 2003-05-19 → 2004-01-12, +121.29 %, w 0.174. The store's `splits.csv` carries a 2:1 split on
  2003-12-29 (raw close ×0.504 that day, adjusted ×1.008); the run's applied-split list has no KSWS row and the trade's return
  equals the raw price ratio. C3's NAV fell 15.0 % / 14.7 % that day. On 2003-09-10 raw and adjusted closes both rise ×2.257
  on low volume with no corporate action: a suspected vendor splice (C3 NAV +18.9 % / +18.8 %). Net effect on C3 ≈ +0.01
  log. The artifacts cannot tell whether corpact-2026-11-23 lacks the row or the simulator ignored it.
- **D2. BED: a defective bar series.** C3 k0/k1/k3 `BED-wein-11213`, `-11181`, `-11188`: one share bought 2015-11-11,
  initial stop 0.08 % below E, stopped out next day at −10.13 % (≈ −1 % of NAV). The store has an ×11.4 one-day jump on
  2000-11-06 and alternating ×60 / ×0.02 spikes on zero-volume days 2008-06 → 2010. Immaterial here; quarantine candidate.
- **D3. The C3 review pack rendered blank.** 22 of 34 part images share one md5 (parts 8–14, 19–32, 34). `inline.html` is
  187 MB (S3 51 MB), driven by `kK_missed.json` at 27 MB per seed because C3 walks ~12× more names. The renderer failed
  silently; a detector should fail the pack when two parts share an md5 or `inline.html` passes a size bound.
- **D4. The pack's SPY scaling is off by 10×** (known udr D1): the packs say "both start at $1M" but NAV starts at $100k, so
  the Eras chart ratio reads 10× low.
- **D5. The k3 cells ran on a different toolchain image** (§1.1); the tripwire shows no behavioural effect.
- **Pre-existing classes that scale with entry count**, C3 vs S3: V7 52–62 vs 22–32; V13 7–8 vs 7–8; V18 21–29 vs 8–13; V21
  77–95 vs 55–65; V22 103–111 vs 65–75; V23 45–53 vs 15–17. V22 also skips 365–394 C3 positions with no stop-decision rows:
  tickets that never filled.

## 8. Sources

| figures | file |
|---|---|
| log_nav, return, max DD, wall time; tripwire, V6, LIVE | `results/kK/chain-kK.log` |
| final NAV, max DD, Ulcer, Sharpe, Calmar, CAGR, interest, concentration | `results/kK/gbc-<arm>-kK-s0-summary.sexp` |
| placed per year, LIVE join | `results/kK/gbc-<arm>-kK-s0-entries.tsv` |
| `No_structural_stop` per year | `results/kK/gbc-<arm>-kK-s0-nss.tsv` |
| macro read per Friday | `results/kK/gbc-<arm>-kK-s0-macro_trend.sexp` |
| Δ_BW, period ln, yearly Δ, drawdown episodes, per-period Ulcer, NAV at entry | private `equity_curve.csv` |
| w, cohorts, measure 3, winners and losers | private `trades.csv` joined to `entries.tsv` on position_id |
| open positions | private `open_positions.csv`, `final_prices.csv`; position_id from private `trade_audit.sexp.gz` |
| the other arm's decision on a ticket; cancel reasons | private `trade_audit.sexp.gz` (`cascade_summaries`, `ticket_lifecycle`) |
| applied splits | private `splits.csv` |
| exposure and positions held | private `review-pack/<arm>/site/data/kK_nav.json` (results repo commit 33591ee) |
| bar walk | local store `data/<X>/<Y>/<SYM>/{data,splits}.csv` |
