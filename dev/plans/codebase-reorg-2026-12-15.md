# Codebase reorganization plan and tracker (2026-12-15)

User direction, 2026-12-15: reorganize the whole codebase so it is really clear how things are
organized, one change at a time, keeping things in order. All areas will be done eventually; the
order below is by cost and risk.

Seeded from a read-only interface review of `origin/main` (`.mli`, `dune`, directory listings; no
`.ml`, no tests). Areas not yet audited are listed in §Audit queue; an auditor appends a section for
each as it is audited.

## Principles

- **One task = one PR.** Never bundle two tasks. Each PR goes through CI + qc-structural +
  qc-behavioral like any code PR.
- **Pure moves first.** A pure move changes paths only: library `name`/`public_name` and module names
  stay the same. Before a move, `git grep '<old path>'` and update every path string (READMEs, dev
  docs, `devtools/checks/*.sh`, `linter_exceptions.conf`, fixture and config paths, workflow files).
- **API changes** (renamed libraries, moved modules, changed signatures) are marked
  `[judgement]`. The lead session evaluates each before a worker starts it and writes the decision
  under the task. A worker never starts a `[judgement]` task without that note.
- **No behaviour change.** Goldens and backtest output must be byte-identical. A move that changes any
  output is wrong.
- **Dune constraint.** A private library (`name` only) is visible only inside its own dune-project.
  Moving within `trading/trading/` is a path move. Moving between `trading/analysis/*` and
  `trading/trading/` needs a `public_name` change and every consumer's `libraries` edited, so it is
  `[judgement]`.
- **Conventions to converge on** (apply when touching a directory, do not sweep separately):
  - `X/lib`, `X/bin`, `X/test`; no libraries defined inside `bin/`.
  - Directory name matches library name (or its last dotted component).
  - Group related directories under a parent folder rather than a long flat list.

## Roles

- **Worker** (one at a time; feat-backtest / harness-maintainer agent): takes the first unchecked,
  unblocked task in the lowest-numbered active area, opens one PR, and in the same PR ticks the box and
  adds `(#PR)` after it. Stops after one task.
- **Auditor** (read-only; Plan agent): takes the next area from §Audit queue, reads only `.mli`, `dune`
  and listings on `origin/main`, and appends a new area section in the same shape as the ones below
  (map, findings, tasks with `[pure]`/`[judgement]`, blast radius, risk). Removes the area from the queue.
  Docs-only PR.
- **Lead** (main session): merges, evaluates `[judgement]` tasks, and orders areas.

Status keys: `[ ]` open, `[x]` done `(#PR)`, `[~]` in progress `(branch)`, `[-]` dropped (reason).

## Audit queue

Areas still to audit (auditor removes each line when its section lands):

- `trading/trading/{base,orders,engine,portfolio,strategy,simulation,data_panel}` (core layers)
- `trading/trading/weinstein/{stops,portfolio_risk,snapshot}` (strategy and live picks are partly covered in Area 3)
- `trading/analysis/data/*`
- `trading/analysis/technical/*`
- `trading/analysis/weinstein/*`
- `trading/devtools/*`
- `trading/base`, `trading/scripts`, `trading/docs`, `trading/test_data` layout
- `dev/` (scripts, lib, experiments layout)

---

## Area 1: `trading/trading/backtest/`

**Map.** 35 subdirectories in one flat level, mixing five kinds of thing: the core runner (`lib`,
`bin`, `scenarios`, `cost_model`, `warmup_gate`, `runner_args`); experiment tooling (`walk_forward`,
`tuner`, `rolling_start`, `sweep_weekly_start`, `barbell`, `experiment_ledger`, `stats`); reports
(`trade_audit_report`/`_html`/`_basis`, `release_report`, `validation`, `tax_lens`,
`strategy_profile`, `faithfulness_report`, `readme_toplines`, `decision_grading`, `decision_audit`);
counterfactual and research tools (`optimal`, `all_eligible`, `feature_screen`, `monster_scan`,
`macro_dump`); and strays (`golden_drift`, `stops_differential`, `scripts/`, `fork_pool`,
`snapshot_warehouse`). Folder names often differ from library names (`validation` →
`post_run_validator`, `stats` → `backtest_stats`, `optimal` → `backtest_optimal`, `golden_drift` →
`golden_live_drift_lib`, `warmup_gate` → `warmup_trade_gate`). `bin/` holds three unrelated programs.
`tuner/bin` and `experiment_ledger/bin` define libraries.

