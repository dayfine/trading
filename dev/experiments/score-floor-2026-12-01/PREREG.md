# Buy only score ≥ 95 / ≥ 96 (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Question

The screener ranks the longs that pass the cascade and cuts the list to `max_buy_candidates` (20). Under the record
config the cascade admits every long of grade C or better, so the cut, not a score bar, decides how deep into the ranking
the entry walk goes. Does buying **only** names whose cascade score is at least 95 (arm F95) or at least 96 (arm F96)
change 26-year return?

The lever is `min_score_override` (`trading/analysis/weinstein/screener/lib/screener.mli`, `int option`, default `None`;
#892, 52fa6b4f3). With `Some n` it replaces the `min_grade` filter with a strict `score >= n` gate at the cascade's grade
phase (`Screener_admission.passes_score_floor`), before the top-N cut. Ranking, the cap of 20, stops, sizing, cash and
exits are unchanged. Shorts are off in the record config, so the floor acts on longs only. With the override unset the
strategy is the record (the S3 tripwire below checks this on all five seeds). In Weinstein's terms this is a dial on the
selection threshold inside Stage 2 buying: it changes no spine item (`.claude/rules/weinstein-faithful-core.md`).

## Evidence before this run

- **Where the cut falls today.** On the 698 Fridays on which gate-before-cap C3 k0 placed an entry, the long candidates
  and their scores are listed in the audit's `alternatives_considered` plus the placed entries' `cascade_score`
  (private `dayfine/trading-results` `dev/experiments/gate-before-cap-2026-11-30/results/k0/gbc-C3-k0-s0-trade_audit.sexp.gz`;
  153,976 (Friday, symbol) long rows). Ranked by score, the 20th long's score (where the cap cuts) is median 90, p10 80,
  p90 100 (696 Fridays with at least 20 longs). The most common cut scores are 95 (199 Fridays), 85 (123), 80 (104) and 90
  (80). A median of 11 names tie at the cut score. The top score is median 110, maximum 120 (the +20 virgin-support term
  lifts long scores past 100).
  - The dispatcher's first tabulation of the same audit gave 184 / 127 / 105 / 78 Fridays for the cut scores 95 / 85 /
    80 / 90 and the same median, p10, p90 and top score; the counts above are the kit author's re-tabulation (de-duplicated
    on Friday and symbol). They are context and do not enter the rule.
  - These are C3's Fridays (the cap after the stop gate), not S3's; the screened list before the cap does not depend on
    the cap, but which Fridays have an entry and which names are held does.
- **How often a floor binds.** On those Fridays, fewer than 20 longs score ≥ 95 on 416 of 696 (60 %), and fewer than 20
  score ≥ 96 on 615 (88 %). Scores are mostly multiples of 5 (140,807 of the 153,976 rows); 381 rows score 96–99, so
  ≥ 96 admits 6,601 rows against 6,220 for ≥ 100 and 13,837 for ≥ 95. F96 is therefore close to "score ≥ 100" with a few
  odd scores, and F95 vs F96 is mostly the score-95 tier (7,236 rows).
- **The control's own trades.** Over the five gbc-S3 seeds (private `gbc-S3-kK-s0-trades.csv`,
  `screener_score_at_entry`), 65 % of long round trips (1,859 of 2,869) were entered at score ≥ 95 and 38 % (1,093) at
  ≥ 96; of the 41 funded doublers (≥ +100 %), 20 scored ≥ 95 and 12 scored ≥ 96. This is not a counterfactual: under a
  floor the cash freed by the excluded names buys different names on a different path.
