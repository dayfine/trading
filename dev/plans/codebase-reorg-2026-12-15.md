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
- **Experiment chains are pinned.** `dev/experiments/*/chain.sh` kits run at their own pinned SHA and
  are never edited for a move. A new kit copied from an old one must update any moved path (e.g.
  `trade_audit_report_bin` now lives in `backtest/reports/trade_audit/report/bin/`).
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

All areas audited 2026-12-15 (Areas 6–13). Add a new area section here when a new top-level directory appears.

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

- [x] 1.1 `[pure]` Clean `bin/`: `release_perf_report` → `release_report/bin`; `trade_audit_report_bin`
  → `trade_audit_report/bin`; fold `runner_args` into `bin/`. Blast: 3–4 dune files. Risk low. (#3838)
  runner_args stays a library at backtest/runner_args (it has a test consumer); it moves with core/ in 1.8.
- [x] 1.2 `[pure]` Rehome strays: `stops_differential` → `weinstein/stops/test/surface_trace`;
  `golden_drift` → `scenarios/test`; dissolve `scripts/` (`bah_baseline_aggregator` →
  `walk_forward/bah_baseline`, `leak_repro` → `bin/dev`). Blast: 4 dune files. Risk low. (#3840)
  golden_drift's lib/ and test/ were merged into one dir, `scenarios/test/golden_drift/` (one dune
  file, the same library and test stanzas).
- [x] 1.3 `[pure]` `fork_pool` → `trading/trading/base/fork_pool` (generic infrastructure). Risk low. (#3841)
  fork_pool is a private library (`name fork_pool`, no `public_name`) in the same dune-project, so no name changes.
- [x] 1.4 `[pure]` Group `trade_audit_{report,html,basis}` under `reports/trade_audit/`. Risk low. (#3842)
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

## Area 6: `trading/trading/{base,orders,engine,portfolio,strategy,simulation,data_panel}` (core layers)

**Map.** All public libraries in package `trading`, layered cleanly `base` → `orders` →
`engine`/`portfolio` → `strategy` → `simulation`. `base/lib` (2 modules, 21 consumers),
`orders`, `engine`, `portfolio` are small and well shaped; each has its own `Types`, so `Types` means
five things with the analysis `types` library. `strategy/lib` (7 modules) mixes the strategy contract
(`Strategy_interface`, `Position`, `Portfolio_view`) with three demo strategies (`Ema_strategy`,
`Buy_and_hold_strategy`, `Bah_benchmark_strategy`) and a `Strategy` factory over them.
`simulation/lib` holds 43 modules flat: step loop (`simulator`, `step_inputs`,
`simulator_checkpoint`), fills (`fill_router`, `next_open_fill_gate`, `entry_fill_*`, ...), exits and
corporate actions (`stale_*`, `forced_exit*`, `delisted_*`, `split_handler`, `margin_runner`, ...),
and ~15 metric computers. It also nests four sub-libraries inside `lib/` (`types`, `data`,
`cash_yield`, `dividends`), which breaks the `X/lib` convention and blocks `include_subdirs`.
`simulation/README.md` is a stale phase log. `data_panel` has its library at the directory root (no
`lib/`).

**Findings.** `trading.data_panel` depends upward on `trading.strategy`, only so
`Get_indicator_adapter` can return `Strategy_interface.get_indicator_fn`. `weinstein/strategy/lib`
imports `trading.simulation.cash_yield` and `.dividends`, which are portfolio cash accounting.
`trading.simulation.data` (lazy CSV `Price_cache`, `Indicator_manager`) overlaps `data_panel`, whose
`*_kernel` modules overlap `analysis/technical`. No library here is unused.

**Target.**

```
simulation/  lib/ (include_subdirs: loop/ fills/ exits/ margin/ metrics/)  types/lib  data/lib
data_panel/  lib/  snapshot/lib (Area 2)
strategy/    lib/ (interface, position, portfolio_view)  reference/ (ema, buy_and_hold, bah_benchmark)
portfolio/   ... cash_yield/  dividends/ (6.6)
```

**Tasks.**

- [ ] 6.1 `[pure]` Rewrite `simulation/README.md` as a current module map; drop the phase log. Blast 0. Risk low.
- [ ] 6.2 `[pure]` `data_panel/*.ml{,i}` + `dune` → `data_panel/lib/`; names unchanged. Blast 1 dune file. Risk low.
- [ ] 6.3 `[pure]` `simulation/lib/{types,data,cash_yield,dividends}` → `simulation/<x>/lib`; names unchanged. Blast 4 dune files. Risk low.
- [ ] 6.4 `[pure]` After 6.3: `(include_subdirs unqualified)` in `simulation/lib` with `loop/ fills/ exits/ margin/ metrics/`. Blast 1 dune file. Risk low.
- [ ] 6.5 `[judgement]` Remove `data_panel` → `trading.strategy`: move `Get_indicator_adapter` to its consumers, or move `get_indicator_fn` into `trading.base`. Blast 6 dependents. Risk low–medium.
- [ ] 6.6 `[judgement]` `cash_yield`, `dividends` → `trading.portfolio.*` so the strategy stops importing simulation. `public_name` change, ~8 dune files. Risk medium.
- [ ] 6.7 `[judgement]` Split `trading.strategy` into the contract and `strategy/reference`; make it the home for Area 3.5's non-Weinstein strategies (decide together). Risk medium.
- [ ] 6.8 `[judgement]` `trading.simulation.data`: retire in favour of `data_panel`, or name it as the legacy CSV path; decide the `*_kernel` duplication with Area 5.3. Risk medium–high (goldens).
- [ ] 6.9 `[judgement]` The five `Types` modules: give specific names or leave. 30+ dune scopes. Risk high; last.

Overlaps: Area 1.3 (`base/fork_pool`), 2.1–2.2 (`data_panel/snapshot`), 3.5 (with 6.7), 5.1 (arch
exceptions), 5.3 (with 6.8).

## Area 7: `trading/trading/weinstein/{stops,portfolio_risk,snapshot}`

**Map.** `stops/lib` (`weinstein_trading.stops`, 14 modules, 24 consumers) is a facade: `Weinstein_stops`
includes `Stop_types` and re-exports 8 modules. `portfolio_risk/lib` (2 modules, 10 consumers).
`snapshot/` is the live weekly-picks subsystem, with no README: `lib` (`weinstein_trading.snapshot`, 22
modules), `gen/lib` (`snapshot_gen`, 29 modules, 22 deps), `gen/overrides/lib` (Area 3.3), `bin` (6
exes), `gen/bin` (`generate_weekly_snapshot`, `record_fill`).

**Findings.** `snapshot/lib` mixes the record (`Weekly_snapshot`, reader, writer, validator), 13
rendering modules (`Report_*`, `Html_*`, `Svg_*`, ...), analysis (`Pick_diff`, `Forward_trace`,
`Entry_reconciliation`) and an unrelated split/dividend checker (`Round_trip_verifier`).
`snapshot/gen/lib` is 29 modules flat, including a third home for entry gates (`Candidate_gates`,
`Participation_gate`, `Sparse_tail_gate`, `Spike_bar_gate`, `Rename_gate`, `Record_skip_gate`; see
3.4). Paired names across `lib`/`gen` (`Entry_reconcile`/`Entry_reconciliation`,
`Standing_tickets`/`Standing_ticket_replay`/`Standing_ticket_table`) hide the sound
compute-vs-render split. Test-only upward deps: `simulation/test` → Weinstein stops and
portfolio_risk; `analysis/weinstein/snapshot_pipeline/test` → `weinstein_trading.snapshot` (not on
5.1's list). `backtest/macro_dump/bin` → live `snapshot_gen`. `weinstein_stops.mli` (363 lines) has
paired variants (`compute_initial_stop` / `_with_floor` / `_with_floor_with_callbacks`, `..._of_bars`
/ `..._of_callbacks`). No duplication of stop/risk logic found.

**Target.**

```
weinstein/weekly_picks/   (was snapshot/; rename decided with 2.2)
  README.md
  lib/      (include_subdirs) record/ render/ analysis/
  gen/lib/  (include_subdirs) gates/ stops/ portfolio/ tickets/ data/ config/
```

**Tasks.**

- [ ] 7.1 `[pure]` Add `snapshot/README.md`: libraries, CLIs, the lib (record + render) vs gen (compute) split. Risk low.
- [ ] 7.2 `[pure]` `(include_subdirs unqualified)` in `snapshot/lib`: `record/ render/ analysis/`. Blast 1 dune file. Risk low.
- [ ] 7.3 `[pure]` `(include_subdirs unqualified)` in `snapshot/gen/lib`: `gates/ stops/ portfolio/ tickets/ data/ config/`. Blast 1 dune file. Risk low.
- [ ] 7.4 `[judgement]` Rename gen-side modules so each pair reads as compute vs render (e.g. `Entry_reconcile` → `Entry_reconciliation_pass`). Risk low.
- [ ] 7.5 `[judgement]` Move `Round_trip_verifier` + `verify_corporate_actions` to the corporate-actions code. Blast 2–3 dune files. Risk low.
- [ ] 7.6 `[judgement]` Test-only upward deps and `macro_dump` → `snapshot_gen`: move the tests or list them in 5.1's exceptions. Risk low.
- [ ] 7.7 `[judgement]` Rename `weinstein/snapshot` → `weinstein/weekly_picks` (+ public names), with 2.2. ~10 dune files plus `dev/weekly-picks` tooling paths. Risk medium.
- [ ] 7.8 `[judgement]` Collapse the stops API's `_of_bars` / `_with_callbacks` pairs into one entry point. 24 consumers. Risk medium (goldens byte-identical).

Overlaps: 1.2 (`stops_differential` → `stops/test`), 1.7 + 7.6 (`macro_dump`), 2.1–2.2, 3.3, 3.4 (third
gate home), 5.1, 6.6 (`portfolio_risk` beside the new portfolio cash libraries?).

## Area 8: `trading/analysis/data/{types,storage,sources,universe,synthetic,pipelines}`

**Map.** 12 dune-projects, one per directory, all public libraries, so any move between them is
`[judgement]`. `types` (4 modules, ~145 dune consumers; includes `Split_detector`, which is logic).
`storage` (`storage.interface`, `manifest`, `metadata`). `storage/csv` is its own package `csv`
(`csv`, `csv.registry`, plus root-level `corporate_actions`, `ex_dividend_stop`,
`split_dividend_guard`). `sources/{eodhd,ishares,kenneth_french,shiller,stooq,wiki_sp500}` are six
projects. `universe` (15 lib modules; 7 libraries + 7 exes in `bin/`). `synthetic` (price generators).
`pipelines` holds only `fetch_prices`. Path strings: 580 hits in 130 files outside `data/`, so moving
top-level dirs is expensive; moves inside each dir are cheap.

**Findings.** Unused: `csv.registry` (no consumer, no test); `pipelines.fetch_prices` used only by its
own bin. Libraries inside `bin/`: ishares 3, shiller 2, stooq 2, kenneth_french 1, wiki_sp500 1,
manifest 1, universe 7. Wrong home: `corporate_actions`, `split_dividend_guard`, `ex_dividend_stop`
are corporate-action and stop logic in the CSV package. `universe` depends on `eodhd`, `shiller`,
`kenneth_french`, `synthetic`, so backtest core pulls a network client in through it. Duplication: four
identical-shaped `*_curl_fetch` libraries; membership replay twice (ishares, wiki_sp500); universe
builders in five places. Naming: package `csv` shadows opam `csv`; `storage.interface`;
`universe.Snapshot` (a fifth "snapshot").

**Target.**

```
data/
  types/  storage/{interface,manifest,metadata}  storage/csv/
  corporate_actions/{lib,ex_dividend_stop,split_dividend_guard}   (8.8)
  sources/<vendor>/{lib,<tool>/lib,bin,test}   sources/common/curl_fetch (8.9)
  universe/{lib,runners/<name>/lib,bin,test}   synthetic/   (pipelines/ gone)
```

**Tasks.**

- [ ] 8.1 `[pure]` Add `data/README.md`: one line per dune-project, package names, project deps. Risk low.
- [ ] 8.2 `[pure]` `sources/{ishares,kenneth_french,shiller,stooq,wiki_sp500}`: libraries out of `bin/` into `<tool>/lib`, names unchanged; one PR per source. Risk low.
- [ ] 8.3 `[pure]` `storage/manifest/bin/manifest_rehash_lib` → `manifest/rehash/lib`. Risk low.
- [ ] 8.4 `[pure]` `universe/bin`'s 7 libraries → `universe/runners/<name>/lib`. Risk low.
- [ ] 8.5 `[pure]` `X/lib` + `X/test` layout for `corporate_actions`, `ex_dividend_stop`, `split_dividend_guard`. Risk low.
- [ ] 8.6 `[judgement]` Delete `csv.registry` or give it a consumer. Risk low.
- [ ] 8.7 `[judgement]` Retire `pipelines`, or fold `fetch_prices` into Area 4's `data_tools/`; check `dev/` callers first. Risk low.
- [ ] 8.8 `[judgement]` One corporate-actions home for `corporate_actions`, `split_dividend_guard`, `ex_dividend_stop`, with 6.6 and 7.5. ~12 dune files. Risk medium.
- [ ] 8.9 `[judgement]` Merge the four `*_curl_fetch` libraries into one shared helper (cross-project). Risk medium.
- [ ] 8.10 `[judgement]` Split `universe` into types (backtest depends only on these) and builders (eodhd, shiller, french, synthetic). Drop the unused `types` dep from `universe/dune-project`. Risk medium.
- [ ] 8.11 `[judgement]` One home for universe building (ishares/wiki builders, `analysis/scripts` universe tools), with 5.4. Risk medium.
- [ ] 8.12 `[judgement]` Names: package `csv`, `storage.interface`, `universe.Snapshot` (with 2.2). Risk medium–high.
- [ ] 8.13 `[judgement]` Merge the six `sources/*` projects into one `sources` project. ~30 dune files. Risk high; last.

Overlaps: 2.1–2.2, 4.1 (with 8.7, 8.11), 5.4, 6.6 + 7.5 (with 8.8), 6.9 (`types`), and
`analysis/weinstein/data_source` (uses `eodhd`, `csv`, `storage.metadata`).

## Area 9: `trading/analysis/technical/{indicators,ta_ocaml,trend}`

**Map.** Three dune-projects, no README. `indicators` (6 libraries: `atr` simple-mean true range;
`ema` via TA-Lib FFI rounded to 2 dp; `sma` + WMA; `relative_strength` Mansfield RS; `time_period`
daily→weekly conversion and week bucketing; `indicators.types` in folder `types/` but named
`indicator_types`), plus a one-off `ema/bin/compute_ema`. `ta_ocaml` is the TA-Lib ctypes binding,
used only by `ema`. `trend` (`Regression`, `Segmentation`, `Trend_type`, `Visualization` via
owl-plplot) plus a demo exe. `time_period` has 16 consumer dune files; `atr` only stops;
`relative_strength` only `weinstein.rs`; `trend` only `weinstein.stage`.

**Findings.** Two ATRs: `indicators.atr` (simple mean, used by stops) vs `data_panel/atr_kernel`
(Wilder). Two EMAs: TA-Lib 2-dp `indicators.ema` (stage, simulation.data, strategy) vs unrounded
`ema_kernel`, documented as intentionally different. Two SMA paths (with 6.8). `time_period` is bar
cadence infrastructure, not an indicator. `weinstein.stage` links `owl-plplot` through
`trend.Visualization`. Mansfield RS is split across two projects. `ta_ocaml` + system TA-Lib in CI
exist for one 2-dp EMA.

**Target.**

```
technical/
  README.md
  indicators/  atr/ ema/ sma/ types/   (relative_strength → weinstein/rs, 9.6)
  trend/       lib/  viz/lib  bin/
time_period → a bar-cadence home with Area 8 types (9.5)
```

**Tasks.**

- [ ] 9.1 `[pure]` Add `technical/README.md` (projects, libraries, consumers, TA-Lib requirement, pointers to the `*_kernel` counterparts); fix `CLAUDE.md:39`. Risk low.
- [ ] 9.2 `[pure]` `ema/bin/compute_ema` → `ema/compute_ema/bin` (or Area 4 `research/`); update `docs/howtos/compute_ema.md`. Risk low.
- [ ] 9.3 `[judgement]` `types/` folder vs `indicator_types` name; decide with 6.9. Risk low.
- [ ] 9.4 `[judgement]` `Visualization` → `trend/viz` library so `weinstein.stage` stops linking `owl-plplot`. 2–3 dune files. Risk low.
- [ ] 9.5 `[judgement]` `time_period` → bar-cadence home (`analysis/data/types` or new `bars`). 16 consumers. Risk medium.
- [ ] 9.6 `[judgement]` Fold `relative_strength` into `weinstein/rs`, or keep and drop `wrapped false`. Risk low–medium.
- [ ] 9.7 `[judgement]` ATR naming: make simple-mean `indicators.atr` explicit vs Wilder `atr_kernel`. Do not unify (changes stops output). Risk medium.
- [ ] 9.8 `[judgement]` Scalar vs panel indicators: name `indicators.*` as the legacy scalar path or retire it (and `ta_ocaml` + TA-Lib with it); decide with 6.8. Risk high (2-dp EMA feeds goldens).

Overlaps: 4.1, 5.1, 5.3 + 6.8 (9.8), 6.9 (9.3), 7.8 (9.7), 8.10/8.12 (9.5), analysis/weinstein (9.6).

## Area 10: `trading/analysis/weinstein/*` (signal libraries, `data_source`)

**Map.** One dune-project (`weinstein`), 17 public libraries in `X/lib` + `X/test`, no README. Most are
`wrapped false`; most folder/library names differ from `public_name` (`stage` → `weinstein.stage`,
`synthetic_adl` → `weinstein.breadth`). Layers: base `types` (35 consumers); signals `stage` (20),
`rs`, `volume`, `resistance`, `support`, `continuation`; composites `stock_analysis`, `screener` (11
modules, 2,050 lines of `.mli`; `screener.mli` 811 lines re-exports the rest), `sector`; market
`macro` (9 modules), `breadth` (one consumer, a script); held-position exits `stage3_force_exit`,
`laggard_rotation` (one consumer each, the strategy); data `data_source` (32 consumers) and its
test-only `testing`; warehouse `snapshot_pipeline`, `snapshot_runtime` (Area 2). ~800 references to
`analysis/weinstein/` across 210 files.

**Findings.** Trading code in the signal tree: `stage3_force_exit`, `laggard_rotation`
(exits); `stock_analysis` `Entry_freshness`, `Stale_entry_cap`; screener `Screener_entry_anchor`,
`Screener_prices`, `Screener_admission` (a fourth entry-gate home after 3.4, 7.3);
`macro/Index_circuit_breaker` (SPY-sleeve state machine, belongs with 3.5). Breadth in four places
(`breadth`, `macro` breadth modules, strategy `ad_bars` + `ad_series_cache`;
`Breadth_series_cache` calls itself the "breadth twin of `Ad_series_cache`"). `data_source` is
data-layer code (a third `Universe`, inventory, sector map; depends on `eodhd`, `csv`,
`storage.metadata`). `dune-project` depends list is missing `trading`, `trend`, `storage`, `file`,
`bos`. No unused libraries.

**Target.**

```
analysis/weinstein/
  README.md
  types/  signals/{stage,rs,volume,resistance,support,continuation}
  stock_analysis/  screener/lib (include_subdirs: scoring/ admission/ ranking/ diagnostics/)
  sector/  macro/lib (include_subdirs: regime/ breadth/ breaker/)
  data_source → analysis/data (10.7); exits → trading/weinstein/strategy (10.5)
```

**Tasks.**

- [ ] 10.1 `[pure]` Add `analysis/weinstein/README.md` (folder → name → public_name, layers, which libraries are signals vs trading code). Risk low.
- [ ] 10.2 `[pure]` Fix the `dune-project` depends list. Risk low.
- [ ] 10.3 `[pure]` `(include_subdirs unqualified)` in `screener/lib`: `scoring/ admission/ ranking/ diagnostics/`. Risk low.
- [ ] 10.4 `[pure]` `(include_subdirs unqualified)` in `macro/lib`: `regime/ breadth/ breaker/`. Risk low.
- [ ] 10.5 `[judgement]` `stage3_force_exit`, `laggard_rotation` → `trading/weinstein/strategy` exits (cross-project). Risk low–medium.
- [ ] 10.6 `[judgement]` One breadth home (this is 5.3); rename or move `synthetic_adl`. ~6 dune files. Risk medium.
- [ ] 10.7 `[judgement]` `data_source` (+ `testing`) → `analysis/data`; fold `Universe` into 8.10/8.11. 32 consumers. Risk medium–high.
- [ ] 10.8 `[judgement]` Ticket-level entry logic in `stock_analysis` and the screener: move to the trading side or label it as the screener's ticket stage; decide with 3.4 and 7.3. Risk medium–high.
- [ ] 10.9 `[judgement]` `Index_circuit_breaker` → the SPY-sleeve strategy's home (with 3.5, 6.7). Risk low–medium.
- [ ] 10.10 `[judgement]` Naming: names vs `public_name`, drop `wrapped false` (16 libraries), rename the tree (e.g. `analysis/signals`, 5.4). 210 files. Risk high; last.

Overlaps: 2.1–2.2, 3.4 + 7.3 (10.8), 3.5 + 6.7 (10.9), 4.1, 5.1, 5.3 (10.6), 5.4 (10.10), 6.8 + 9.8,
8.10–8.11 (10.7), 9.4, 9.6.

## Area 11: `trading/devtools/*` (OCaml linters, `checks/`)

**Map.** No README; part of the `trading` dune-project. Seven OCaml tools in three layouts
(`cc_linter`, `fn_length_linter`, `nesting_linter` single exe at root; `sexp_default_drift_linter`
5 modules at root, no `lib/`, no `.mli`; `magic_numbers_linter`, `findings_registry` with `lib/` + exe +
`test/`; `list_active_exceptions`). `checks/` holds 117 `.sh` files (62 are tests, smokes or runners),
one 1,691-line `dune` with 114 rules, 3 exception `.conf` files, `fixtures/`, and `deep_scan/`.
`devtools/checks` appears in ~145 non-log files (`dev/experiments` 22, `.claude/agents` 11,
`dev/scripts` 9, workflows 4).

**Findings.** Five kinds of thing in one flat list: code/repo linters (~40), domain-invariant checks
(~10: `goldens_affected`, `findings_registry`, `validator_diff`, ...), harness/process checks (~12:
`agent_compliance`, `status_file_integrity`, `jj_*`, ...), QC tools agents call directly
(`write_audit.sh`, `record_qc_audit.sh`, `deep_scan.sh`), and tests of `dev/` scripts (~42, in two
styles: 11 shims around `dev/scripts/*_test.sh`, ~31 tests kept here). Naming has no pattern
(`_check`, `_test`, `_smoke`, `_test_runner`, `_self_test`/`_selftest`, `linter_` prefix vs
`_linter` suffix); `arch_layer_test.sh` is a check, `budget_rollup_check.sh` is a test. Nine
`deep_scan_*_check.sh` tests sit outside `deep_scan/`. Three exception files in different formats.
**Hazard:** `check_universe_deps`, `sete_diagnostics_check`, `posix_sh_check` scan only `checks/*.sh`,
so a script moved into a subfolder silently drops out of them; widen first.

**Target.**

```
devtools/
  README.md
  linters/{cc,fn_length,nesting,magic_numbers,sexp_default_drift}/{lib,bin,test}
  exceptions/  findings_registry/
  checks/  _check_lib.sh  dune (code linters)
    invariants/  harness/  qc_tools/  deep_scan/{lib,test}  dev_tests/{dune,fixtures}
```

**Tasks.**

- [ ] 11.1 `[pure]` Add `devtools/README.md` (tools, kinds of check, how a check is wired, why `dev/` tests live here). Risk low.
- [ ] 11.2 `[pure]` Widen the `checks/*.sh` globs in the three meta-checks to recurse. Prerequisite for 11.4–11.6. Risk low.
- [ ] 11.3 `[pure]` OCaml linters → `linters/`, exe names unchanged; update `%{exe:../...}` paths and `.claude/agents/health-scanner.md`. Risk low.
- [ ] 11.4 `[pure]` `deep_scan_*_check.sh` → `deep_scan/test/` with its own `dune`. Risk low–medium.
- [ ] 11.5 `[pure]` Tests of `dev/` scripts + fixtures → `checks/dev_tests/`, one group per PR. ~42 scripts. Risk medium.
- [ ] 11.6 `[pure]` Split the rest into `invariants/`, `harness/`, `qc_tools/`; update agent callers. Risk medium.
- [ ] 11.7 `[judgement]` One naming scheme (`<x>_check.sh` + `<x>_check_test.sh`; `_runner` only for shims). Risk medium.
- [ ] 11.8 `[judgement]` One way to test `dev/` scripts (shim vs test kept here). Risk low.
- [ ] 11.9 `[judgement]` One exception-file format read by `list_active_exceptions`. Risk medium.
- [ ] 11.10 `[judgement]` Shared AST walker for the three `compiler-libs` linters, if the code shows duplication. Risk low–medium.

Overlaps: 5.1 (`arch_layer_test.sh`), Areas 1 and 3 path strings in several checks, 3.2, 7.7, 2.1,
and the queued `dev/` area (11.5, 11.8).

## Area 12: `trading/base`, `trading/scripts`, `trading/docs`, `trading/test_data`

**Map.** `trading/base` is a dune-project with one library, `file.sexp` (Sexpable save/load, 8
consumers), unrelated to `trading/trading/base`. `trading/scripts` holds one finished 2025 bar
migration (0 references). `trading/docs` holds four Feb 2026 MVP design docs (0 references; live
design docs are in `docs/design`). `trading/test_data` (750 files) is both the CI data dir
(`sectors.csv`, `share_classes.sexp`, `breadth/`, `macro/`, `split_corpus/`, private `<A-Z>/` bars)
and a fixture store: `backtest_scenarios/` (392 files, 24 families: goldens, smoke, perf, `pit-v*`,
`universes`, `sweeps`, `experiments/`, seven `staging-*`), plus `goldens-custom-universe/` (297),
`walk_forward/` (34), `tuner/`, `888-quicklook/` and two loose sexps.

**Findings.** `test_data/S/Y/manifest.sexp` looks stray. Experiment specs sit beside CI goldens with
nothing marking which ones tests read (`staging-*`, `experiments/` have 0 code hits). Names mix `_` and
`-`. `goldens-custom-universe` (universe data) vs `goldens-custom-universe-scenarios` (scenarios). No
README.

**Target.**

```
test_data/  README.md   (data-dir files stay put)
  backtest_scenarios/   (only what tests and CI read)
  experiment_specs/{walk_forward,tuner,quicklook,sweeps,staging,experiments}
```

**Tasks.**

- [ ] 12.1 `[judgement]` Delete `test_data/S/Y/manifest.sexp` after confirming `no_tracked_bars_check` doesn't need it. Risk low.
- [ ] 12.2 `[pure]` `trading/docs/*.md` → `docs/design/` (or a logs folder if superseded). Risk low.
- [ ] 12.3 `[judgement]` Delete `trading/scripts/` (finished one-shot migration). Risk low.
- [ ] 12.4 `[pure]` Add `test_data/README.md` (data-dir files vs fixtures, one line per family, who reads it). Risk low.
- [ ] 12.5 `[pure]` `888-quicklook`, `tuner/`, the two loose sexps → `experiment_specs/`. ~20 files. Risk low.
- [ ] 12.6 `[pure]` `walk_forward/` → `experiment_specs/`. 54 files, 5 code. Risk low–medium.
- [ ] 12.7 `[judgement]` `staging-*`, `backtest_scenarios/experiments` → `experiment_specs/`; check how `--fixtures-root` resolves `universes/` first. Risk medium.
- [ ] 12.8 `[judgement]` `trading/base/file` → `trading/trading/base/` or `analysis/data/storage`, so "base" means one place. Risk low–medium.
- [ ] 12.9 `[judgement]` One name separator; `goldens-custom-universe` → `universes/custom/`. 371 files. Risk medium–high; last.

Overlaps: 1.3, 1.6, 2.1, 3.2, 5.3/10.6, 8.10–8.11, 13.6.

## Area 13: `dev/`

**Map.** 31 entries. Tooling: `scripts/` (~60 entry points, 16 tests, its own `lib/`) and `lib/` (sourced
helpers plus 6 entry points and `review_pack/`). Config: `config/`, `findings/`, `rules/`. Live
coordination: `status/`, `plans/`, `notes/` (372, flat), `decisions.md`, `agent-memory/`. Logs
written by agents and workflows: `health/`, `budget/`, `reviews/`, `audit/` (last 2026-11-09),
`daily/` (last 2026-11-15). Results: `experiments/` (11,271 files), `backtest/` (golden-run
workflows), plus one-off `all_eligible`, `warmup-fix-runs`, `charts`, `runs`, `reports`, `ops`,
`sweep`, `metrics`. `weekly-picks/` mixes tool, live config, universe snapshots and output.

**Findings.** `dev/README.md` lists 6 of 31 entries and describes the April `run.sh` flow. `lib/` holds
entry points (`budget_rollup`, `consolidate_day`, `ensure_container`, `container_idle_stop`,
`run-in-env`, `cleanup-stale-worktrees`) while `scripts/lib/` is a second helper dir. Three
worktree-cleanup scripts. Results have two homes plus 8 one-off folders; OCaml uses `dev/all_eligible`
as a default output path. Top-level dirs are referenced hundreds of times (`plans/` 330 live hits,
`experiments/` 260, `notes/` 252), so they stay where they are; historical logs are never rewritten.

**Tasks.**

- [ ] 13.1 `[pure]` Rewrite `dev/README.md` as a layout map (kind, writer, live or frozen). Risk low.
- [ ] 13.2 `[judgement]` Delete `charts/`, `runs/` (0 hits); move `reports/`, `ops/` into `notes/`. Risk low.
- [ ] 13.3 `[pure]` `scripts/lib/extract_metrics.sh` → `lib/`. 5 files. Risk low.
- [ ] 13.4 `[pure]` `lib/`'s 6 entry points → `scripts/`; `lib/` keeps sourced helpers only. ~30 live files. Risk medium.
- [ ] 13.5 `[judgement]` One worktree-cleanup script; `_` in names. Risk low.
- [ ] 13.6 `[judgement]` `sweep/`, `warmup-fix-runs/`, `all_eligible/`, `backtest/` one-offs → `experiments/` (`backtest/` is workflow output; `all_eligible` is a code default). Risk medium.
- [ ] 13.7 `[judgement]` Split `weekly-picks/` into tool / config / output, with 7.7. Risk medium.
- [ ] 13.8 `[judgement]` Mark `daily/`, `audit/` frozen or retire them with `run.sh` and the matching orchestrator steps. Risk low–medium.

Overlaps: 11.5/11.8, 11.6 (`write_audit.sh` writes `audit/`), 7.7, 1.x (`all_eligible` default), 12.5, 2.1.
