# Momentum Index period: 200 weekly bars (as built) vs 40 (the book's 200 days) (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

Issue #3831. The macro Momentum Index is the mean of the last `momentum_period` A-D nets, with default 200. The strategy
feeds it **weekly** A-D bars:
- `weinstein_strategy.ml` calls `Ad_bars_aggregation.daily_to_weekly ad_bars`;
- the result goes to `Ad_series_cache.of_weekly_ad_bars ~momentum_period:config.macro_config.indicator_thresholds.momentum_period`.

So the index averages 200 weeks, about four years. The book (`docs/design/weinstein-book-reference.md` §2.3, Ch. 8)
defines it as the **200-day** moving average of NYSE daily net advances minus declines. Its main signal is the zero-line
cross.

Two facts make `momentum_period = 40` on weekly bars the book's index for the strategy's purposes:
- **The vote is a sign.** `Macro_indicators._momentum_index_decision` votes Bullish when the mean is above 0 and Bearish
  otherwise.
- **A weekly bar is the sum of its daily bars** (`Ad_bars_aggregation.daily_to_weekly`). So the mean of the last 40
  weekly nets has the sign of the sum of the last ~200 daily nets, which is the sign of the 200-day MA. The match is
  exact up to week boundaries and holidays: 40 weeks hold 196–200 sessions.

The issue measured the two indexes on the committed synthetic breadth (weekly nets, 2001–2026):
- the as-built index is at or below zero in 9 % of weeks, only around 2001 and 2009;
- the 40-week index is negative in 20 % of weeks;
- the vote changes in about 1 week in 9.

That makes this a macro-gate change with a 26-year blast radius, not a display fix. The issue's `## Done when` asks for a
config-expressed, default-off change with a pre-registered 5-seed, 26-year A/B before any default flip. The knob already
exists and is an override path, so no code is needed. **This run is that A/B. It flips no default.**

