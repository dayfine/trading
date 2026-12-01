# Buy only score ≥ 85 / 86 / 90 / 91 (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

This is a follow-up to a HARM. The first score-floor run (`../score-floor-2026-12-01/`, PREREG at 1033bbf10, #3769; read
in `RESULTS.md` on PR #3772) tested floors at 95 and 96 against the record and found both HARM: median Δ −0.497 (F95) and
−1.024 (F96), 5/5 seeds negative on each. Its read (§4.2) found the structural reason: a later-Stage-2 name, which the
record buys only through the virgin-crossing re-admission arm, scores at most 90, so any floor above 90 removes that whole
class; and per-trip payoff falls with score at the record weights.

That read's options (§6) did not argue for a further floor value. **The user asked for floors at 85, 86, 90 and 91 to map
the floor curve** ("to get some sense"). The points straddle the 90 boundary: F90 keeps the re-admissions that score
exactly 90, and F91 drops all of them. This run is therefore a mapping run over four points requested by the user, not a
test of a mechanism argument. It uses the same decision rule as the first run, per arm, so that each point gets a
verdict of the same kind.

## Question

The screener ranks the longs that pass the cascade and cuts the list to `max_buy_candidates` (20). Under the record
config the cascade admits every long of grade C or better. Does buying **only** names whose cascade score is at least 85
(F85), 86 (F86), 90 (F90) or 91 (F91) change 26-year return against the record (S3)?

The lever is unchanged from the first run: `min_score_override` (`trading/analysis/weinstein/screener/lib/screener.mli`,
`int option`, default `None`; #892, 52fa6b4f3). With `Some n` it replaces the `min_grade` filter with a strict
`score >= n` gate at the cascade's grade phase (`Screener_admission.passes_score_floor`), before the top-N cut. Ranking,
the cap of 20, stops, sizing, cash and exits are unchanged. Shorts are off in the record config. It is a dial on the
selection threshold inside Stage 2 buying and changes no spine item (`.claude/rules/weinstein-faithful-core.md`).

## Expectations, stated before the run (motivation only: none of this enters the rule)

- **How often each floor binds.** On the 698 Fridays on which gate-before-cap C3 k0 placed an entry (the audit the first
  PREREG tabulated), the score of the 20th-ranked long (where the cap cuts) falls below the floor, so fewer than 20 longs
  clear it, on:

  | floor | Fridays bound | share |
  |---|---|---|
  | 85 | 163 | 23.4 % |
  | 86 | 290 | 41.5 % |
  | 90 | 313 | 44.8 % |
  | 91 | 391 | 56.0 % |
  | (95, first run) | (416 of 696) | (60 %) |
  | (96, first run) | (615 of 696) | (88 %) |

  The jumps sit on the common cut scores: 127 Fridays cut at exactly 85, so 86 binds on 18 percentage points more
  Fridays than 85; 78 cut at exactly 90, so 91 binds on 11 points more than 90. From 86 to 90 only 23 Fridays are added
  (86–89 are rare cut scores). Source: the dispatcher's scratch tabulation of that audit (`weekly.tsv`, column 4 = the
  20th-name score; not committed). These are C3's Fridays, as in the first PREREG.
- **What each floor removes from S3's own round trips** (first run, sf-S3-kK, private `trades.csv`,
  `screener_score_at_entry`, long round trips per seed k0–k4; doublers = `pnl_percent` ≥ 100, pooled over seeds). Not a
  counterfactual: under a floor the freed cash buys other names on another path.

  | score at entry | trips per seed | pooled doublers | win rate | removed by |
  |---|---|---|---|---|
  | below 85 | 64–77 | 12 | 50.0 % | F85, F86, F90, F91 |
  | 85 | 45–50 | 0 | 39.9 % | F86, F90, F91 |
  | 86–89 | 15–16 | 0 | 40.5 % | F90, F91 |
  | 90 | 40–45 | 2 | 37.1 % | F91 |
  | 91–94 | 25–30 | 7 | 33.1 % | (F95, F96 only) |
  | 95 and up | 365–379 | 20 | 38.7 % | (F96 removes part) |

  The below-85 tier is the smallest that every arm removes, and it holds 12 of S3's 41 doublers and the best win rate
  (the first read: mean w per trip is highest below 80, +1.07 % of NAV). The 85–89 tiers hold no doubler. The score-90
  tier holds the top of the re-admission class (MSTR 2020 entered at 90, first read §4.2).
