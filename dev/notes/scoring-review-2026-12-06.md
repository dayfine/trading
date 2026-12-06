# The candidate score: review, and the selection questions (2026-12-06)

**Status: draft.** The three read-only screens are in (§2) and the positions in §3 are revised for them. Nothing here is a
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
  other reader is display, trace or a diagnostic tool); the order inside the top 20; and `min_grade = C`, which
  removes 6.5 % of the rows reaching it, all below 40, and never changes the list (§2.1).
- **No skill on magnitude.** Return R² is 0.0034 on 118,729 tickets, and the score's coefficient is negative once its
  ingredients are controlled (07-08). A+ against A is +0.73 / −0.14 pp by half, with monsters at 1.07× (#3631). The
  tier below 85 has the only positive median (score-floor-2 §4.2). Monster rate is flat by tier (§2.1).
- **It acts as an exposure governor.** The largest terms reward a fresh high on virgin ground, and such a name rarely
  has a support floor within 15 %. Buyable share falls from 14.9 % below 85 to 4.6 % at 105 and above (§2.1).
  Re-weighting the score would move exposure before it moved selection.

### 1.3 Weaknesses

- **Constant offsets.** Volume is ≥ 10 for every admitted name, supply is 30 for 94 % of the 85 tier, and the
  weak-sector penalty is dead.
- **Collinear parts.** Stage 1→2 points, RS crossover and early Stage 2 all mean "just emerged".
- **A noisy step.** The rising / flat label flips about 23 % a week and decides 21 % of funded rows (§2.2).
- **Re-admissions rank last** (0 stage points). The review called them the best cohort. Screen 2 does not support
  that: their 12 sub-85 doublers are 4 events, and the ones the cap cuts ride worse than the names they would displace.
- **Book mismatches.** The volume gate is 1.5× (`A/volume/lib/volume.ml:19-20`) against §4.2's 2×. Triple confirmation
  (§4.5) is a sizing rule, its third leg is not computed, and `big_winner_multiplier`
  (`T/portfolio_risk/lib/portfolio_risk.ml:243`) has no production caller.

### 1.4 Corrections to the review

1. **RS direction is a four-week comparison, not a one-week tick.** `trend_lookback = 4` (`A/rs/lib/rs.ml:18`); the
   label compares the current normalised RS with the value four weeks back (`:74-87`), two endpoints with no
   smoothing. With the flag off, "flat" covers any decline above the zero line, and `flat_threshold` is inert
   (`:83-85`).
2. **"RS 0 otherwise" is a real cohort.** Only `Negative_declining` is blocked (`stock_analysis.ml:442-445`). Names
   below the zero line and improving are admitted with 0 RS points, which §4.4 permits.
3. **"About 2 % buyable against 13 %"** is the empty-book-Friday figure. Over the whole cell it is 6.3 % against
   16.1 % (§2.1).
4. **`score_long` is at `:262-264`**, not `:239`.
5. **A side finding.** The tail-admission review's funnel table gives the breakout volume gate as "≥ 2×". The code
   admits ≥ 1.5×.

### 1.5 The review's directions, after the screens

Direction 1 (stop presenting the score as a quality grade; display only) stands. Direction 2 is done and supports the
governor (§2.1). Directions 3 to 5 (RS direction, triple-confirmation sizing, re-admission parity) are not worth it as
levers (§2.2, §2.3).

**Don't:** add floors or a `max_score` cap; add tie-breaks or continuous weights; fit weights to returns; raise the
volume gate to 2× on book grounds alone; widen or move the cap; weight by price. All are closed, or are re-orders that
reach the book through about 5 % of swaps (law 4).

## 2. The three screens (done 2026-12-06)

All three read the gate-funnel 26-year cell (record config, seed 0, top-3000 PIT; ledger
`seeded-k0-emit-candidates@47b7c476a`) through its private pool file: 498,225 rows, one per name per open Friday.
Only aggregates are given here. The pool has no Bearish rows, because macro-blocked Fridays never enter it.

### 2.1 Fund rate by score tier: the governor is real, and outcomes are flat

**SUPPORTED as a mechanism; UNDERPOWERED on the bear-brake part.**

| top-20 rows by score | n | buyable (has a structural stop) | funded | monster rate |
|---|---:|---:|---:|---:|
| below 85 | 956 | 14.9 % | 7.3 % | 6.4 % |
| 85–94 | 3,551 | 8.9 % | 3.9 % | 6.3 % |
| 95–104 | 8,997 | 6.0 % | 2.8 % | 6.7 % |
| 105 and above | 8,476 | 4.6 % | 2.6 % | 6.1 % |

- **By rank:** 6.3 % buyable at ranks 1–20 (mean score 99), 9.2 % at 21–50, 12.6 % at 51–200 and 16.1 % past 200
  (mean score 58). The review's "about 2 % against 13 %" is the empty-book-Friday figure (#3631), not the whole cell.
- **It holds inside a Friday.** Names at 95 or above are less buyable than names below 85 on 965 of 1,041 Fridays,
  by 9.6 pp on average (11.0 pp in 2000–12, 8.5 pp in 2013–26). The fall is monotone under four other tier cuts,
  but not across single score values: the tiers carry it, not the fine sum.
- **It throttles the list.** On the 713 Fridays where 16–20 of the top 20 score 95 or more, 1.01 names are buyable
  and 0.50 fund; 47 % of those Fridays have none buyable. With 0–5 such names it is 2.00 and 1.10, with 17 % at zero.
- **It is no stronger on Neutral reads** (−9.9 pp against −9.5 pp on Bullish). Without Bearish rows, the screen
  cannot say the score is a brake for bear tapes in particular. That claim still rests on the K=5 runs behind law 5.
- **Outcomes do not follow the tier** (monster column; funded rows read 5.8 / 4.8 / 7.3 / 6.8 %).
- **Not answered:** which part of the score drives the effect, because the supply part is not logged (§4).
- **`min_grade`:** every row it removes scores below 40, and the smallest Friday pool is 25 names against a cap of
  20, so in this cell it never changes the list.

### 2.2 RS label and re-admissions: not worth it as levers

- **The rising / flat label is noisy.** It flips at 22–25 % a week in both halves, and 99.7 % of "flat" rows are
  declines (67 % by more than 2 %). The top 20 is 79 % crossover, 19 % rising and 1 % flat. The 10-point step is
  pivotal for 144 of the 683 funded rows (21 %).
- **The label does not sort outcomes.** Buyable "rising" names ride 3.25 % against 3.0–3.2 % for "flat". Their
  monster rate is about 1.5× in both halves (6.4 % against 3.2–4.5 %), which misses the 2 pp half of the Rule 2 bar.
- **`enable_positive_declining` (#2556)** would touch 92 top-20 rows and 3 funded rows in 26 years, and the rows it
  rejects are no worse on monster rate. It is at most a correctness ticket.
- **Stage-point parity for re-admissions** would bring in 4,861 rows on 582 Fridays. They ride 3.52 % with 5.49 %
  monsters, against 3.76 % and 6.72 % for the funded fresh names they displace. The 12 sub-85 doublers in the
  record trips are 4 distinct events (three in 2010, one in 2023). The tail question is underpowered.

### 2.3 Triple confirmation as a sizing flag: not worth it

- **Pooled lift passes; nothing else does.** On 66,054 scorable tickets the flag marks 2.2 % and lifts the doubler
  rate 2.10× (44 doublers). By era it is 1.89×, 1.48× (2009–16) and 2.87×, and under 2× in 2009–16 in four of six
  sensitivity variants. On the record's own 2,848 trips it is 0.93× (150 flagged, 2 doublers, one name).
- **Wider, not better.** Flagged tickets ride +3.1 % against +2.8 % capped and +4.8 % against +7.6 % uncapped, and
  22.1 % of them lose 15 % or more, against 9.5 %. The advance leg alone is the strongest and looks like a volatility
  proxy. The volume leg alone is anti-predictive on the record trips (0.34×).
- **No room.** 80 of the 150 flagged trips are already at the 14 % position cap; at 2× only 10 fit both caps.

## 3. The harder questions

The bar for any split is gate-funnel Rule 2's, set before these questions were asked: better by at least 2 pp of mean
ride in both halves and by at least 1.3× on monster rate, with 100 or more rows a half. Clearing it earns a
pre-registration with the capital path counted, never a build.

### 3a. What should the quality gate be, if not a score floor?

**Position (unchanged, firmer): no scalar quality gate.** Eligibility is the book's elimination list, which the code
already runs as binary gates (macro, sector, stage setup, volume, RS), followed by the stop precondition of §5.1. The
stop check is the binding gate (91.5 % of admitted rows) and is the book's own "additional filter" (Ch. 6, reference
§4.8). `min_grade` is inert plumbing; removing it is a later code decision.

Why:

- Every floor tested removed recipes, not quality (85, 90, 91, 95 and 96 HARM; 86 inconclusive at 5/5 negative).
- A thinner list loses through idle cash and fewer tail draws. The floors held 28–34 % invested on Neutral reads
  against the record's 42 %.
- Monster rate is flat across score tiers, among buyable and funded rows alike (§2.1), so a score gate has nothing
  to select on.

| alternative | read | status |
|---|---|---|
| score or grade floor | six points on the ledger | closed, do-not-revive |
| stop within X % | 12 % −0.27 (0/5), 18 % −0.58 (0/5); selects stop geometry, not winners (law 8) | exists; closed both ways |
| RS declining above the zero line (§4.4, #2556) | 3 funded rows in 26 years; rejected rows no worse (§2.2) | correctness ticket at most |
| RS rising over flat | ride level, monsters 1.5×; misses the bar (§2.2) | no |
| volume at the book's 2× (§4.2) | the volume leg alone is 0.34× on the record trips (§2.3); two of the 85 tier's three recipes are 1.5–2× names with positive mean | recipe filter; no |
| base size ("the bigger the base, the bigger the move", Ch. 4) | not computed. Its nearest proxy, the pre-breakout advance, lifts doublers but widens both tails (§2.3) | not a gate |
| nothing beyond the checklist | | the position |

**Cheapest falsifying screen (A), now smaller.** The RS and volume margins are read. What is left is base length in
weeks on the buyable rows of the same cell, against the bar. I expect a volatility proxy again, and would not run it
ahead of §4's logging item.

### 3b. Should the score be represented differently?

**Position (unchanged; one reason corrected): keep the integer, byte for byte, as the cap-order key, and stop calling
it quality.** Show a candidate as a checklist of the book conditions it meets, which `rationale` and
`long_score_components` already carry. Drop the letter grade from picks and reports.

Why:

1. **The order governs exposure.** Screen 1 confirms it: a high-score top 20 has half the buyable names of a
   low-score one. So the order is not noise, and any pre-cap re-order is a mechanism change. My first draft called
   this "the brake". The screen shows a general throttle, equal on Bullish and Neutral reads; the bear-specific claim
   rests on the K=5 runs (gate-before-cap, stale-E cap), not on the score screen.
2. **The seeded noise measurement depends on ties.** `Seeded` permutes only equal scores (`screener_ranking.ml:188-193`).
   The record band (SD 0.20), the 0.45 single-cell floor and the K=5 bar were measured on this lattice, where 95 alone
   is 27 % of placed longs and the cut lands in a tie on 84 % of dates. A continuous key, such as RS as the single
   scalar, leaves the seed nothing to permute: K=5 would collapse to one frozen path, as `Alphabetical` did (path SD
   0.017 against 0.21, #3419). Any change to the tie structure needs the record band re-measured first.
3. **One noise source the seed does not sample.** The RS step decides 21 % of funded rows on a label that flips 23 % a
   week (§2.2). It behaves as a second, unseeded draw. That is an argument for honesty about the label, not for
   smoothing it: outcomes are level across it.
4. **The book** eliminates and never sums (reference §4.8). Its wording on RS is "narrow the list further", a
   filter. Spine item 7 is met by RS being the selection input.

Alternatives considered:

- **Checklist only, with a seeded draw of 20.** A random 20 would be roughly twice as buyable as today's 6.3 %,
  which is gate-before-cap by another route (HARM −0.76). Nothing new.
- **Ordinal tiers in place of the sum.** Screen 1 says the tiers carry the governor and single values do not, so a
  coarse key is plausible. It is still a re-order, and it cannot be designed until we know which part drives the
  effect (§4).
- **RS as the scalar.** Rejected as a tie-break in three cells (06-29); removes ties.

**Cheapest falsifying screen (B).** Its first half is done: fund rate is not flat by tier, so the sum cannot simply
go. The second half is §4's logging item, then one offline three-tier re-rank counting top-20 overlap, funded tickets
re-drawn and buyable share. Neither is a build.

### 3c. How should we pick the stronger candidates each week?

**Position (narrowed): we cannot pick them at entry; treat the weekly choice as sampling, and do not look to a
size-up flag either.** Keep the pipeline order: score order to the cap, the stop gate, the seeded draw, cash.

Why:

- **Among buyable names the choice is already a coin flip.** Of 21,980 top-20 rows, 683 funded and 480 were skipped
  for cash; the skipped rode +4.8 % with 6.3 % monsters against +4.9 % and 6.5 % (#3631). Monster rate is flat by tier,
  by RS label within the bar, and by re-admission status (§2).
- **The book picks strength after entry**, through the stop and laggard rotation (§5.6), and both are live.
- **Sizing up on entry traits failed its screen.** Triple confirmation, the book's own size-up rule, lifts doublers
  only by widening both tails, and has no room under the caps (§2.3). The first draft named size as the remaining
  lever. What remains of that is one narrow question, below.

| alternative | what is new against the record | call |
|---|---|---|
| rank by fundability before the cap; widen to all buyable | nothing; gate-before-cap | closed |
| RS-only order (spine 7) | nothing since the 06-29 reject; screen 2 adds label noise | no |
| stop-distance order in the walk, after the cap | the book's "three great buys" rule (Ch. 6); candidate set unchanged. Prior against: narrow stops are the calmer names (law 8; the 12 % gate lost 0/5) | screen C1/C2 only |
| triple confirmation size-up (§4.5) | screened | no (§2.3) |
| equal dollars (Sizing dial, Ch. 4) | Not on the ledger. At 1 % risk a 15 % stop gets 6.7 % of NAV and a stop under 7 % gets 14 %, so calmer names get about twice the dollars. Screen 3 lowers the prior: tilting toward volatile names bought a heavier left tail | screen C3, low prior |
| randomisation as the baseline | already the mechanism on 84 % of dates | adopt as the stated null |

**Cheapest falsifying screens (C)**, on the same cell and the record trips:

- **C1.** Buyable top-20 rows by stop-distance tercile, against the bar. Expectation: the wide tercile carries the
  monsters and the losses.
- **C2.** Binding arithmetic (law 4): Fridays with two or more buyable names and a cash skip, times C1's doubler gap,
  against the +0.20 bar. If under, do not run it.
- **C3.** Entry size of doublers against all record trips, and Σw re-weighted to equal dollars at the same total
  deployed. If doublers are not entered smaller, equal dollars closes. A pass means pre-register only (law 7).

The position is falsified by any entry-time feature that clears the bar on buyable rows.

## 4. Forward item, and what is not proposed

**Proposal (not built): log the score's parts, then rerun one cell.** Screen 1 cannot say whether supply, stage
freshness or RS drives the governor, because `Candidate_log.signals` does not carry the supply part or the overhead
quality. Adding them is a logging-only change. One emit-candidates rerun of the same cell, with a `trades.csv` md5
tripwire against the existing run to prove nothing but the log changed, then gives fund rate by part. It decides
whether 3b's tier re-rank can be specified at all.

Nothing else is proposed for a build. Stop-distance walk order and equal-dollar sizing are screens with low priors,
each citing reference §4.8. Cap width, price weighting, gate-before-cap, score floors, tie-break orders, RS-label
smoothing, re-admission parity and triple-confirmation sizing are not proposed.