**Plumbing, checked before this kit was written (grep, at 824c32c9c).**
- `Backtest.Runner` applies the spec's `config_overrides` with `Overlay_validator.apply_overrides` (`runner.ml`,
  `_apply_overrides (_runner_base_config ~universe) overrides`). That is a recursive deep merge of record sexps.
  - A partial record such as `((macro_config ((indicator_thresholds ((momentum_period 40))))))` replaces that one leaf
    and keeps every sibling field, including the earlier `breadth_direction` line.
  - An unknown key raises (#1051).
  - `Macro.indicator_thresholds` derives sexp with every field present, so the merged record parses.
- The merged config goes to `Panel_strategy_builder` → `Weinstein_strategy.make` → `make_with_state`, which builds
  `Ad_series_cache.of_weekly_ad_bars ~momentum_period:config.macro_config.indicator_thresholds.momentum_period`.
- `Ad_series_cache._get_ad_momentum_ma` takes the mean of the last `min momentum_period k` nets.

The kit checks the plumbing twice more:
- **Build guard:** HEAD still has every one of those lines (`chain.sh flag_guards`).
- **MIWIRED:** the Momentum Index value the audit records at each entry decision must differ between the arms on the
  shared decision dates. A three-month preflight gate checks it, then the full cells.

## Data, universe and config

REF is the scoring-axes wave's control, unchanged: `../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp` (6a2048f4a, #3788),
pinned byte for byte by `specs.md5.txt`. That is the record config at live size:
- `udr-S3-kK` with the BASFY-free lists of `../score-floor-2-basfy-rerun-2026-12-05/`;
- 26 years, 2000-01-01 → 2026-06-26, `initial_cash` 100,000;
- `tiebreak_seed` K and `Seeded` tie order;
- the live-size lines of `dev/weekly-picks/live-size-overrides.sexp` last;
- `macro_config.breadth_direction` enabled.

**Universe:** the repaired pit-v13 **top-3000** yearly schedule minus BASFY (#3775), union 9,582 names, loads 9,597. It
is broad and point-in-time. There is no sp500 cell anywhere (`.claude/rules/universe-discipline.md`), and `chain.sh
check` aborts on a spec that names one.

**Data stage:** warehouse `v13pit-12710`, `corpact-2026-11-23`, bars `data-20261123`, the wave's. The A-D input is the
runner's composed series (`Ad_bars.load`): NYSE Unicorn daily counts where they exist (from 1965 to 2020-02-14), and
the committed synthetic series after that and in Unicorn's holes. Both indexes are fully warmed up by 2000.

## Cells (10)

| cell | seeds | spec | role |
|---|---|---|---|
| REF | k0–k4 | `mi-REF-kK` = `sa-S3-kK` with only its name and description changed | control: the as-built index (200 weekly bars) |
| MI40 | k0–k4 | `mi-MI40-kK` = REF + `((macro_config ((indicator_thresholds ((momentum_period 40))))))` after the last override | the book's 200-day index (40 weekly bars) |

`make_specs.sh` writes all ten. `chain.sh check K` asserts the following, and each preflight asserts MI40's line at the
end of its `params.sexp` override list and the absence of `momentum_period` and `indicator_thresholds` from REF's:
- REF equals `sa-S3-kK` below the name and description;
- MI40 equals REF plus exactly that one line;
- `momentum_period` appears in MI40 only.

## Build, and why there is no tripwire

- **One SC_SHA:** the main commit at launch, which contains this kit. All five sessions run it, and both arms of a seed
  run on one image (pinned by Id after the first successful build). The cells of a seed run one after the other.
- **No tripwire against older cells.** REF and MI40 are built and run together, so the pair is same-build by
  construction. Comparing REF with the wave's S3 would gate nothing that the pair needs.
- **REFNOTE, description only.** After REF, `chain.sh` logs whether its `trades.csv` md5 equals the wave's committed
  `sa-S3-kK` md5. The expected answer is yes, since the `trading/` changes since the wave touched no S3 trade (#3791's
  rerun matched on k3/k4). A mismatch is reported and never stops the session.
- **Build guard (a hard gate in `guards`).** HEAD must have all of the following:
  - the field `momentum_period : int`, with default `momentum_period = 200`, so REF is the as-built index;
  - `Ad_bars_aggregation.daily_to_weekly ad_bars` feeding the cache;
  - the config's `momentum_period` passed to `Ad_series_cache.of_weekly_ad_bars`;
  - the mean over `min t.momentum_period k` nets;
  - the sign vote `if Float.(ma > 0.0)`;
  - `Overlay_validator.apply_overrides`;
  - the card's `--monsters` flag (#3814).

  A change to any of them changes what MI40's line means, and the session aborts.
- **NEED:** the wave's commits, plus 6a2048f4a (the wave kit) and 2baf85e63 (#3814).

## Validity (per seed, then per arm)

- **V6** (`validator_diff.exe -check V6`, `dev/rules/mechanism-validation-rigor.md` check 8) on MI40 vs REF at each
  seed. A V6-failing pair drops that seed.
- **MIWIRED.** On the full cells, the Momentum Index values recorded at the shared entry decision dates must differ on
  at least one date. If they never differ, the override did not reach the cache, and that seed is INVALID unless the
  cause is traced. The preflight applies the same test over three months and aborts the session on a fail.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules. A rerun
  needs an addendum before any cell of any seed runs, or a fresh pre-registration after.
- **Four valid seeds:** the seed-count clauses scale (4/4, ≥ 3 of 4, medians over four). NO-HARM's "at most 3/5
  negative" becomes "at most 2/4 negative".

## Liveness

The macro reading does not depend on the portfolio. `Macro.analyze_with_callbacks` reads the index, the A-D series, the
globals and the breadth series. So the Fridays on which REF's and MI40's `macro_trend` differ (`MACRODIFF`,
`mi-MI40-kK-s0-macrodiff.tsv`) must be the same set on every seed. A seed whose set differs from the others is reported
as an integrity finding and traced before the read.

- **LIVE:** the macro trend differs on at least 1 Friday (on the valid seeds). The arm's line must also be in its
  `params.sexp` and absent from REF's (preflight, a hard gate).
- **GATE-INERT:** the trend never differs, though MIWIRED passes. The vote changes, but it never moves the weighted
  trend across a threshold. There is then no paired return read, and the result is the finding: on this history the
  correction does not touch the gate.
- The count of placed long entries that differ from REF (`LIVE` lines, as in the wave) is description only. Once the
  gate differs on one Friday, the paths diverge, so the count says little about the mechanism.

## What is measured

**Per arm, the median over seeds, for the whole run and for 2000–08, 2009–16 and 2017–26.** These are measures 1–8 of
the score-floor-2 PREREG (`../score-floor-2-2026-12-01/PREREG.md`), unchanged:
1. ln(final / initial);
2. max drawdown and Ulcer index;
3. placed long entries per year, funded doublers (≥ +100 %), win rate and median return per round trip;
4. Δ_BW and Δ_rest per seed in the bear-and-reopen windows BW = 2000-01-01→2003-06-30, 2007-10-01→2009-12-31 and
   2022-01-01→2023-12-31, and Δ_BW with each window left out (description);
5. exposure by macro regime (Bullish, Neutral and Bearish Fridays), and inside vs outside BW;
6. the cascade counts by macro regime;
7. cohorts by `position_id`;
8. `No_structural_stop` skips per year.

### Mechanism read (description; it explains the verdict and does not set it)

- **M1, where the gate moved.** The MACRODIFF Fridays by year and by direction (REF → MI40: Bullish → Neutral,
  Neutral → Bearish, ...), grouped into episodes (runs of consecutive differing Fridays).
- **M2, the tops and bottoms.** For each S&P decline of 15 % or more inside the window (2000–02, 2007–09, 2018 Q4,
  2020 Feb–Mar, 2022, 2025 Feb–Apr), report:
  - the weeks from the index peak to each arm's first Bearish Friday;
  - the S&P drawdown at that point;
  - the weeks from the trough to each arm's first Bullish Friday.

  The 2026 top (October) is after the window's end (2026-06-26) and is not measured here.
- **M3, what the moved weeks did to the book.** Per seed:
  - exposure (marked % invested) on the MACRODIFF Fridays in each arm;
  - the share of Δ_k accrued inside the MACRODIFF episodes plus the 13 weeks after each, against the rest. This is the
    log NAV gap's change over those spans.
- **M4, big-winner capture: card section G** (`strategy_profile_bin --monsters`, #3814; `chain.sh card`).
  - The arms are REF and MI40 over k0–k4, with `--reference REF`.
  - The episode list is the scoring-axes reference list for this warehouse (`breakouts-v13pit-12710.csv.gz`,
    trading-results 7eeca6e, md5 `334a60d874c38a1a83e7deb23b82a077`).
  - It reports MI40's mean caught count against REF's, the paired-seed t, the Jaccard of the caught sets against REF's
    own-seed baseline, and the card's reading: `Changes_capture` (|t| ≥ 2), `Different_winners` or `Redraw`.
  - A Δ inside the noise floor with `Redraw` is a tail draw, not a mechanism (`project_strategy_profile_card`).
- **M5, the rest of the card** (aspects A–F, each against REF): β, up/down capture, % invested by macro state, and time
  below the prior peak.

## Decision rule (MI40 vs REF)

Paired Δ_k = ln(NAV_MI40 / NAV_REF) at the end (2026-06-26), same seed k. ΔDD_k = max drawdown of MI40 − max drawdown
of REF, in percentage points. Only V6-valid, MIWIRED seeds count.

MI40 is a faithfulness correction, a units fix toward the book's definition, with no return claim. So it is read by the
wave's **do-no-harm rule**, checked in this order:

| verdict | condition |
|---|---|
| GATE-INERT / INVALID | macro trend never differs / fewer than 4 valid seeds |
| PASS | median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10, **and** the trace test passes |
| HARM | median Δ ≤ −0.20 and ≥ 4/5 negative |
| **NO-HARM** | median Δ ≥ −0.10, at most 3/5 negative, median ΔDD ≤ +3 pp, median Δ_BW ≥ −0.10 |
| INCONCLUSIVE | anything else, including −0.19 with 5/5 negative, and a PASS shape that fails ΔDD, Δ_BW or the trace test |

The verdict comes from the table first. Then these clauses apply:
- **The 26-year path noise floor.** A single seed's Δ_k with |Δ_k| < 0.20 log that the trace does not attribute to the
  MACRODIFF episodes (M3) is one path draw (`project_26y_path_noise_floor`: untraced < 0.2 log = one draw). It is
  reported as no effect for that seed, as description. The rule's ±0.20 median bars sit at that floor.
- **The trace test** (PASS only). It is the score-floor-2 PREREG's test, word for word in effect:
  - cohorts A and D are matched by (symbol, decision date);
  - w_r = P&L ÷ NAV at entry;
  - open positions are taken at the final mark, keyed by the audit's `position_id`;
  - a seed is traced when Δ_k > 0 and Net_k ≥ 0.5 × Δ_k;
  - the test passes on ≥ 3 seeds.
- **The section-G cap.** A NO-HARM or PASS whose card reads `Changes_capture` with a negative paired difference (MI40
  catches fewer of the ≥ +100 % episodes, t ≤ −2) is capped at INCONCLUSIVE. The edge is the fat tail
  (`project_edge_is_the_fat_tail`), and an end value that hides a tail loss is not "no harm".
- **The bar walk** applies as in the score-floor-2 PREREG: the 5 largest-|w| names of A and of D. A confirmed data
  defect among A's five caps the arm at INCONCLUSIVE.
- **Tie structure:** there is no SD clause. MI40 adds no score ties, so the seed's reach is unchanged. Its across-seed SD
  is reported beside REF's.
- **Multiplicity:** one arm against one control, so no correction.

## What each outcome licenses, and what it does not

**No outcome of this run flips a default** (`dev/rules/experiment-flag-discipline.md` R1 and R3). A later default
change is a strategy-config default change under `dev/rules/config-default-blast-radius.md`. It is its own PR with the
golden grep and paired golden runs. It also moves the weekly picks' macro, which uses the same field
(`snapshot_macro.ml`).

- **PASS or NO-HARM:** the book's index costs nothing measurable on this history at K=5 (PASS: it helps). This licenses
  a flip proposal as a **user decision item**, because it is a units correction toward §2.3, not a new mechanism. The
  proposal names both paths, and the user picks one:
  - treat it as a faithfulness fix and flip, with the blast-radius paired goldens;
  - or first require the confirmation grid of `dev/rules/promotion-confirmation.md` (a disjoint period and a second
    broad breadth tier, never sp500).

  NO-HARM does not license "MI40 times tops better". M2 answers that question, as description.
- **HARM:** the faster index costs end value on this history. The default stays 200. The proposal to the user is then
  to record in §2.3 that the as-built index is a measured, deliberate deviation from the book: a slower breadth vote,
  with the measured cost of the faithful one. The knob stays an axis, and the MI40 value is closed unless the user
  rules otherwise.
- **INCONCLUSIVE:** the default stays, and the knob stays an axis. The faithfulness question goes to the user with the
  measured bound: the median Δ, its sign count, and M1–M4.
- **GATE-INERT:** the correction never moves the gate on this history, so the end value cannot tell the arms apart. A
  flip is then free on end-value grounds and is a faithfulness call only. The blast-radius goldens still apply.
- **INVALID:** diagnose first. There is no read.

The §2.3 decision that #3831's `## Done when` asks for (days or weekly bars) is recorded in the book reference by a
separate PR after this read. It is not in this kit.

## Prior, stated before the run (motivation only: none of this enters the rule)

**A screen is already done.** The dispatcher ran a read-only check over 2000–2026 of the 40-week index against the
current macro gate. Its numbers are reported in this kit's dispatch brief and are not committed as an artifact:
- the 40-week index was **not earlier** than the current gate at the 2007, 2022 and 2026 tops;
- it **missed** 2018, 2020 and 2025.

The related A-D early-warning screen (trading-results 5949e90, `adl-early-warning-screen-2026-12-15/`, CLOSE) found the
26-week A-D change leads the gate only at narrow-breadth tops (2000, 2026) and misses the fast declines.

**Expected effect: a faithfulness correction with a small, possibly negative, end-value change.**
- The faster index goes negative more often (20 % of weeks vs 9 %). Each such week casts a Bearish vote of weight 2 out
  of 10. That is not enough to time the tops, but it can turn Bullish weeks into Neutral ones in choppy bull markets
  (the issue's 2026 example: 11-27 read 0.24 Bearish in place of 0.47 Neutral). It lowers exposure there, and on a
  26-year history that is mostly bull, that costs a little end value.
- The expected row is **NO-HARM or INCONCLUSIVE near zero**, with a slightly negative median Δ. HARM is possible if the
  extra Neutral weeks fall in post-bear ramps (2003, 2009, 2016, 2023), where the record makes most of its tail.
- M2 is expected to show no consistent lead at the tops.
- Section G is expected to read `Redraw`.

## Known confounds, stated in advance

- **One market history.** ≥ 4/5 seeds is a consistency check, not five samples.
- **The A-D input is composed:** NYSE counts to 2020-02-14, then the 740-name synthetic series. The issue's own
  measurement was on the synthetic series alone. From 2020 on, both arms read the synthetic tail, so the 2020, 2022
  and 2025 behaviour rests on it.
- **The window ends 2026-06-26,** so the 2026 top that motivated the issue is outside the 26-year read.
- **The vote is one of five.** MI40 changes the trend only where the other votes put the weighted score near a
  threshold. M1 shows where, and the verdict is about the gate as a whole, not the index alone.
- **The macro gate drives exposure.** Path divergence after the first differing Friday reshuffles the book. M3 and M4
  separate "the gate moved and cost (or saved) money then" from "the path redrew its tail later".

## Run plan

Five cloud sessions, one per seed, each on the v13 stage (README). Each session runs:
1. the build guard;
2. the build;
3. the stage;
4. both three-month preflights and MIWIRED;
5. REF, then REFNOTE, then MI40;
6. the extracts, V6, LIVE, MIWIRED and MACRODIFF;
7. the review-pack inputs and collect.

The cells of a seed never run side by side. That makes 10 cells, about 20 cloud cell-hours (the wave's S3 cells took
6,388–8,731 s). Price-bearing outputs and tables of 1,000 lines or more go to `dayfine/trading-results` (listed in each
seed's `private-manifest.md5`). Mark-free summaries go here.

After the five publishes, the dispatcher runs `pack REF`, `pack MI40` and `card`, and looks at both before the read is
written. The read is written by `results-analyst` (direction class, `.claude/rules/model-routing.md`) and reviewed by
`qc-results`.