- **What we expect, then.**
  - All four arms lose the below-85 tail. If that tier carries the loss, the four arms land close together and below S3.
  - F86 and F90 differ from F85 by the 85–89 tiers, which held no doubler: if the freed cash finds equal draws, F86 ≈ F90
    ≈ F85; if the shorter lists leave cash idle (the first run's second signature), they fall below F85.
  - F91 also loses the score-90 tier, re-admissions included, and binds on 56 % of Fridays, close to F95's 60 %. If the
    re-admission class is what the first run's loss turned on, F91 should sit near F95 (−0.50) and below F90.
  - A PASS at any point would contradict the first read's finding that per-trip payoff falls with score; we do not
    expect one.

## Data, universe and config

As the first run's arm S3 (and `../gate-before-cap-2026-11-30/` arm S3), unchanged: record spec `rk-kK` (26 years,
2000-01-01 → 2026-06-26, `tiebreak_seed` K), `initial_cash` 100,000, the live-size lines of
`dev/weekly-picks/live-size-overrides.sexp` appended last, the repaired pit-v13 top-3000 schedule
(`pit-v13/composition.md5` md5 `140ae53e42ab75d812ebbe4350fd5688`), warehouse `v13pit-12710`, `corpact-2026-11-23`, bars
`data-20261123`. One build (SC_SHA) for all 25 cells; the five cells of a seed run on one image.

## Arms (5 × K = 5 seeds = 25 cells)

| arm | spec | difference |
|---|---|---|
| S3 | `sf2-S3-kK` = `udr-S3-kK` = `gbc-S3-kK` = `sf-S3-kK` below the header | none (control, re-run at this build) |
| F85 | `sf2-F85-kK` | S3 plus `((screening_config ((min_score_override (85)))))` appended last |
| F86 | `sf2-F86-kK` | S3 plus `((screening_config ((min_score_override (86)))))` appended last |
| F90 | `sf2-F90-kK` | S3 plus `((screening_config ((min_score_override (90)))))` appended last |
| F91 | `sf2-F91-kK` | S3 plus `((screening_config ((min_score_override (91)))))` appended last |

`make_specs.sh` writes all five; each F body equals S3's plus that one line, spelled as in the first run (where the
preflight confirmed the line in every F arm's `params.sexp`). `chain.sh check K` asserts the exact line, and the
preflight asserts it in each F arm's `params.sexp` (and its absence in S3's).

## Tripwire and validity

