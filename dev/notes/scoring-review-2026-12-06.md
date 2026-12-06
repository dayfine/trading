# The candidate score: review, and the selection questions (2026-12-06)

**Status: draft.** Three read-only screens are running (§2); their results will be filled in. Nothing here is a
verdict, and nothing proposes a build before a screen.

Sources: an independent read-only review of the score (2026-12-05, main `f46352e4c`), checked against the code;
`dev/notes/tail-admission-review-2026-11-30.md` ("laws" are its §4); the score-floor-2 results (#3776); the gate
funnel (#3631, `dev/experiments/gate-funnel-2026-11-15/`); the feature screen (07-08) and the tie-break noise floor
(06-30); the ledger. All figures are broad-universe; sp500-era notes are not used.

Paths: `S/` = `trading/analysis/weinstein/screener/lib/`, `A/` = `trading/analysis/weinstein/`,
`T/` = `trading/trading/weinstein/`.

## 1. What the review found

### 1.1 What the score is

`score_long` (`S/screener_scoring.ml:262-264`, signals at `:251-255`) is a plain sum of five categorical parts. The
record config arms `w_overhead_supply = Some 30` (`T/strategy/lib/weinstein_strategy_config_defaults.ml:28-38`).

| part | points for an admitted long | code |
|---|---|---|
| stage | 30 prior Stage 1; 15 early Stage 2 (≤ 4 weeks); 0 for a re-admission; −15 if late | `:96-112` |
| volume | 20 at ≥ 2.0×, 10 at ≥ 1.5×; never 0, because the gate requires one (`A/stock_analysis/lib/stock_analysis.ml:432-437`) | `:115-121` |
| RS | 30 crossover, 20 rising, 10 flat, 0 below the zero line | `:138-146` |
| overhead supply | round(30 × (1 − supply)); 30 on virgin ground | `:175-187` |
| sector | +10 strong, 0 neutral; the −10 is unreachable (weak sectors are gated at `S/screener_candidate_eval.ml:104`) | `:208-212` |

- A virgin, non-late long has 48 recipes on 15 values from 40 to 120. Off-lattice values come only from partial supply.
- Scores 85, 90 and 95 hold 42 % of placed longs, and 88 % of round trips score ≥ 85, the A+ line set when
  the ceiling was 105 (`:60`).
- The book has no additive score. It narrows a list by elimination (reference §4.8, added with this note).

### 1.2 Where it does work, and where it is inert

- **Work:** it is the primary sort key for the top-20 cut (`S/screener_ranking.ml:186-208`, cap at `S/screener.ml:78`)
  and for the funding walk. Ties go to the seeded hash (`:154-158`).
- **Inert:** the grade label (only `passes_score_floor` reads it for a decision, `S/screener_admission.ml:7-12`; every
  other reader is display or trace); the order inside the top 20; and, in effect, `min_grade = C`. The grade gate does
  remove 6.5 % of the rows that reach it (heavy-supply and late names), but the cap sorts on the same number and binds
  in 99 % of weeks, so those rows would be cut anyway.
- **No skill on magnitude.** Return R² is 0.0034 on 118,729 tickets, and the score's coefficient is negative once its
  ingredients are controlled (07-08). A+ against A is +0.73 / −0.14 pp by half, with monsters at 1.07× (#3631). Payoff is
  not monotone: the tier below 85 has the only positive median and 12 of 41 doublers (score-floor-2 §4.2).
- **It acts as an exposure governor.** The largest terms reward a fresh high on virgin ground, and such a name rarely
  has a support floor within 15 %. On empty-book Fridays the top 20 is 96 % A+ and 2 % buyable, against 13 % buyable past
  rank 200 (#3631, "Why"). Re-weighting the score would move the bear brake (law 5) before it moved selection.

### 1.3 Weaknesses

- **Constant offsets.** Volume is ≥ 10 for every admitted name, supply is 30 for 94 % of the 85 tier, and the
  weak-sector penalty is dead.
- **Collinear parts.** Stage 1→2 points, RS crossover and early Stage 2 all mean "just emerged". The largest recipe of
  the 95 tier (42 %) holds none of its 8 doublers.
- **The best cohort ranks last.** Re-admissions get 0 stage points. The sub-85 ones average +1.17 % a trip and hold all
  12 sub-85 doublers.
- **Book mismatches.** The volume gate is 1.5× (`A/volume/lib/volume.ml:19-20`) against §4.2's 2×. Triple confirmation
  (§4.5) is a sizing rule, its third leg is not computed, and `big_winner_multiplier`
  (`T/portfolio_risk/lib/portfolio_risk.ml:243`) has no caller that sets `~big_winner`.

### 1.4 Corrections to the review

1. **RS direction is a four-week comparison, not a one-week tick.** `trend_lookback = 4` (`A/rs/lib/rs.ml:18`); the
   label compares the current normalised RS with the value four weeks back (`:74-87`). It is still two endpoints with no
   smoothing. With the flag off, "flat" covers any decline that stays above the zero line, and `flat_threshold` is
   inert (`:83-85`). A crossover label can persist for up to four weeks.
2. **"RS 0 otherwise" is a real cohort.** Only `Negative_declining` is blocked (`stock_analysis.ml:442-445`;
   `min_rs_normalized` defaults to 0.0). Names below the zero line and improving are admitted with 0 RS points, which
   §4.4 permits.
3. **`min_grade` is not literally inert** (§1.2), and `score_long` is at `:262-264`, not `:239`.
4. **The governor reading is not new.** Gate-funnel's "Why" section showed that the score and the stop gate point
   opposite ways. Screen 1 adds the split by macro state.
5. **A side finding.** The tail-admission review's funnel table gives the breakout volume gate as "≥ 2×". The code
   admits ≥ 1.5×.

### 1.5 The review's ranked directions and don'ts

In order of value over cost: (1) stop presenting the score as a quality grade, display only; (2) fund rate by score
tier × macro state (screen 1); (3) RS direction, namely the label flip rate and `enable_positive_declining` (#2556),
which has no K=5 read (screen 2); (4) triple confirmation as a sizing flag (screen 3, low prior); (5) stage-point
parity for re-admissions (low; part of screen 2).

**Don't:** add floors or a `max_score` cap; add tie-breaks or continuous weights; fit weights to returns; raise the
volume gate to 2× on book grounds alone; widen or move the cap; weight by price. All are closed, or are re-orders that
reach the book through about 5 % of swaps (law 4).

## 2. Screens in flight

All three read the gate-funnel emit-candidates cell (ledger `seeded-k0-emit-candidates@47b7c476a`). A screen has no
capital path and cannot give a verdict on an admission lever (law 7).

### 2.1 Fund rate by score tier × macro state

*Pending.* Tests the governor hypothesis: the share of rows that pass the stop gate, and the share that fund, by
score tier within each macro state. To record: the table, whether fund rate falls with score inside each state, and
the row counts.

### 2.2 RS-label flip rate, and re-admission rank

*Pending.* Weekly flip rate of the rising / flat label per name, and how often a fundable re-admission ranked below
20. To record: the flip rate against a persistence baseline, and the count of affected Fridays.

### 2.3 Triple confirmation as a sizing flag

*Pending.* Flags eligible tickets and S3's 41 doublers. Pre-stated bar: a doubler lift of at least 2×, stable across
eras. To record: the lift, the era split, and the flagged share.

## 3. The harder questions

The screens below reuse gate-funnel Rule 2's bar, set before these questions were asked: a split matters only if one
side is better by at least 2 pp of mean ride in both halves and by at least 1.3× on monster rate, with 100 or more rows
a half. A split that clears it earns a pre-registration with the capital path counted, never a build.

### 3a. What should the quality gate be, if not a score floor?

**Position: there should be no scalar quality gate.** Eligibility is the book's elimination list, which the code
already runs as binary gates (macro, sector, stage setup, volume, RS), followed by the stop precondition of §5.1. The
stop check is the binding gate (91.5 % of admitted rows) and it is the book's own "additional filter" (Ch. 6,
reference §4.8). `min_grade` can stay at C as inert plumbing; removing it is a code decision for a later PR.

Why:

- Every floor tested removed recipes, not quality (85, 90, 91, 95 and 96 HARM; 86 inconclusive at 5/5 negative).
- A gate that thins the list loses through idle cash and fewer tail draws, not through worse picks. The floors held
  28–34 % invested on Neutral reads against the record's 42 %.
- The cascade already "buys mean, not tail": funded names ride +4.9 % against +1.6 % for every row, at a lower monster
  rate (6.5 % against 7.5 %, #3631). More strictness of the same kind buys more of the same.

Alternatives considered:

| alternative | read | status |
|---|---|---|
| score or grade floor | six points on the ledger | closed, do-not-revive |
| stop within X % | X = 12 % −0.27 (0/5), X = 18 % −0.58 (0/5). It selects stop geometry, not winners (law 8) | exists; closed both ways |
| base size or length | "the bigger the base, the bigger the move" (Ch. 4). Not computed, never screened. `Stage_setup` already removes half of all rows, at 1.31× the funded monster rate | not a gate; one screen column |
| volume at the book's 2× | numeric-threshold dial, §4.2. Two of the 85 tier's three recipes are 1.5–2× names with positive mean, and the 2× recipe is negative | recipe filter unless the screen says otherwise |
| RS declining above the zero line | §4.4 ("don't ever buy that stock"); flag #2556 is default-off and unread | a correctness question, not a quality dial |
| nothing beyond the checklist | | the position |

**Cheapest falsifying screen (A).** On the 1,163 fundable top-20 rows of the gate-funnel cell (683 funded, 480
skipped for cash), split by each checklist margin: adequate against strong volume; RS below against above the zero
line; four-week RS declining against not; breakout, early Stage 2 and re-admission; and base length if the stage
history gives it. Report mean capped ride, median and monster rate by half. Repeat on the 19,886 shadow-buyable rows
below the cut for power, read separately. The position is falsified by any margin that clears the bar. Expectation:
none does, and the 2× volume gate reads as a recipe filter.

### 3b. Should the score be represented differently?

**Position: keep the integer, byte for byte, as the cap-order key, and stop calling it quality.** A candidate's
primary representation should be the checklist: which book conditions it meets, which the `rationale` strings and
`long_score_components` already carry. Sizing flags such as triple confirmation are a third, separate thing. The sum
should not be replaced by a continuous key.

Why:

1. **The order is the brake.** Law 5 rests on fresh, virgin names sorting first and failing the stop gate. Any change
   to the pre-cap order is a mechanism change, however it is labelled.
2. **The seeded noise measurement depends on ties.** `Seeded` permutes only equal scores (`screener_ranking.ml:188-193`).
   The record band (SD 0.20), the 0.45 single-cell floor and the K=5 bar (median +0.20, 4/5) were all measured on this
   lattice, where 95 alone is 27 % of placed longs and the cut lands in a tie on 84 % of dates. A continuous key, such
   as RS as the single scalar, leaves the seed nothing to permute. K=5 would then collapse to one frozen path, as
   `Alphabetical` did (path SD 0.017 against 0.21, #3419), while the real sensitivity to list composition stayed. Any
   representation that changes the tie structure needs the record band re-measured before the next paired read.
3. **The book.** It eliminates and never sums (reference §4.8). Spine item 7 is met when RS, not absolute
   performance, is the selection input. The book's wording is "narrow the list further by checking relative
   strength", which describes a filter. It does not require RS to be a sort key.

Alternatives considered:

- **Checklist only, with a pure seeded draw of 20.** This drops the sum. A random 20 would be roughly 10–17 % buyable
  against today's 2–7.5 %, which is gate-before-cap by another route (HARM −0.76, do-not-revive). Nothing new.
- **Lexicographic ordinal tiers.** A re-order with no evidence for any particular order (law 4).
- **RS as the scalar.** Rejected as a tie-break in three cells (06-29). RS-rising names win more often and win
  smaller (07-08). It would also remove ties (point 2).
- **Dropping the letter grade from the picks and reports.** Yes. This is the review's direction 1 and changes no
  decision.

**Cheapest falsifying screen (B).** Screen 1 is most of it: if fund rate is flat across score tiers inside each macro
state, the governor reading is wrong, the order is noise, and the sum could go. If screen 1 confirms the governor,
add one offline re-rank on the same cell, as price-band-binding (#3602) did: replace the sum with three tiers (fresh
and virgin; other fresh; the rest), keep the hash, and count the top-20 overlap, the funded tickets re-drawn, and the
buyable share of the top 20 by macro state. If the buyable share holds within about 1 pp, the fine structure of the
sum is decoration. If it moves, the fine structure is part of the brake. Neither outcome is a build.

### 3c. How should we pick the stronger candidates each week?

**Position: we cannot pick them at entry, so the weekly choice should be treated as sampling.** Keep the pipeline in
its present order: score order to the cap (the brake), then the stop gate, then the seeded draw, then cash. The lever
that remains is size.

Why:

- **Where a choice among buyable names is actually made, it is already a coin flip.** Of 21,980 top-20 rows in 26
  years, 683 funded and 480 were skipped for cash. The skipped names rode +4.8 % with 6.3 % monsters, against +4.9 %
  and 6.5 % for the funded (#3631). No informative order has left the arbitrary-sort band.
- **The book picks strength after entry.** The stop and laggard rotation (§5.6: "move the proceeds into a new Stage 2
  stock with greater promise") are its selection step, and both are live.
- **Sizing currently leans away from the tail.** At 1 % risk a trade, a position is 1 % ÷ stop distance of NAV, capped
  at 14 %. A 15 % stop gets 6.7 %; a stop under 7 % gets 14 %. Wider-stop names double more often (law 8), so the
  volatile names get about half the dollars. The book sizes in "approximately equal dollar amounts" (Ch. 4,
  reference §4.8). This comparison is not on the ledger. The per-position-cap runs moved the cap for every position
  and did not isolate the tilt.

Alternatives considered:

| alternative | what is new against the record | call |
|---|---|---|
| rank by fundability before the cap | nothing; it is gate-before-cap | closed |
| widen to all buyable, then order | nothing; the same | closed |
| RS-only order (spine 7) | nothing since the 06-29 reject and the 07-08 screen. As a primary key it would also re-form the brake | no |
| stop-distance order in the walk, after the cap | New: the book's own rule for "three great buys" (Ch. 6). The candidate set and the brake are unchanged. The prior is against it: narrow stops are the less volatile names (law 8; the 12 % gate lost 0/5), and they take more cash each | screen C1/C2 only |
| size, not selection: triple confirmation | screen 3; Sizing dial, §4.5; the multiplier exists and is unused | pending |
| size, not selection: equal dollars | New: Sizing dial, Ch. 4. Removes the narrow-stop tilt | screen C3 |
| randomisation as the baseline | Already the mechanism on 84 % of dates. Adopt it as the stated null for any future order | adopt as framing |

**Cheapest falsifying screens (C)**, on the same cell plus the S3 K=5 trade lists:

- **C1.** Fundable top-20 rows by stop-distance tercile: mean ride and monster rate by half. Narrow-first earns a
  pre-registration only if the narrow tercile is at least level on both. Expectation: the wide tercile carries the
  monsters.
- **C2.** Binding arithmetic (law 4): the Fridays with two or more fundable names and a cash skip, the tickets a
  re-order could re-draw (480 at most), times the doubler-rate gap from C1, against the +0.20 bar. If it lands under
  the bar, do not run it.
- **C3.** Entry size (% NAV) of doublers against all trades in S3, and Σw re-weighted to equal dollars at the same
  total deployed. If the doublers' median entry size is at or above the all-trade median, there is no tilt, and equal
  dollars closes. A pass is over-predicted by construction (law 7) and means pre-register only, stating who is
  displaced and the exposure by macro state.

The position as a whole is falsified by any entry-time feature that clears the Rule 2 bar on fundable rows.

## 4. What is and is not proposed

No mechanism is proposed for a build. The two items marked "new" (equal-dollar sizing, stop-distance walk order) are
screens, and each names its book passage in reference §4.8. Cap width, price weighting, gate-before-cap, score floors
and tie-break orders are not re-proposed.
