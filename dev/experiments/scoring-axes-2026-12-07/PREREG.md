# Scoring axes: RS label (E1), score tiers (E2), score-part log (E0) (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

The plan `dev/plans/scoring-axes-2026-12-06.md` (aa53870a1, #3783; "the plan") turns the directions that survived the
candidate-score review (`dev/notes/scoring-review-2026-12-06.md`, #3782; "the note") into config axes. Its offline
pre-steps (plan §2, "Pre-step results") cancelled RL8, E3 and E4 and kept RC, RG, RL13, T4 and T2. The wave after the
pre-steps is one shared S3 baseline of five seeds, E1 = RC, RG, RL13 and E2 = T4, T2 against those same seeds, and one
E0 diagnostic cell. This run is that wave. Book authority: `docs/design/weinstein-book-reference.md` §4.4 and §4.8
(Ch. 4 buying guide, Ch. 6 stop passage; added by #3782).

The levers are four new config fields, each default-off and each its own PR, plus one existing flag:

| field | PR | default | what it does |
|---|---|---|---|
| `screening_config.weights.w_positive_rs_flat : int option` | #3784 (B2) | `None` = `w_positive_rs / 2` | the points a `Positive_flat` RS label scores |
| `rs_trend_lookback : int option` (strategy config) | #3787 (B3) | `None` = 4 weeks | the lookback the RS label's trend is read over |
| `screening_config.score_tier_edges : int list` | #3785 (B4) | `[]` = the raw score | the rank key is the number of edges at or below the score; the `Seeded` draw orders names inside a tier |
| score parts in `candidates.sexp` and `trade_audit.sexp` | #3786 (B1) | logging only | the screener's own `(label, points)` decomposition, under `--emit-candidates` for the candidate log |
| `enable_rs_positive_declining : bool` | #2556, on main | `false` | `Positive_declining` becomes a state: long admission rejects it (`Rs_declining`), it scores 0 |

**The kit needs all four PRs merged first.** `chain.sh` aborts in its guards unless HEAD declares the four fields.

## Data, universe and config

As score-floor-2's arm S3 (`../score-floor-2-2026-12-01/PREREG.md`, e74bc1681), with one change, the BASFY quarantine
below. Record spec `udr-S3-kK` (26 years, 2000-01-01 → 2026-06-26, `tiebreak_seed` K, `Seeded` tie order),
`initial_cash` 100,000, the live-size lines of `dev/weekly-picks/live-size-overrides.sexp` appended last, the repaired
pit-v13 top-3000 yearly schedule (`pit-v13/composition.md5` md5 `140ae53e42ab75d812ebbe4350fd5688`), warehouse
`v13pit-12710`, `corpact-2026-11-23`, bars `data-20261123`. One build (SC_SHA, the main commit at launch, which contains this kit and #3786 and #3787) for all cells; the cells of a seed run on one image. No sp500 cell anywhere
(`.claude/rules/universe-discipline.md`).

**BASFY is quarantined on every seed.** The bar store has a one-bar 0.25× print for BASFY on 2017-10-06 (#3775), which
fake-stops a held BASFY position at −74 %. #3775 is open at this kit's writing (no repaired bar on main). The score-floor-2
rerun (`../score-floor-2-basfy-rerun-2026-12-05/`, 2983bfa89, #3780) quarantined it on k3 / k4, where the record held
it. Here any arm may buy BASFY on any seed, so S3 and all five arms read, on every seed, the same BASFY-free lists that
kit used: each pit-v13 list with BASFY's one entry deleted (20 of the 27 lists hold it), derived at run time by
`chain.sh qlists` and checked against that kit's committed `qlists.md5.txt`. The union drops from 9,583 to 9,582 names
(loads 9,598 → 9,597). Nothing else in any spec changes. Consequence: on k0–k2 this S3 is not byte-identical to the record
control (BASFY sat in the top-20 list, skipped `No_structural_stop`, on some Fridays from 2002; without it the 21st name
joins the list); on k3 / k4 it is the basfy rerun's `sf2q-S3-kK`.

## Cells (33)

| cell | seeds | spec | role |
|---|---|---|---|
| S3 | k0–k4 | `sa-S3-kK` = `udr-S3-kK` with the lists minus BASFY | the control of every arm |
| RC | k0–k4 | S3 + `((screening_config ((weights ((w_positive_rs_flat (20)))))))` | E1: rising and flat score the same |
| RG | k0–k4 | S3 + the RC line + `((enable_rs_positive_declining true))` | E1: direction is a gate, not points |
| RL13 | k0–k4 | S3 + `((rs_trend_lookback (13)))` | E1: steadier label, same points |
| T4 | k0–k4 | S3 + `((screening_config ((score_tier_edges (85 95 105)))))` | E2: the tiers screen 1 measured |
| T2 | k0–k4 | S3 + `((screening_config ((score_tier_edges (95)))))` | E2: the coarsest cut that keeps the 16–20-names-at-95-plus throttle |
| E0 | k0 | `sa-E0-k0` = `udr-S3-k0` unchanged, run with `--emit-candidates` | E0 diagnostic cell, and k0's tripwire |
| S3u | k1, k2 | `sa-S3u-kK` = `udr-S3-kK` unchanged | the tripwire of k1, k2 |

Each arm's lines go after the last override (the live-size hold floor), spelled as its PR's overlay test pins them
through `Overlay_validator.apply_overrides`. `make_specs.sh` writes all 33; `chain.sh check K` asserts that each arm is S3
plus exactly its lines, that S3 is `udr-S3-kK` with only the list directory changed (and, on k3 / k4, `sf2q-S3-kK`), that
E0 and S3u are `udr-S3-kK` unchanged, and that no control or tripwire cell sets an arm field. Each preflight asserts the
arm's lines at the end of `params.sexp`'s override list, and their absence from S3's.

RL8 is not run (plan §2 P1: its flip rate missed the bar by 1.2 pp). E3 (Q07, QM) and E4 (W) are not run (P3, P4
cancelled them; B5 and B6 were not built). The §4.8 preset combination is not run (plan §3 "Combinations": it is
pre-registered only if at least two of its parts come back NO-HARM or better).

## Tripwire and validity

**Build tripwire, every seed, a hard gate before any other cell of that seed.** The tripwire cell's `trades.csv` md5
must equal a committed one:

| seed | tripwire cell | committed md5 | source |
|---|---|---|---|
| k0 | E0 (`udr-S3-k0` + `--emit-candidates`) | `30f9cf001f254d18cf46be787e8d882e` | `../universe-depth-rerun-2026-11-26/results/k0/udr-S3-k0-s0-trades.md5.txt` |
| k1 | S3u | `9b029a8b776b2d9810b1527d69cd66e8` | `…/results/k1/udr-S3-k1-s0-trades.md5.txt` |
| k2 | S3u | `85726141d5a8cb1dc5b1ddef6b919803` | `…/results/k2/udr-S3-k2-s0-trades.md5.txt` |
| k3 | S3 (lists minus BASFY) | `0711f5e307c9dbe38cb2ba9b3054cc2d` | `../score-floor-2-basfy-rerun-2026-12-05/results/k3/sf2q-S3-k3-s0-trades.md5.txt` |
| k4 | S3 (lists minus BASFY) | `14295077f76471d3763ad786a99351f7` | `…/results/k4/sf2q-S3-k4-s0-trades.md5.txt` |

The udr md5s were produced at e7412f20c and reproduced by gbc-S3, sf-S3 and sf2-S3 on all five seeds; the sf2q md5s at
e74bc1681's `trading/` (QCHECK PASS). Every build of plan §4 touches `trading/`, so a match is also the proof that the
new fields are no-ops at their defaults (plan §3 "Tripwire"), and on k0 that `--emit-candidates` and the B1 logging
move no trade (E0's own tripwire). On k0–k2 the BASFY-free S3 has no committed md5; its md5 is recorded and becomes the
reference for later runs on these lists. A mismatch stops that session: no further cell, no read. `TRIPWIRE_WAIVE` as in
the score-floor-2 PREREG (diagnosis only, on the user's word; a waived seed is invalid unless traced first).

- **V6** on every arm vs S3 pair at the same seed. A V6-failing pair drops that seed from that arm's read; fewer than 4
  valid seeds for an arm = that arm UNDERPOWERED (below).
- **Image:** the cells of a seed run on one image (pinned by Id after the first successful build). Seeds may differ in
  image; each seed's tripwire checks that its image reproduces the control.
- **Validity outcomes (per arm)** are score-floor-2's, unchanged: DEAD (liveness fails: no paired read, keep-as-axis),
  INVALID (tripwire mismatch not waived: diagnose and rerun the affected seeds with the same
  specs and rules; an addendum before any cell of any seed runs, or a fresh pre-registration after), and four valid seeds
  (the seed-count clauses scale: 4/4, ≥ 3 of 4, medians over four). **Seed-count readings, fixed by the dispatcher before any cell runs:** with 4 valid seeds, NO-HARM's "at most 3/5 negative" becomes at most 2/4 negative; with fewer than 4 valid seeds the arm is UNDERPOWERED and gets no verdict.

## Liveness (per arm; applied over the five seeds at read time)

Common to every arm: at least 30 placed long entries differ from S3 (both directions, `entries.tsv`, symbol and
decision date) on ≥ 3 of 5 seeds (`LIVE` lines), and the arm's override present in its `params.sexp` and absent from
S3's (preflight, a hard gate). Per arm, from the plan:

**Arm-level count:** an arm is LIVE if its liveness proxy (the common `LIVE` count, and for RG the `RGGATE` proxy and for RL13 the `RLLABEL` check below) fires on at least 3 of its valid seeds; otherwise it is NOT LIVE and the return rule is not applied.

- **RC:** the common clauses.
- **RG:** the plan asks for "a non-zero `Rs_declining` count in `cascade.tsv`". `trade_audit.sexp`'s cascade summary has
  no per-gate count (the `Rs_declining` gate is named only in `candidates.sexp`, which only E0 writes), so the chain
  measures it by its proxy: RG against RC, which differ only by the gate. Up to and including the first Friday on which
  their placed longs differ, both books are the same, so a Friday on which RG's `long_breakout_admitted` is below RC's
  is the gate dropping names. RG is live on a seed when that happens on ≥ 1 such Friday (`RGGATE` lines; the pooled
  difference over the whole run is reported as description).
- **RL13:** the plan asks that "the audit's `rs_trend` mix differs from S3's on the first shared Friday". The chain
  measures it on the placed longs both cells share (same symbol and decision date, so the same name on the same bars):
  RL13 is live on a seed when ≥ 1 of them carries a different `rs_trend` label (`RLLABEL` lines; `entries.tsv` column 8).
  The whole-run label mix of placed longs is reported per cell (`EXTRACT` lines).
- **T4, T2:** the common clauses (P2 predicts 130 and 293 funded tickets re-drawn over 26 years at today's scores). The
  plan's second clause, "the share of Fridays whose cut lands inside a tie rises against S3's 84 %", needs the 21st
  name's score, which `trade_audit.sexp` does not carry. It is computed as description from E0's candidate log by
  re-keying S3 k0's ranked rows under each arm's edges (a deterministic function of the score), not as a gate.
- **E0:** every `Admitted` and `Dropped_at_top_n` row carries non-empty parts that sum to its `score` (`chain.sh parts`;
  a hard gate on the cell, also run on its three-month preflight).

## What is measured (per arm, median over seeds; whole run and 2000–08 / 2009–16 / 2017–26)

Measures 1–8 of the score-floor-2 PREREG, unchanged:
1. ln(final / initial).
2. Max drawdown and Ulcer index.
3. Placed long entries per year; funded doublers (≥ +100 %); win rate and median return per round trip; the score at
   entry of the placed longs.
4. Bear-and-reopen windows **BW** = 2000-01-01→2003-06-30, 2007-10-01→2009-12-31, 2022-01-01→2023-12-31: Δ_BW and
   Δ_rest per seed; Δ_BW with each window left out (description).
5. Exposure by macro regime (Bullish / Neutral / Bearish Fridays), and inside vs outside BW.
6. The cascade counts from `cascade.tsv`: Fridays with `long_grade_admitted` < 20, = 0, by macro regime.
7. Cohorts by `position_id`: shared, added (A) and displaced (D) round trips, by entry year and inside vs outside BW.
8. `No_structural_stop` skips per year.

Added (description only):
- **Every arm:** its across-seed SD of ln(final / initial) beside S3's (the tie-structure clause below).
- **E1:** the `rs_trend` mix of placed longs (crossover, rising, flat, declining shares); for RL13, the crossover share
  of placed longs against S3's (the RL confound, plan §3 E1); for RG, the gate proxy above.
- **E2:** the cut-in-a-tie share (from E0, above); exposure and Δ in the BW windows read first for T2, which loosens the
  exposure governor (plan §2 P2).
- **E0 read** (one seed, no verdict; plan §3 E0): buyable and funded share by each part's value, within Friday, in both
  halves, by regime; then with the other parts held fixed. The eight checks of `dev/rules/mechanism-validation-rigor.md`
  apply. Output: either a part that carries the tier effect or "no single part". Inputs: the cell's `topn.tsv` (one row
  per top-N-view candidate: date, symbol, outcome, rank, score, parts, `rs_trend`, `resistance_quality`, walk result or
  cap shadow) and the gzipped `candidates.sexp`, both private.

## Decision rules (per arm vs S3, each arm applied independently)

Paired Δ_k = ln(NAV_arm / NAV_S3) at the end (2026-06-26), same seed k. ΔDD_k = max drawdown of the arm − max drawdown of
S3, in percentage points. From the plan §3, as written:

- **K=5 rule** (as written in the template): PASS = median Δln(1+R) ≥ +0.20, ≥ 4/5 positive, median ΔmaxDD ≤ +3 pp,
  median Δ_BW ≥ −0.10, trace test passes. HARM = median ≤ −0.20 and ≥ 4/5 negative. Else INCONCLUSIVE.
- **Do-no-harm rule** (E1 and E2, which are correctness or representation changes with no return claim): the K=5 rows
  plus one row between them. NO-HARM = median Δ ≥ −0.10, at most 3/5 negative, median ΔmaxDD ≤ +3 pp, median Δ_BW ≥
  −0.10. An arm at −0.19 with 5/5 negative (the F86 shape) is INCONCLUSIVE, not NO-HARM.

All five arms here are E1 or E2, so each is read by the do-no-harm rule:

| verdict | condition (checked in this order) |
|---|---|
| DEAD / INVALID / UNDERPOWERED | NOT LIVE / tripwire mismatch not waived / fewer than 4 valid seeds (no verdict) |
| PASS | median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10, **and** the trace test passes |
| HARM | median Δ ≤ −0.20 and ≥ 4/5 negative |
| **NO-HARM** | median Δ ≥ −0.10, at most 3/5 negative, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10 |
| INCONCLUSIVE | anything else (including −0.19 with 5/5 negative, and an arm that meets PASS's return clauses but fails ΔDD, Δ_BW or the trace test) |

**Tie structure (plan §3; applies to RC, RG, T4 and T2).** `Seeded` permutes only equal scores. The record band
(SD 0.20) and the +0.20 bar were measured on today's lattice. Arms that add ties give the seed more to permute, so their
own path SD may be wider. Each read reports the arm's across-seed SD beside S3's; the arm-vs-S3 SD ratio is reported for every arm. **Reading fixed by the dispatcher before any cell runs:** the PASS, HARM and NO-HARM bars are fixed as written whatever an arm's spread; the SD ratio is descriptive only and never rescales a bar or caps a row (this replaces the plan's "read against its own SD and capped at INCONCLUSIVE"). RL13 adds no ties.

The floor clause (a Δ_k inside the 0.45-log single-cell floor not traced to the arm's own trades is reported as no
effect, description only), the trace test (cohorts A and D by (symbol, decision date), w_r = P&L ÷ NAV at entry, open
positions at the final mark keyed by the audit's `position_id`; seed traced when Δ_k > 0 and Net_k ≥ 0.5 × Δ_k; passes on
≥ 3 seeds; a clause of PASS only) and the bar walk (5 largest-|w| names of A and of D per arm; a confirmed defect in A's
five caps that arm at INCONCLUSIVE; D-side defects get a bounding check, and a rerun only if the bound could move the
verdict row) are the score-floor-2 PREREG's, word for word in effect.

**Comparisons between arms are description only:** RG vs RC (the gate's own effect, since RG = RC + the gate), T2 vs T4,
and RL13 vs RC (two ways of removing the noisy step). None moves a verdict.

## What each outcome licenses, and what it does not

From the plan §3 "Consequences": **no outcome of this run flips a default.**

- **PASS or NO-HARM** changes no default. It makes the arm eligible for the confirmation grid of
  `dev/rules/promotion-confirmation.md` (a second broad universe or vintage, a disjoint period, fresh seeds), and a
  default moves only on a ledger ACCEPT (`dev/rules/experiment-flag-discipline.md` Rule 3) with the paired golden run of
  `dev/rules/config-default-blast-radius.md`. NO-HARM licenses the claim "this simpler representation costs nothing
  measurable on this history at K=5"; it does not license "it selects better" (plan §6). PASS licenses only the grid.
- **HARM** closes the value, do-not-revive (the knob stays, default off). It does not close the axis's other values
  (RL8 was not run; other edge sets were not run).
- **INCONCLUSIVE** keeps the axis, default off. It licenses nothing about the arm's direction.
- **DEAD** keeps the axis, no paired read; the liveness failure is diagnosed before any rerun.
- **E0** has no verdict. Its read decides how E2's next key is cut (on one part, or the score tiers), in a later run with
  its own pre-registration. Because E0 runs in this same wave, T4 is fixed at `(85 95 105)` here: the plan's "if E0
  names one part, T4 is replaced by a key cut on that part's values" applies to the next E2 run, not to this one.
- **The §4.8 preset** (RG + tier key + narrow-first walk + equal dollars) may be pre-registered only if at least two of
  its parts come back NO-HARM or better (plan §3 "Combinations"). E3 and E4 were cancelled, so this run can supply at
  most RG and one tier key.

## Multiplicity: five arms against one control

Five arms are each tested against the same S3 cells. With per-pair SD near 0.29 log (the universe-depth runs), one arm
shows the PASS return shape (median ≥ +0.20 and ≥ 4/5 positive) about 6 % of the time at a true effect of 0; over five
independent arms at least one shows it about 27 % of the time (1 − 0.94⁵; the plan's 22 % is for four). They are not
independent (they share the control; RG contains RC), so the true figure is lower. No correction is applied to the rule;
a lone PASS among null neighbours is read as noise (plan §3), and the confirmation grid is the guard. NO-HARM is the
expected row for a null arm, so a NO-HARM is not a multiplicity event.

## Expectations, stated before the run (motivation only: none of this enters the rule)

- **E1.** The rising / flat step (10 points) decides about 21 % of funded rows on a label that flips about 23 % a week
  (P1: 23.2 %/wk at lookback 4) and does not sort outcomes. RC removes the step; we expect NO-HARM or INCONCLUSIVE near
  zero. RG adds the gate the book reads as an elimination (§4.4, §4.8); the gate alone was screened at 3 funded rows in
  26 years, so RG ≈ RC is expected. RL13 cuts the flip rate to 14.8 %/wk but makes the step pivotal for more funded rows
  (181 vs 143) and raises the crossover share (P1), so it moves the 30-point crossover part as well: the read separates
  the two by the parts.
- **E2.** P2: T4 keeps 80.6 % top-20 overlap and re-draws 130 funded tickets; T2 keeps 60.4 % and re-draws 293, with the
  buyable share rising from 6.11 % to 7.73 %. A fresh seed at today's scores re-draws 66. T4 is expected near NO-HARM.
  T2 loosens the exposure governor (buyable share 14.9 % below 85 vs 4.6 % at 105 and up, note screen 1), so its risk is
  in the bear windows.
- **E0.** Which part carries the governor is open (supply 30, stage freshness, RS crossover).

## Known confounds, stated in advance

- **One market history;** ≥ 4/5 seeds is a consistency check, not five samples (plan §6).
- **The RL confound:** the same lookback defines the crossover (30 points), so RL13 changes two parts at once (above).
- **Tie structure:** RC, RG, T4 and T2 widen the seed's reach (the SD ratio is reported, descriptive only).
- **RG nests RC;** RG vs RC is the gate alone, and is description.
- **The BASFY quarantine** removes one name from every arm and the control alike, so the pairs stay same-universe; S3
  on k0–k2 differs from the record control by BASFY's skip-Friday substitutions (above).
- **B1 grows `trade_audit.sexp`** in every cell (score parts on every funded and alternative row). The trades are
  unchanged (tripwire); a gzipped audit above 95 MB is not kept, as in score-floor-2.
- **E0 is one seed:** a description used to specify the next E2 key, with no verdict.

## Run plan

Cloud sessions, one per seed, on the stage above, with `chain.sh` derived from `../score-floor-2-2026-12-01/chain.sh`
(README "What differs"). Order per seed: the tripwire cell (E0 on k0, S3u on k1 / k2, S3 on k3 / k4), the tripwire, S3,
then RC, RG, RL13, T4, T2; the cells of a seed never run side by side. 33 cells, about 65 cloud cell-hours. Price-bearing
outputs and tables of 1,000 lines or more to `dayfine/trading-results` (listed in each seed's `private-manifest.md5`);
mark-free summaries here. Review packs (S3 and the five arms) built and looked at before the read. Read by
`results-analyst`, reviewed by `qc-results`.
