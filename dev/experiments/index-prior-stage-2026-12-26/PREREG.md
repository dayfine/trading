# Index previous stage: none (REF) vs read from the index's own bars (IP) (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

Issue #3883, comment of 2026-12-26, defect 1. The market check classifies the S&P 500 by its 30-week average, and a
flat average is Stage 1 (a base) after a decline but Stage 3 (a top) after an advance. The strategy looks the previous
stage up in a table that never holds the index, so today **every flat stretch reads Stage 1**. Stage 1 votes neutral
and Stage 3 votes bearish, on the heaviest of the five macro votes (weight 3).

PR #3894 adds the default-off field `index_prior_stage_from_bars`. When it is true, `Index_prior_stage.from_bars` finds
the latest earlier week whose stage does not depend on the week before it, within 260 weeks, and classifies forward.

**This corrects an input; it is not a dial.** The book reference defines the stage by price against the 30-week
average, the slope of the average, "and the prior stage context" (`docs/design/weinstein-book-reference.md` §1), and
calls the index's stage the most important single indicator (§2.1). A classifier that never sees the prior stage cannot
make that distinction. No spine item changes (`.claude/rules/weinstein-faithful-core.md`). What the run does not test:
the reference also says a Stage 3 index is **caution**, and that the stop to new buying belongs to Stage 4 (§2.1,
"Resolved 2026-09-16"). Our composite already votes Stage 3 bearish; IP makes that existing vote reachable.

So the rule below is the do-no-harm rule. **No outcome flips the default; that decision is the user's.**

