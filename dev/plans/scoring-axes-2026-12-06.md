# Scoring axes and the next experiment wave (2026-12-06)

**Status: plan, nothing built, nothing run.** It turns the directions that survived the candidate-score review
(`dev/notes/scoring-review-2026-12-06.md`, draft PR #3782; "the note") into config axes and three paired runs plus one
diagnostic cell, for the next two days. Code facts were checked on main `f46352e4c`.

Paths: `S/` = `trading/analysis/weinstein/screener/lib/`, `A/` = `trading/analysis/weinstein/`,
`T/` = `trading/trading/weinstein/`, `B/` = `trading/trading/backtest/lib/`. "§4.8" is the book-reference section added
by #3782 (Ch. 4 buying guide, Ch. 6 stop passage); it is not on main until that PR merges.

## 1. What exists today

| axis | on main | default | gap |
|---|---|---|---|
| score parts in the candidate log | `Candidate_log.signals` (`B/candidate_log.mli`) has score, grade, stage, weeks, RS value, volume ratio, sector. `Trade_audit.alternative_candidate.score_components` and `entry_decision.cascade_score_components` exist but are written `[]` (`B/trade_audit_recorder.ml:104`, `:138`). `Screener.long_score_components` already returns the parts | n/a | logging only |
| RS label | `Rs.config.trend_lookback = 4` (`A/rs/lib/rs.ml:18`). The strategy builds `Rs.default_config` and threads only `enable_rs_positive_declining` (`T/strategy/lib/weinstein_strategy_screening.ml:72`), so the lookback is **not** reachable from a spec. The flat points are hard-coded `w_positive_rs / 2` (`S/screener_scoring.ml`, `_rs_long_signal`) | 4 weeks; 20 / 10 points | two new fields |
| RS-declining gate | `enable_rs_positive_declining` (#2556) | `false` | none; existing flag |
| coarse score key | `compare_rankable` sorts on the integer score, then the `candidate_ranking` tie-break (`S/screener_ranking.ml:186`) | exact score | one new field |
| equal dollars | `Portfolio_risk.compute_position_size` sizes on `risk_per_trade_pct` only (`T/portfolio_risk/lib/portfolio_risk.ml:230`); `big_winner_multiplier` has no production caller | 1 % risk, 14 % cap in the record | one new field |
| walk order after the cap | `Entry_stop_width_order.prefer_narrow_stops` is a stable two-group partition, live only under `stop_width_mode = Demote_over_max` with a size-down ceiling. No full sort by stop distance | rank order | one new constructor |

Closed on the ledger and not proposed: score floors 85–96 (`sf-*`, `sf2-*`), cap width (`max-buy-candidates-40`),
gate-before-cap (`gbc-C3`), price-band order, the 06-29 tie-break grid, stop-within-X gates, the position-cap surface. Closed by the note's screens: triple-confirmation sizing, the RS-declining
gate as a lever, re-admission stage parity.

## 2. Offline pre-steps (no container, no build; hours)

All read the gate-funnel pool file and the record trips the note's screens used. Each is a screen under
`dev/rules/mechanism-validation-rigor.md` (eight checks in its writeup) and can only cancel an arm, never promote one.

| id | question | cancels |
|---|---|---|
| P1 | RS label rebuilt from bars at lookback 8 and 13 (the screen's rebuild matched the audit 99.6 % at 4): weekly flip rate, crossover share of the top 20, funded rows where the step is pivotal | an RL arm whose flip rate is not at least a third below 23 %/wk |
| P2 | Re-rank the pool under each tier key of E2: top-20 overlap, funded tickets re-drawn, buyable share per Friday | a tier arm that re-draws fewer than 30 funded tickets in 26 years (it would be DEAD) |
| P3 | Note C3: entry weight of doublers against all record trips; Σw re-weighted to equal dollars at the same deployed total. Also yields the record's median entry weight | E3, if doublers are not entered smaller |
| P4 | Note C1 + C2: buyable top-20 rows by stop-distance tercile against the gate-funnel Rule 2 bar, then binding arithmetic (Fridays with two or more buyable names and a cash skip × the doubler gap, path-aware) against +0.20 | E4, if the arithmetic is under the bar |

### Pre-step results (2026-12-06, aggregate; scripts and per-row work files stay private)

| id | numbers | arms |
|---|---|---|
| P1 | Pooled rising↔flat flip rate 23.2 %/wk at lookback 4 (rebuild reproduces the screen: top 20 78.8 % crossover, 143 of 683 funded rows pivotal); 16.5 % at 8; 14.8 % at 13, both halves (bar ≤ 15.3 %). A longer lookback makes the step pivotal for more funded rows (157 at 8, 181 at 13), not fewer, and raises the crossover share. | RL8 CANCEL (misses by 1.2 pp); RL13 KEEP (narrowly) |
| P2 | Random draws inside each tier and a cash-walk replay (replay of the run's own order: 688 funded vs 683 actual). A fresh seed at today's scores re-draws 66 tickets. T4: top-20 overlap 80.6 %, 130 funded re-drawn, buyable share 6.19 % (run 6.11 %). T2: overlap 60.4 %, 293 re-drawn, buyable share 7.73 %. | T4 KEEP; T2 KEEP — T2 loosens the exposure governor, so its read looks at the bear windows |
| P3 | S3 k0–k4, 2,869 trips, 41 doublers (12 distinct events): median entry weight 8.58 % all vs 8.96 % doublers (higher in 3 of 5 seeds); 18.9 % vs 19.5 % at the 14 % cap; equal-dollar re-weighting lifts doublers' Σw·return by 4 %. Doublers are not entered smaller. | E3 (Q07, QM) CANCEL; B5 not built |
| P4 | C1: narrow tercile vs rest, ride −1.2 pp (H1) / +1.6 pp (H2), monster 1.14× (H1) — fails the Rule 2 bar. C2: narrow-first changes the funded set on 65 of 252 binding Fridays (68 in, 100 out); record trip-doubler rate flat by tercile (1.42 / 1.24 / 1.59 %) → about −0.05 to 0 log, under +0.20. Using the pool's monster flag instead gives +0.13 to +0.41 log on 11 monsters; discounted (record converts narrow-stop monsters to doublers at about a third the wide-stop rate). | E4 (W) CANCEL; B6 not built. Outcome-measure choice parked for the user |

**The wave after pre-steps.** One shared S3 baseline (5 cells) serves both experiments, so the run is 30 K=5 cells plus E0:
E1 = RC, RG, RL13 (15 cells) and E2 = T4, T2 (10 cells), all against the same S3 seeds.

## 3. Experiments

Common to E1–E3, unchanged from `dev/experiments/score-floor-2-2026-12-01/PREREG.md`: control S3 (`udr-S3-kK`: record
config at live size, pit-v13 top-3000 yearly schedule, 2000-01-01 → 2026-06-26, `Seeded` tie order, K = 0..4), one build
for a whole wave, one cloud session per seed, V6 on every pair, the trace test, the bar walk, validity outcomes, BW
windows, measures 1–8, price-bearing files to `dayfine/trading-results`. No sp500 cell anywhere
(`universe-discipline.md`). Each run gets its own `PREREG.md`, committed with its kit before any cell.

**Tripwire, every wave:** each S3 cell's `trades.csv` md5 equals the committed
`universe-depth-rerun-2026-11-26/results/kK/udr-S3-kK-s0-trades.md5.txt`. Every build in §4 touches `trading/`, so this
is also the proof that the new fields are no-ops at their defaults.

**Decision rules.**

- **K=5 rule** (as written in the template): PASS = median Δln(1+R) ≥ +0.20, ≥ 4/5 positive, median ΔmaxDD ≤ +3 pp,
  median Δ_BW ≥ −0.10, trace test passes. HARM = median ≤ −0.20 and ≥ 4/5 negative. Else INCONCLUSIVE.
- **Do-no-harm rule** (E1 and E2, which are correctness or representation changes with no return claim): the K=5 rows
  plus one row between them. NO-HARM = median Δ ≥ −0.10, at most 3/5 negative, median ΔmaxDD ≤ +3 pp, median Δ_BW ≥
  −0.10. An arm at −0.19 with 5/5 negative (the F86 shape) is INCONCLUSIVE, not NO-HARM.
- **Consequences.** PASS or NO-HARM changes no default. It makes the arm eligible for the confirmation grid of
  `dev/rules/promotion-confirmation.md` (a second broad universe or vintage, a disjoint period, fresh seeds), and a
  default moves only on a ledger ACCEPT (`experiment-flag-discipline.md` Rule 3) with the paired golden run of
  `config-default-blast-radius.md`. HARM closes the value, do-not-revive. INCONCLUSIVE keeps the axis, default off.
- **Multiplicity.** Four arms on one control show a PASS shape about 22 % of the time at zero effect. A lone PASS among
  null neighbours is read as noise.

**Tie structure (applies to E1-RC and E2).** `Seeded` permutes only equal scores. The record band (SD 0.20) and the
+0.20 bar were measured on today's lattice. Arms that add ties give the seed more to permute, so their own path SD may
be wider. Each read reports the arm's across-seed SD beside S3's; an arm whose SD exceeds 1.5× S3's is read against its
own SD and capped at INCONCLUSIVE on the return clauses.

### E0. Score-part log, one diagnostic cell

- **Question.** Which part of the score drives the exposure governor (buyable share 14.9 % below 85 against 4.6 % at
  105 and above)? Candidates: supply 30 (virgin ground), stage freshness, RS crossover.
- **Cell.** `rk`/S3 seed 0 with `--emit-candidates`, after build B1. Not an arm; no verdict.
- **Tripwire.** `trades.csv` md5 = the `udr-S3-k0` md5. A mismatch means the logging change moved a trade: stop.
- **Liveness.** Every `Admitted` and `Dropped_at_top_n` row carries non-empty parts that sum to its `score`.
- **Read.** Buyable and funded share by each part's value, within Friday, in both halves, by regime; then with the
  other parts held fixed. The eight checks apply. Output: either a part that carries the tier effect (E2's tier key is
  then cut on that part) or "no single part" (E2 keeps the score tiers).
- **Runtime.** One cell, about 2–2.5 h on cloud (4–5 h and ~6.5 GB locally).

### E1. RS label: remove or steady the noisy step (do-no-harm)

- **Hypothesis.** The rising / flat step (10 points) decides 21 % of funded rows on a label that flips about 23 % a
  week and does not sort outcomes. It is an unseeded draw. Removing it, or steadying the label, should not cost return.
- **Arms (each against S3).**

  | arm | spec line | what it is |
  |---|---|---|
  | RC | `((screening_config ((weights ((w_positive_rs_flat (20)))))))` | rising and flat score the same |
  | RG | RC plus `((enable_rs_positive_declining true))` | direction is a gate, not points |
  | RL8 | `((rs_trend_lookback (8)))` | steadier label, same points |
  | RL13 | `((rs_trend_lookback (13)))` | second point of the surface |

- **Why RG is one arm and not two.** §4.4 treats direction as an elimination ("inferior action in the RS line … don't
  ever buy") and §4.8 says the book narrows by elimination and never adds points. Gate plus equal points is that
  reading as a whole. The gate alone was screened (3 funded rows in 26 years) and is not re-proposed.
- **Book licence.** §4.4 (territory and direction are separate reads), §4.8. Spine item 7 is untouched: RS still
  selects. The book gives no lookback for "trending", so RL is a numeric-threshold dial.
- **Known confound for RL.** The same lookback defines the crossover (30 points). A longer window makes more names
  "crossover", which may strengthen the governor. P1 reports the crossover share; the read separates the two by the
  log's parts.
- **Rule.** Do-no-harm.
- **Liveness.** ≥ 30 placed long entries differ from S3 on ≥ 3/5 seeds; the override present in each arm's
  `params.sexp` and absent from S3's; for RG, a non-zero `Rs_declining` count in `cascade.tsv`; for RL, the audit's
  `rs_trend` mix differs from S3's on the first shared Friday.
- **Not an arm.** A slope over N weeks: new code for the same estimand as RL.
- **Cells.** 5 × 5 = 25 (15 if P1 cancels RL). Cloud cells took 1.6–2.3 h in score-floor-2, so about 9–12 h a session.

### E2. Coarse score key (do-no-harm; specified after E0)

- **Hypothesis.** The tiers carry the governor and single score values do not (screen 1), and outcomes are flat by
  tier. Ordering by tier and letting the seeded draw decide inside a tier should change exposure little and return not
  at all. If so, the score can be shown and reasoned about as a short checklist of tiers, which is §4.8's shape.
- **Arms.** `((screening_config ((score_tier_edges (...)))))`:
  - T4 = `(85 95 105)`, the tiers screen 1 measured;
  - T2 = `(95)`, the coarsest cut that keeps the 16–20-names-at-95-plus throttle.

  If E0 names one part, T4 is replaced by a key cut on that part's values, and the PREREG says so before any cell.
- **Book licence.** §4.8 (elimination, no sum); the letter grades in §4.3 are tiers. A re-order inside the cap only:
  the candidate set, the gates, the cap of 20 and the walk are unchanged.
- **New against the closed tie-break grid:** that grid changed the order inside a tie; this changes which rows tie.
- **Rule.** Do-no-harm, with the tie-structure clause.
- **Liveness.** ≥ 30 placed long entries differ on ≥ 3/5 seeds (P2 predicts the count); the share of Fridays whose cut
  lands inside a tie rises against S3's 84 %.
- **Cells.** S3 + 2 arms.

### E3. Equal-dollar sizing (K=5 rule; runs only if P3 passes)

- **Hypothesis.** At 1 % risk a 15 % stop gets 6.7 % of NAV and a stop under 7 % gets 14 %, so calm names get about
  twice the dollars. If the tail sits in the wide-stop names, equal dollars moves weight toward it. Prior is low:
  screen 3 found that tilting toward volatile names bought a heavier left tail.
- **Arms.** `((portfolio_config ((fixed_position_pct (X)))))`:
  - Q07 = 0.07: ten names at the record's 70 % exposure limit, the book's "10 to 20 stocks";
  - QM = the record's median entry weight from P3, rounded to a whole percent, so deployed dollars match S3.
- **Book licence.** §4.8, Ch. 4 diversification: "use approximately equal dollar amounts". This is the Sizing dial.
  The structural stop is still required and placed as today (spine item 5); only the share count changes.
- **Rule.** K=5. Added measures: risk per position at entry (a 15 % stop at 7 % is 1.05 % of NAV; at 14 % it is 2.1 %),
  exposure by regime, loss share of trips at −15 % or worse.
- **Liveness.** Entry weight within one share of X on entries not bound by the cash or exposure caps, on ≥ 90 % of
  placed longs.
- **Cells.** 2 arms on the Wave B control.

### E4. Narrow stop first in the walk (K=5 rule; runs only if P4 passes)

- **Hypothesis.** Among the buyable names of one Friday, funding the nearest stop first (Ch. 6, "three great buys …
  stock C is your best choice from a reward/risk point of view") beats rank order. Prior against: narrow stops are the
  calmer names, and the 12 % gate lost 0/5.
- **Arm.** W = `((entry_walk_order Narrow_stop_first))`. The top 20 is unchanged; only the funding order moves.
- **Book licence.** §4.8, §5.1.
- **Liveness.** The funded order differs from rank order on ≥ 30 Fridays per seed.
- **Cells.** 1 arm on the Wave B control.

### Combinations

Only RG is a combination in this wave. The one other combination with a coherence argument is the whole §4.8 preset
(RG + tier key + narrow-first walk + equal dollars: eliminate, let the stop choose, size equally). It is not run in
these two days; it is pre-registered only if at least two of its parts come back NO-HARM or better. No other pair is
proposed (`weinstein-faithful-core.md`: no one-at-a-time grafts).

## 4. Build tasks (one PR each, feat-weinstein; no local `dune runtest`)

Every field lands default-off with `[@sexp.default …]`, is reachable through `Overlay_validator` (R2), and its PR
states the zero-match grep of `config-default-blast-radius.md` (no default value changes). B5 and B6 are built only if
P3 / P4 pass, so a flag is not added for a run that will not happen.

| id | change | files | default | tests to pin |
|---|---|---|---|---|
| B1 | Fill `score_components` from `Screener.long_score_components` / `short_score_components` in both audit records; add `score_components`, `rs_trend`, `resistance_quality` to `Candidate_log.signals` via `signals_of_alternative` / `signals_of_analysis` | `B/trade_audit_recorder.ml`, `B/trade_audit.ml{,i}`, `B/candidate_log.ml{,i}`; cascade row source in `T/strategy/lib/cascade_trace.ml` if the parts are not on the row | not a config field; capture stays behind `--emit-candidates` | parts sum to `score`; `test_trade_audit_capture.ml` still byte-identical on `trades.csv` and `equity_curve.csv` with capture on and off; sexp round-trip of the new record |
| B2 | `w_positive_rs_flat : int option` in `scoring_weights`; `None` = `w_positive_rs / 2` (same shape as `w_early_stage2`) | `S/screener_scoring.ml{,i}` | `None` | `None` equals today's points for all five RS states; `Some 20` gives rising = flat; components label unchanged |
| B3 | `rs_trend_lookback : int option` on `Weinstein_strategy_config.config`, threaded in `_rs_config_for`; when set, the strategy reads at least `rs_ma_period + N` bars (today `lookback_bars = 56` is that sum at N = 4, and an under-sized history clamps silently, `rs.mli:78`) | `T/strategy/lib/weinstein_strategy_config.ml{,i}`, `weinstein_strategy_screening.ml` | `None` (= 4) | `None` gives `Rs.default_config`; `Some 13` classifies on the 13-back entry with enough history; a test that fails if the history is clamped |
| B4 | `score_tier_edges : int list` on `Screener.config`; rank key = number of edges ≤ score; `[]` = the score itself | `S/screener.ml{,i}`, `S/screener_ranking.ml{,i}` (`compare_rankable`), callers that pass the comparator | `[]` | `[]` gives the same order as today on a fixed list under every `candidate_ranking`; with edges, two scores in one tier are ordered by the seeded hash; cap count unchanged; edges must be ascending (validation) |
| B5 | `fixed_position_pct : float option` on `Portfolio_risk.config`; `Some p` sizes `floor(NAV × p / entry)`, then the same position, exposure and sizing-cash caps; the stop-side and zero-risk guards stay | `T/portfolio_risk/lib/portfolio_risk.ml{,i}` | `None` | `None` is the risk-based count on existing cases; `Some p` ignores stop distance; caps still bind; invalid stop still sizes zero |
| B6 | `entry_walk_order : Rank \| Narrow_stop_first` on the strategy config; a stable sort by structural stop distance in `Entry_stop_width_order`, called from `Entry_walk._prepare_candidates` after the freeze | `T/strategy/lib/entry_stop_width_order.ml{,i}`, `entry_walk.ml`, `weinstein_strategy_config.ml{,i}` | `Rank` | `Rank` returns the list physically unchanged; ties in distance keep rank order; composes with `Demote_over_max`; a name with no structural stop sorts last |

Existing flags used with no build: `enable_rs_positive_declining`, `tiebreak_seed`, `--emit-candidates`.

## 5. Order of execution (about two days)

| when | what | capacity |
|---|---|---|
| hour 0 | Dispatch B1, B2, B3 (one wave of three). Run P1–P4 offline beside them | 3 agents, no backtest running |
| as B1–B3 merge | Dispatch B4 (and B5 / B6 if P3 / P4 passed); gates in waves of ≤ 3, structural before behavioural | |
| B1 merged | **E0**: one cloud cell with `--emit-candidates`, ~2.5 h | 1 cloud session |
| B2 + B3 merged, E1 PREREG merged | **Wave A = E1**: S3, RC, RG, RL8, RL13 × 5 seeds, 25 cells, 9–12 h | 5 cloud sessions |
| E0 read done, B4 (+B5, B6) merged, PREREGs merged | **Wave B = E2 (+E3, E4)**: S3, T4, T2, then Q07, QM, W if alive; 15–30 cells, 6–14 h | 5 cloud sessions |
| after each wave | Review packs built and looked at; `results-analyst` writes the read; `qc-results` reviews | no container |

Cell budget: 1 + 25 + up to 30 = 56 cells at most, about 110 cloud cell-hours. Cloud is the default path; a local
26-year cell is 4–5 h at ~6.5 GB and would block every QC wave (`container-capacity-scheduling.md`), so none runs
locally. Wave B carries its own S3 cells; they are dropped only if it launches at Wave A's exact commit and image
digest, which the PREREG must state up front.

Each kit follows `sweep-hygiene.md` (pinned commit, detached chain with a file log, outputs outside the tree, metric
reads scoped to one arm).

## 6. What this wave cannot say

- One market history; ≥ 4/5 seeds is a consistency check, not five samples.
- E1 and E2 test "no harm", which permits a simpler representation. Neither tests that the simpler form selects
  better; the note's position is that nothing at entry does.
- E0 is one seed: a description used to specify E2, with no verdict.