- **Prior test of the knob.** One: an sp500 2019–2023 5-cell sweep (#1087, `m5-5-axis-3-min-score-override-2026-05-14`).
  Wrong universe and a different config: not evidence here (`.claude/rules/universe-discipline.md`).
- **The gate-before-cap read** (`../gate-before-cap-2026-11-30/RESULTS.md`, #3758) found that candidate scarcity before
  the stop gate acts as the bear-market exposure brake: widening the buyable list cost a median −0.76 log, concentrated in
  the bear and reopen windows. A score floor makes the list scarcer, so it moves the brake the other way.

## Expected mechanisms, both ways, and the measurements that separate them

- **Higher-quality picks (would help).** If a higher score selects better breakouts, the F arm's own round trips earn
  more per trade than the S3 trades they displace, in all regimes. Signature: cohort A's mean w and doubler rate above
  cohort D's; the gain spread across periods, including outside BW (Δ_rest > 0); exposure by macro regime close to S3's.
- **Less exposure in weak tapes (could help or hurt).** Fewer candidates means fewer buys when few names score high,
  typically in bear and reopen windows. Signature: lower exposure on Neutral and Bearish Fridays, fewer entries per year
  in BW, and Δ carried by Δ_BW with Δ_rest near 0.
- **Fewer tail draws (would hurt).** The edge is the fat tail (a handful of doublers per run). Half of S3's doublers
  were entered below 95. If the floor skips them and the freed cash does not find replacements, F loses. Signature: D
  holds more doublers than A; Δ concentrated in a few displaced names; Δ_rest < 0.
- **Cash sitting idle (would hurt).** If the floor empties the list on many Fridays, cash earns T-bill interest instead
  of being invested. Signature: lower exposure on Bullish Fridays and more Fridays with `long_grade_admitted` = 0.

The read reports every measurement below for both F arms and names which signature the data matches. The verdict rule
does not depend on which mechanism wins.

## Data, universe and config

As `../gate-before-cap-2026-11-30/` arm S3, unchanged: record spec `rk-kK` (26 years, 2000-01-01 → 2026-06-26,
`tiebreak_seed` K), `initial_cash` 100,000, the live-size lines of `dev/weekly-picks/live-size-overrides.sexp` appended
last, the repaired pit-v13 top-3000 schedule (`pit-v13/composition.md5` md5 `140ae53e42ab75d812ebbe4350fd5688`),
warehouse `v13pit-12710`, `corpact-2026-11-23`, bars `data-20261123`. One build (SC_SHA) for all fifteen cells; the
three cells of a seed run on one image (see "Image").

## Arms (3 × K = 5 seeds = 15 cells)

| arm | spec | difference |
|---|---|---|
| S3 | `sf-S3-kK` = `udr-S3-kK` = `gbc-S3-kK` below the header | none (control, re-run at this build) |
| F95 | `sf-F95-kK` | S3 plus `((screening_config ((min_score_override (95)))))` appended last |
| F96 | `sf-F96-kK` | S3 plus `((screening_config ((min_score_override (96)))))` appended last |

`make_specs.sh` writes all three; each F body equals S3's plus that one line. The spelling `(95)` is how an `int option`
field with `[@sexp.default None]` reads `Some 95`; the same line form is pinned by the unit test
`test_override_screening_min_score_override` (`trading/trading/backtest/test/test_runner_hypothesis_overrides.ml`,
`((screening_config ((min_score_override (41)))))` → `Some 41`), and overrides deep-merge, so the earlier
`((screening_config ((tiebreak_seed K))))` line is kept. `chain.sh check K` asserts the exact line, and the preflight
asserts it in each F arm's `params.sexp` (and its absence in S3's).

## Tripwire and validity

- **Build tripwire (all seeds):** each `sf-S3-kK` `trades.csv` md5 must equal the committed
  `../universe-depth-rerun-2026-11-26/results/kK/udr-S3-kK-s0-trades.md5.txt`. Those md5s were produced at e7412f20c and
  reproduced on all five seeds by `gbc-S3-kK` at d0083593d (`../gate-before-cap-2026-11-30/results/kK/`; `chain.sh check`
  asserts the two committed md5s are equal). No commit between d0083593d and this kit touches `trading/`, so a mismatch
  points at the build, the image or the stage. A mismatch on any seed stops that session: no F cell, no read. `chain.sh`'s
  `TRIPWIRE_WAIVE` escape exists for diagnosis only, is set only on the user's word, and a waived seed counts as invalid
  for this read unless the mismatch is traced to a cause that cannot touch any arm (for example a trades.csv formatting
  change), recorded before any F number is looked at.
- **V6** on every F vs S3 pair at the same seed (F95 vs S3, F96 vs S3), per arm. A V6-failing pair drops that seed from
  that arm's read; < 4 valid seeds for an arm = that arm INVALID.
- **Liveness:** an F arm is live on a seed when at least 30 placed long entries differ from S3, counting both directions
  (placed by one arm and not the other, joined on symbol and decision date in the two `entries.tsv` files); the arm is
  live if that holds on ≥ 3 of 5 seeds. The LIVE count measures divergence, path effects included; it is never quoted as
  how often the floor acts. The floor's reach is measure 6 (Fridays on which `long_grade_admitted` in the F arm is below
  20, and below S3's top-N).
- **Image:** the three cells of a seed run on one image (the chain pins the image Id after the first successful build
  and refuses a relaunch on another). Seeds may differ in image, as k3 did in the gate-before-cap run; each seed's S3
  tripwire checks that its image reproduces the control, and the read reports the image per seed.

**Validity outcomes (per F arm).**
- **DEAD** (liveness fails): no paired read for that arm. It is recorded as "a score floor at this level rarely changes a
  decision at this config", and the arm closes keep-as-axis (the knob stays, default `None`).
- **INVALID** (tripwire mismatch not waived as above, or fewer than 4 valid seeds): no read. The cause is diagnosed and
  the affected seeds rerun with the same specs and rules; the rerun replaces them. If the mismatch traces to a real
  behaviour change at this build (a rerun would reproduce it), the route is a written addendum, committed before any F
  cell of any seed runs, that re-bases the tripwire on the new control or stops the run. If an F cell has already run on
  another seed by then, the run stays INVALID and a fresh pre-registration is the route, not a reinterpretation.
- **Four valid seeds:** the seed-count clauses scale to the valid seeds: "≥ 4/5 positive (negative)" becomes "4/4",
  "≥ 3 of 5" (liveness, trace) becomes "≥ 3 of 4", and medians are over the four.

## What is measured (per arm, median over seeds; whole run and 2000–08 / 2009–16 / 2017–26)

1. ln(final / initial).
2. Max drawdown and Ulcer index.
3. Placed long entries per year; funded doublers (≥ +100 %); win rate and median return per round trip; the score at
   entry (`screener_score_at_entry`) of the placed longs.
4. Bear-and-reopen windows **BW** = 2000-01-01→2003-06-30, 2007-10-01→2009-12-31, 2022-01-01→2023-12-31 (the windows
   where cap 40 lost, as fixed in the gate-before-cap pre-registration): per seed, Δ_BW = sum over the three windows of
   the change in ln(NAV_F/NAV_S3) from window start to window end; and the same outside BW (Δ_rest). Δ_BW is also
   reported with each window left out in turn (description).
5. Exposure by macro regime: the mean invested fraction of NAV on Fridays read Bullish, Neutral and Bearish
   (`macro_trend.sexp`, the review pack's per-seed NAV and exposure series), and inside vs outside BW.
6. The floor's reach, from `cascade.tsv` (per screening Friday): Fridays on which the F arm's `long_grade_admitted` is
   below 20, Fridays on which it is 0, and the same counts by macro regime; Fridays on which S3 placed a long and the F arm
   placed none.
7. Cohorts by `position_id` (below): counts, Σ w, doublers and mean w of shared, added (A) and displaced (D) round trips,
   by entry year and inside vs outside BW.
8. `No_structural_stop` skips per year (both arms).

## Decision rule (per F arm vs S3, each arm applied independently)

Paired Δ_k = ln(NAV_F / NAV_S3) at the end (2026-06-26), same seed k. ΔDD_k = max drawdown of F − max drawdown of S3,
in percentage points.

| verdict | condition |
|---|---|
| PASS | median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10, **and** the trace test passes |
| HARM | median Δ ≤ −0.20 and ≥ 4/5 negative |
| INCONCLUSIVE | anything else (including an arm that meets the return clauses but fails the ΔDD, Δ_BW or trace clause) |
| DEAD / INVALID | liveness fails / tripwire mismatch or < 4 valid seeds (validity outcomes above) |

There is no PAYS-WITH-RISK row: an arm that clears the return clauses but fails the ΔDD or Δ_BW clause is INCONCLUSIVE,
and the read names where the cost sits.

**Consequences.**
- **PASS:** no default flip and no live-picks change. The next step is the confirmation grid of
  `dev/rules/promotion-confirmation.md` (broad-vs-broad universe diversity per `.claude/rules/universe-discipline.md`, a
  second period, fresh seeds), pre-registered on its own; a default changes only after a ledger ACCEPT
  (`dev/rules/experiment-flag-discipline.md` Rule 3).
- **INCONCLUSIVE:** the arm closes as a backtest lever, keep-as-axis (the knob stays, default `None`).
- **HARM:** the arm closes, do-not-revive at that floor without a new mechanism argument; the read records which
  signature (tail draws, idle cash, lost brake) carried the loss. One floor value is a point, not a surface: HARM at 95
  or 96 is a no-build decision for that floor, not "a score floor does not work" (`dev/rules/mechanism-validation-rigor.md`
  check 5). The knob itself is not removed, since it is a screener ablation axis shared with other studies.
- **Two arms.** Each arm gets its own verdict. With two arms the chance that at least one shows the PASS shape at a
  true effect of 0 is about twice the single-arm figure (Power below); a PASS on one arm only is read with that in mind,
  and the confirmation grid is the guard. **F96 vs F95** is reported (Δ = ln(NAV_F96 / NAV_F95) per seed, and the
  score-95 tier's own round trips) as description only: it moves no verdict.

**Floor clause.** A Δ_k inside the 0.45-log single-cell floor that is not traced to the floor's own trades is reported
as no effect (description only: it moves no count or median the rule uses; HARM and "≥ 4/5 positive" read the raw Δ).

**Trace test** (one conversion, fixed now; it gates positive verdicts only):
- Per round trip r of arm X, w_r = realized P&L of r ÷ arm X's NAV on r's entry date (equity curve), a fraction.
  Positions still open at the end are counted at the final mark (w = unrealized P&L ÷ NAV at entry) in their cohort; an
  open position's `position_id` is taken from the arm's `trade_audit.sexp.gz`, not from a date match on
  `open_positions.csv` (the fill date is not the decision date).
- Cohort A (added) = the F arm's long round trips whose (symbol, decision date) is not a placed S3 entry; cohort D
  (displaced) = S3's long round trips whose (symbol, decision date) is not a placed F-arm entry. Joined via `position_id`
  to `entries.tsv`.
- Net_k = Σ_A w − Σ_D w. Seed k is **traced** when Δ_k > 0 and Net_k ≥ 0.5 × Δ_k, with Δ_k the log ratio as defined
  above (no conversion; Σ w over round trips is, to first order, a log-scale sum).
- The trace passes when at least 3 seeds are traced (3 of 4 with four valid seeds), whatever the number of positive
  seeds. It is a clause of PASS only: it never turns a HARM or an INCONCLUSIVE into anything else, and a negative Δ is
  read without it.
- Netting the displaced cohort is what lets the test fail (an added-only gross sum is positive even on seeds where Δ < 0;
  universe-depth rerun RESULTS §1.7). For a floor, D is the larger cohort by construction, so the test asks whether what
  the F arm bought instead earned at least half the gap.
- Limitation, stated now: both cohorts also hold trades that differ only because the capital path moved (rotation,
  cash), not because of the floor; netting removes them only approximately. The analyst reports how many of cohort D's
  entries were scored below the arm's floor (`screener_score_at_entry`), as the part most directly attributable to it.

**Bar walk.** The analyst walks the 5 largest-|w| names of cohort A and the 5 largest-|w| names of cohort D of each F
arm against the bars.
- A confirmed bar defect in one of cohort A's five caps that arm's verdict at INCONCLUSIVE and quarantines the name
  (rerun of the affected seeds only, same rules), as `../universe-depth-rerun-2026-11-26/PREREG.md` A2.
- The cap bounds the verdict from above only: it can turn a PASS into INCONCLUSIVE, and never turns a HARM into
  INCONCLUSIVE or anything else.
- A confirmed defect in cohort D's five (it inflates S3, so it biases toward HARM), or in A under a HARM read, is reported
  with a bounding check of its NAV effect on each affected seed. Only if the bound could move that arm out of its
  verdict row are the affected seeds rerun with the name quarantined (same rules) before the verdict is written.

## Known confounds, stated in advance

- **Path effects.** Removing a buy frees cash that buys other names later, so most of cohorts A and D differ by path,
  not by score. The trace nets them only approximately; measure 7 by entry year shows how fast the arms diverge.
- **The floor also moves the cap.** When fewer than 20 longs clear the floor, the walk sees a shorter list; when more
  than 20 clear it, the cap still cuts at 20 by rank, and the floor changes nothing that Friday. The floor's reach is
  measure 6, not the LIVE count.
- **Score ties and the tie seed.** About 11 names tie at the cut score; `tiebreak_seed` K orders them. A floor that
  falls on a tie tier changes which tied names the walk sees, and that is part of the seed spread.
- **One market history**; ≥ 4/5 is a consistency check, not a significance test.
- **Same-history overlap with cap 40 and gate-before-cap:** BW is inherited from them; that is a choice made before this
  run, not fitted to it.
- **Power** (per-pair SD near 0.29 log from the universe-depth runs, as in the gate-before-cap pre-registration): K=5
  shows the PASS return shape (median ≥ +0.20 and ≥ 4/5 positive) about 6 % of the time at a true effect of 0, 43 % at
  +0.20, 68 % at +0.30, per arm. With two arms, at least one shows the shape at a true effect of 0 about 12 % of the time
  (the arms are correlated, so somewhat less). Context, not a change to the rule.

## Run plan

Cloud sessions, one per seed (S3, tripwire, F95, F96), on the stage above, with `chain.sh` derived from
`../gate-before-cap-2026-11-30/chain.sh`. Price-bearing outputs to `dayfine/trading-results`; mark-free summaries here.
Review packs (S3, F95, F96) built and looked at before the read. Read by `results-analyst`, reviewed by `qc-results`.