**Plumbing, read in the code at 0a51c2563 (#3894's branch).**
- The spec's `config_overrides` are deep-merged by `Overlay_validator.apply_overrides`; an unknown key raises.
- `Weinstein_strategy_macro` reads the flag. The weekly picks and `macro_dump` go through the same path
  (`Snapshot_macro` -> `run_macro_only`).
- **In this config only a Bearish trend acts on trading.** `Screener_macro_gate` blocks longs on Bearish; Neutral and
  Bullish admit them alike, because `neutral_blocks_longs`, `deteriorating_blocks_longs` and
  `index_stage_veto_blocks_longs` are off. Shorts, the bearish exposure trim, the ticket re-screen and the ticket
  macro suspension are off too. Tickets already resting are not cancelled by a Bearish week.

The last point decides what this run can show. **The arm moves the trend on 123 Fridays, but only 11 of them move the
long gate.** A Bullish week that becomes Neutral changes the label and nothing that is bought.

## Known before the run

None of this enters the decision rule.

**1. The macro timeline** (`expected_macrodiff.tsv`, written by `make_expected.sh` from `macro_dump` on `ips-REF-k0`
and `ips-IP-k0`; the macro reads no seed). 123 of 1,335 Fridays differ in trend, none in `breadth_state` alone:

| REF -> IP | Fridays | effect on long buying |
|---|---:|---|
| Bullish -> Neutral | 103 | none |
| Neutral -> Bullish | 9 | none |
| Neutral -> Bearish | 10 | closes it |
| Bearish -> Neutral | 1 | opens it |

The total agrees with #3894. The split does not: its description says 105 Bullish to Neutral, and this count is 103.
The no-flag dump equals the ad-splice kit's real REF-k0 `macro_trend.sexp` on all 1,335 Fridays.

**The ten closed Fridays:** 2000-03-17; 2007-09-14, 09-28, 11-09 and 11-16; 2015-08-07 and 08-14; 2023-10-06, 10-13
and 11-10. **The one opened:** 2011-11-25.

**2. The bears, from the same dump.**

| episode | first Bearish Friday, REF / IP | first non-Bearish after it | first Bullish after it |
|---|---|---|---|
| 2000-02 | 2000-05-05 / same (after a single Bearish week in IP on 2000-03-17) | 2003-01-03 / same | 2003-04-25 / same |
| 2007-09 | 2007-11-23 / 2007-11-09 (and single weeks 09-14, 09-28) | 2009-04-17 / same | 2009-05-08 / same |
| 2022 | 2022-02-18 / same | 2022-11-25 / same | same |
| 2015 | 2015-08-21 / 2015-08-07 | same | same |
| 2023 | 2023-10-20 / 2023-10-06 | IP Bearish once more on 11-10 | 2023-11-03 / 2023-12-01 |

**The re-entry week after each of the three bears does not move.** IP can act only at the tops.

**3. How many REF tickets sit on the closed Fridays.** From the private `cascade.tsv` of the five ad-splice REF cells
(the same config), REF placed 6, 8, 12, 7 and 9 longs there (k0-k4), 42 in all: 11 on 2000-03-17, **0 on the four 2007
Fridays**, 6 in 2015 and 25 in 2023. **How those tickets ended was not looked at.** The files were opened for
counts, headers and join keys only, and the extract was tested on other dates.

**4. The D1/D2 screen** (`../flat-ma-band-screen-2026-12-25/`, not pre-registered) replayed the vote in awk: 121 of
1,323 Fridays, 103 Bullish to Neutral, 8 closing and 1 opening. It also gives REF's fills by regime (five seeds):
2,396 in 943 Bullish weeks, 469 in 182 Neutral, 105 in 210 Bearish. The Bearish ones are tickets placed earlier.

**5. #3894's own checks:** the anchor is at most 17 weeks back, and the stage equals a store built week by week on all
3,194 weeks tested.

**6. Earlier tests of related levers.**

| record | verdict | what it says here |
|---|---|---|
| `_ledger/2026-09-21-index-stage-veto.sexp` | Reject as default, keep as axis | A Stage 4 index veto was inert in 2001-02 and 2008, where the composite was already Bearish. It helped in 2022 and cost in the 2020 rebound. |
| `_ledger/2026-09-13-deteriorating-breadth-long-gate.sexp` | Reject as default, keep as axis | Closing the gate more often lost return on 3/3 salts and re-drew 290-330 later fills. |
| `../macro-suspend-investor-2026-10-04/results-2026-10-04.md` (no ledger entry) | "dilutes" in both windows | Dropping Bearish-week fills acts on few fills and its sign is set by a few turns. It recommends a paired per-event read. |
| `_ledger/2026-12-16-momentum-index-period.sexp` | INCONCLUSIVE, median -0.113 | 95 Fridays differed, mostly openings in 2001-02. The user adopted the book's 40 weeks anyway. |
| `_ledger/2026-11-30-gate-before-cap.sexp` | HARM, median -0.760 | How much is bought around bears matters a great deal in this system. |
| `_ledger/2026-12-22-ad-splice-rescale.sexp` | GATE-INERT | The kit this one is modelled on. Trades were identical on 5/5 seeds. |

**Expected result.** Each seed loses about 6 to 12 tickets of several hundred, and the first is lost on 2000-03-17, so
the paths separate in the first quarter. Nearly all of a 26-year Δ_k will then be later trades drawn differently, not
the tickets the gate blocked. NO-HARM or INCONCLUSIVE is expected, and a HARM or PASS row would most likely be path
noise until M2 and M4 show otherwise.

## Data, universe and config

REF is the scoring-axes wave's control at the current defaults: `../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp`,
pinned by `specs.md5.txt`, with only its name and description changed. That is the ad-splice kit's `asr-REF-kK`:
- the record config at live size (`udr-S3-kK` with the BASFY-free lists of `../score-floor-2-basfy-rerun-2026-12-05/`);
- 26 years, 2000-01-01 → 2026-06-26, `initial_cash` 100,000;
- `tiebreak_seed` K and `Seeded` tie order;
- the live-size lines of `dev/weekly-picks/live-size-overrides.sexp` last;
- `momentum_period` 40 by default (#3874), and `ad_splice_rescale` off by default.

**Universe:** the repaired pit-v13 **top-3000** yearly schedule minus BASFY (#3775), union 9,582 names, loads 9,597. It
is broad and point-in-time. There is no sp500 cell (`.claude/rules/universe-discipline.md`), and `check` aborts on a
spec that names one.

**Data stage:** warehouse `v13pit-12710`, `corpact-2026-11-23`, bars `data-20261123`.

## Cells (10)

| cell | seeds | spec | role |
|---|---|---|---|
| REF | k0–k4 | `ips-REF-kK` = `sa-S3-kK` with only its name and description changed | control: the index has no previous stage |
| IP | k0–k4 | `ips-IP-kK` = REF + `((index_prior_stage_from_bars true))` after the last override | the index's previous stage from its bars |

`make_specs.sh` writes all ten. `chain.sh check K` asserts that REF equals `sa-S3-kK` below its name and description and
that IP equals REF plus exactly that line. Each preflight asserts the line in IP's `params.sexp` and not in REF's.

## Build, and why there is no tripwire

- **One SC_SHA:** the main commit at launch, with #3894 and this kit merged. The guard requires it to be an ancestor of
  `origin/main`. All five sessions run it, and both arms of a seed run on one pinned image, one after the other.
- **No tripwire against older cells.** The pair is same-build by construction.
- **REFNOTE, description only:** whether REF's `trades.csv` md5 equals the ad-splice kit's committed `asr-REF-kK`. Yes
  is expected on every seed. A mismatch never stops the session, but it means "Known" item 3's counts no longer
  describe this REF.
- **Build guard (a hard gate).** #3894 is squash-merged, so no commit id can be named here. `flag_guards` checks the
  code instead: the field and its off default; the on and off branches in `Weinstein_strategy_macro`; the module's
  260-week window and shared classifier; the anchor rule; the shared path of the weekly picks; the Stage 3 vote; the
  gate's Neutral branch and the five flags whose off default makes Bearish the only trend that acts;
  `momentum_period = 40`; the deep merge; and the card's `--monsters`.
- **NEED:** the ad-splice kit's list plus 80cb50863 (#3835).

## Validity (per seed)

- **V6** (`validator_diff.exe -check V6`) on IP vs REF. A V6-failing pair drops that seed.
- **IPWIRED.** The Fridays on which the two `macro_trend.sexp` differ must be exactly the rows of
  `expected_macrodiff.tsv`, with the same readings. In the preflight (2000-Q1) that is one row, 2000-03-17
  Neutral -> Bearish, and a mismatch aborts the session. On the full cells a mismatch makes the seed INVALID unless the
  cause is traced.
- **GATEWIRED.** IP must place no long on any of the ten closed Fridays, and the first decision date on which the arms'
  placed longs differ must be 2000-03-17. A failure means the trend reaches trading by a path this file does not
  describe. It is traced before the read, and the seed is INVALID if it cannot be explained.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules. A rerun
  needs an addendum before any cell runs, or a fresh pre-registration after.

## Liveness

- **LIVE:** the trend differs on at least 1 Friday and the arm's line is in its `params.sexp` only. IPWIRED implies it.
- **GATE-INERT:** the trend never differs. After the dump this can only mean a wiring fault, which IPWIRED reports.
- Trend-live is not gate-live. The read states both counts, 123 and 11, wherever it says the arm is live.

## What is measured

**Per arm, the median over seeds, for the whole run and for 2000–08, 2009–16 and 2017–26:** measures 1–8 of the
score-floor-2 PREREG (`../score-floor-2-2026-12-01/PREREG.md`), unchanged:
1. ln(final / initial);
2. max drawdown and Ulcer index;
3. placed long entries per year, funded doublers (≥ +100 %), win rate and median return per round trip;
4. Δ_BW and Δ_rest per seed in the bear-and-reopen windows BW = 2000-01-01→2003-06-30, 2007-10-01→2009-12-31 and
   2022-01-01→2023-12-31, and Δ_BW with each window left out (description);
5. exposure by macro regime, and inside vs outside BW. Regimes are labelled by **REF's** trend in both arms, so the
   relabelled weeks do not move between groups;
6. the cascade counts by macro regime, labelled the same way;
7. cohorts by `position_id`;
8. `No_structural_stop` skips per year.

### Mechanism read (description; it explains the verdict and does not set it)

w = P&L ÷ NAV at entry throughout, with open positions at the final mark.

- **M1, which Fridays moved.** The 123 grouped into episodes (runs of consecutive differing Fridays) by year and
  direction, with the S&P's return over the 13 and 26 weeks after each episode begins. This says whether calling the
  week a top was right about the index, whatever it did to our book.
- **M2, what the gate blocked and how it did.** The main mechanism read, from `gatecohort.tsv`, per seed and episode
  (2000-03, 2007-09/11, 2015-08, 2023-10/11):
  - the longs REF placed on the ten closed Fridays: filled or not, exit trigger, return, winners, doublers, sum of w;
  - for each, whether IP placed the same symbol within the next 26 weeks (delayed) or not (lost), and that trade's w;
  - the longs IP placed on 2011-11-25 and how they did;
  - totals over **distinct symbol-dates**, not only over seeds, because the seeds share most of these tickets. One
    ticket held by five seeds is one observation.
- **M3, the bears and the re-entries.** For 2000–02, 2007–09 and 2022, and for 2015 and 2023:
  - weeks from the index peak to each arm's first Bearish Friday, and from the trough to the first non-Bearish and
    first Bullish Friday;
  - each arm's exposure, NAV change and drawdown over the bear;
  - the longs placed in the 26 weeks after re-opening, their w and doublers. The macro is identical at the three
    re-entries, so a difference there comes from cash and holdings carried in, and the read says so.
- **M4, direct effect against re-draw.** Per seed: direct_k = the w of the longs IP placed on 2011-11-25 and of its
  delayed re-entries, minus the w of the REF longs it blocked. The rest of Δ_k is the re-drawn path. The NAV gap is also
  reported at the end of each of the five gate episodes and 26 weeks after it.
- **M5, big-winner capture: card section G** (`strategy_profile_bin --monsters`, `chain.sh card`), IP against REF over
  k0–k4, on the scoring-axes reference list (md5 `334a60d874c38a1a83e7deb23b82a077`): mean caught count, paired-seed t,
  Jaccard against REF's own-seed baseline, and the card's reading.
- **M6, the rest of the card** (aspects A–F, against REF).

## Decision rule (IP vs REF)

Paired Δ_k = ln(NAV_IP / NAV_REF) at the end (2026-06-26), same seed k. ΔDD_k = max drawdown of IP − max drawdown of
REF, in percentage points. Only valid seeds count.

This is the ad-splice kit's do-no-harm rule, unchanged. The rows are evaluated **in this order, and the first row whose
condition holds is the verdict**:

| order | verdict | condition, with five valid seeds | with exactly four valid seeds |
|---|---|---|---|
| 1 | GATE-INERT / INVALID | macro trend never differs / fewer than 4 valid seeds | same |
| 2 | HARM | median Δ ≤ −0.20 and ≥ 4/5 negative | median Δ ≤ −0.20 and 4/4 negative |
| 3 | PASS | median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10, **and** the trace test passes | the same, with 4/4 positive |
| 4 | **NO-HARM** | median Δ ≥ −0.10, at most 3/5 negative, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10 | the same, with at most 2/4 negative |
| 5 | INCONCLUSIVE | none of rows 1–4 holds | same |

What the order decides:
- A PASS-sized gain that fails only the trace test is NO-HARM.
- A PASS-sized gain that fails ΔDD or Δ_BW is INCONCLUSIVE, because row 4 has the same two clauses.
- −0.19 with 5/5 negative is INCONCLUSIVE.
- HARM and PASS cannot both hold, and HARM is checked first.

Medians are over the valid seeds; with four, the mean of the middle two.

Then these clauses apply (a cap only ever moves a verdict to INCONCLUSIVE):
- **The 26-year path noise floor.** A seed's Δ_k with |Δ_k| < 0.20 that M4 does not attribute to the gate episodes is
  one path draw, reported as no effect for that seed.
- **The trace test** (PASS only), the score-floor-2 PREREG's: cohorts A and D matched by (symbol, decision date); a seed
  is traced when Δ_k > 0 and Net_k ≥ 0.5 × Δ_k; the test passes on ≥ 3 seeds (≥ 3 of 4).
- **The section-G cap.** A NO-HARM or PASS whose card reads `Changes_capture` with t ≤ −2 is capped at INCONCLUSIVE.
- **The bar walk** as in the score-floor-2 PREREG: the 5 largest-|w| names of A and of D. A confirmed data defect among
  A's five caps the arm at INCONCLUSIVE.
- **Tie structure:** no SD clause; IP adds no score ties. Its across-seed SD is reported beside REF's.
- **Multiplicity:** one arm against one control, so no correction.

**HARM is not capped, but its cause is stated.** If direct_k (M4) has the sign of Δ_k on fewer than 3 seeds, the read
says that the row holds and that the loss was not traced to the blocked tickets.

## What each outcome licenses, and what it does not

**No outcome flips a default** (`dev/rules/experiment-flag-discipline.md`). A later flip is its own PR under
`dev/rules/config-default-blast-radius.md`, with the golden grep and paired golden runs. It would also move the macro
line of the weekly picks.

- **NO-HARM or PASS:** the correction costs nothing measurable here (PASS: it helps). This supports proposing the flip
  to the user as a faithfulness fix. NO-HARM does not license "IP times tops better"; M1–M3 describe that.
- **HARM:** the default stays off. The user gets the measured cost, whether it was traced, and the choice of recording a
  deliberate deviation from the book or adopting the correction anyway, as with the Momentum Index period.
- **INCONCLUSIVE:** the default stays off and the field stays an axis. The faithfulness question goes to the user with
  the median Δ, its sign count and M1–M5.
- **GATE-INERT or INVALID:** diagnose first. There is no read.

**The result holds for this config only.** Any setting that makes Neutral act (`neutral_blocks_longs`, a stop width by
macro state, the exposure trim) would expose the other 112 Fridays, and this run says nothing about those.

## Known confounds, stated in advance

- **Few events.** Eleven gate Fridays in five episodes, one market history, and tickets shared across seeds. 4/5 seeds
  is a consistency check, not five samples.
- **The 2007 top is untested in practice:** REF placed nothing on its four closed Fridays.
- **2023 carries most of the tickets** (25 of 42), so M2's total is mostly one autumn.
- **Defects 2 and 3 of #3883 are not in this run.** Both arms carry them.
- **The Stage 3 vote is bearish in our composite,** where the book says caution. A cost found here could belong to that
  weight and not to the stage reading.

## Run plan

Five cloud sessions, one per seed (README). Each runs the guards, the build, the stage, both preflights and the IPWIRED
preflight, REF, REFNOTE, IP, the extracts and checks, the review-pack inputs and collect. That is 10 cells, about 20-25
cloud cell-hours. Price-bearing outputs and tables of 1,000 lines or more go to `dayfine/trading-results`; mark-free
summaries go here.

After the five publishes the dispatcher runs `pack REF`, `pack IP` and `card`, and looks at them before the read is
written. `results-analyst` writes the read and `qc-results` reviews it.