**Target.**

```
backtest/
  core/            lib, bin, scenarios, cost_model, warmup_gate
  experiments/     walk_forward (+bah_baseline), tuner, rolling_start, sweep_weekly_start,
                   barbell, experiment_ledger, stats
  reports/         trade_audit/{report,html,basis}, release_report, validation, tax_lens,
                   strategy_profile, faithfulness_report, readme_toplines,
                   decisions/{grading,audit}
  counterfactuals/ optimal, all_eligible, feature_screen, monster_scan, macro_dump
```

**Tasks.**

- [ ] 1.1 `[pure]` Clean `bin/`: `release_perf_report` → `release_report/bin`; `trade_audit_report_bin`
  → `trade_audit_report/bin`; fold `runner_args` into `bin/`. Blast: 3–4 dune files. Risk low.
- [ ] 1.2 `[pure]` Rehome strays: `stops_differential` → `weinstein/stops/test/surface_trace`;
  `golden_drift` → `scenarios/test`; dissolve `scripts/` (`bah_baseline_aggregator` →
  `walk_forward/bah_baseline`, `leak_repro` → `bin/dev`). Blast: 4 dune files. Risk low.
- [ ] 1.3 `[pure]` `fork_pool` → `trading/trading/base/fork_pool` (generic infrastructure). Risk low.
- [ ] 1.4 `[pure]` Group `trade_audit_{report,html,basis}` under `reports/trade_audit/`. Risk low.
- [ ] 1.5 `[pure]` Create `reports/` and move the report dirs into it. Risk medium (path strings).
- [ ] 1.6 `[pure]` Create `experiments/` and move the experiment dirs into it. Risk medium.
- [ ] 1.7 `[pure]` Create `counterfactuals/` and move those dirs into it. Risk medium.
- [ ] 1.8 `[pure]` Create `core/` for the remaining runner dirs. Risk medium.
- [ ] 1.9 `[pure]` `(include_subdirs unqualified)` in `backtest/lib` (55 modules) with subfolders
  `runner/ panel/ checkpoint/ audit/ logs/ diag/`. No API change. Risk low.
- [ ] 1.10 `[judgement]` Directory/library name mismatches: rename folders to match libraries, or
  libraries to match folders.
- [ ] 1.11 `[judgement]` `snapshot_warehouse` leaves backtest as part of Area 2.

## Area 2: the snapshot warehouse (spans `analysis/` and `trading/`)

**Map.** One subsystem in five places: format in `trading/trading/data_panel/snapshot`, builder in
`analysis/weinstein/snapshot_pipeline`, cache in `analysis/weinstein/snapshot_runtime`, CLI in
`analysis/scripts/build_snapshots`, hygiene and scenario builder in `backtest/snapshot_warehouse`.
Dependency loop: `build_snapshots` depends on `trading.backtest.twin_detector`, and
`backtest/snapshot_warehouse` depends on `scripts.bar_window`, `scripts.build_runner`,
`scripts.level_pass`. `twin_detector` is also used by `weinstein/snapshot/gen/lib`. "snapshot" also
names three other things (weekly-picks record, universe snapshot, `panel_snapshot`).

**Tasks.**

- [ ] 2.1 `[judgement]` Consolidate into one home (proposed `trading/analysis/data/warehouse/{format,hygiene,build,runtime,tools}`) and break the loop. ~12 dune files, `public_name` changes. Risk medium–high.
- [ ] 2.2 `[judgement]` Naming: give the four "snapshot" concepts distinct names.

## Area 3: `trading/trading/weinstein/` (strategy, live picks, unused libraries)

