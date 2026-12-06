# Status: Backtest Infrastructure

## Last updated: 2026-12-06

## Status
IN_PROGRESS

<!-- 2026-06-14 orchestrator reconcile: header was stale (MERGED / 2026-05-01)
     while this-week measurement-correctness work merged under this track
     (#1558 Fold_health wiring, #1561/#1566 warmup-suppression flip). The
     index already lists this track IN_PROGRESS; header now matches. Forward
     work (P2 matrix on the composition-policy universe) is data-gated — see
     §Next Steps and the daily-summary escalations. -->

Step 1 (#399) + Step 2 (#419) landed long ago. Step 3 continued on
the backtest-scale track. The perf-sweep harness extension (#547)
landed 2026-04-25. Continuous perf monitoring + benchmark-suite work
moved to its own track at `dev/status/backtest-perf.md`. The 12-step
incremental-indicators refactor (the follow-on architecture for
Tier 3) tracked separately at `dev/status/incremental-indicators.md`.

## 2026-12-06 — score parts in `candidates.sexp` and `trade_audit.sexp` (scoring-axes plan B1, for E0)

- [x] **Which part of the score drives the tiers?** `Candidate_log.signals`
  gains `score_components` (the screener's own `long_score_components` /
  `short_score_components` decomposition, summing to `score`), `rs_trend` and
  `resistance_quality`, all omitted from the file when empty so older
  `candidates.sexp` files still parse. The audit's
  `entry_decision.cascade_score_components` and
  `alternative_candidate.score_components`, written `[]` until now, are filled.
  `Trade_audit_recorder.of_collector ?screening_config` supplies the weights;
  `Panel_runner` passes the run's `screening_config`. Logging only.
  Verify: `test_score_components_log.ml` (parts per row kind and side, config
  threading, sexp shape) and `test_trade_audit_capture.ml` (real run: cleared
  rows and funded audit rows carry parts summing to the score; `trades.csv` /
  `equity_curve.csv` byte-identical with capture on and off). Next: E0 cell.

## 2026-11-22 — scenario `initial_cash` field (#3696)

- [x] **Starting cash per scenario.** `Scenario.t` has an optional
  `initial_cash` (default `Backtest.Runner.default_initial_cash` = $1M, dropped
  from `sexp_of_t` at the default, so every existing spec is byte-identical).
  `Runner.run_backtest ?initial_cash` seeds the simulator, records it in
  `summary.initial_cash`, and passes it to `Runner_metrics` (its duplicate
  constant is gone). Threaded from every `Scenario.t` consumer:
  `scenario_runner`, walk-forward, grid-search, Bayesian, barbell. Verify:
  `scenarios/test/test_scenario.ml` (parse + round-trip) and
  `scenarios/test/test_scenario_initial_cash_e2e.ml` (100k run: summary 100000,
  first entries 1/10 the shares). Unblocks the NAV-scaling experiment
  ($100k / $1M / $10M x participation gate #3681).

## 2026-11-14 — `candidates.sexp` top-N view: rank, walk outcome, buyability shadow (#3625 + stacked follow-up)

- [x] **Does the top-N cap cost entries?** The screener caps at
  `max_buy_candidates` (20) before the entry walk checks buyability, so names
  ranked 21+ were cut as `Dropped_at_top_n` unasked. With `--emit-candidates`
  every cleared row now carries its `rank` in the cap's order; `Admitted` rows
  carry the walk's outcome (`Funded` / `Skipped <reason>` / `Not_reached`) and
  stop distance; `Dropped_at_top_n` rows carry a pure **shadow** from the walk's
  own stop check (`Buyable d` / `No_structural_stop` / `Stop_too_wide d` /
  `Already_held`); each week carries `tickets_placed`, `long_cash_left_pct` and
  `long_resting_reserved_pct` (free cash with G3 off = the difference, less
  exact on Fridays whose own cancels retire tickets, and negative under
  over-commitment where G3's figure floors at 0).
  All fields `[@sexp.option]` (older files parse); gate stays on the recorder.
  Lives in `strategy/lib/{entry_stop_check,entry_walk,cascade_trace}`,
  `Screener.rank_survivors`, `backtest/lib/candidate_log`. Cost under capture:
  one uncapped re-sort and one stop check (one daily-bar read) per cleared row
  per Friday. Verify: `test_walk_report`, `test_cascade_top_n`,
  `test_candidate_log`, `test_screener` (rank_survivors), and
  `test_trade_audit_capture` (`trades.csv` / `equity_curve.csv` byte-identical
  with capture on vs off) on CI.

## 2026-10-09 — `dividend_crediting` + `split_dividend_guard` default-on (#3137, #3173)

Accounting-realism flip, not a strategy ACCEPT (precedent #1926). Evidence:
`dev/experiments/rebaseline-v12-2026-10-08/` item 3 passed on every salt
(results #3219; ordinary dividends +0.142 / +0.142 / +0.143 log vs the
0.065–0.195 band, no missing files), which the README names as the trigger
(plan `total-return-and-shorts-phase-b-2026-10-05.md` decision 3).

- [x] Both `[@sexp.default]` values and `default_config` fields flipped to
  `true` in `weinstein_strategy_config.{ml,mli}` / `weinstein_strategy.mli`.
- [x] The 19 regression goldens already pinned to `No_yield` (#3184) also pin
  `((dividend_crediting false) (split_dividend_guard false))`, declared in
  `deviates_from_live` where the spec has that block. `trading/test_data` has
  no `dividends.csv` / `splits.csv`, so goldens are trade-identical either way;
  the pin keeps their metric set byte-identical.
- Verify: `dune runtest trading/backtest/test` (`test_cash_yield_overlays`:
  default-on + axis + no-files guard; `test_panel_income_arming`: default
  credits, `false` omits the key, no-files run counts `DividendMissingFileCount`).

## 2026-10-07 — `cash_yield` default-on: 3-month T-bill − 10 bp (#3137)

User decision 2026-10-07 ("interest now, dividends after #3173"). Accounting
realism, not a strategy ACCEPT (precedent #1926): the paired 26y implementation
check passed for interest (+0.232 log every salt vs a +0.24 estimate,
`dev/experiments/total-return-26y-2026-10-06/results-2026-10-07.md`, #3178).
`dividend_crediting` stays default `false` until #3173.

- [x] **Default flip:** `Weinstein_strategy_config.cash_yield` default
  `No_yield` → `Cash_yield.default_source` = `Series "macro/tbill_3m_dtb3.csv"`
  (fee stays `default_fee_bp` = 10 bp). Resolved once in `Backtest.Runner`
  against `TRADING_DATA_DIR` — the only path to a simulator (`Panel_runner` holds the
  only non-test `Simulator.create`; scenario_runner, backtest_runner, tuner,
  walk-forward, rolling-start and barbell all go through it). A missing/unreadable file fails the run at load; a date before
  1954-01-04 fails the run. Live / weekly-picks generation
  (`generate_weekly_snapshot`) builds no simulator and never reads it.
- [x] **Sharpe basis:** `SharpeRatio` is now excess over the net T-bill rate by
  default (docstrings: `Metric_types.SharpeRatio`, `Sharpe_computer.computer`).
- [x] **Goldens:** the 19 regression goldens under `goldens-small/`,
  `goldens-sp500/`, `goldens-sp500-historical/`,
  `goldens-custom-universe-scenarios/` pin `((cash_yield No_yield))` (and
  declare it in `deviates_from_live`), so they stay byte-identical. Smoke /
  perf-sweep sanity cells take the new default. Paired table in the PR body.
- [x] **Deviation from plan decision 3 ("goldens re-pinned once"):** the PR
  pins the OLD basis (`No_yield`) instead of re-pinning. Reason: the at-fill
  knife-edge (#3138) moves tight-range goldens, so a re-pin now would mix the
  yield change with that drift. Re-pin once, after #3138 / the v12 re-baseline.
- [x] **Rework pins (QC iter 1):** `test_bah_runner_e2e` also asserts the
  default run's Sharpe is strictly below the `No_yield` run's (runner passes the
  rate into Sharpe), and a missing `Series` file makes `run_backtest` raise.
- [x] **Synthetic data dirs:** a data dir without `macro/` must pin `No_yield`
  (done for `test_walk_forward_snapshot_parity`) or carry the file. Note: the
  container default `/workspaces/trading-1/data` has no `macro/` — chains set
  `TRADING_DATA_DIR=<worktree>/trading/test_data` (which has it), or copy the
  file there.
- Verify: `dune runtest trading/backtest/test` (`test_cash_yield_overlays`
  default pin; `test_bah_runner_e2e` default accrues `CashInterestTotal`,
  `No_yield` reproduces the pinned baseline), `dune runtest
  trading/backtest/golden_drift`.

## 2026-10-06 — default-off dividend crediting for held positions (#3137 part 2)

With #3156 (part 1) this meets every `[merge]` item of #3137; the `[after-merge]`
paired 26y A/B (implementation check vs the +0.24 / +0.13 log estimates) remains
(`verify/pending`). It runs as part of the combined baseline re-run in
`dev/plans/total-return-and-shorts-phase-b-2026-10-05.md`.

- [x] **`dividend_crediting : bool` config field** (default `false` = exact no-op:
  no file read, no metric key; Overlay_validator axis). Armed: on each ex-date
  in the measurement window, positions held when that step starts are
  credited (long, `qty * unadjusted_amount`) or charged (short,
  `|qty| * unadjusted_amount`). Specials are ordinary rows. `None` amounts are
  skipped and counted, never replaced by `adjusted_amount`. An ex-date with no
  step is credited on the next step. Held symbols with no `dividends.csv` credit
  nothing and are counted.
- [x] **Step slot:** `Cash_credits.step` at the start of
  `Simulator._process_step_day` — after splits / forced exits, before fills and
  the strategy call; interest accrues first, then dividends.
- [x] **Data:** read lazily per held symbol from `TRADING_DATA_DIR`
  (`Panel_runner.input.data_dir_fpath`) via `Corporate_actions.read_dividends`
  (#3158), cached per run; the snapshot warehouse is untouched.
- [x] **Metrics (armed only):** `DividendIncomeTotal`, `DividendPaidShortTotal`,
  `DividendSkippedNoAmountCount`, `DividendMissingFileCount`.
- Library: `trading/trading/simulation/lib/dividends/`; combinator
  `trading/trading/simulation/lib/cash_credits.ml`.
- Verify: `dune runtest trading/simulation/test/dividends`,
  `dune runtest trading/simulation/test` (`test_dividend_sim`),
  `dune runtest trading/backtest/test` (`test_cash_yield_overlays`).
- [ ] Paired pre-registered 3-salt 26y A/B with both `cash_yield` and
  `dividend_crediting` (implementation check ≈ +0.24 log interest, ≈ +0.13 log
  dividends; read the missing-file / skipped counts for coverage).

## 2026-10-05 — default-off cash yield on positive cash + T-bill series (#3137 part 1)

- [x] **`cash_yield` / `cash_yield_fee_bp` config fields** (`No_yield` default
  = exact no-op, 10 bp fee). `Constant pct` or `Series path`; net rate
  `max 0 (rate - fee)`, ACT/360 simple daily on every calendar step from the
  measurement-window start (no warmup accrual), before fills and the strategy
  call. Base = cash net of long-margin debit and short proceeds, floored at 0.
  Reported as metric `CashInterestTotal` (absent at the default). Sharpe is
  on excess return over the same rate when armed. Library:
  `trading/trading/simulation/lib/cash_yield/`; wiring in `Simulator`,
  `Backtest.Runner` / `Panel_runner` / `Runner_metrics`.
- [x] **Series:** FRED DTB3 committed at `trading/test_data/macro/tbill_3m_dtb3.csv`
  (1954-01-04 → 2026-10-02). Refresh:
  `curl -sSL 'https://fred.stlouisfed.org/graph/fredgraph.csv?id=DTB3' -o trading/test_data/macro/tbill_3m_dtb3.csv`.
  A date before the series start fails the run (Status error).
- [x] Dividend crediting (part 2, `feat/dividend-crediting`): see the 2026-10-06 entry above.
- [ ] Paired pre-registered 3-salt 26y A/B (implementation check ≈ +0.24 log).
- Verify: `dune runtest trading/simulation/lib/cash_yield/test`,
  `dune runtest trading/simulation/test` (`test_cash_yield_sim`,
  `test_sharpe_excess`), `dune runtest trading/backtest/test`
  (`test_cash_yield_overlays`).

## 2026-09-26 — stop-raise counting fixed in `trades.csv` (#2974, reporting only)

- [x] **`n_stop_raises` off by one.** The simulator's `EntryComplete` carries no
  stop, so `Stop_log` booked the first raise as the install (`entry_stop` blank
  on 724/724 rows of `f2-fills-faithful-s0-v11`). The strategy's entry-audit
  event now books `installed_stop` via `Stop_log.record_installed_stop`
  (wired in `Trade_audit_recorder.of_collector ?stop_log`), and a stop-less
  `EntryComplete` no longer erases it.
- [x] **`Entered_tightening` moves counted.** The tightened level IS enforced
  (the trigger check reads `stop_states`, not `risk_params`); only the log
  missed it. `Weinstein_strategy.Stop_move_capture` diffs `stop_states` around
  `Stops_runner.update` and reports each transition-less move through the new
  `Audit_recorder.record_stop_move` → `Stop_log.record_stop_move`.
- No transition changes; trade decisions untouched. Expected column moves in
  `trades.csv`: `entry_stop` (now filled), `exit_stop` (filled for never-raised
  trades; the tightened level where one applied), `max_stop`, `n_stop_raises`.
- Verify: `dune runtest trading/backtest/test` (`test_stop_log`,
  `test_trade_audit_recorder`) and `dune runtest trading/weinstein/strategy/test`
  (`test_stop_move_capture`).

## 2026-09-26 — weekly trailing-stop decisions in `trade_audit.sexp` (#2977)

- [ ] **Per-position stop-decision record (observability only; awaiting the
  first build + QC).** New `Weinstein_stops.Stop_decision`
  (`trading/trading/weinstein/stops/lib/stop_decision.{ml,mli}`): a pure
  classifier over the `(before, after, event, bar, ma)` of one
  `Weinstein_stops.update` call — reasons `Raised`, `No_correction_yet`,
  `Correction_not_recovered`, `Anchor_not_fresh`, `Cycle_stalled`,
  `Seeded_trailing`, `Entered_tightening`, `Tightened_ratchet`,
  `Tightened_hold`, `Stop_hit`, `Other_hold`, plus stop before/after, state,
  `correction_count`, the trend/correction extremes the cycle test read, and
  the MA, the cycle `candidate` and `correction_count_before` (0 = seed-anchored
  cycle). `Stops_runner.update ?on_stop_decision` emits one per held position
  per advance, after the fold (via `Stop_decision_capture`); `Audit_recorder.record_stop_decision` →
  `Trade_audit.record_stop_decision` appends it to the position's
  `audit_record.stop_decisions` (`[@sexp.list]`: absent when empty, old files
  parse), collapsing each run of same-ISO-week holds to its latest row
  (`Stop_decision.push`, no look-ahead, holiday Fridays covered). Always-on;
  ~1 hold row per held position-week plus the rare decisions.
  - Answers #2974 (faithful 8 % rule vs defect) without a replay.
  - Tests: `weinstein/stops/test/test_stop_decision.ml` (seed-anchored first
    raise + pullback-driven second raise, steady advance → `No_correction_yet`,
    `Anchor_not_fresh`, stalled under both anchor-reset settings, `Stop_hit`,
    tighten → ratchet → hold, short side, `is_hold`, sexp round-trip);
    `weinstein/strategy/test/test_stop_decision_capture.ml` (every advance,
    siblings, sink changes no transition/state on holds and on a raise);
    `backtest/test/test_trade_audit.ml` (merge into entry row, no-entry drop,
    holiday-week collapse, round-trip, empty omitted).
  - Verify: `dune runtest trading/weinstein/stops trading/weinstein/strategy
    trading/backtest`; goldens must stay bit-identical (pending dispatcher run).

## 2026-09-24 — weekly-start sweep: end-date guard + dropped cells in the report (#2915 parts 2-3)

- [x] **`sweep_weekly_start` no longer annualizes over dead days past the last
  bar, and dropped cells are visible in the `.md` report.** New module
  `trading/trading/backtest/sweep_weekly_start/lib/end_date_guard.{ml,mli}`:
  `resolve_coverage` compares the requested `end_date` with the symbol's last
  CSV bar; when the gap exceeds `max_end_date_gap_days` (config field, CLI
  `--max-end-date-gap-days`, default `default_max_end_date_gap_days = 7`) the
  sweep **clamps** every cell to the last bar (the Monday window trails it) and
  the report header carries a loud `WARNING -- END DATE CLAMPED` block naming
  both dates, the gap and the tolerance. The header always records
  `Last bar:` and `Dropped cells: N`; a `## Dropped cells` section lists each
  dropped Monday with its reason. `sweep_result` gains `coverage` +
  `dropped_cells` (`[@sexp.option]` / `[@sexp.list]`, so pre-#2915 goldens
  still parse); `run_one` now returns `(cell, dropped_cell) Result.t`.
  - Clamp chosen over fail so the scheduled workflow keeps producing a report;
    no workflow change needed (default tolerance applies).
  - Tests: `sweep_weekly_start/test/test_sweep_weekly_start.ml` (truncated CSV
    fixture → clamped + annotated; full-coverage fixture → no annotation;
    tolerance boundary 7 vs 8 days; dropped count/section rendered, including
    with zero surviving cells; sexp round-trip). Mutation: guard forced to
    `false` → 4 of 18 tests red.
  - Verify: `dune runtest trading/backtest/sweep_weekly_start`.
  - Part 1 (refresh SPY bars past 2026-05-01) stays open for ops-data.

## 2026-09-08 — `validator_diff.exe`: the validator's Invariant counts become a cross-arm gate (#2730 ask 2)

- [x] **A cell whose validator Invariant counts differ from its comparator's is
  now mechanically refusable.** `post_run_validator_cli.exe` is report-only and
  every experiment chain writes one report per arm, but nothing compared those
  reports to each other — so the item-3 stop-width surface ran a null arm at
  `V6 = 0` against a map arm at `V6 = 6` twin-position violations, and ~$764k of
  that arm's realised delta was one instrument held twice under two tickers.
  Nobody saw it until QC read the two `.md` files side by side (PR #2728).
  - **Where:** `trading/trading/backtest/validation/lib/validator_diff.{ml,mli}`
    (pure over `Validator_types.report` — selection, per-check counts, specimen
    deltas, table rendering) + `bin/validator_diff.ml` (the CLI, which turns
    `Validator_diff.agreed` into an exit code). Tests:
    `test/test_validator_diff.ml` (13 cases) +
    `trading/devtools/checks/validator_diff_exit_codes_smoke.sh` (the CLI's
    8-case exit-code matrix, wired into `dune runtest`).
  - **Incantation** (no sibling chain template exists under `dev/scripts/`, so
    this is the record; also in `validator_diff.mli`'s header):
    ```sh
    dune exec trading/backtest/validation/bin/validator_diff.exe -- \
      -check V6 \
      -report null=<results>/a0-...-validator.sexp.sexp \
      -report map=<results>/a1-...-validator.sexp.sexp
    ```
    Exit 0 = every selected check agrees; exit 1 = they differ, and the tool
    prints the `check | label... | verdict` table plus the specimens present in
    one report and not another. Exit 2 = the reports could not be read or
    compared (bad `-report LABEL=PATH`, a missing or malformed report file,
    fewer than two reports, or a selected check id missing from one report —
    never a silent pass).
    `-check V6` **is the paired-read gate**, and the form to run: V6 (twin
    positions) is the check that carries instrument-set identity. Dropping it
    audits every Invariant, and the per-trade ones — V7 (virgin-territory bars),
    V12 (installed-stop distance), V13 (bar/price bounds) — follow the trade
    list, so they move benignly whenever a lever holds a different set of
    trades. On the fixture pair below all three differ (V7 54/66, V12 16/21,
    V13 152/147) alongside V6, so the bare form is the wider audit, not the
    gate. `-severity all` widens further still, to `Expectation` checks (off by
    default: an Expectation count moves legitimately with the lever).
  - **Verify:** `dune runtest trading/backtest/validation/test`, and against the
    committed fixtures —
    `dev/experiments/stop-width-by-state-2026-09-08/results/a0-breadth-on-null-s0-validator.sexp.sexp`
    vs `a1-map-neutral8-s0-...` exits 1 and names all six twin pairs
    (AABA/YHOO, BFX/NLS, DOC/HCP_old, AORT/CRY_old, BB/BBRY, AZN/AZN_old); the
    a0 report against itself exits 0.
  - The rule is written up as check 8 in
    `.claude/rules/mechanism-validation-rigor.md` and step-2 item 8 of
    `.claude/skills/screen-rigor/SKILL.md`.
  - `behavioral_qc: NEEDS_REWORK at a7c10fcc4 (CP4-a read-failure exit code,
    CP1-a N-ary, CP1-b -check V6 in the docs, CP4-b empty-selection) →
    addressed in rework 1`. CP4-a was a live defect: `Sexp.load_sexp` raised on
    a missing or malformed report and the uncaught exception exited **1** (the
    "arms differ" code) rather than the documented 2; it now flows through the
    `Result` path, pinned by the exit-code smoke check above. CP1-a added two
    three-arm tests (both go red under a `List.take reports 2` mutation of
    `compute`). CP1-b put `-check V6` in every documented incantation. CP4-b
    corrected `compute`'s empty-selection docstring example (an unknown `-check`
    id reaches `NotFound`, not that branch) and pinned the reachable route
    (reports carrying only `Expectation` checks under the default).
  - **Not in scope (still open on #2730):** ask 1's `_v10dedup` vintage rebuild
    and ask 3's re-run of the item-3 surface on the deduped warehouse.

## 2026-09-08 — the rename-twin dedupe pass reaches the vintage-rebuild builder (#2730)

- [x] **`build_snapshots.exe` now exposes `-dedupe-rename-twins` (+ the five
  `-twin-*` tuning flags), so the builder the vintage warehouse rebuilds
  actually use can drop rename-twin duplicate legs.** The flags existed only on
  `build_scenario_snapshots.exe`; `dev/experiments/warehouse-rebuild-2026-09-06/rebuild2.sh`
  runs `build_snapshots.exe`, so the clean `_v7mark` vintages still index
  NLS/BFX, BB/BBRY, AABA/YHOO, DOC/HCP_old, AORT/CRY_old, AZN/AZN_old,
  LANC/MZTI, HPT/SVC — one instrument under two tickers with bar-for-bar
  identical OHLC. A backtest holding both legs double-counts the position
  (~$764k of duplicated P&L on the `a1-map-neutral8-s0` arm, `V6 INVARIANT 6
  violations`), and the effect scales with any stop-width lever that keeps the
  second leg alive longer. Same builder-flag gap as the splice flags in #2711.
  - **Where:** new shared library
    `trading/trading/backtest/snapshot_warehouse/twin_pass.{ml,mli}`
    (`trading.backtest.twin_pass`) holds the I/O shell around the pure
    `Twin_detector` — bar loading + windowing, the `rename_twin_report.txt`
    sidecar write, and the `Twin_pass.params` CLI flag block. Both builders now
    call the same code: `Build_runner.build` gained `?twin_config` and runs the
    pass before its per-symbol loop, `build_snapshots.ml` threads
    `Twin_pass.params` into it, and `build_scenario_snapshots.ml` deleted its
    private `_load_twin_series` / `_dedupe_symbols` / `_write_twin_report` copy
    plus its 30-line duplicate flag block and threads `~twin_config` through.
  - **Default-off, byte-identical.** `?twin_config` defaults to
    `Twin_detector.Config.default`, whose `enabled = false`; `Twin_pass.run`
    then reads no bar, writes no file, and returns its input symbol list
    unchanged. Every existing caller, test and warehouse build is unaffected
    until a build passes `-dedupe-rename-twins`
    (`.claude/rules/experiment-flag-discipline.md` R1).
  - **`-incremental` rule (the decision this PR had to make).** A twin-dropped
    symbol is absent from the run's entries, so the #2669 merge would carry its
    pre-run manifest entry forward and the warehouse would keep indexing the
    duplicate the pass just removed. Chosen behaviour: **exclude twin-dropped
    symbols from the carry set** rather than refuse the flag combination — a
    deduping rebuild removes them from the index whether or not `-incremental`
    is set. Their `.snap` files may remain on disk but the manifest is the only
    index (`Bar_source_resolver` enumerates from it), so an unindexed file is
    served to nobody. Documented in `build_runner.mli` §"`twin_config` with
    `incremental`".
  - **One ordering change, documented.** With `-detect-splices` *and*
    `-dedupe-rename-twins` both armed on `build_scenario_snapshots.exe` — a
    combination no committed script uses — the splice scan now runs before the
    twin comparison rather than after, so the twin detector sees only splice
    survivors. The dependency is one-directional: twin→splice is inert (the
    splice scan is within-symbol, so a smaller input set cannot change any
    surviving symbol's verdict), while splice→twin **can** change which legs
    survive — dropping a symbol that bridged a twin component splits that
    component, so a previously-dropped leg survives. Both flags default off and
    no committed script arms the pair. Noted in that module's header docstring.
  - **Tests:**
    `trading/analysis/scripts/build_snapshots/test/test_build_runner_twins.ml`
    (4 end-to-end cases through the real builder against real CSVs: the default
    disabled config indexes every symbol and writes no sidecar; an armed config
    drops the losing leg from the manifest; the sidecar names the survivor and
    the dropped leg; an incremental rerun over a warehouse built without the
    pass removes the dropped leg from the merged index), plus
    `trading/trading/backtest/snapshot_warehouse/test/test_twin_pass.ml`
    (2 direct `Twin_pass.run` cases pinning the survivor guard: a symbol with no
    CSV, and a symbol whose bars all fall outside the window, both survive the
    armed pass in input order without changing the twin verdict). Verify:
    `dev/lib/run-in-env.sh dune runtest analysis/scripts/build_snapshots/test/ trading/backtest/snapshot_warehouse/test/`.
  - `behavioral_qc: NEEDS_REWORK at 557fdaec2 (CP4: missing-CSV survivor guard
    untested) → addressed in rework 1`
  - **Not in scope here:** issue #2730 ask 2 (make V6 a *gate* for paired
    comparisons) and ask 3 (rebuild the three vintages as `_v10dedup` and
    re-base the item-3 surface). This PR only makes the rebuild path capable of
    deduping.

## 2026-09-08 — `-incremental` no longer clobbers the warehouse manifest (#2669)

- [x] **`build_snapshots.exe -incremental` now MERGES its entries into the
  existing `manifest.sexp` instead of replacing it.** The final manifest write
  in `Build_runner.build` constructed the manifest from this run's entries
  alone, so a run over a subset universe deleted every other symbol from the
  index. Observed by the maintainer 2026-09-04: a one-symbol top-up
  (`GSPC.INDX`) against a freshly built 2,208-symbol vintage warehouse reported
  `wrote 1 entries`, leaving an index naming only `GSPC.INDX` while all 2,208
  `.snap` files sat untouched on disk. `Bar_source_resolver` enumerates symbols
  **from the manifest**, so the warehouse read as empty to every runner.
  - **Resolution (a) — merge, not refuse.** `-incremental` is documented as a
    *skip* optimisation, and the per-symbol checkpoint already upserted via
    `Snapshot_manifest.update_for_symbol`; only the final write replaced. The
    fix makes the final write agree with the checkpoint. Refusing a
    non-superset universe (the issue's alternative) would break the top-up that
    motivated the report, so a non-superset run **warns** instead.
  - **Where:** `trading/analysis/scripts/build_snapshots/build_runner.{ml,mli}`
    — `_carry_candidates` / `_carried_entries` / `_log_carry_forward`, applied
    between `_finalize_entries` and `_write_final_manifest`. The run's entry
    wins on a symbol collision (no duplicates, no stale rows); a carried entry
    whose `.snap` is gone is dropped (a stale index row would fail the closing
    verify); the pre-run manifest is dropped whole on a `schema_hash` mismatch
    (its files carry another indicator set's columns). Both drops are logged.
  - **Non-incremental path untouched.** `existing` is read only when
    `incremental` is true, so a full rebuild reads no pre-run manifest, carries
    nothing, and still *replaces* the index — which remains how an operator
    prunes symbols the warehouse should no longer carry. Pinned by
    `test_full_rebuild_still_replaces_the_index`.
  - **`dev/scripts/build_broad_snapshot_incremental.sh` needs no change** — it
    always passes the full universe and relies on `timeout` to end a cron
    window, so its resumes were already superset runs; it simply benefits when
    a window is pointed at a different universe file.
  - **Marker-split log follows the merge.** `_log_marker_split` moved out of
    `_finalize_entries` and now runs on `carried @ entries`, so the
    `"N marked, M survivors (of K symbols)"` line describes the manifest the
    build actually wrote. Left where it was it reported `of 1 symbols` on a
    top-up that wrote 3 — and that line is what an operator reads to sign off a
    delisting rebuild. `progress.sexp` and `terminal_runs.csv` stay run-scoped
    (a carried entry did no work this run); the `.mli` says which is which.
  - **Tests:**
    `trading/analysis/scripts/build_snapshots/test/test_build_runner_incremental.ml`
    (5 end-to-end cases: a top-up keeps the existing symbols *and* logs the
    merged marker split; a subset rebuild neither drops siblings nor duplicates
    itself; a full rebuild still replaces; a carried entry whose `.snap` is gone
    is dropped so the closing verify still passes; a cross-schema pre-run
    manifest is refused whole). Verify:
    `dev/lib/run-in-env.sh dune runtest analysis/scripts/build_snapshots/test/`.
    Non-vacuous, each reverted individually: deleting the three-line merge in
    `build` turns the first two RED (`List length (1) does not match matchers
    length (3)` / `(2)`) and leaves the third GREEN; dropping the
    `Sys.file_exists` filter makes the stale-`.snap` case exit 3 on the closing
    verify; dropping the `schema_hash` comparison makes the cross-schema case
    carry all 3 symbols; moving the marker split back inside `_finalize_entries`
    makes the top-up case read `of 1 symbols` against a 3-entry manifest.
  - **Durable record reconciled.**
    `dev/agent-memory/project_build_snapshots_incremental_clobbers_manifest.md`
    (and its line in `dev/agent-memory/README.md`) carried "never top up with
    `-incremental`" as a live rule; both now mark it superseded by this PR while
    keeping the manifest-vs-`.snap` count tripwire and the superset-rebuild
    recipe, which are still correct.

## 2026-09-03 — empty measurement window no longer crashes the runner (#2632)

- [x] **`Runner.run_backtest` on a window with no trading day now raises a
  typed, documented `Window_filter.Empty_measurement_window` instead of a raw
  stdlib `Invalid_argument "List.last"`.** `_assemble_result` read the run's
  final equity as `(List.last_exn steps).portfolio_value`; when the requested
  window contained no trading day that killed the process with no indication of
  which window was at fault. `.github/workflows/weekly-start-sweep.yml` maps a
  BAH cell over every Monday in a trailing 3-year window with `end_date`
  floating at the run date, while the committed SPY bars stop at a fixed floor
  (`2026-05-01` at time of writing) — so every Monday past the floor is
  unmeasurable, and **one such Monday aborted the entire sweep**. The workflow
  had failed ≥16 consecutive scheduled runs, back to 2026-05-18. No committed
  golden produces an empty step list, which is why CI never caught it.
  - **New module** `trading/trading/backtest/lib/window_filter.{ml,mli}` — owns
    the whole measurement-window-restriction family lifted out of `runner.ml`:
    `is_trading_day`, `of_steps` (the two step views + final equity, with the
    guard), `round_trips_in_window`, and the four `filter_*_in_window` drops
    plus `filter_stale_holds_in_window`. `Runner` re-exports the five that were
    already public, so `Result_writer` / `test_runner_filter` are untouched.
  - **Headroom, not a limit bump.** `runner.ml` was at exactly 500 lines — the
    `@large-module` hard limit — so adding a guard would have redded the build.
    Per `.claude/rules/code-health-discipline.md` the fix is the paired
    extraction above (500 → 426), not a `HARD_LIMIT` bump or a new marker.
  - **Behaviour on a non-empty window is bit-identical** — `List.last_exn` →
    `List.last` with a `Some` branch that reads the same field. Every golden
    and every existing test is unchanged.
  - **Caller-side:** `Sweep_weekly_start_lib.run_one` now returns `cell option`
    and returns `None` (with a stderr line naming the skipped date) for the
    degenerate case, so `run` drops that Monday via `List.filter_map` and every
    other cell still completes. Only `Empty_measurement_window` is caught; any
    other exception still propagates. Fabricating a flat 0%-return cell was
    rejected — it would drag the sweep's median / mean / stddev toward zero
    while looking like a measurement.
  - `sweep_weekly_start_lib.{ml,mli}` crossed the 300-line soft limit with the
    above, so its data model moved to
    `trading/trading/backtest/sweep_weekly_start/lib/sweep_types.{ml,mli}`
    (`include`d / `include module type of`'d back, so no caller changes).
  - **Tests:** `trading/trading/backtest/test/test_window_filter.ml` (unit —
    both empty shapes, the payload's two step counts, and three pins that the
    non-empty path is unchanged) and `test_runner_empty_window.ml` (end-to-end
    through `run_backtest` **and** through `Sweep_weekly_start_lib.run_one`, on
    a 2035 window that no data refresh can ever make non-empty).
  - **Change-detector evidence.** With the guard reverted to `List.last_exn`,
    `test_window_filter.exe` exits 1 (4 of 6 failures, one reporting
    `Invalid_argument("List.last")` by name) and `test_runner_empty_window.exe`
    exits 1 (both cases). With the guard restored both exit 0.
  - **Verify:**
    `dev/lib/run-in-env.sh dune runtest trading/backtest/test` and
    `dev/lib/run-in-env.sh sh devtools/checks/linter_file_length.sh`.
  - **QC rework iteration 1 (2026-09-03).** qc-behavioral CP4 found both
    `run_one` guard claims unpinned: widening the handler to
    `| exception exn ->` (a one-token edit that leaves the body byte-identical)
    and suppressing `_warn_skipped_cell` each left every suite at exit 0. Added
    `test_sweep_run_one_propagates_a_genuine_failure` — drives a genuine
    non-window failure through `run_one` via a sector map whose only symbol is
    `""` (rejected by `Csv_storage.create` inside the panel build, so it fails
    before the window is ever judged) and asserts it propagates rather than
    becoming `None`. Extracted the warning's text into the pure
    `Sweep_weekly_start_lib.skip_message` and pinned it with
    `test_skip_message_names_the_cell_and_the_reason`. Mutation-verified: the
    widened handler and a date-less `skip_message` each turn the suite RED; the
    `eprintf` side effect itself remains unasserted (the message content is
    what the test defends).
  - **Not fixed here:** the other multi-window callers
    (`Walk_forward_executor`, `Rolling_start_runner`, the grid/Bayesian tuner
    evaluators) still abort a whole sweep on a degenerate fold — they now get a
    diagnosable exception instead of `Invalid_argument`, but none of them
    catches it. Also unfixed: the sweep's SPY bars are ~4 months behind the
    floating `end_date`, which is what makes the degenerate cells appear at all
    (an `ops-data` refresh, not a code fix).

## 2026-08-25 — incremental `trades.csv` streaming (#2502)

- [x] **`trades.csv` is now written incrementally during a run.** Previously
  every artefact was written in one shot by `Result_writer.write` at scenario
  end, so mid-run the output directory held only `progress.sexp` — and a
  crash/OOM (which `.claude/rules/container-capacity-scheduling.md` documents
  as a silent, recurring failure on multi-hour arms) lost the arm's entire
  trade record. Closed round-trips now land on disk every N Friday cycles, on
  the same cadence as `progress.sexp`.
  - **New module** `trading/trading/backtest/lib/trades_stream.{ml,mli}` —
    owns the *sole* definition of the `trades.csv` header + row renderer
    (moved out of `result_writer.ml`) plus an incremental appender. Both the
    one-shot `write_all` (what `Result_writer.write` calls) and the streaming
    path render rows through the same private function, so the mid-run and
    end-of-run row formats cannot drift.
  - **Lifecycle owner** `Result_writer.with_trades_stream` — opens the stream,
    yields a `Panel_runner.step_hook_setup` for `Runner.run_backtest`'s new
    `?on_step_setup`, and closes on return or exception. It builds each flush's
    batch with `Runner`'s own in-window filters, so "in window" has one
    definition for streamed and finalised rows alike.
  - **Plumbing**: `Runner.run_backtest ?on_step_setup` →
    `Panel_runner.run ?on_step_setup` (bound to the run's recorders) →
    `Panel_step_loop.run_simulator_with_gc_trace ?on_step`. Omitting the hook
    is bit-identical to the pre-#2502 loop.
  - **`scenario_runner`** wraps every scenario in `with_trades_stream` at the
    scenario's `progress_every` cadence. Always on; no new flag.
  - **Completed-run contract unchanged.** `Result_writer.write` still truncates
    and rewrites `trades.csv`, so a run that finishes produces exactly the bytes
    it did before. Pinned twice: a unit test comparing a streamed-then-finalised
    file against a virgin `write_all`, and an end-to-end test doing the same on
    the smoke scenario's real result.
  - **Two accepted mid-run differences** (documented on `Trades_stream`):
    streamed rows carry no `position_id` (the simulator only publishes
    `order_position_links` on its terminal `run_result`), and batch row order is
    `(exit_date, symbol, entry_date)` rather than the extractor's per-symbol
    grouping. The end-of-run rewrite restores both.
  - **Consequence to know:** `trades.csv`'s presence no longer implies a run
    finished. The completion sentinel is unchanged — `actual.sexp` under
    `scenario_runner` (it writes a `crashed = true` sentinel on an exception),
    `summary.sexp` under `backtest_runner.exe`.
  - Verify: `dune build && dune runtest` (10 cases in
    `trading/trading/backtest/test/test_trades_stream.ml`, incl. the
    Runner→Panel_step_loop wiring pin and the byte-identity check).
- [x] **Fixed (#3437): `Trade_audit_report` row `side` fell back to `Long` with no audit record.** Now derived from `trade.side` (Buy->Long, Sell->Short); pinned by `row side falls back to trade side when unmatched` in `test_trade_audit_report.ml`.
- [x] **Follow-up (done, #3495): `backtest_runner.exe` now streams `trades.csv` when `--progress-every` is set.** Only
  `scenario_runner` is wired. The binary already parses `--progress-every`;
  wrapping its `run_backtest` call in `Result_writer.with_trades_stream` is
  ~5 lines and would cover ad-hoc long runs launched outside the catalog.
- [x] **Follow-up (done, #3497): both `with_trades_stream` call sites now share `Result_writer.with_optional_trades_stream`, pinned in `test_trades_stream.ml` (None -> no hook/no file; Some -> hook + streamed rows). Residual: that each binary still *calls* the helper is unpinned (needs the binary driven); dropping the Some branch or the helper fails a test.**
  (Original note:) the `scenario_runner` call site itself was not pinned by a
  test. The `Result_writer → Runner → Panel_runner → Panel_step_loop` chain is
  (`test_trades_stream.ml`), but nothing fails if the `with_trades_stream`
  wrapper is deleted from `scenario_runner.ml` — that would need the scenario
  binary driven under test.

## 2026-08-23 — observability instrumentation (#2486, #2490)

- [x] **Stop-ratchet columns on `trades.csv` (#2486)** — `Stop_log.stop_info`
  gained `max_stop : float option` (most-protective level ever installed —
  running max for a long, running min for a short) and `n_stop_raises : int`
  (count of `UpdateRiskParams` installing a strictly-more-protective level).
  Before this, every `UpdateRiskParams` overwrote `pos_current_stop`
  (`stop_log.ml:99-106`) and the intermediate levels were destroyed, so
  `trades.csv` could not distinguish "the trailing ratchet never moved" from
  "it ratcheted five times and then a rescale gave the ground back" — which
  is exactly the question #2486's fallback-stop-freezes-the-ratchet
  hypothesis asks. Both surface as two columns **appended** at the end of
  `trades.csv` via `Trade_context` (empty cell when no stop-log record
  joined; `n_stop_raises` stays `None` rather than `Some 0` so "never moved"
  and "no record" stay distinguishable).
  Side comes from the position's `CreateEntering` transition, defaulting to
  `Long`. The comparison is **strict**, which is what makes split adjustments
  safe: a split rescales price and stop downward together, so the post-split
  level is strictly *less* protective for a long and cannot inflate the
  count, while a genuine ratchet after the split still counts (it is compared
  against the already-rescaled level). Documented caveat: `max_stop` is a
  high-water mark over raw installed levels, so on a split-crossing position
  it stays on the pre-split scale while `exit_stop` is post-split.
  No behaviour change — pure observation of transitions the collector already
  saw. Lives at `trading/trading/backtest/lib/{stop_log,trade_context}.{ml,mli}`.
  `trade_context.ml` sat exactly on the 300-line cap, so the two new columns
  would have broken it; the index-bundle construction (`precomputed` + its five
  `_build_*` folds) is extracted to a new
  `trading/trading/backtest/lib/trade_context_index.{ml,mli}` rather than
  raising the limit or adding an `@large-module` marker
  (`code-health-discipline.md`). `Trade_context.precomputed` stays abstract, so
  the public join contract is unchanged; only construction moved, the lookup /
  fallback policy stayed. `trade_context.ml` is now 241 lines.
  Verify: `dune runtest trading/backtest` (six new `Stop_log` ratchet tests,
  two new `Trade_context` join tests, `trades.csv` header pin updated in
  `test_trade_audit_report.ml`).

- [x] **`monster_scan` — offline rule-visible breakout scanner (#2490, #2489)**
  — new read-only exe tree
  `trading/trading/backtest/monster_scan/{lib,bin,test}`, the **left edge** of
  #2490's funnel: it defines the monster universe (step 1 of the issue) from
  the warehouse alone, so the funnel has a denominator before any of the
  in-runner candidate emission below lands. Same shape as the `feature_screen`
  precedent (read-only exe, no strategy config, no goldens).
  Per symbol it loads the `.snap` daily columns via
  `Data_panel_snapshot.Snapshot_columnar`, rescales to the adjusted basis via
  `Snapshot_pipeline.Adjusted_basis`, folds to complete ISO weeks via
  `Snapshot_pipeline.Weekly_prefix` (no new binary parser, no second
  aggregation), then at each week computes **decision-time-only** facts:
  trailing 26w prior high, volume ratio vs the trailing mean, a base-length
  proxy, and the **production** `Stage.classify` — a breakout is
  `close > prior_high && vol_ratio >= 1.5 && Stage2`, i.e. the Weinstein spine
  (`weinstein-faithful-core` items 2-3). The forward run (max close over the
  next 52w) is hindsight **by design** — it is the ex-post monster set the
  issue measures capture against, and it never feeds detection. All four
  thresholds are CLI flags; nothing is hardcoded.
  `--pairs symbol,date` mode emits the same decision-time features at
  requested weeks, which is #2489's two pending dimensions (fill-week volume
  ratio, base length).
  Documented reduction, in the `.mli`: `prior_stage` is `None` at every week
  rather than threaded, because threading it is quadratic per symbol across a
  top-3000 warehouse. It affects only flat-MA disambiguation, not the
  rising-MA Stage-2 weeks the scanner admits.
  Verify: `dune runtest trading/backtest/monster_scan` (10 tests, pure over
  synthetic weekly series — no warehouse fixture committed). Smoke-run against
  `/tmp/snap_top3000_dedup_v5thin_adj`: AAPL 2004-03-05 breakout, vol_ratio
  2.25, +233% over 52w — the real 2004-05 AAPL run, on the adjusted basis.

- [x] **Per-week candidate emission `candidates.sexp` (#2490)** — SHIPPED in
  three PRs against `dev/plans/candidate-emission-2026-08-23.md`. The header
  above this line previously read "designed, **not implemented**"; that was
  stale from 2026-08-23 and is corrected here.
  - **G1** (#2500) — zero-funded Fridays keep their entry-walk decision list.
    New `Backtest.Candidate_log` module + the opt-in `--emit-candidates` gate.
  - **G2** (#2501) — the cascade's own per-phase drops are named, via
    `Screener.long_outcomes` / `short_outcomes` built on the same
    `_long_admission` / `_short_admission` the counters fold, so the named
    trace and `cascade_diagnostics` cannot drift.
  - **G3** (#2533, this PR) — the `Dropped_at_breakout` bucket decomposes into
    the dial that produced each drop. See the entry below.

  Both design decisions from the plan held through implementation and should
  not be relitigated: the capture flag lives on `Audit_recorder.t` (never a
  `Variant_matrix` axis, never routes through `Overlay_validator`, never trips
  `config-default-blast-radius.md`), and the post-held/cooldown candidate list
  is reached by an optional `?on_candidates` callback so the default path
  keeps its exact shape.

- [x] **G3 — per-drop breakout sub-reason (#2533)** — `Dropped_at_breakout`
  was one opaque bucket holding ~93% of all cascade drops, so the funnel
  finding (#2490: the breakout gate kills 51% of book-conformant monsters)
  named no dial to turn. It now carries which gate fired.

  Six sub-reasons, read off the code rather than guessed —
  `Screener.breakout_gate` = `Price_floor | Stage_setup | Breakout_volume |
  Rs_declining | Failed_breakout | Volume_band`. The middle three are the
  decomposition of `Stock_analysis.is_breakout_candidate`, which is itself
  three gates; the outer three are screener-config gates. The **first**
  failing gate in evaluation order is the sub-reason, so counting rows by
  constructor **partitions** the dropped population instead of double-counting
  it — that order is a documented contract and is pinned by a test on each
  side (a candidate failing two gates must report the earlier one).

  Single source of truth on both layers, following the existing
  `failed_breakout_reason` / `passes_failed_breakout` idiom:
  `Stock_analysis.is_breakout_candidate` is now defined as `Option.is_none
  (breakout_candidate_rejection …)`, and `Screener_admission.long_admission`'s
  breakout bit is `Option.is_none` of the gate. Boolean and reason cannot
  drift.

  On disk the change is **additive**: `Candidate_log.cascade_outcome` stays a
  nullary enum and the sub-reason is a `[@sexp.option]` field on `candidate`,
  so this module still parses a pre-#2533 `candidates.sexp` and omits the
  field entirely on rows that have no gate. A payload on `Dropped_at_breakout`
  would have moved the outcome's own sexp shape; a test pins both directions.

  Code health: the addition pushed `screener_admission.ml` past the 300-line
  cap, so the named trace was extracted into a new
  `Screener_candidate_trace` module along the counts-vs-names seam
  (`code-health-discipline.md`: extract, do not raise the limit).
  `Screener` re-exports it, so no caller moved.

  Verify: `dune runtest analysis/weinstein/stock_analysis/test
  analysis/weinstein/screener/test trading/backtest/test` (13 new tests).
  Default-path no-op verified empirically, not just argued: all five smoke
  goldens run on this branch produce `actual.sexp` **byte-identical** to the
  same specs run with the source changes stashed. With `--emit-candidates` on
  `recovery-2023` the bucket splits 11,112 `Stage_setup` / 677
  `Breakout_volume` = 11,789, exactly the `Dropped_at_breakout` count — the
  partition claim, measured. The other four constructors emit zero there
  because their gates sit at their no-op defaults, which is what the `.mli`
  says to expect.


## 2026-08-13 — trade-audit join keyed by position_id (closes the 51%-loss join)

- [x] **`Trade_context` joins on `position_id`, not date proximity** —
  `_lookup_audit_for_trade` matched an audit record to a round-trip by
  `(symbol, entry_date)` with a 7-day-before fallback. Measured on a real
  288-trade async-ticket run, **147 rows (51%) lost the join**: all four
  audit-derived `trades.csv` columns (`entry_stage`,
  `stop_initial_distance_pct`, `position_id`, `stop_fill_distance_pct`) were
  empty on exactly the same rows — one join failing, not four emission bugs.
  For all 147 the symbol had audit records, all of them preceded the fill, and
  none was within 7 days (mean gap to the nearest prior record **96.7 days**,
  max **1322**). Widening the window is the wrong fix: at that spacing "most
  recent record within the window" stops identifying a unique decision, so a
  re-screened symbol would silently attach the *wrong* record. An empty column
  is visible; a wrong one is not.
  The key existed on both sides but was dropped in the middle — audit records
  carry `entry.position_id` and the simulator carries an `(order_id,
  position_id)` link per generated order, but `Round_trip_pairing.trade_metrics`
  had no position id. Fix threads it end to end: `Fill_router.links` now owns
  both link lifetimes (the in-flight set it routes on, plus a run-scoped
  archive), the archive is snapshotted onto
  `Simulator_types.run_result.order_position_links`, `extract_round_trips`
  takes `?order_links` and stamps `position_id` on each round-trip from its
  **entry** leg's `order_id`, and `Trade_context` prefers that id. The
  date-proximity path is retained verbatim as the fallback for round-trips
  with no id, so nothing that worked before regresses.
  Also retires the "ticket-age-at-FILL is structurally capped at ~1 week"
  caveat in `Ticket_lifecycle` and `Execution_faithfulness` — that cap was
  circular, an artifact of this very 7-day window rather than a property of
  the tickets. **The 51 ladder-v4 / nearfloor spec headers still carry the
  caveat and are deliberately left alone**: they are the committed record of
  what a given experiment knew when it ran, so editing them would rewrite
  provenance rather than correct it. Read any ticket-age figure produced
  before #2317 as truncated at the join window, whatever its header says.
  (`grep -rn "structurally capped"` lists them, under
  `trading/test_data/backtest_scenarios/experiments/ladder-v4-async-ticket-2026-08-10/`,
  `dev/experiments/ladder-v4-small-deterministic-2026-08-12/specs/`, and
  `dev/experiments/nearfloor-302-6y-2026-08-13/specs/`.) Lives at
  `trading/trading/simulation/lib/{fill_router,round_trip_pairing,simulator}.ml`
  + `trading/trading/backtest/lib/trade_context.ml`.
  **Reporting-only — no strategy-behaviour change.** `goldens-small` 3/3 PASS
  and `six-year-2018-2023` reproduces its pinned values exactly (79.1% / 321
  trades / 38.0% win / 19.0% DD). On that run every fill lands **1 calendar day**
  after its decision (max gap 0 beyond that), so the date join already matched
  321/321 — before and after are both 100% there, which is why the goldens are
  bit-identical. The 51%-loss population is the async resting-ticket configs.
  **Verify:** `dune runtest trading/backtest/test/` +
  `dune runtest trading/simulation/test/`, then
  `dune exec trading/backtest/scenarios/scenario_runner.exe -- --dir trading/test_data/backtest_scenarios/goldens-small --parallel 3`.
  PR: `feat/audit-position-id-join`.

## 2026-07-27 — LAPACKE GP-Cholesky failure root-caused and fixed

- [x] **`Bayesian_opt_cholesky` no longer calls LAPACK** — `Tuner.Bayesian_opt:11`
  / `:17` failed with `Failure("LAPACKE: 9")` on some CI runner hosts and passed
  on others, unresolved across four orchestrator runs. Root cause established by
  direct measurement on a reproducing host: the vendored OpenBLAS
  (`/lib/x86_64-linux-gnu/libopenblas.so.0`) mis-detects an
  `Intel Xeon 6973P-C` runner as `Cooperlake` (`OPENBLAS_VERBOSE=2` prints
  `Core: Cooperlake`) and dispatches AVX-512 kernels that are wrong on that
  part. Nothing about the kernel matrix was degenerate — at the failure point it
  had **0 non-finite entries, exact symmetry, and a minimum Cholesky pivot of
  1.18e-2**; a textbook OCaml factorisation of the very same matrix succeeded.
  - **Measured defect surface on that host:** `dpotrf ~upper:false` reports a
    spurious non-PD failure for every `33 <= n <= 63` (info code exactly
    `n/4 + 1`, verified across the whole band) — including on `4*I`;
    `dpotrf ~upper:true` returns `info = 0` with a **silently wrong factor**
    (`|LL^T - A| / |A|` ≈ 5-7% for `n >= 33`, 98% at `n = 120`); `dgemm` is wrong
    by 19.5 absolute at `n = 120`; `Linalg.inv` at `n = 120` aborts with
    `double free or corruption`. `OPENBLAS_NUM_THREADS=1` does not fix it (only
    moves the band), but `OPENBLAS_CORETYPE=Haswell|SkylakeX|Zen|Nehalem`
    repairs every probe.
  - **Fix:** the GP Cholesky is now a pure-OCaml unblocked factorisation (same
    recurrence as LAPACK `dpotf2`) inside `bayesian_opt_cholesky.ml`. Switching
    `uplo` was rejected — it would have turned a red test into silent garbage.
    Public signature and the nugget-escalation schedule are unchanged; `k` is no
    longer mutated; failures now name the offending pivot index/value or the
    non-finite entry position instead of surfacing `LAPACKE: <n>`.
  - **Where:** `trading/trading/backtest/tuner/lib/bayesian_opt_cholesky.{ml,mli}`,
    new `trading/trading/backtest/tuner/test/test_bayesian_opt_cholesky.ml`
    (8 cases; 6 fail against the pre-fix implementation on the reproducing host),
    2 new cases in `test_bayesian_opt.ml`. Plan +
    full evidence: `dev/plans/lapacke-gp-cholesky-2026-07-27.md`.
  - **Verify:** `dev/lib/run-in-env.sh dune runtest trading/backtest/tuner/` —
    exits 0 on the host where it previously exited 1, with both originally
    failing tests keeping their assertions intact.

### Follow-up (not this PR) — the OpenBLAS defect is wider than the tuner

Any code path reaching **square** `Mat.dot` at `n >= ~120` or `Linalg.inv` on an
affected runner risks wrong results or a heap-corruption abort. The in-repo
exposure today is small — grepped call sites, not module aliases:

- `trading/trading/backtest/tuner/lib/bayesian_opt.ml` — the only genuinely live
  Owl-linalg consumer. After this PR its remaining calls are
  `Linalg.triangular_solve` (`:124-125`) and the `Mat.dot` inner products in
  `fit_gp`. Both were probed **at the shapes actually issued** — `(1 x n).(n x 1)`
  and `(n x n).(n x 1)` — and are correct to <=2.7e-15 at every n up to 200+.
  The `n >= 120` breakage is the *square* `(n x n).(n x n)` kernel, which
  `fit_gp` never takes. Live, but measured clean.
- `trading/analysis/technical/trend/lib/segmentation.ml` — declares
  `module Linalg = Owl.Linalg.S` and **never calls it**; zero `Linalg.`/`Mat.`/
  `Arr.` call sites beyond the alias. Dead alias, not an exposure.
- `trading/analysis/technical/trend/lib/visualization.ml` — same dead `Linalg`
  alias; its only Owl use is `Mat.of_array _ 1 n` row vectors (`:51-53, 61-62,
  67-68`) feeding `Owl_plplot`. No factorisation, no `inv`, nothing at n >= 33.

So this follow-up is about CI trustworthiness and *future* exposure, not a
currently-broken in-repo call site. Owner: `harness-maintainer` (CI workflows +
`.devcontainer/` are out of scope for this track). Suggested mitigation: export
`OPENBLAS_CORETYPE=Haswell` (or pin a runner image with a known-good OpenBLAS)
and extend the existing `ci.yml` CPU-flag smoke step into an actual numerical
BLAS self-check — `chol(4*I)` at `n = 33` and a square-`dgemm`-vs-naive
comparison at `n = 120` are both one-liners that catch it.

## 2026-07-23 — deep-results headline block (rendered from pinned records)

- [x] **`readme_toplines` deep-headline block + `Deep_headline` module** —
  extends the README regenerator with a SECOND marker-delimited block
  (`<!-- deep-headline:start/end -->`) that renders the heavy multi-decade
  broad-universe results-of-record. Per dispatcher decision, the tool does
  **NOT** recompute these (top-3000 uses an out-of-repo warehouse CI can't
  reach); it renders from a checked-in pinned sexp,
  `dev/backtest/deep_headline_records.sexp` (machine-readable mirror of
  `DEEP_RESULTS.md`). New promoted-bundle 28y record is now the README
  headline: **+8,689% / DD 30.3% / 1,170 trades / 38.4% win / 2000→2026-06-26**,
  scenario `staging-leverf-28y/top3000-2000-2026-rcb-f000.sexp` @ commit
  `6a2d9b426` (PR #2047); Run-D +7,914% row kept as superseded; SPY-TR +706%
  comparator. Standing MTM / realized-vs-MTM / liquidity caveat rendered inline.
  - **Where:** `Deep_headline.{ml,mli}` (records type + sexp load + renderer),
    `Readme_block` refactored to expose generic `render_between`/`upsert_between`
    (the light-block `render`/`upsert` now specialise them — behaviour of the
    light block is unchanged, existing tests untouched), bin renders + upserts
    both blocks (deep above light), all under
    `trading/trading/backtest/readme_toplines/`. Records file + DEEP_RESULTS row
    updated.
  - **Missing-file behaviour:** absent records sexp → deep block skipped with a
    stderr warning (README's existing block untouched), never a crash; a present
    but malformed sexp raises (checked-in data defect). Unit-tested.
  - **Verify:** `dune runtest trading/backtest/readme_toplines/` (8 new
    `test_deep_headline` cases: render/format, marker upsert isolation,
    optional-field dash, load round-trip, missing-file→None, malformed→raise);
    regenerate with `dune exec backtest/readme_toplines/bin/readme_toplines.exe
    -- --readme README.md`.

## 2026-07-12 — trades.csv export-join fix (C2)

- [x] **Key `exit_trigger` + `stop_trigger_kind` by position_id** — the
  trades.csv export sourced `exit_trigger` (and `entry_stop` / `exit_stop`)
  from a symbol-keyed FIFO pop of `stop_info`s while `stop_trigger_kind`
  (via `Trade_context`) resolved position-keyed through the audit record.
  On re-traded symbols the two joins mis-aligned, producing blank and
  contradictory trigger rows (record run: 129 validator-V5 violations; e.g.
  WSM 2017-10-14 `exit_trigger=laggard_rotation` vs `stop_trigger_kind=gap_down`).
  Fix routes both columns through the single position-keyed join
  `Trade_context.stop_info_for_trade`, and appends a trailing **`position_id`**
  column to trades.csv (canonical audit id; join key for the validator's
  audit lookup). No strategy-behaviour change — backtest returns/positions are
  bit-identical; only trigger columns change on re-traded symbols. `position_id`
  is appended last so positional readers (validator fixed indices
  `exit_trigger`=12, `stop_trigger_kind`=16; hold-period/extension analyzers)
  stay valid. Lives at `trading/trading/backtest/lib/{trade_context,result_writer}.ml`.
  **Verify:** `dune runtest trading/backtest/test/` (test_trade_context +
  test_result_writer: new re-traded-symbol per-position join tests) and
  `dune runtest trading/backtest/validation/` (new V5 re-traded-consistent
  fixture). PR: `feat/trades-export-join-fix` — MERGED #1942 (3-gate auto-merge, 2026-07-12 run-2).

## 2026-07-09 — `audit_bars` warehouse corrupt-bar scanner

- [x] **`audit_bars` exe + `audit_bars_detector` lib** — scans a snapshot
  warehouse for MSZ-class corrupt bars (one-day close spike that reverts the
  next day, the ELCO/MSZ delisted-micro-cap artifact class) so a deep
  re-baseline can be data-audited before it is trusted. Implements
  recommendation #2 of `dev/notes/deep-remeasure-364-2026-07-09.md` §"MaxDD
  59.4% is an artifact" (the MSZ 2014 1.90→25.36→1.93 spike-reverts that
  produced a phantom +$3.3M NAV spike and a fake 59.4% MaxDD). Lives at
  `trading/trading/backtest/snapshot_warehouse/audit_bars/{lib,bin,test}/`,
  alongside `dump_snap`. Pure detector (`Audit_bars_detector.detect`) is
  unit-tested (OUnit2 + Matchers): catches the MSZ shape, ignores a
  sustained/non-reverting move, ignores high-priced names above the ceiling,
  handles window-edge + last-bar cases. All four thresholds (`--spike-mult`
  `--median-window` `--revert-frac` `--price-ceiling`) are CLI flags, defaults
  5.0 / 5 / 0.5 / 5.0. **Verify:** `dune build` +
  `dune runtest trading/backtest/snapshot_warehouse/audit_bars/`; acceptance run
  `dune exec .../audit_bars/bin/audit_bars.exe -- /tmp/snap_top3000_1998_2026`
  finds the known MSZ 2014 bars (2014-08-15, 2014-11-11, 2014-12-26, 2014-12-31,
  2015-01-06) — 3797 hits across 81 symbols of 2999 scanned.

## 2026-06-16 — README top-line results module + bin

- [x] **`readme_toplines` lib + bin** — computes four headline numbers over one
  pinned full-history period and writes them into a comment-delimited block in
  the repo-root `README.md`, idempotently regenerable. Lives at
  `trading/trading/backtest/readme_toplines/{lib,bin,test}/`. Pure pieces
  (`Coverage` period-intersection + return math; `Readme_block` marker upsert)
  are unit-tested; the two backtest figures run `Backtest.Runner.run_backtest`
  (CSV mode) on the SPY-only and sector-rotation reference strategies.
  - **Pinned period** (from actual CSV coverage): **1998-12-22 → 2026-06-12**,
    bound by the nine original (Dec-1998) SPDR sector ETFs; XLRE (2015) / XLC
    (2018) are excluded from the period-defining set but still join the sector
    universe mid-run via `Daily_price.active_through`.
  - **Numbers (this data snapshot):** SPY buy-and-hold +888.9% (+8.7%/yr,
    div-adj); BRK-B +1132.4% (+9.6%/yr, div-adj); SPY-only Weinstein +408.0%
    (+6.1%/yr); Sector-ETF Weinstein (k=3, 30wk MA) +528.9% (+6.9%/yr). Both
    Weinstein figures under-return buy-and-hold over this bull-heavy window —
    consistent with the let-winners-run / dodge-drawdown tradeoff
    (`project_edge_is_the_fat_tail`). These are reporting artefacts, not a
    strategy change; no `Weinstein_strategy` edits, no default flips.
  - **Verify / regenerate:** `dune exec
    backtest/readme_toplines/bin/readme_toplines.exe -- --readme README.md`
    (dune root `trading/trading`, run in the dev container). `--check` is a
    CI-friendly drift check (non-zero exit when the block is stale).
  - Plan: `dev/plans/readme-toplines-2026-06-16.md`.

## 2026-06-13 — `suppress_warmup_trading` default flipped false→true (measurement-correctness BUGFIX)

- [x] **Flipped the default `false→true` per USER DIRECTIVE (2026-06-13:
  "measured window = window only").** This is a **measurement-semantics
  correction, not an alpha-mechanism promotion** — so `experiment-flag-discipline`
  R1/R3 (the ledger-ACCEPT gate that governs flipping *alpha* defaults) do
  **not** apply. The directive: a backtest's measured window must contain only
  that window's activity — "a 210-day backtest has trades for 210 days, not 420."
  Warmup exists only to form indicators; trading during it contaminates the
  measured return with pre-window activity / inherited positions. Default-true
  makes the number honest; default-false (legacy "running start") is kept as a
  config escape hatch + searchable axis for reproducing pre-flip baselines and
  measurement experiments.
  - **Note vs the merged experiment:** `dev/experiments/warmup-comparison-2026-06-12/ANALYSIS.md`
    concluded "DO NOT FLIP" on a *performance* axis (suppress lowers WF-CV
    Sharpe/return/Calmar — warmup trading is a net-beneficial bull "running
    start"). The user has **explicitly reframed** the flag as a *correctness*
    invariant, where that very "running start" gain is the contamination to
    remove (it belongs to the pre-window period). The two are different
    epistemic objects; the directive governs.
  - **Lives at:** `weinstein_strategy_config.{ml,mli}` (type field
    `[@sexp.default true]` + `default_config` initializer `true`),
    `weinstein_strategy.mli` (mirror field + docstring). Gate code (`Warmup_trade_gate`,
    `panel_runner.ml`) unchanged — only the default value moved.
  - **Live path unaffected (verified):** the gate is wired only in
    `panel_runner.ml` (the backtest path), keyed off the measurement `start_date`,
    and only drops `CreateEntering` transitions dated *strictly before* it. In
    live/forward mode `start_date` = "now" and the strategy never emits entries
    dated in the past, so the gate never fires — default-true is a no-op there.
  - **Re-pin scale: ZERO goldens re-pinned.** Full `dune build && dune runtest`
    passes **exit 0** with the flip. This matches the experiment's
    estimand finding: warmup trading only bites at the **walk-forward fold**
    level (`warmup_start = fold_start − 210d` sits mid-data with warm
    indicators); for a **standalone scenario/snapshot golden**, `warmup_start`
    IS the simulator's first day, so it carries **zero** warmup-built positions
    into measurement → off == on, bit-identical for every golden in the suite.
    (The two `trade #0 differs` log lines are the `Test_determinism` start-shift
    test asserting *expected* divergence — `Ran: 6 tests ... OK`.)
  - **Test:** `test_weinstein_strategy.ml` +1
    (`default_config suppresses warmup trading` pins `default_config.suppress_warmup_trading = true`).
    The existing `warmup_gate` unit tests + the `test_variant_matrix` axis test
    stay green (gate logic unchanged).
  - **Verify:** `dune build && dune runtest` (exit 0, zero golden diffs).
  - **Branch:** `feat/warmup-trading-default-flip`.

## 2026-06-12 — `suppress_warmup_trading` flag (warmup-leak root-fix surface)

- [x] **Default-off warmup-trading gate (P0, PR #1549 A2 follow-up).** Added a
  no-op-default `suppress_warmup_trading : bool [@sexp.default false]` config
  field on `Weinstein_strategy.config` plus a pure runner-side gate
  (`Warmup_trade_gate`) that drops the strategy's `CreateEntering` transitions
  (long and short) dated before the measurement `start_date`. The simulator
  runs from `warmup_start = start_date - warmup_days`, so absent the flag the
  strategy trades during the 210-day warmup window and every backtest inherits
  a warmup-built portfolio at measurement start (the #1549 A2 root cause: the
  2009-06-26 fold's warmup spanned the GFC bottom → portfolio depleted to ~35%
  before measurement opened).
  - **Lives at:** `trading/trading/backtest/warmup_gate/lib/warmup_trade_gate.{ml,mli}`
    (micro-lib `warmup_trade_gate`), wired in `panel_runner.ml`
    `_make_simulator` after `Strategy_wrapper.wrap`.
  - **R1 default-off:** `suppress = false` short-circuits both
    `filter_transitions` and `wrap_strategy` to the identity, so every
    golden/snapshot/scenario decodes (via `[@sexp.default false]`) and replays
    bit-equal. Full `dune build && dune runtest` exits 0 with the flag absent.
    `Backtest.Fold_health` signatures fire exactly as before (terminal facts
    unchanged with the flag off).
  - **R2 axis-able (verified):** top-level bool flag, so `Variant_matrix`
    resolves it by sexp name through `Overlay_validator` with no
    overlay-validator change (same mechanism as `neutral_blocks_longs`). Axis
    test added to `test_variant_matrix.ml`
    (`suppress_warmup_trading flag axis expands`).
  - **R3:** not wired into any default config or preset (stays default-off).
  - **Scope:** only new-position entries are suppressed; exits / partial exits
    / risk-param updates / fills are never dropped (warmup-window exit/stop
    handling is never broken).
  - **Verify:** `dune runtest trading/backtest/warmup_gate/` (7 unit tests:
    no-op at false, drop-warmup-entry, inclusive boundary, short-side, never
    drop non-entries, `wrap_strategy` end-to-end both flag states).
  - **Plan:** `dev/plans/warmup-trading-flag-2026-06-12.md`. Branch
    `feat/warmup-trading-flag`.
  - **Next (out of scope here):** the comparison run quantifying how every
    baseline shifts with the flag ON, then walk-forward CV + confirmation grid
    before any promotion (P0 analysis step, `experiment-flag-discipline` R3).

## 2026-06-12 — Fold_health divergence runner wiring (#1557 item 1)

- [x] **`Fold_health.check_divergence` wired into the runner path.** PR #1556
  landed the pure `Stuck_held_positions` finding + `check_divergence`
  (config-thresholded `max_stuck_held_positions`, default 0) but descoped the
  runner wiring — nothing fed it the two position counts. This wires it as a
  tripwire so the finding can fire in real runs (the #1553 THM zombie: portfolio
  held it, strategy state terminally `Exiting`, stop never re-evaluated).
  - **Seam (additive, no core-module edit):** `run_result` gains
    `n_stop_eligible_positions : int` — the count of strategy positions in the
    `Holding` state (still under stop evaluation) at end of run, populated in
    `Simulator._build_run_result` via `_count_stop_eligible t.positions`.
    Threaded through `Runner.result.n_stop_eligible_positions` in
    `_assemble_result`. `Fold_health_runner.open_position_count` counts
    `final_portfolio.positions` (closed positions already dropped, matching the
    `open_positions.csv` per-row semantics); `Fold_health_runner.divergence_findings`
    derives both counts and calls `check_divergence`. `scenario_runner`'s
    `_emit_fold_health` unions the result with the existing `check` findings.
    The divergence bridge lives in its own tiny lib module
    `fold_health_runner.{ml,mli}` — extracted from `runner.ml` so both
    `runner.ml` (493) and `simulator.ml` (500) stay under the 500-line
    file-length hard limit.
  - **Additive / default-0:** a non-empty divergence finding only WARNs to
    stderr + lands in `fold_health.sexp` (same contract as the #1549 signatures
    — never fails the run). On healthy runs every open position is `Holding`, so
    the count equals the open-position count and the check is silent.
  - **Lives at:** `simulator.ml` (+`simulator_types.{ml,mli}`),
    `runner.{ml,mli}`, `fold_health_runner.{ml,mli}` (new), `scenario_runner.ml`.
  - **Tests:** `test_fold_health_runner.ml` (+3, runner path):
    divergence fires through `Fold_health_runner.divergence_findings` on a 2-open/1-eligible
    gap; silent when aligned (2/2); silent when flat (0/0). Existing 12
    `test_fold_health` pure tests + `test_result_writer` / `test_trade_audit_report`
    (result-fixture field added) stay green.
  - **Verify:** `dune runtest trading/backtest/test trading/simulation/test`.
  - **Branch:** `feat/fold-health-runner-wiring`. Links #1557.

## QC

Step 1 (PR #399, merged) — overall_qc APPROVED at e59f8d2 (both prior blockers U6/F1 and the BC4 advisory resolved; `_held_symbols` strategy fix domain-correct).

Step 2 (PR #419, ready for review):
- structural_qc: APPROVED (re-verification at 0381bde, 2026-04-18 run 4) — refactor-only delta from cc4edca6 (trace.ml sentinel→option, dropped `to_string`, simplified parsers; -23 net lines); fmt violation at 73f74c2 fixed by 0381bde.
- behavioral_qc: APPROVED (re-verification at 0381bde, 2026-04-18 run 4) — Trace is pure instrumentation plumbing; Weinstein domain axes remain NA; refactor preserves behavior.
- overall_qc: APPROVED (re-verification at 0381bde)

Step 2 of the scale-optimization plan complete on
`feat/backtest-phase-tracing` (PR #419). Adds a `Backtest.Trace` module
(`trading/trading/backtest/lib/trace.{ml,mli}`) with `Phase.t` (11
variants), a `phase_metrics` record, `record : ?trace -> Phase.t ->
(unit -> 'a) -> 'a`, and `write : out_path -> metrics -> unit`.
`Runner.run_backtest` gains an optional `?trace` argument (default off)
and instruments 5 coarse phases at the runner level: Load_universe,
Macro, Load_bars, Fill, Teardown. Finer-grained wraps for the per-bar
strategy phases (Sector_rank / Rs_rank / Stage_classify / Screener /
Stop_update / Order_gen) require strategy-level instrumentation and are
deferred (see §Follow-up). Step 2 unblocks the separately-tracked Step
3 tier-aware bar loader (`dev/status/backtest-scale.md`) by giving A/B
measurements a commit-stable sexp output format.

Step 1 (merged via PR #399) delivered the two-tier universe for
scenarios. Small-universe pinned at 300 symbols across all 11 GICS
sectors; broad-universe sentinel falls back to the full
`data/sectors.csv`. Goldens reorganised

**Environment note (2026-04-18):** the GHA `dev/lib/run-in-env.sh dune
build @runtest` target fails because the nesting linter reports 49
pre-existing violations (universe_filter, fetch_finviz_sectors, ad_bars)
— none introduced by this PR. `trading/backtest/lib/trace.ml` and
`trading/backtest/lib/runner.ml` are clean under the linter. The
pre-flight context said main exits 0; in this container it doesn't. The
PR's own targeted test command `dune runtest trading/backtest/test/`
passes with 0 warnings and all 19 cases green (10 new Trace tests + 6
Stop_log + 3 Runner_filter). Flagging for QC to confirm this is the
same pre-existing state seen elsewhere and not a regression.

Earlier on 2026-04-17 the per-scenario `unrealized_pnl` range pin landed
(feat/metrics-scenario-unrealized-pin, follow-up to merged #393). Before
that: UnrealizedPnl=0 bug fixed + CAGR docstring clarified via PR #393.
First experiment (stop-buffer) complete and REJECTED on golden — see
§Completed. Framework formalization still open; support-floor
experiment still blocked on `feat-weinstein` #382.

## Ownership
`feat-backtest` agent — see `.claude/agents/feat-backtest.md`. Owns
experiments + strategy-tuning features (stop-buffer tuning, drawdown
circuit breaker, per-trade stop logging, segmentation-based stage
classifier). Distinct from `feat-weinstein`, which owns the base
strategy code (currently complete).

## Landed (merged to main)

- `#195` — `strategy_cadence` on simulator config
- `#196` — Weinstein strategy `STRATEGY` implementation
- `#298` — Universe sort for partial determinism
- `#304` — Metric suite: ProfitFactor, CAGR, CalmarRatio, OpenPositionCount,
  UnrealizedPnl, TradeFrequency, plus base stats; derived metric computer
  pattern (`depends_on`)
- `#308` — Inline TODO slugs: `TODO(area/descriptive-slug)` anchored in status files
- `#311` — Metric computer split (each computer in its own file)
- `#312` — Sexp deriving on strategy config types (prereq for generic overrides)
- `#306` — `--override '<sexp>'` flags with generic deep-merge
- `#315` — Extract `backtest_runner_lib` from CLI; restructured into
  `trading/trading/backtest/{lib,bin}/` with `Backtest.{Summary,Runner,Result_writer}`;
  Summary uses `[@@deriving sexp_of]` with custom converters for `Money` and
  `Metric_set` to preserve human-readable formatting
- `#316` — Unified scenario runner with fork-based parallel execution
  - `trading/trading/backtest/scenarios/{scenario.ml,scenario_runner.ml}`
  - `Scenario` derives sexp (with custom range of_sexp and `[@@sexp.allow_extra_fields]`)
  - Fork pool; each child runs `Backtest.Runner` and writes `actual.sexp`; parent
    reads back and prints checks table in declaration order
  - Fixture files at `trading/test_data/backtest_scenarios/{goldens,smoke}/`

## Open PRs
- #853 `feat/15y-trade-count-investigation` — investigation note for
  16-trade 15y run; dominant cause = position-sizing × cash exhaustion.
  See `dev/notes/15y-trade-count-investigation-2026-05-05.md`. No code
  changes; recommendation queued.

Merged in main:
- #399 Step 1 (two-tier universe) — 2026-04-17.
- #393 unrealized_pnl pin fix — 2026-04-17.
- #395 per-scenario `unrealized_pnl` range check — merged 2026-04-17.
- #419 Step 2 (per-phase tracing) — 2026-04-19.

## Next Steps

- **[2026-09-14] PIT top-3000 universe migration — in flight locally (2026-09-14/15
  session), do not dispatch.** Plan `dev/plans/pit-universe-migration-2026-09-14.md` (#2808).
  Step 1 docs MERGED #2808; step 2 fetch MERGED #2809 (2,798 names, 3 reuses quarantined,
  every vintage 2000–2025 ≥ 95.7%); step 3a `universe_schedule` MERGED #2816 (one rework
  iteration). Step 3b `_v11pit` warehouse: single-pass 10,504-name build OOM-killed (exit
  137); four-chunk `-incremental` build running from 19:37 PT. Step 4 (a0-pit-null × 3 salts,
  chain-pit.sh) follows; step 5 grid-rule update; then the top-of-funnel screen.
  Step 6 (scheduled smoke golden) READY_FOR_REVIEW on `feat/pit-smoke-golden`:
  `smoke/panel-golden-2019-schedule.sexp` is the first committed spec carrying a
  non-empty `universe_schedule`, so the `?universe_membership_at` seam is now
  exercised by CI (tier-1 perf smoke, 2s/cell) and by the panel-golden gate
  rather than only by a temp-dir unit test; its golden differs from
  `panel-golden-2019-full` by exactly the JNJ round trip (D2 dating + D4
  held-through-dropout, pinned in `test_panel_loader_parity.ml`). Also closes the
  #2816 residual — the `(pi=true, sched=true)` conjunction row is pinned in
  `test_pi_filter_wiring.ml`. Verify:
  `dune exec trading/backtest/test/test_panel_loader_parity.exe` and
  `TRADING_IN_CONTAINER=1 sh dev/scripts/perf_tier1_smoke.sh`.

- ~~**[NEW 2026-09-05] #2669 — `build_snapshots.exe -incremental` clobbers
  `manifest.sexp`.**~~ **DONE 2026-09-08** — fixed by the merge in
  `Build_runner.build`; see §"2026-09-08 — `-incremental` no longer clobbers
  the warehouse manifest (#2669)" above for the resolution, the rejected
  refuse-a-non-superset alternative, and the verify command. Closes #2669.

- **[NEW 2026-09-05] #2672 — delisting stub prints fill stops at ~$0.** Filed by
  the maintainer 2026-09-05T05:47Z: STMP 2021 exits at **$0.04** (entry $327.75,
  −$593,988) and CLE 2014 at **$0.71** (entry $37.65), −$741k of phantom loss in
  the canonical 26y record, whose 302.65% is said to be understated by ~70pp. The
  same STMP print manufactured a −11.7pp "maxDD win" in the merged
  `clock-default-fixed-basis-2026-09-04` cell.
  **Two triage findings from run 33962894987 that change how ask 2 should be
  implemented — check these before writing code:**
  1. Ask 2 offers two detection routes ("no bars after date D, **or**
     `active_through` < D"). The `active_through` route resolves through
     `bar_reader.ml:243 _active_through_of_bars`, which is
     `List.last bars |> Option.bind ~f:(fun b -> b.active_through)` — i.e. it
     reads the field **off the last bar of the series**. If the stub print *is*
     the last bar, that route sees the stub's own metadata and **cannot
     discriminate it**. The stub-price route (ignore a final bar whose close is a
     small fraction of the prior close) is the one that can.
  2. `data/delisted_symbols.sexp` carries **no date field whatsoever** — entries
     are `((code X) (exchange Y) (asset_type Z))` only — so it cannot supply a
     delisting date to either route.
  **Data-gated from GHA**: neither STMP nor CLE is in the runner's 655-symbol
  `trading/test_data`, so this cannot be reproduced or regression-tested from a
  GHA orchestrator run. Asks 1 and 3 (the V15 splice sweep and the paired 26y
  re-run) are multi-hour backtests, which
  `.claude/rules/container-capacity-scheduling.md` forbids running alongside
  agents. **Recommend a LOCAL maintainer session**, not a GHA dispatch.
  **2026-09-06 (local session):** fix landed as PR #2686 (`feat/delisting-guards-2672`) — three
  default-off guards (`entry_max_bar_age_days`, `stale_exit_without_prior_bar`,
  `stub_print_max_ratio`); root causes in `memory/project_delisting_guards_2672`
  (the `active_through` marker is populated on NO warehouse; `get_previous_bar`'s
  60-day cap makes stale entries zombies). Paired re-run in
  `dev/experiments/delisting-guards-rerun-2026-09-06/` (5y-2019 pair done: the
  +35pp is STMP alone; 26y salt 0 done: on-arm 139.8% vs 302.7% is a path lottery — universe differs on 97% of screens — not a guard cost; salts 1–2 running). Blank `exit_trigger` on stale force-exits
  filed as #2687. Interleaved-series symbols (CLE/ICT/ABK/MEL/MVL/AGR) are a sibling
  defect, not fixed by the tail guard.
  **2026-09-06 evening:** data-layer fix merged — #2691 (build-time `Series_tail`, `active_through`
  from series end) + #2692 (`delisted` exit, V16/V17, #2687). Three `_v6tail` warehouses rebuilt;
  acceptance run on the rebuilt 2000 warehouse: **V16 PASS** (0 fallback exits, STMP `delisted`
  at $329.61) but **V17 FAIL (3 stale entries: FII ×2, CY)** → PR-D (`feat/no-entry-past-
  active-through`: unconditional admission exclusion + #2693 survivor-marker fix). Queue and
  results: `dev/experiments/warehouse-rebuild-2026-09-06/README.md`.
  **2026-09-06 (PR-A of the data-layer fix, `feat/delisting-data-fix-a`):** per
  `dev/plans/delisting-data-fix-2026-09-06.md`, the fix moves from the runtime
  guard to WAREHOUSE BUILD time. New pure `Snapshot_pipeline.Series_tail`
  (`trading/analysis/weinstein/snapshot_pipeline/lib/series_tail.mli`) classifies
  a symbol's terminal run and truncates only the stub class
  (`ratio 0.05 AND n <= 60 AND first stub close < $1` — 13 of 2,908 symbols on
  the 2000 vintage), leaving prefix mis-scales (AGR: 4,653 real bars), long low
  tails, and high-priced tails untouched; a bare ratio walk-back (what runtime
  guard 3 does) would delete AGR's real series. It also drops stray late bars
  (ANCR) and derives `Snapshot_manifest.active_through` from the series end —
  the field was documented but populated on NO warehouse. Wired into the shared
  `Build_runner.build` write path, so both `build_snapshots.exe` and
  `build_scenario_snapshots.exe` get it; review sidecar `terminal_runs.csv`
  beside `splices.csv`; veto list `trading/test_data/warehouse_exceptions.sexp`.
  No committed warehouse artifact moves (the repo carries none). Verify:
  `dune runtest analysis/weinstein/snapshot_pipeline analysis/scripts/build_snapshots`.
  **Blast radius of the rebuild:** `active_through` is `None` on every warehouse
  today, so two consumers are currently dead code and WAKE the moment a rebuilt
  warehouse carries the marker (~1,964 of 2,908 symbols on the 2000 vintage) —
  `Weinstein_strategy_screening.prune_universe_by_active_through` (drops a
  delisted name from the candidate universe) and the macro classifier's
  `active_through < d` drop in `weinstein_strategy_macro.ml`. Neither changes
  behaviour on any warehouse built before this PR; both do on the next rebuild,
  which is why the rebuild and the record re-base are one step, not two.
  Next: review the 2000-vintage report, rebuild the three vintage warehouses in
  Pinned shape (never `-incremental`, #2669 — that caveat is superseded as of
  2026-09-08; see the #2669 entry above), then PR-B (splice class) and the
  record re-base; runtime guard 3 retires under
  `experiment-flag-discipline.md` Rule 4 once every live warehouse is rebuilt.
  **2026-09-07 PR-B of the data-layer fix (`feat/data/splice-action`), plan
  §Design item 4 "class ii":** the splice detector stops being report-only. New
  pure `Snapshot_pipeline.Series_splice`
  (`trading/analysis/weinstein/snapshot_pipeline/lib/series_splice.mli`), shaped
  exactly like `Series_tail` (`Config` / `Exceptions` / `Class` / `Action` /
  `apply` / CSV report), takes a symbol's bars plus the dates
  `Splice_detector` flagged for it and decides. A series with **20 or more**
  findings is `Interleaved` — two issuers shuffled together, with no date that
  separates them (66 symbols on the 2000 vintage: SWD 1,215, AEZ 694, ICT 589,
  CLE 412, MEL 98, MVL 80) — and the symbol is **dropped** from the build's
  symbol set, so it is absent from the manifest rather than present with zero
  bars. Below that cut the series is a single ticker `Reuse` (CHS: two findings,
  cut at the later, 2004-12-20) and is **cut at the last splice, keeping the
  later segment**; the same cut with a mis-scaled earlier segment
  (`close >= 1000` on the bar before the cut — AGR's raw 73,566 -> 33.94) is
  classed `Prefix_misscale` so the report names it. A cut never moves
  `active_through` (the later segment ends on the same bar); a dropped symbol
  has no entry and no marker. The committed veto list
  `trading/test_data/warehouse_exceptions.sexp` gains an optional `splice`
  section (`keep` / `drop` / `cut_at SYM DATE`) that both parsers now ignore
  each other's half of, so one file and one `-tail-exceptions PATH` serve both
  passes. Sidecar `splice_actions.csv`
  (`symbol,class,n_findings,cut_after,n_dropped,action`) beside
  `terminal_runs.csv`; `-no-splice-action` restores #2649's report-only
  behaviour. `Splice_detector.Config.enabled` still defaults `false`, so no
  unarmed build reaches any of this and every golden is bit-identical. Verify:
  `dune runtest analysis/weinstein/snapshot_pipeline` (20 new cases in
  `test_series_splice.ml`). No builder was run against a real warehouse in this
  PR — that is the next queue step
  (`dev/experiments/warehouse-rebuild-2026-09-06/README.md`).
  **2026-09-08 #2711 corrects PR-B's `reuse` rule (`feat/data/splice-reuse-report-only`):**
  the first armed scan of the 2000 vintage (control arm, `splice_actions_2000_v8ctl.csv`)
  found 591 symbols with findings — interleaved 67, prefix_misscale 6, **reuse 518** —
  and the blanket "cut at the last splice" would have dropped p50 **2,033 bars** per
  reuse symbol, **247 of 518 losing 90%+** of their series. The deepest cuts are
  terminal corporate events, not ticker reuse — the verified cases keep a stub of a
  few dozen bars (GES 43 after dropping 6,805 of 6,848 — taken private; RAD 43,
  TUPBQ 26, BIG 9, HIBB 7, TUP 1), and 16 of the 20 deepest cuts leave ≤80 bars: a
  takeover premium or a bankruptcy collapse trips the ratio band on the last real
  day, so "keep the later segment" keeps the stub and
  deletes the company. `Series_splice` now defaults `reuse` to **`Kept`
  (report-only)** — a reuse is cut only via a `cut_at` / `drop` entry in the committed
  exceptions file, which is what plan §Design item 4 asked for — while
  `interleaved → Dropped` and `prefix_misscale → Cut_at` stand. A new
  `Config.min_kept_bars` (250, one trading year) refuses ANY cut, rule- or
  exception-driven, whose kept later segment is shorter, reporting
  `cut_refused_short_tail` and storing the series whole; a short tail after a terminal
  jump is `Series_tail`'s domain. **That guard is a safety net for exception-driven
  cuts, not the fix** — it would have refused only 259 of the 518 blanket cuts, and 18
  symbols lose ≥90% of their series behind a ≥250-bar tail (NKTR 289, EMMS 263 — live
  repricings, not terminal events); the report-only default is what protects those.
  `splice_actions.csv` gains an `n_kept` column and
  populates `n_dropped` in report-only mode too (both measured off the bars), so a
  reviewer reads the would-be cut depth from the sidecar. The `_v8splice` treatment
  warehouse built under the blanket rule was killed and deleted; nothing was re-based
  on it, and `Splice_detector.Config.enabled` is still `false`, so no golden moved.
  Verify: `dune runtest analysis/weinstein/snapshot_pipeline`.
  **2026-09-06 PR-C (`feat/fallback-exits-quality-flags`, closes #2687):** the
  three-commit follow-up implementing
  `dev/plans/delisting-data-fix-2026-09-06.md` §"Principle: fallbacks are quality
  flags, not mechanisms".
  1. `stale_force_exit` now reaches `trades.csv` — `Stale_exit_runner.tick`
     returns the transitions it applied and the simulator announces them to
     `on_transitions`, so `Stop_log` records the label instead of leaving the
     column blank (the record's 7 blank rows).
  2. New `Trading_simulation.Delisted_exit_runner` exits a held position at its
     last real close with reason `delisted` once `active_through` has passed,
     BEFORE the stale net runs — so a marked delisting is never counted as a
     fallback. **Data-driven, no config flag**; `active_through` is populated on
     no warehouse today, so it is a no-op and every golden is bit-identical.
     Shared mechanics extracted to `Trading_simulation.Forced_exit`;
     `Simulator.dependencies.prune_universe_by_active_through` splits the Win #4
     prune away from the mere presence of the lookup.
  3. Post-run validator **V16** (fallback exits: `stale_force_exit`,
     `margin_call`, `maintenance_reduce`, `buyin_stress`, both
     force-liquidation labels — `delisted` deliberately excluded) and **V17**
     (entry filled against a bar more than `stale_entry_days` old — the CY
     shape), both report-only, plus a `QUALITY-FLAG: <n> fallback exits (V16)`
     line in the report header and the run log. Verify:
     `dune exec trading/backtest/validation/test/test_validator_fallback_check.exe`,
     `dune exec trading/simulation/test/test_delisted_exit_runner.exe`,
     `dune exec trading/backtest/test/test_stale_exit_observability.exe`.
  PR-A (#2691, merged) now populates `active_through` at build time, so the
  delisted exit wakes on the next warehouse rebuild — until then it is inert.
  **2026-09-06 PR-D (`feat/no-entry-past-active-through`, closes #2693):** the
  acceptance cell of the rebuilt 2000-vintage warehouse
  (`dev/experiments/warehouse-rebuild-2026-09-06/` §"Acceptance cell result")
  passed V16 (0 fallback exits; STMP exits `delisted` at $329.61 instead of
  `stop_loss` at $0.04) but **failed V17 with 3 stale entries** — FII
  2020-03-28 and 2020-04-04 (series ended 2020-01-31) and CY 2020-04-25 (series
  ended 2020-04-15), each closed within two days by the run's own `delisted`
  exit. Admission, not the exit, was the defect: `entry_max_bar_age_days` is 0
  in the record convention and the screener's PI filter is behind
  `enable_pi_filter` (default false). Three commits:
  1. New `Weinstein_strategy.Delisted_entry_gate`, applied **unconditionally**
     as the last stage of `Entry_assembly.assemble`: a candidate (long OR
     short) whose `active_through_for ticker = Some d` with `Date.(d < as_of)`
     never reaches the entry walk. Same predicate and boundary as
     `Delisted_exit_runner` (`as_of <= active_through` is still tradeable). No
     config flag — the marker is data, not a mechanism; R1 holds structurally
     because a pre-#2691 warehouse answers `None` for every symbol.
  2. **#2693 fix** — `Build_runner._derive_active_through` compared each
     symbol's last bar to the operator's `--end-date`, so the rebuild's
     `-end-date 2026-09-06` against a store ending 2026-08-17 marked
     **2,999 / 2,999** symbols including all 778 survivors. The reference is
     now the universe's own last bar (max over the build), with a new
     `-survivor-tolerance-days` flag (default 7) for vendor lag; the derivation
     moved to `_finalize_entries` (the universe end is only knowable after
     every symbol is read) and the marker split is logged.
  3. Comment-only: drops the stale `fold_start_date` comment above
     `panel_runner.ml`'s `_active_through_for_of_panels` (#2692 review note).
  Verify: `dune runtest trading/weinstein/strategy analysis/scripts/build_snapshots`.
  Next: rebuild the three vintage warehouses on this build (#2693 changes every
  manifest), re-run the acceptance cell (expect V17 = 0), then the salts.
  **2026-09-07 — runtime guard 3 RETIRED (`refactor/retire-stub-print-guard`):**
  the Rule-4 condition stated above ("retires once every live warehouse is
  rebuilt") is discharged. `stub_print_max_ratio` and
  `Snapshot_runtime.Stub_tail` are deleted — config field, resolver module, the
  `?stub_tail` threading through `Panel_runner` → `Bar_data_source` →
  `Snapshot_bar_source`, and both test files (`test_stub_tail.ml`,
  `test_stub_tail_bar_source.ml`). Build-time
  `Snapshot_pipeline.Series_tail` (#2691) supersedes it with the length and
  price gates the read-time rule could not apply, and every live warehouse is a
  `_v7mark` rebuild (#2695) whose second acceptance cell passed V16 **and** V17
  with guard 3 at its default 0.0
  (`dev/experiments/warehouse-rebuild-2026-09-06/README.md` §"Second acceptance
  cell"). Pure deletion: the default was the no-op, so goldens are
  bit-identical. **Guards 1 and 2 stay** (`entry_max_bar_age_days`,
  `stale_exit_without_prior_bar`). The two `dg-*-on.sexp` specs under
  `dev/experiments/delisting-guards-rerun-2026-09-06/specs/` still name the
  retired field and no longer resolve; they are kept as a record, flagged in
  that experiment's README. Verify:
  `dune runtest analysis/weinstein/snapshot_runtime trading/backtest trading/weinstein/strategy`.
  **2026-09-07 PR-E (`feat/backtest/delisted-ticket-cancel`, closes #2696):** the
  fill-time residual PR-D's own behavioral review named. PR-D gates *admission*,
  but a ticket admitted on the marker day itself (kept deliberately, to mirror
  the exit's `as_of <= active_through` boundary) is a resting order that could
  still fill days later: `Market_state.update` keeps serving a dark symbol's
  retained last bar, `Engine.process_orders` iterates active orders rather than
  today's bars, resting tickets are not re-screened at the default config, and
  the StopLimit entry model is exempt from the next-open fill gate. That band —
  1 to 6 days past the marker — sits *under* V17's `stale_entry_days = 7`, so a
  clean V17 after PR-D was evidence by margin, not by construction.
  New `Trading_simulation.Delisted_ticket_cancel`
  (`trading/trading/simulation/lib/delisted_ticket_cancel.mli`) closes it: run
  last in `Forced_exit_step.run` (before the step's order processing), it emits
  a `CancelEntry` tagged `delisted` — the same token the exit side stamps, so
  one audit group covers both halves — for every wholly-unfilled `Entering`
  position whose `active_through_for symbol = Some d` with `Date.(d < date)`,
  and retires the matching resting order through
  `Cancel_handler.cancel_resting_entry_orders`. Selection excludes a partially
  filled entry (its shares are booked; the core `CancelEntry` validator rejects
  it anyway) and any `Holding` position (the exit runner's job). It is
  deliberately **not** gated on `today_bars`, unlike both exit runners: a
  resting order *can* fill on a bar-less calendar day against the retained bar,
  which is exactly when the hole is reachable. **Data-driven, no config flag** —
  a pre-#2691 warehouse answers `None` for every symbol, so it is a no-op and
  every golden is bit-identical (R1 met structurally). The three guards now
  compose: admission blocks new tickets, this retires the marker-day one, and
  `Delisted_exit_runner` closes anything that filled before either.
  Verify: `dune exec trading/simulation/test/test_delisted_ticket_cancel.exe`
  (10 selection / order-retirement / boundary cases) and
  `dune exec trading/simulation/test/test_delisted_ticket_cancel_sim.exe` (the
  V17 boundary end-to-end: without the marker the identical bar series fills on
  the cross day, 2 days past the marker date, and with it produces zero trades).

- **Step 3 (tier-aware bar loader)** now unblocked; separately tracked at
  `dev/status/backtest-scale.md`. A/B the Legacy vs Tiered loader
  against a traced Legacy baseline. Do not pick up Step 3 from this
  track — it has its own status file and branch
  (`feat/backtest-tiered-loader`).
- **Per-bar phase instrumentation** (Sector_rank through Order_gen)
  can land as a follow-up without changing the trace sexp schema — the
  Phase variants are already defined. See §Follow-up item 6. Practical
  prerequisite: the Tiered loader flip (`backtest-scale.md`) — per-bar
  tracing is most valuable once broad-universe runs are cheap enough
  to iterate on. Pick this up once the Tiered flip lands.

## Baseline results (2026-04-13, pre-experiments)

| Scenario | Period | Return | Win Rate | Max DD | Sharpe |
|----------|--------|--------|----------|--------|--------|
| six-year | 2018-2023 | +57% | 28.6% | 34.0% | 1.28 |
| bull-crash | 2015-2020 | +305% | 33.3% | 38.7% | 0.79 |
| covid-recovery | 2020-2024 | +27% | 47.7% | 38.0% | 1.00 |

**Critical finding:** 74% of trades exit within 1 day (whipsaw). Stop buffer too tight.

## Performance

- 6-year / 1654 stocks: ~40 min, 7 GB RAM (single run)
- 6-month smoke: ~5 min
- Parallel scenarios (post-#316): N scenarios run concurrently as forked children;
  memory scales ~linearly with N because each child reloads universe data.
- Non-deterministic due to Hashtbl ordering (tracked, not fully fixed)

## Completed

- [x] **Stale/delisted position force-exit (default-off)** (2026-06-08,
  `feat/backtest`, issue #1484). `Trading_simulation.Stale_hold` was a
  detector only — a delisted/halted held position was carried open
  indefinitely, marked at its last available close, and counted in
  terminal NAV (8 of 9 terminal opens in a top-3000 PIT 15y run were such
  zombies; see `dev/notes/p0-verify-broad-universe-790-2026-06-08.md` §3).
  Added a **default-off** force-exit: `Stale_hold.config` gains
  `stale_exit_after_days : int option [@sexp.default None]` and a pure
  `force_exit_candidates` helper; `Weinstein_strategy.config` gains the
  same field (axis-able via `Overlay_validator`, flag-discipline R2);
  `Backtest.Panel_runner._make_simulator` threads it into the simulator's
  `Stale_hold.config`. When `Some n`, a held position whose bar gap ≥ n is
  force-sold at its last close as a **realised trade** (lands in
  `trades.csv` / realised PnL, frees cash) — applied in
  `Simulator._prepare_market_state`, only on bar-bearing days, and merged
  into the step's `trades`. `None` everywhere ⇒ byte-identical to pre-#1484
  (detector still records; no exit). Verify:
  `dune runtest trading/simulation/test/` (new `force_exit_candidates` +
  3 e2e simulator tests pinning realised-PnL = (last_close − avg_cost)×qty,
  flat-after, and the disabled-keeps-open path). Plan:
  `dev/plans/stale-position-force-exit-2026-06-08.md`.

- [x] **15y SP500 trade-count investigation** (2026-05-05, PR #853).
  Root-cause investigation: `goldens-sp500-historical/sp500-2010-2026.sexp`
  produced 16 trades over 16y vs ~264 expected. **Dominant cause:
  position-sizing exhausts $1M cash inside the first year (Day 1 commits
  $993K across 4 positions hitting the 30%-of-portfolio per-position cap),
  and 8 winners-that-never-stop tie up $0.95M cost basis for the
  remaining 15 years.** From 2012 onward 728 weekly cycles each find
  10-17 cascade-admitted candidates but every one is rejected on
  Insufficient_cash (skip-reason ratio 271:37 over Stop_too_wide in the
  24 audit entries). Hypotheses refuted with empirical numbers: sector
  "Unknown" filter, indicator warmup, regime, data gaps, Wiki-replay
  survivorship — none are dominant. Note at
  `dev/notes/15y-trade-count-investigation-2026-05-05.md`.
  Recommendation: scenario-level `config_overrides` on
  `sp500-2010-2026.sexp` only (`max_position_pct_long 0.30 → 0.05`,
  `min_cash_pct 0.10 → 0.30`) — preserves all other goldens' pinned
  baselines. Also flagged 3 side-issues for follow-up (equity_curve
  truncation, MRO-zombie in trades.csv ∧ open_positions.csv,
  progress.sexp 10x equity mismatch).
- [x] **Fuzz-runner CLI flag (`--fuzz <param>=<center>±<delta>:<n>`)**
  (2026-05-02, `feat/fuzz-runner`). Generic parameter-jitter mode for
  robustness testing — the same backtest run repeated N times with the
  named parameter swept across `[center - delta .. center + delta]`,
  with per-metric distribution stats (median, p25/p75, std, min, max)
  written alongside per-variant artefacts. Surfaces path-dependency vs
  robust-signal: a tight band across N runs says the metric is stable;
  a wide band says the single-run number is one draw from a noisy
  distribution.
  - New `Backtest.Fuzz_spec` (`trading/trading/backtest/lib/fuzz_spec.{ml,mli}`)
    parses the spec syntax and materialises N variants. Two value kinds:
    date (`start_date=2019-05-01±5w:11`, units `d`/`w`/`m`) and numeric
    (`stops_config.initial_stop_buffer=1.05±0.02:11`). Both `±` (UTF-8)
    and `+/-` (ASCII) accepted as separators. Linear spacing across
    `[center - delta, center + delta]` inclusive.
  - New `Backtest.Fuzz_distribution` (`trading/trading/backtest/lib/fuzz_distribution.{ml,mli}`)
    folds N labelled summaries into per-metric stats; sexp + markdown
    rendering. Percentiles use Type-7 linear interpolation (R/NumPy
    convention); std is sample (Bessel-corrected, n-1).
  - Wired into `backtest_runner.exe`: new `--fuzz <spec>` flag,
    mutually exclusive with `--baseline`/`--smoke`, requires
    `--experiment-name`. Composes with `--override` (those apply to
    every variant). Output structure:
    `dev/experiments/<name>/variants/var-NN/{summary,trades,...}` plus
    `fuzz_distribution.{sexp,md}` at the root.
  - Tests: 18 in `test_fuzz_spec.ml` (date+numeric specs, error paths,
    subdir naming), 8 in `test_fuzz_distribution.ml` (hand-pinned
    percentiles + stats), 7 added to `test_backtest_runner_args.ml`
    (flag wiring + exclusivity). All 60 backtest tests pass; nesting +
    fn-length + magic-number linters clean on all new files. Also
    exposes a small `val Comparison.metric_label` so the distribution
    module shares the same metric-name registry instead of duplicating
    it.

  Verify: `dune runtest trading/backtest/test`. Manual:
  `backtest_runner 2019-05-01 2019-12-31 --fuzz start_date=2019-05-01±5w:11 --experiment-name fuzz_demo`.

- [x] **Experiment-runner overrides + comparison + smoke catalog (M5.2a)**
  (2026-05-02, `feat/backtest-experiment-runner-overrides`). Wires three
  new flags into `backtest_runner.exe` so experiment runs become
  structured + comparable:
  - `--override key.path=value` — ergonomic key-path syntax, dispatched
    via new `Backtest.Config_override` (parses
    `stops_config.initial_stop_buffer=1.05` → partial-config sexp). The
    legacy `--override <sexp>` form keeps working; both compose freely.
  - `--baseline` — runs twice (default config + overrides), writes
    `comparison.sexp` + `comparison.md` showing per-metric deltas via
    new `Backtest.Comparison`. Output goes to
    `dev/experiments/<name>/{baseline,variant}/` with `comparison.*` at
    the experiment root.
  - `--smoke` — loops over the new `Scenario_lib.Smoke_catalog` (Bull
    2019-06–2019-12, Crash 2020-01–2020-06, Recovery 2023). Composes
    with `--baseline` for per-window comparisons.
  - `--experiment-name <name>` — required by the above two; routes
    output to `dev/experiments/<name>/`.

  Implementation: `backtest_runner_args` now stores overrides as
  `string list` (was `Sexp.t list`); the executable dispatches via
  `Config_override.is_key_path_form`. Override applies to exactly the
  named field — all other config sourced from default — pinned by
  the existing `_apply_overrides` deep-merge in `Runner`.

  New tests: 21 (Config_override) + 8 (Comparison) + 7 (Smoke_catalog)
  + 10 added to `test_backtest_runner_args` (27 total). All 251 tests
  in `trading/backtest/test/` pass; nesting + fn-length linters clean
  on all new files.

  Verify: `dune runtest trading/backtest/test`. Manual: `backtest_runner
  2019-06-01 2019-12-31 --baseline --override stops_config.initial_stop_buffer=1.05
  --experiment-name stop_buffer_test`.

- [x] **UnrealizedPnl rename + corrected metric** (2026-05-01,
  `feat/metrics-unrealized-pnl-rename`, PR #741). Bug surfaced via
  reconciler today: the existing `UnrealizedPnl` metric (=
  `final_portfolio_value - current_cash`) is the signed mtm value of open
  positions, not paper P&L vs cost basis. On a long-only sp500-2019-2023
  baseline that's $1,254K (mtm) vs a true paper P&L of +$422K. PR renames
  the existing metric to `OpenPositionsValue` (semantics preserved) and
  adds a NEW `UnrealizedPnl` computed as `OpenPositionsValue - Σ
  position_cost_basis` — equivalent to `Σ (current - entry) * signed_qty`
  (long: positive on gain; short: positive on price drop). All 13 scenario
  sexp pin keys renamed `unrealized_pnl` → `open_positions_value`
  (range preserved). New long / short / mixed-portfolio tests in
  `test_metrics.ml`. The reconciler-confusion source flagged in
  `dev/notes/short-cash-accounting-design-2026-05-01.md` is now closed.
  Verify: `dune runtest trading/simulation/test trading/backtest/scenarios/test`.

- [x] **Perf-sweep harness extension** (2026-04-23,
  `feat/backtest-perf-sweep-harness`). Wraps the existing C2 perf harness
  in a (N × T × strategy) sweep so future scaling investigations can read
  the slope of RSS / wall-time vs. universe size and run length, rather
  than rerunning a single-point hypothesis test for each variation. Four
  perf-sweep scenario sexps under
  `trading/test_data/backtest_scenarios/perf-sweep/{bull-3m,bull-6m,bull-1y,bull-3y}.sexp`
  use the broad universe sentinel so `--override '((universe_cap (N)))'`
  actually constrains the loaded set. Driver
  `dev/scripts/run_perf_sweep.sh` walks an 8-cell matrix (N=100/300/500/1000
  at T=1y plus T=3m/6m/3y at N=300 plus the 1000×3y worst corner), each
  cell × 2 strategies; skip-on-resume keys off non-empty
  `<strategy>.peak_rss_kb`; per-cell `timeout 1200` so a stuck cell
  doesn't hang the whole sweep. Aggregator
  `dev/scripts/perf_sweep_report.py` emits an RSS matrix, an N-sweep
  complexity table at fixed T=1y, a T-sweep complexity table at fixed
  N=300, a wall-time matrix, and a failure-section listing any cells
  that errored. Coarse linear-extreme-fit slope rows give the curve
  shape (sub-linear / linear / super-linear) without over-engineering
  the analysis. .gitignore extended with an explicit
  `dev/experiments/perf/sweep-*/` documentation pattern (already covered
  by the wildcard above). No production code touched. Verify:
  `bash -n dev/scripts/run_perf_sweep.sh`,
  `python3 -m py_compile dev/scripts/perf_sweep_report.py`,
  `dune build && dune runtest` (all green).

- [x] **Per-phase tracing (Step 2 of scale-optimization plan #396)**
  (2026-04-18, `feat/backtest-phase-tracing`, PR #419). New
  `Backtest.Trace` module (`trading/trading/backtest/lib/trace.{ml,mli}`)
  gives every backtest run a commit-stable phase-metrics sexp. Key shape:
  `Phase.t` has 11 variants (Load_universe / Load_bars / Macro /
  Sector_rank / Rs_rank / Stage_classify / Screener / Stop_update /
  Order_gen / Fill / Teardown); `record ?trace ?symbols_in ?symbols_out
  ?bar_loads phase f` runs `f ()` and appends one `phase_metrics` record
  with wall-clock elapsed_ms and best-effort peak_rss_mb (VmHWM from
  /proc/self/status). `?trace=None` is a no-op — callers wrap blocks
  unconditionally. `write ~out_path` emits a single sexp per run via
  `[@@deriving sexp]`, creating parent directories.
  `Runner.run_backtest` gains an optional `?trace` parameter and
  instruments 5 coarse phases at the runner level (Load_universe, Macro,
  Load_bars, Fill, Teardown — the first two inside `_load_deps`, the
  next two around `_make_simulator` and `_run_simulator`, Teardown
  around round-trip extraction + stop_infos gather). The 6 per-bar
  phases (Sector_rank through Order_gen) remain defined but not wired —
  they require strategy-level instrumentation inside `Simulator.run`
  and are a deliberate follow-up so Step 2 doesn't couple to a refactor
  of the simulator internals (see §Follow-up item 6). Output directory
  placeholder at `dev/backtest/traces/.gitkeep`. Ten OUnit2 cases under
  `trading/trading/backtest/test/test_trace.ml` cover `Phase.to_string`,
  sexp round-trip for all variants, `record` with ?trace=None
  passthrough, record with ?trace=Some recording (phase, counts,
  elapsed_ms >= 0), insertion order preservation, real elapsed
  measurement via busy-wait, and `write` + load_sexp round-trip with
  mkdir-p of a nested parent directory. Verify:
  `dev/lib/run-in-env.sh dune runtest trading/backtest/test/` (10 new
  tests).

- [x] **Related fix: strategy `_held_symbols` no longer includes Closed
  positions** (2026-04-17, `feat/weinstein-exclude-closed-from-held`).
  `trading/trading/weinstein/strategy/lib/weinstein_strategy.ml:130`
  previously returned every `portfolio.positions` entry regardless of
  lifecycle state — including `Closed` — which permanently blacklisted
  every symbol the strategy had ever traded from re-entry via both
  `held_tickers` passed to `Screener.screen` and the in-strategy
  candidate filter. Replaced with an exhaustive match that keeps
  `Entering | Holding | Exiting` and drops `Closed`. Two unit tests
  added (mixed-state + all-Closed). Unblocks meaningful backtests;
  `test_weinstein_backtest` scenario counts now shift and will be
  re-pinned on `feat/backtest-scenario-small-universe` (PR #399). See
  `dev/notes/strategy-dispatch-trace-2026-04-17.md` / PR #408.

- [x] **Two-tier universe for scenarios (Step 1 of scale-optimization
  plan #396)** (2026-04-17, `feat/backtest-scenario-small-universe`,
  PR #399). Adds a `universe_path : string` field to `Scenario.t`
  (defaults to `universes/small.sexp` via `[@sexp.default]`, backwards
  compatible). New `Scenario_lib.Universe_file` module parses the file
  as `Pinned of pinned_entry list | Full_sector_map`. Small-universe
  fixture (`trading/test_data/backtest_scenarios/universes/small.sexp`)
  pins ~300 symbols across all 11 GICS sectors (≥8 sectors, ≥100
  symbols enforced by test); broad-universe fixture is the
  `Full_sector_map` sentinel that falls back to `data/sectors.csv`.
  Goldens reorganised: `goldens/` → `goldens-small/`; new
  `goldens-broad/` with three scale-regression variants (`six-year`,
  `bull-crash`, `covid-recovery`) pinning the same expected ranges as
  the 2026-04-13 baseline. `Backtest.Runner.run_backtest` takes a new
  optional `?sector_map_override` parameter; `Scenario_runner` bridges
  via `Universe_file.to_sector_map_override`. New CLI flags
  `--goldens-small` (default, local-friendly), `--goldens-broad`
  (nightly/GHA), `--goldens` alias. Reproducible selection script at
  `trading/backtest/scenarios/pick_small_universe/pick.ml` (stratified
  sampling over `Inventory.load` + hand-curated known-historical
  cases) with docs pointer at `dev/scripts/pick_small_universe/README.md`.
  16 tests (9 scenario + 7 universe_file). This unblocks Step 2
  (per-phase tracing) under this track and the parallel
  `dev/status/backtest-scale.md` Step 3 work (tier-aware bar loader).
  Verify: `dune runtest trading/backtest/scenarios/test`.

- [x] **UnrealizedPnl=0 bug + annualized-return clarification**
  (2026-04-16, `feat/metrics-unrealized-fix`) — see Follow-up items 1
  and 2 for full root-cause writeup. Fix: `portfolio_state_computer.ml`
  now tracks last mark-to-market step separately from last step, so
  `UnrealizedPnl` no longer collapses to 0 when the sim ends on a
  weekend. CAGR docstring clarified as the canonical annualized-return
  metric. Verify: `dune runtest trading/simulation/test` (metrics
  suite grew from 33 → 35 tests).
- [x] **Stop-buffer tuning experiment** — full smoke + golden complete.
  Smoke (recovery-2023, 1yr) looked strongly positive for wider buffers
  (1.15 → +38.9%, Sharpe 1.78). **Golden (2018-2023, 6yr) reversed the
  result**: 1.15 returned -7.1% with Sharpe -0.01; 1.02 control won
  cleanly (+36.3%, Sharpe 0.36, lowest DD). Hypothesis REJECTED. Default
  `initial_stop_buffer = 1.02` stays. Scenario files at
  `trading/test_data/backtest_scenarios/experiments/stop-buffer/`. Report
  at `dev/experiments/stop-buffer/report.md`. Outputs:
  `dev/backtest/scenarios-2026-04-14-222425/` (smoke) and
  `dev/backtest/scenarios-2026-04-14-225929/` (golden).
- [x] **Per-trade stop logging** (#350, 2026-04-15) — `Stop_log`
  observer + `Strategy_wrapper` capture stop levels and exit-trigger
  type on each transition; `Result_writer` emits `entry_stop`,
  `exit_stop`, `exit_trigger` columns in `trades.csv`. Unblocks
  post-mortem of individual whipsaw exits.
- [x] **Pin `unrealized_pnl` per scenario** (2026-04-17,
  `feat/metrics-scenario-unrealized-pin`, follow-up to merged PR #393)
  — adds
  `expected.unrealized_pnl : range option` via `[@sexp.option]` to
  `Scenario.expected`, with the runner computing
  `UnrealizedPnl` into the `actual` record and pattern-matching a 7th
  range check. Scenarios that don't declare the field get `None` and
  skip the check (preserves prior behaviour). Five scenarios now pin a
  non-zero range (`min > 0`, intentionally wide to absorb the
  universe-size flux tracked under follow-up #3): all three goldens
  plus `bull-2019h2` and `recovery-2023` smokes. `crash-2020h1` is
  intentionally left unpinned because a crash regime can plausibly
  liquidate the whole portfolio. Also split the `scenarios/` dune into
  a tiny `scenario_lib` library + executable so parsing/validation is
  unit-testable without running a backtest. New test file
  `trading/trading/backtest/scenarios/test/test_scenario.ml` covers
  six cases (absent/present field parse, sexp round-trip, non-zero
  range rejects 0, near-zero range accepts 0, all real scenario files
  under `trading/test_data/backtest_scenarios/` parse and at least one
  pins `min > 0`). Verify:
  `dune runtest trading/backtest/scenarios/test` (6 tests).

## In progress
None.

## Blocked on
- **Support-floor-based stops experiment** (next in Next Actions) requires a new primitive in `weinstein/stops/` — stop placement by prior correction lows. Owned by `feat-weinstein`. Per 2026-04-16 direction change in `dev/decisions.md`, feat-weinstein is dispatched on `feat/support-floor-stops`; track at `dev/status/support-floor-stops.md`. Once it lands, feat-backtest picks up the experiment as a config-override variant next run.

## Next Actions

### Stop-buffer follow-ups (pick one)

The single-parameter fixed-buffer approach is brittle across regimes.
Alternatives ranked by expected value:

1. **Support-floor-based stops** (Weinstein's actual prescription):
   place stops at prior correction lows. Adapts to each stock's structure.
2. **Regime-aware stops**: use `Macro.analyze` trend to pick buffer width
   (tighter in bear, wider in bull). Testable via existing macro output.

Per-trade stop logging landed in #350 — now available as a diagnostic
input for any of the above experiments.

### Immediate: experiment framework

Phase-1 wiring landed 2026-05-02 (see Completed §Experiment-runner
overrides + comparison + smoke catalog). The runner now supports
`--override key.path=value`, `--baseline`, `--smoke`, and
`--experiment-name`, with comparison artefacts written under
`dev/experiments/<name>/`. Formalization (per-experiment hypothesis.md
template, scenario-variant directory layout) still open — defer until
after running the first 1-2 real experiments through the new wiring so
the structure is informed by actual needs.

### Medium-term

- **Drawdown circuit breaker** (Weinstein Ch. 7 — 20% threshold) — new
  feature, order_gen side. See
  `TODO(backtest-infra/drawdown-circuit-breaker)` when added.
- **Experiment framework formalization** — once 1-2 experiments show the
  shape.
- **Token/cost tracking** (T3-E from harness.md) — unrelated to this track
  but listed here historically.

## Follow-up items (queued 2026-04-16)

0. ~~**BC4 — re-pin `goldens-small/*.sexp` expected ranges from real small-universe runs.**~~ **[x] RESOLVED 2026-04-17** — ranges re-measured against the 302-symbol small universe. Centers pinned (see each sexp's header block) with ±25% tolerance on counts/days, wide bands on ratios. Prior 1,654-symbol baseline preserved in git history. Broad-universe ranges separately flagged (see follow-up 5 below).

5. **~~Re-pin `goldens-broad/*.sexp` on GHA (top-N sentinel).~~ SUPERSEDED 2026-06-05 — migrate the broad regression cells off the top-N sentinel to PIT composition universes instead.** Plan + per-cell snapshot mapping: `dev/plans/goldens-broad-pit-migration-2026-06-05.md`.

   *Why the original plan was the wrong fix.* The broad goldens point `universe_path` at `universes/broad.sexp` (the `Full_sector_map` sentinel) + `((universe_cap (1000)))`, i.e. "load the live `data/sectors.csv` (now 10,513 rows and growing) and take the **first-1000 sorted**" (`runner.ml:_apply_universe_cap` → `List.take`). That universe is **not reproducible** — *which* 1,000 of 10,513 get selected shifts whenever `sectors.csv` changes (e.g. #1194's +40-symbol backfill on 2026-05-18, after the 2026-05-11 Cell-E re-pin). Re-pinning *that* universe just re-drifts: the cells were re-pinned twice (2026-04-29 long-only, 2026-05-11 Cell E) and drifted again. The `goldens-broad.yml` cron was never created, so they stayed `perf-tier: 4` on-demand-only and drifted silently.

   *Surfaced 2026-06-05* (incidentally, while reusing the covid cell's config for a separate dial eval — **nothing flagged it**): a flag-off reproduction of `covid-recovery-2020-2024` on current main returned **139.9% / 52.9% MaxDD** vs the pinned **294.5% / 38.6%** — far outside every `expected` band; the cell would fail today, unnoticed.

   *The fix.* Point the four cells (`covid-recovery-2020-2024`, `six-year-2018-2023`, `decade-2014-2023`, `bull-crash-2015-2020`) at the **PIT-clean composition snapshots** already committed under `goldens-custom-universe/composition/` (`top-1000-<window-start-year>.sexp` — frozen, survivorship-correct [contain SIVB/FRC/BBBY/LEH/AIG], tradeable; the `universe_snapshot` consumer + `golden-runs-custom-universe` CI already run this kind of cell), drop `((universe_cap ...))`, re-pin once on current main, and CI-gate them. This **retires** the perpetually-deferred top-N re-pin instead of doing it a third time, and moves the cells onto the maintained per-PR/scheduled path so a future drift fails CI rather than surfacing by accident.



1. ~~**Verify unrealized gain is meaningful in `summary.sexp`.**~~ **[x]
   RESOLVED 2026-04-16** — bug confirmed, fix landed on
   `feat/metrics-unrealized-fix`. Root cause: the simulator produces a
   `step_result` every calendar day, but `_compute_portfolio_value`
   (at `trading/trading/simulation/lib/simulator.ml:123-134`) falls
   back to `portfolio_value = current_cash` whenever any portfolio
   position's price bar is missing for that date — including all
   weekend/holiday steps. The portfolio-state computer was using the
   absolute last step, which in 6-year backtests ending 2023-12-31
   (Sunday) is 2023-12-30 (Saturday) — a non-trading day, hence
   `portfolio_value == current_cash` and `UnrealizedPnl = 0` even with
   `OpenPositionCount = 3`. Fix: track a `last_marked_step` alongside
   `last_step`; `UnrealizedPnl` derives from the last mark-to-market
   step (same heuristic as `Backtest.Runner._is_trading_day` at
   `trading/trading/backtest/lib/runner.ml:28-36`); `OpenPositionCount`
   still uses the absolute last step (positions are independent of
   price-bar availability). Two new unit tests at
   `trading/trading/simulation/test/test_metrics.ml` lock in the
   behaviour. Verify: `dune runtest trading/simulation/test` → 35
   metrics tests pass.

2. ~~**Add annualized-return metric for apples-to-apples comparison
   across scenarios.**~~ **[x] RESOLVED 2026-04-16** — picked option
   (a). CAGR already *is* the annualized-return metric — it's the
   constant yearly rate that compounds initial to final portfolio
   value over the backtest period. Clarified the docstring in
   `trading/trading/simulation/lib/types/metric_types.ml:144-154` to
   state this explicitly so future readers don't re-queue this. No
   second metric added; no code behaviour change.

3. **Rerun smoke + golden simulations once the Finviz sector mapping
   is promoted.** The 2026-04-14 stop-buffer results were produced
   against `data/sectors.csv` = 1,654 symbols. The live Finviz scrape
   has that file at ~9,000 and the Item 4 universe filter
   (#368) brings it back down to ~4,916 with different composition.
   Screener behavior depends on sector-map coverage, so the baseline
   and all published experiment deltas may shift. After #368 lands
   and the filtered CSV is promoted: re-run `smoke/recovery-2023.sexp`
   and all three `golden/six-year-2018-2023` buffer variants, compare
   against the 2026-04-14 numbers in
   `dev/experiments/stop-buffer/report.md`, update the report with a
   post-sector-expansion addendum.

4. **Consolidate "what data range do we have" into one document.**
   Today it's scattered:
   - Per-symbol price bar ranges live in `data/inventory.sexp` (fields
     `first_date` / `last_date` per symbol).
   - ADL Unicorn history documented in `dev/notes/adl-sources.md` as
     1965-03-01 → 2020-02-10.
   - Synthetic ADL coverage (post-2020-02-11) documented implicitly
     in the composition rule in `trading/weinstein/strategy/lib/ad_bars.mli`.
   - Sector ETFs cached in `data/<letter>/<XL...>/` but no aggregated
     range.
   - Global indices (FTSE/DAX/Nikkei) — per-symbol only.
   Add `dev/notes/data-coverage.md` with a single table: dataset →
   source → range → last refreshed. Written once, refreshed from
   `data/inventory.sexp` by a small script run from the ops-data agent.
   Makes it obvious at a glance when a backtest's requested window
   exceeds available data for some input.

6. **Per-bar phase instrumentation (follow-up to PR #419).** The
   `Backtest.Trace` module (Step 2 of the scale-optimization plan)
   defines 11 `Phase.t` variants but the runner only wraps 5 coarse
   phases (Load_universe, Macro, Load_bars, Fill, Teardown). The
   remaining 6 (Sector_rank, Rs_rank, Stage_classify, Screener,
   Stop_update, Order_gen) are per-bar strategy phases that happen
   inside `Simulator.run` → `Weinstein_strategy.on_market_close`; wrapping
   them requires a small cross-cut inside the strategy or a tap point on
   the simulator's per-step callback. Deferred to keep PR #419 focused.
   Suggested approach: extend `Strategy_wrapper.wrap` with an optional
   `?trace` and have it wrap the strategy's `on_market_close` at the
   inner function boundaries where the screener cascade and stop update
   run. Trace sexp schema does not change — just more entries per run.
   Unblocks: detailed A/B of the Legacy vs Tiered bar loader (Step 3).

## Potential experiments (cross-functional — need feature work before runnable)

These have trading-behaviour impact but require upstream feature work before
they can be framed as a scenario variant. Owner-wise they straddle feature
tracks; tracked here so the planner sees the experiment end-state.

1. **Wider sector coverage** — filling in sector/industry for more of the
   universe (see `dev/status/data-layer.md` §Sector coverage expansion).
   Changes which symbols pass the `Sector` screener filter. **Hypothesis**:
   broader coverage → more qualifying Stage-2 candidates → different
   portfolio composition and possibly different win rate. Feature work
   needed: scrape + cache sector/industry (e.g. from Finviz).

2. **Universe composition cleanup** — drop mutual funds + low-volume ETFs
   (see `dev/status/data-layer.md` §Universe composition cleanup).
   **Hypothesis**: removing instruments that never pass the volume filter
   anyway should be a no-op on trade outcomes but speed up the simulation.
   Good sanity check that the filter is doing its job. Feature work
   needed: `universe_filter.ml`.

3. **Segmentation-based stage classifier** — piecewise linear regression
   on the MA series (already tracked in `dev/status/screener.md`
   §Followup). **Hypothesis**: fewer false stage-direction flips from
   short-term noise → steadier Stage 2 identification → fewer whipsaw
   exits. Feature work needed: swap `_compute_ma_slope` for
   `Segmentation.classify`. High likelihood of trading-behaviour
   improvement — ranks alongside stop-buffer tuning.

4. **Simulation performance** — not a trading-behaviour experiment but
   unblocks cheaper sweeps. See `dev/status/simulation.md` §Follow-up.

## Backtest Analysis TODOs (from dev/backtest/analysis.md)

1. **Stop placement** [HIGHEST IMPACT] — test wider stops and
   support-floor-based stops. **← this is the first experiment above.**
2. **Stop analysis logging** — per-trade stop level and trigger info in
   trades.csv
3. **Drawdown circuit breaker** — 20% threshold
4. **Portfolio health metrics** — partially done (#304 merged:
   OpenPositionCount, UnrealizedPnl)
5. **Segmentation for stages** — test trend segmentation library

## Harness items

- T2-B: Reference backtest config — landed via `test_data/backtest_scenarios/`
- T3-E: Token/cost tracking — not started (out of scope for this track)