As in the first PREREG, with five arms:
- **Build tripwire (all seeds):** each `sf2-S3-kK` `trades.csv` md5 must equal the committed
  `../universe-depth-rerun-2026-11-26/results/kK/udr-S3-kK-s0-trades.md5.txt`. Those md5s were reproduced by `gbc-S3-kK`
  at d0083593d and by `sf-S3-kK` at 1033bbf10 (all five seeds, first run's `chain-kK.log`). No commit since 1033bbf10
  touches `trading/` at this kit's writing. A mismatch stops that session: no F cell, no read. `TRIPWIRE_WAIVE` as in the
  first PREREG (diagnosis only, on the user's word; a waived seed is invalid unless traced first).
- **V6** on every F vs S3 pair at the same seed. A V6-failing pair drops that seed from that arm's read; < 4 valid seeds
  for an arm = that arm INVALID.
- **Liveness:** an F arm is live on a seed when at least 30 placed long entries differ from S3, both directions counted
  (`entries.tsv`, symbol and decision date); the arm is live if that holds on ≥ 3 of 5 seeds. The floor's reach is
  measure 6, not the LIVE count. (F85 binds least; at F95 the count was 372–388 per seed.)
- **Image:** the five cells of a seed run on one image (pinned by Id after the first successful build). Seeds may differ
  in image; each seed's S3 tripwire checks that its image reproduces the control.

**Validity outcomes (per F arm)** are the first PREREG's, unchanged: DEAD (liveness fails: no paired read, keep-as-axis),
INVALID (tripwire mismatch not waived, or fewer than 4 valid seeds: diagnose and rerun the affected seeds with the same
specs and rules; an addendum before any F cell of any seed runs, or a fresh pre-registration after), and four valid seeds
(the seed-count clauses scale: 4/4, ≥ 3 of 4, medians over four).

## What is measured (per arm, median over seeds; whole run and 2000–08 / 2009–16 / 2017–26)

Measures 1–8 of the first PREREG, unchanged, for each of the four F arms:
1. ln(final / initial).
2. Max drawdown and Ulcer index.
3. Placed long entries per year; funded doublers (≥ +100 %); win rate and median return per round trip; the score at
   entry of the placed longs.
4. Bear-and-reopen windows **BW** = 2000-01-01→2003-06-30, 2007-10-01→2009-12-31, 2022-01-01→2023-12-31: Δ_BW and
   Δ_rest per seed, as defined there; Δ_BW with each window left out (description).
5. Exposure by macro regime (Bullish / Neutral / Bearish Fridays), and inside vs outside BW.
6. The floor's reach from `cascade.tsv`: Fridays with `long_grade_admitted` < 20, = 0, by macro regime; Fridays on which
   S3 placed a long and the F arm placed none.
7. Cohorts by `position_id`: shared, added (A) and displaced (D) round trips, by entry year and inside vs outside BW.
8. `No_structural_stop` skips per year.

Added for this run (description only): cohort D's entries split by S3's score at entry into the tiers of the table above
(below 85 / 85 / 86–89 / 90), and for F90 and F91 the count of cohort D's re-admission-class entries (stage points 0,
from `cascade_rationale`), since the 90 boundary is the reason these two points were chosen.

## Decision rule (per F arm vs S3, each arm applied independently)

Unchanged from the first PREREG. Paired Δ_k = ln(NAV_F / NAV_S3) at the end (2026-06-26), same seed k. ΔDD_k = max
drawdown of F − max drawdown of S3, in percentage points.

| verdict | condition |
|---|---|
| PASS | median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10, **and** the trace test passes |
| HARM | median Δ ≤ −0.20 and ≥ 4/5 negative |
| INCONCLUSIVE | anything else (including an arm that meets the return clauses but fails the ΔDD, Δ_BW or trace clause) |
| DEAD / INVALID | liveness fails / tripwire mismatch or < 4 valid seeds |

The floor clause (a Δ_k inside the 0.45-log single-cell floor not traced to the floor's own trades is reported as no
effect, description only), the trace test (cohorts A and D by (symbol, decision date), w_r = P&L ÷ NAV at entry, open
positions at the final mark keyed by the audit's `position_id`; seed traced when Δ_k > 0 and Net_k ≥ 0.5 × Δ_k; passes on
≥ 3 seeds; a clause of PASS only) and the bar walk (5 largest-|w| names of A and of D per arm; a confirmed defect in A's
five caps that arm at INCONCLUSIVE; D-side defects get a bounding check, and a rerun only if the bound could move the
verdict row) are the first PREREG's, word for word in effect.

**Comparisons between F arms are description only.** The read reports, per seed, Δ between neighbouring floors
(ln(NAV_F86 / NAV_F85), ln(NAV_F90 / NAV_F86), ln(NAV_F91 / NAV_F90)), and places the four medians beside the first run's
F95 and F96 medians as a curve (the first run's S3 is byte-identical to this run's when both tripwires match, so its Δs
are on the same footing, but they come from another session and are still description). None of this moves a verdict;
in particular, "F90 vs F91" is not a test of the re-admission class, only a description of what the 90 boundary costs on
this history.

**Consequences.**
- **PASS** (any arm): no default flip and no live-picks change. The next step is the confirmation grid of
  `dev/rules/promotion-confirmation.md` (broad-vs-broad universe diversity, a second period, fresh seeds), pre-registered
  on its own, for that floor value only; a default changes only after a ledger ACCEPT
  (`dev/rules/experiment-flag-discipline.md` Rule 3). Given the multiplicity below, a PASS at one point of four with its
  neighbours HARM or INCONCLUSIVE is read as likely noise, and the read says so.
- **INCONCLUSIVE:** that floor closes as a backtest lever, keep-as-axis (the knob stays, default `None`).
- **HARM:** that floor closes, do-not-revive at that value without a new mechanism argument; the read records which
  signature (tail draws, idle cash, lost brake) carried the loss. Four HARMs plus the first run's two would leave no
  tested floor from 85 to 96 that does not harm at the record weights; the read may then propose closing the axis there.
  Values below 85 and the untested points in between stay untested (check 5 of
  `dev/rules/mechanism-validation-rigor.md`: six points, not a claim about every floor). The knob itself is not removed.

## Multiplicity: four arms against one control

Four floors are each tested against the same S3 cells. With per-pair SD near 0.29 log (the universe-depth runs, as in
the first PREREG), one arm shows the PASS return shape (median ≥ +0.20 and ≥ 4/5 positive) about 6 % of the time at a
true effect of 0. Over four arms, at least one shows it about 22 % of the time if the arms were independent (1 − 0.94⁴).
They are not: they share the control and nest (each higher floor removes a superset of the lower one's names), so the
true figure is lower, but it is well above 6 %. No correction is applied to the rule; instead, a lone PASS is read with
this figure in mind (Consequences above), and the confirmation grid is the guard. A HARM is less exposed: the first run
gave 5/5 negative at a median far below −0.20, and a HARM row needs both the median and 4/5.

## Known confounds, stated in advance

The first PREREG's confounds hold unchanged: path effects (most of cohorts A and D differ by path, not by score), the
floor moving the cap (the reach is measure 6), score ties and the tie seed, one market history (≥ 4/5 is a consistency
check), and BW inherited from earlier runs. Two more:
- **The F arms are nested and share S3.** Their verdicts are not independent evidence of a curve's shape; the curve is
  description.
- **The points were chosen after seeing the first run's read.** 85/86 and 90/91 straddle the two cut scores the first
  run's evidence made salient (85 the second most common cut score, 90 the re-admission ceiling). That is why the
  between-arm comparisons carry no verdict.

## Run plan

Cloud sessions, one per seed (S3, tripwire, F85, F86, F90, F91), on the stage above, with `chain.sh` derived from
`../score-floor-2026-12-01/chain.sh` (README "What differs"). Price-bearing outputs to `dayfine/trading-results`;
mark-free summaries here. Review packs (S3 and the four F arms) built and looked at before the read. Read by
`results-analyst`, reviewed by `qc-results`.