**Map.** `strategy/lib` has 80 files. `weinstein_strategy.mli` is 1,716 lines, re-exports ~60
modules, and restates the ~108-field config record (lines 412–1449) already defined in the 2,469-line
`weinstein_strategy_config.mli`. The library also holds three non-Weinstein strategies (`spy_only_*`,
`sector_rotation_*`, `breaker_spy_strategy`). Entry gates live in two places: libraries under
`strategy/gate/*` (`gate/lib` is just `short_min_price_gate`) and modules in `lib`
(`share_class_gate`, `short_borrow_gate`, `delisted_entry_gate`, `entry_recency_gate`,
`entry_liquidity_gate`). The live weekly-picks path (`snapshot/gen/overrides`, `snapshot/gen/bin`)
depends on the whole `backtest` library and `scenario_lib`, only for config-override code.
`live_orders`, `order_gen`, `trading_state` and `golden_drift` have no production consumer;
`split_corpus` is a test-fixture corpus.

**Tasks.**

- [ ] 3.1 `[pure]` `(include_subdirs unqualified)` in `strategy/lib` with subfolders
  `entry/ tickets/ exits/ audit/ data/ reference/`. No API change. Risk low.
- [ ] 3.2 `[judgement]` `live_orders`, `order_gen`, `trading_state`: group under `weinstein/live/`
  with a README, or delete. Move `split_corpus` to a test-support dir.
- [ ] 3.3 `[judgement]` Extract `Backtest.Config_override` + `Overlay_validator` into
  `weinstein_trading.config_overlay`; drop the `backtest` dependency from the live picks path.
- [ ] 3.4 `[judgement]` Unify entry gates under `strategy/gates/`.
- [ ] 3.5 `[judgement]` Move non-Weinstein reference strategies out of `weinstein_strategy`.
- [ ] 3.6 `[judgement]` Stop restating the config record in `weinstein_strategy.mli`
  (`module Config = Weinstein_strategy_config`). Touches every `Weinstein_strategy.<field>` user.
  Risk high; do last.

## Area 4: `trading/analysis/scripts/`

**Map.** 25 tools of three kinds in one flat list: data fetch (`fetch_*`, `*_enrichment`,
`eodhd_delisted_audit`, `bootstrap_universe`, `universe_filter`, `build_inventory`,
`drop_name_from_sexp`); warehouse (`build_snapshots`, `rebuild_weekly_sidetables`,
`weekly_bars_dump`, `compute_synthetic_adl`); research (`trade_autopsy`, `per_symbol_stage_strategy`,
`french_weinstein_rotation`, `shiller_weinstein_decades`, `extension_screen`, `above_30w_ema`,
`stage_chart`, `stage_dump`).

**Tasks.**

- [ ] 4.1 `[pure]` Group into `data_tools/`, `warehouse/`, `research/` (one PR per group). Warehouse
  tools may move again under Area 2; do the research and data groups first.

## Area 5: cross-cutting

- [ ] 5.1 `[judgement]` Architecture check misses real layer violations: `arch_layer_test.sh` allows
  only `screener` and `stage_chart`, yet `snapshot_pipeline`, `snapshot_runtime`, `build_snapshots`,
  `weekly_bars_dump`, `rebuild_weekly_sidetables` depend on `trading.data_panel.snapshot`, and
  `build_snapshots` on `trading.backtest.*`. Fix the check's pattern, then list the real exceptions
  with review dates.
- [ ] 5.2 `[judgement]` Duplicate statistics helpers (`backtest/stats`, `rolling_start` dispersion and
  convexity stats, `strategy_profile/profile_stats`, `feature_screen/regression`): one stats library.
- [ ] 5.3 `[judgement]` Breadth code in three places (`analysis/weinstein/breadth`,
  `macro/breadth_*`, `strategy/ad_bars` + `ad_series_cache`).
- [ ] 5.4 `[judgement]` "weinstein" names two trees (`analysis/weinstein` signals,
  `trading/trading/weinstein` trading); "universe" spans 10+ places.
