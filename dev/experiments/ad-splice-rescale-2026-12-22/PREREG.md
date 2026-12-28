# A-D splice rescale: unscaled composition (REF) vs synthetic fills rescaled to the NYSE net scale (RS) (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

Issue #3834. The backtest's A-D bars (`Ad_bars.load`) are NYSE Unicorn daily counts (~3,000 issues) up to Unicorn's
last loaded date, **2020-02-10** (the file runs to 2020-02-14, but its last four rows are zero placeholders the loader
drops), and the committed 740-name synthetic series after it (and inside any Unicorn hole wider than 7 days; the
committed file has none). The macro reads levels and averages that span the join:
- the cumulative A-D line's 26-week change;
- the Momentum Index, the mean of the last `momentum_period` weekly nets (40 weeks since #3874).

Both mix NYSE-sized and 740-name-sized nets until their windows have left the join (the A-D change by about 2020-08,
the Momentum Index by about 2020-11), and the post-join levels are on a scale about four times smaller than the
pre-join ones.

PR #3835 adds the default-off strategy field `ad_splice_rescale`. With `((enabled true))` every synthetic bar the
composition keeps is multiplied by one factor k = Σ|NYSE adv − dec| / Σ|synthetic adv − dec| over the last
`calibration_days` (default 504) overlapping trading days before the join (`Ad_bars.splice_rescale_factor`); NYSE bars
are never scaled. On the committed files k = 3.8714 (#3835 body).

**This is a data-correctness fix, not a strategy dial.** Weinstein reads the NYSE advance-decline line and its 200-day
momentum (`docs/design/weinstein-book-reference.md` §2.3, Ch. 8); a series that changes units mid-window is a defect of
our input, not a choice the book makes. No spine item changes (`.claude/rules/weinstein-faithful-core.md`). So the rule
below is the do-no-harm rule: **a GATE-INERT, NO-HARM or PASS result supports enabling the rescale** (as a user decision
item; this run flips no default).

The issue's `## Done when` asks for the change to be config-expressed and default-off (done in #3835) and its effect on
the 26-year macro timeline measured with `macro_dump` (#3833) before any A/B (done in the #3835 body, "Prior" below).
**This run is the A/B. It flips no default.**

**Plumbing, checked before this kit was written (grep, at b03dde908 = the #3835 branch with main merged in).**
- `Backtest.Runner` applies the spec's `config_overrides` with `Overlay_validator.apply_overrides`: a recursive deep
  merge of record sexps onto `sexp_of_config` of the base config. `((ad_splice_rescale ((enabled true))))` replaces
  that one leaf; `calibration_days` keeps the base value 504. An unknown key raises (#1051).
- `runner.ml` `_load_ad_bars` calls `Weinstein_strategy.load_ad_bars ~config ~data_dir` = `Ad_bars_loader.load`, which
  calls `Ad_bars.load_with ~rescale:config.ad_splice_rescale`. `Snapshot_macro.load_breadth` (weekly picks,
  `macro_dump`) uses the same loader.
- The bars then go through `Ad_bars_aggregation.daily_to_weekly` into `Ad_series_cache.of_weekly_ad_bars
  ~momentum_period:config.macro_config.indicator_thresholds.momentum_period`, unchanged by #3835.

The kit checks the plumbing twice more:
- **Build guard:** HEAD still has every one of those lines (`chain.sh flag_guards`).
- **RSWIRED:** the Momentum Index value the audit records at each entry decision must be identical between the arms
  on every shared decision date up to the join, and differ on at least one after it (full cells). The three-month
  preflight (2000-Q1) precedes the join, so it can only check the first half: a difference there aborts the session.

## Data, universe and config

REF is the scoring-axes wave's control at the current defaults: `../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp`
(6a2048f4a, #3788), pinned byte for byte by `specs.md5.txt`, with only its name and description changed. That is the
record config at live size:
- `udr-S3-kK` with the BASFY-free lists of `../score-floor-2-basfy-rerun-2026-12-05/`;
- 26 years, 2000-01-01 → 2026-06-26, `initial_cash` 100,000;
- `tiebreak_seed` K and `Seeded` tie order;
- the live-size lines of `dev/weekly-picks/live-size-overrides.sexp` last;
- `macro_config.breadth_direction` enabled.

The spec sets neither `momentum_period` nor `ad_splice_rescale` nor `skip_ad_breadth` (`chain.sh check` asserts it), so
REF runs `momentum_period` 40 (the default since #3874, 091d7d215) and the unscaled composition. **REF is therefore the
momentum kit's MI40 config** (`../momentum-index-period-2026-12-15/`, `mi-MI40-kK` = `sa-S3-kK` + `momentum_period 40`).

**Universe:** the repaired pit-v13 **top-3000** yearly schedule minus BASFY (#3775), union 9,582 names, loads 9,597. It
is broad and point-in-time. There is no sp500 cell anywhere (`.claude/rules/universe-discipline.md`), and `chain.sh
check` aborts on a spec that names one.

**Data stage:** warehouse `v13pit-12710`, `corpact-2026-11-23`, bars `data-20261123`, the wave's. The A-D input is the
runner's composed series from the stage's `td-full`, which carries the repo's `breadth/` files (`nyse_{advn,decln}.csv`,
`synthetic_{advn,decln}.csv`).

## Cells (10)

| cell | seeds | spec | role |
|---|---|---|---|
| REF | k0–k4 | `asr-REF-kK` = `sa-S3-kK` with only its name and description changed | control: the unscaled composition, current defaults |
| RS | k0–k4 | `asr-RS-kK` = REF + `((ad_splice_rescale ((enabled true))))` after the last override | synthetic fills rescaled, default calibration (504 days) |

`make_specs.sh` writes all ten. `chain.sh check K` asserts the following, and each preflight asserts RS's line at the end
of its `params.sexp` override list and the absence of `ad_splice_rescale` from REF's:
- REF equals `sa-S3-kK` below the name and description;
- RS equals REF plus exactly that one line;
- `ad_splice_rescale` appears in RS only; `momentum_period` and `skip_ad_breadth` in neither.

## Build, and why there is no tripwire

- **The code under test is not on main.** It is PR #3835's branch, `feat/backtest-ad-splice-rescale` (it carries the
  `do-not-merge` label until this read). **One SC_SHA:** the branch commit at launch, which contains this kit. The guard
  requires SC_SHA to be an ancestor of `origin/feat/backtest-ad-splice-rescale` (not `origin/main`). All five sessions
  run it, and both arms of a seed run on one image (pinned by Id after the first successful build). The cells of a seed
  run one after the other.
- **No tripwire against older cells.** REF and RS are built and run together, so the pair is same-build by
  construction.
- **REFNOTE, description only.** After REF, `chain.sh` logs whether its `trades.csv` md5 equals the momentum kit's
  committed `mi-MI40-kK` md5 (the same config, run at bc36b7803). The expected answer is yes on every seed, since
  #3874 made 40 the default and #3835 is bit-identical with the option off. A mismatch is reported and never stops the
  session.
- **Build guard (a hard gate in `guards`).** HEAD must have all of the following:
  - `ad_splice_rescale : Ad_bars.rescale; [@sexp.default Ad_bars.no_rescale]` on the config, and
    `ad_splice_rescale = Ad_bars.no_rescale;` in `default_config`, so REF is the unscaled composition;
  - the rescale record's `enabled : bool; [@sexp.default false]`, the default calibration 504, and the off branch
    `if not rescale.enabled then Fn.id`;
  - `Ad_bars_loader.load` passing `config.ad_splice_rescale`, and the runner and `Snapshot_macro` both calling
    `Weinstein_strategy.load_ad_bars ~config ~data_dir`;
  - `momentum_period = 40;` (the default REF runs), `Ad_bars_aggregation.daily_to_weekly ad_bars`, the config's
    period into `Ad_series_cache.of_weekly_ad_bars`, the mean over `min t.momentum_period k` nets, the sign vote
    `if Float.(ma > 0.0)` and its audit text `Momentum index positive (%.1f)`;
  - `Overlay_validator.apply_overrides`;
  - the card's `--monsters` flag (#3814).

  A change to any of them changes what RS's line or REF's default means, and the session aborts.
- **NEED:** the commits the cells rest on: 20824663d, 8ee1ed797 (bar store and snapshot fixes), e8e047ff9, c649c6dbf
  (live-size lines), 6a6f89de8, 96b4eb2b6, 0890f9eb9 (pit-v13 lists), 2983bfa89 (the BASFY-free `qlists.md5.txt`),
  6a2048f4a (the wave kit: REF's source specs), 2baf85e63 (#3814) and **091d7d215 (#3874, momentum_period 40)**. The
  momentum kit's other NEED entries (plans, earlier kits, flags the S3 spec does not set) are dropped.

## Validity (per seed, then per arm)

- **V6** (`validator_diff.exe -check V6`, `dev/rules/mechanism-validation-rigor.md` check 8) on RS vs REF at each seed.
  A V6-failing pair drops that seed.
- **RSWIRED.** On the full cells, the Momentum Index values recorded at the shared entry decision dates must be
  identical on every date on or before 2020-02-10 and differ on at least one date after it. A difference before the
  join means the rescale touched NYSE bars; no difference after it means the override did not reach the loader. Either
  makes that seed INVALID unless the cause is traced. The preflight applies the first half over three months and
  aborts the session on a fail.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules. A rerun
  needs an addendum before any cell of any seed runs, or a fresh pre-registration after.
- **Four valid seeds:** the seed-count clauses scale as the decision table's last column fixes them: PASS and HARM need
  4/4, NO-HARM allows at most 2/4 negative, the trace test needs 3 of 4, and medians are over four.

## Liveness

The macro reading does not depend on the portfolio. So the Fridays on which REF's and RS's `macro_trend` differ
(`MACRODIFF`, `asr-RS-kK-s0-macrodiff.tsv`) must be the same set on every seed, and none may fall on or before
2020-02-10 (the `MACRODIFF` line counts them; any is an integrity finding, traced before the read).

- **LIVE:** the macro trend differs on at least 1 Friday (on the valid seeds). The arm's line must also be in its
  `params.sexp` and absent from REF's (preflight, a hard gate).
- **GATE-INERT:** the trend never differs, though RSWIRED passes. The rescale moves the index values but never moves
  the weighted trend across a threshold. There is then no paired return read. **On GATE-INERT, RS's `trades.csv` is
  expected to equal REF's on every seed** (the `PAIR` line): the A-D bars feed only the macro. A GATE-INERT seed whose
  `trades.csv` differs is an integrity finding, traced before the verdict is written.
- The count of placed long entries that differ from REF (`LIVE` lines) is description only.

## What is measured

**Per arm, the median over seeds, for the whole run and for 2000–08, 2009–16 and 2017–26.** These are measures 1–8 of
the score-floor-2 PREREG (`../score-floor-2-2026-12-01/PREREG.md`), unchanged, as in the momentum kit:
1. ln(final / initial);
2. max drawdown and Ulcer index;
3. placed long entries per year, funded doublers (≥ +100 %), win rate and median return per round trip;
4. Δ_BW and Δ_rest per seed in the bear-and-reopen windows BW = 2000-01-01→2003-06-30, 2007-10-01→2009-12-31 and
   2022-01-01→2023-12-31, and Δ_BW with each window left out (description);
5. exposure by macro regime (Bullish, Neutral and Bearish Fridays), and inside vs outside BW;
6. the cascade counts by macro regime;
7. cohorts by `position_id`;
8. `No_structural_stop` skips per year.

Since the rescale only touches bars after 2020-02-10, the arms are identical before it by construction, and Δ_k is
also reported over 2020-02-14 → 2026-06-26 alone (log NAV gap change over that span).

### Mechanism read (description; it explains the verdict and does not set it)

- **M1, where the macro read moved.** The count of MACRODIFF Fridays and where they fall: by year, by direction (REF →
  RS: Bullish → Neutral, ...), grouped into episodes (runs of consecutive differing Fridays), and split into
  (a) on or before 2020-02-10 (expected **0**, an integrity check), (b) 2020-02-14 → 2020-11-13, the ~40 weeks in which
  the Momentum Index window (and the A-D 26-week change, to ~2020-08) still spans the join, and (c) after 2020-11-13,
  where both arms' windows are wholly synthetic and the only difference is the factor k on every bar. Expected: all
  differing Fridays after 2020-02-10, most of them in (b). A sign-based vote over a window wholly inside the scaled
  span cannot flip under one positive factor, so a (c) Friday points to a level comparison across the join (the A-D
  line's divergence read against its own prior highs, or a threshold on the net's magnitude) and is traced.
- **M1b, the votes under the trend.** From `mival.tsv`: the decision dates after the join on which the Momentum Index
  **sign** differs between the arms (not only its value), and from the audits' macro indicators, the dates on which the
  A-D line signal differs. Reported by span (b) / (c) even when the trend does not move.
- **M2, the post-join tops and bottoms.** For each S&P decline of 15 % or more after the join (2020 Feb–Mar, 2022,
  2025 Feb–Apr), the weeks from the index peak to each arm's first Bearish Friday, the S&P drawdown at that point, and
  the weeks from the trough to each arm's first Bullish Friday. The 2026 top (October) is after the window's end.
- **M3, what the moved weeks did to the book.** Per seed: exposure (marked % invested) on the MACRODIFF Fridays in
  each arm, and the share of Δ_k accrued inside the MACRODIFF episodes plus the 13 weeks after each, against the rest.
- **M4, big-winner capture: card section G** (`strategy_profile_bin --monsters`, #3814; `chain.sh card`), REF and RS
  over k0–k4, `--reference REF`, the scoring-axes reference list (`breakouts-v13pit-12710.csv.gz`, trading-results
  7eeca6e, md5 `334a60d874c38a1a83e7deb23b82a077`): RS's mean caught count against REF's, the paired-seed t, the
  Jaccard of the caught sets against REF's own-seed baseline, and the card's reading (`Changes_capture` at |t| ≥ 2,
  `Different_winners` or `Redraw`). On GATE-INERT with identical trades the card is identical and is not run.
- **M5, the rest of the card** (aspects A–F, each against REF).

## Decision rule (RS vs REF)

Paired Δ_k = ln(NAV_RS / NAV_REF) at the end (2026-06-26), same seed k. ΔDD_k = max drawdown of RS − max drawdown of
REF, in percentage points. Only V6-valid, RSWIRED seeds count.

RS is a data-correctness fix with no return claim, read by the wave's **do-no-harm rule**, exactly as the momentum
kit's. The rows are evaluated **in this order, and the first row whose condition holds is the verdict**:

| order | verdict | condition, with five valid seeds | with exactly four valid seeds |
|---|---|---|---|
| 1 | GATE-INERT / INVALID | macro trend never differs / fewer than 4 valid seeds | same |
| 2 | HARM | median Δ ≤ −0.20 and ≥ 4/5 negative | median Δ ≤ −0.20 and 4/4 negative |
| 3 | PASS | median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10, **and** the trace test passes | the same, with 4/4 positive |
| 4 | **NO-HARM** | median Δ ≥ −0.10, at most 3/5 negative, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10 | the same, with at most 2/4 negative |
| 5 | INCONCLUSIVE | none of rows 1–4 holds | same |

What the order decides (as in the momentum kit):
- A PASS-sized gain that fails only the trace test is NO-HARM.
- A PASS-sized gain that fails ΔDD or Δ_BW is INCONCLUSIVE, because row 4 has the same two clauses.
- −0.19 with 5/5 negative is INCONCLUSIVE (row 2 needs ≤ −0.20; row 4 allows at most 3/5 negative).
- HARM and PASS cannot both hold, and HARM is checked first.

Medians are over the valid seeds. With four valid seeds the median is the mean of the middle two. Δ_BW here moves only
through the 2022–23 window (the other two precede the join).

Then these clauses apply (a cap only ever moves a verdict to INCONCLUSIVE):
- **The 26-year path noise floor.** A single seed's Δ_k with |Δ_k| < 0.20 log that M3 does not attribute to the
  MACRODIFF episodes is one path draw (`project_26y_path_noise_floor`), reported as no effect for that seed.
- **The trace test** (PASS only), the score-floor-2 PREREG's test: cohorts A and D matched by (symbol, decision date);
  w_r = P&L ÷ NAV at entry; open positions at the final mark keyed by `position_id`; a seed is traced when Δ_k > 0 and
  Net_k ≥ 0.5 × Δ_k; the test passes on ≥ 3 seeds (≥ 3 of 4).
- **The section-G cap.** A NO-HARM or PASS whose card reads `Changes_capture` with a negative paired difference (t ≤ −2)
  is capped at INCONCLUSIVE (`project_edge_is_the_fat_tail`).
- **The bar walk** as in the score-floor-2 PREREG: the 5 largest-|w| names of A and of D. A confirmed data defect among
  A's five caps the arm at INCONCLUSIVE.
- **Tie structure:** no SD clause; RS adds no score ties. Its across-seed SD is reported beside REF's.
- **Multiplicity:** one arm against one control, so no correction.

## What each outcome licenses, and what it does not

**No outcome of this run flips a default** (`dev/rules/experiment-flag-discipline.md` R1 and R3). A later default
change is a strategy-config default change under `dev/rules/config-default-blast-radius.md`: its own PR with the golden
grep and paired golden runs. It also moves the weekly picks' macro, which reads the same loader (`snapshot_macro.ml`),
and #3835 itself must merge first (its `do-not-merge` label is lifted only on a human decision).

Because the rescale corrects our input toward one consistent NYSE scale and touches no spine item, **a no-harm result
supports enabling it**:
- **GATE-INERT** (the expected row): on this history the correction never moves the gate, so end value cannot tell the
  arms apart. Enabling is free on end-value grounds and is a data-correctness call only. This licenses a flip proposal
  as a **user decision item**, with the blast-radius goldens, and with the note that the 26-year window ends
  2026-06-26: the live picks read the synthetic tail every week, where the rescale changes the index's magnitude even
  when it moves no trend here.
- **NO-HARM or PASS:** the rescale costs nothing measurable on this history at K=5 (PASS: it helps). Same licence as
  GATE-INERT: a flip proposal as a user decision item. NO-HARM does not license "RS times the post-2020 tops better";
  M2 answers that, as description.
- **HARM:** the rescaled series costs end value on this history. The default stays off. The proposal to the user is
  to record that the composed series' unit change is a measured, deliberate deviation, with its cost; the factor (or
  the alternative the issue names, one source throughout) is not retried without a new pre-registration.
- **INCONCLUSIVE:** the default stays off and the field stays an axis. The data-correctness question goes to the user
  with the measured bound: the median Δ, its sign count, and M1–M4.
- **INVALID:** diagnose first. There is no read.

## Prior, stated before the run (motivation only: none of this enters the rule)

**The `macro_dump` measurement is done** (#3833 tool, PR #3835 body). On `sa-S3-k4` with
`--breadth-data-dir trading/test_data`, turning the rescale on:
- changes the trend on **0 Fridays**, both at the then-default `momentum_period` 200 and at 40 (today's default);
- never changes `breadth_state`;
- changes the A-D or Momentum signal on one Friday (2020-06-26) without moving the trend.

The Momentum Index values show what the rescale does at period 40: 717.5 (off) vs 453.9 (on) on 2020-03-20, in the
crash, and 77.2 vs 299.0 on 2025-04-04, in the 2025 drop. So the rescale pulls the index toward zero in early 2020
(the window's NYSE weeks no longer dominate) and away from it afterwards (the synthetic nets are on NYSE scale), but in
neither episode does it change the sign.

**Expected row: GATE-INERT, with `trades.csv` identical on every seed.** M1 expected empty; M1b expected to show the
2020-06-26 signal difference and few or no Momentum sign changes. If the trend does move on a seed, it is expected only
in span (b), and the read is then NO-HARM or INCONCLUSIVE near zero.

## Known confounds, stated in advance

- **One market history.** ≥ 4/5 seeds is a consistency check, not five samples. The arms are identical to 2020-02-10, so
  the A/B is about six years of one history.
- **The factor is one number.** k is fitted on 2018-2020 nets and applied to 2020-2026. The NYSE/synthetic slope fell
  from 5.7 (1998) to 3.7-3.8 (2018-19) as the synthetic live-name count grew (#3835 `ad_bars.mli`), so a 2026 k would
  differ. The calibration is not varied in this run (`calibration_days` 252: 3.75, 1008: 4.15; #3835 body).
- **The window ends 2026-06-26,** so the 2026 top is outside the read.
- **The vote is one of five.** The rescale changes the trend only where the other votes put the weighted score near a
  threshold.

## Run plan

Five cloud sessions, one per seed, on the v13 stage (README). Each session runs:
1. the build guard;
2. the build;
3. the stage;
4. both three-month preflights and the RSWIRED preflight (identical before the join);
5. REF, then REFNOTE, then RS;
6. the extracts, V6, LIVE, RSWIRED and MACRODIFF;
7. the review-pack inputs and collect.

That makes 10 cells, about 20 cloud cell-hours. Price-bearing outputs and tables of 1,000 lines or more go to
`dayfine/trading-results` (listed in each seed's `private-manifest.md5`). Mark-free summaries go here.

After the five publishes, the dispatcher runs `pack REF`, `pack RS` and `card` (the card only if any seed's trades
differ), and looks at them before the read is written. The read is written by `results-analyst` (direction class,
`.claude/rules/model-routing.md`) and reviewed by `qc-results`.
