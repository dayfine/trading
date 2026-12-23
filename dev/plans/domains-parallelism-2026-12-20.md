# Domains parallelism: Fork_pool to a Domain pool (design, no code)

Status: PLAN. Written 2026-12-20 on main 4ab8220df (OCaml 5.4.1, #3848). User goal (2026-12-19): OCaml 5
multicore parallelism. This is the shared-mutable-state audit that decision called for. Paths are repo-relative.

## Bottom line

- `Fork_pool` has **two** library call sites, both in `trading/trading/backtest/`. Two more places fork by hand.
  Everything else that says `--parallel` ends in one of these.
- The backtest worker is **not domain-safe today**: it shares a handful of module-level counters, one
  `Daily_panels` LRU cache (when `shared_panels` is used), and a `lazy`. All fixable and small.
- The worker is **allocation-heavy and leaks ~340 MB per fold at N=3000** (`walk_forward_executor.ml:164-170`). Fork
  is what reclaims that. Domains would put every fold's residue in one heap. So broad-universe sweeps stay on fork.
- First PR is a measurement spike, not a migration: run a small pure-compute fan-out under a domain pool and
  compare against `Fork_pool` before any production code changes.

## 1. Fork call sites

| # | Where | What it parallelises | Mode |
|---|---|---|---|
| 1 | `trading/trading/base/fork_pool/lib/fork_pool.ml` (`run_parallel` :217, `run_each_forked` :221) | The pool itself: fork per job, `Marshal` result back over a pipe (`Marshal.Closures`, :76), reassemble by index, SIGTERM siblings on first failure. Cap `max_parallel = 16` (:25). `parallel = 1` runs in-process, no fork. | library |
| 2 | `.../backtest/walk_forward/lib/walk_forward_executor.ml:189-190` (`_evaluate_all`) | One job per (variant x fold) pair: a full `Runner.run_backtest` on a fold window. Used by `walk_forward_runner`, and through `Wf_executor` by the Bayesian, sensitivity and holdout CLIs (their `--parallel` only validates against `Fork_pool.max_parallel`: `bayesian_runner_cli.ml:47`, `sensitivity_sweep_main.ml:73`, `holdout_eval_main.ml:68`, `walk_forward_runner.ml:75`). | `run_each_forked` when `fork_each` (snapshot source, parallel=1), else `run_parallel ~parallel` |
| 3 | `.../backtest/rolling_start/lib/rolling_start_runner.ml:251-254` (`_run_jobs`) | One job per rolling start date: a full backtest of the same scenario from a different start. Parent first resolves factor columns and calls `Gc.compact ()` (:286) so children do not COW-inherit a bloated heap (PR #1614). | `run_each_forked` at parallel<=1, else `run_parallel` |
| 4 | `.../backtest/scenarios/scenario_runner.ml:172` (`_fork_scenario`, `_run_scenarios_parallel` :206) | One child per scenario file; result is a sexp file on disk (`actual.sexp`), exit code signals crash/halt/checkpoint. Hand-rolled, not `Fork_pool`. | hand fork |
| 5 | `.../backtest/tuner/bin/grid_search_runner.ml:18` (`_fork_cell`, `_evaluate_grid_parallel` :42) | One child per grid cell, writes a sexp shard under `.cell-shards/`. Each cell loads its own ~1-2 GB snapshot universe. Hand-rolled. | hand fork |

Every job is a **whole backtest** (seconds to many minutes), so scheduling overhead is irrelevant and the unit of
work is coarse. That favours either model; the question is only safety and memory.

## 2. Shared mutable state the workers touch

Method: grep of module-level `ref`/`Hashtbl`/`lazy`/`Random`/`Out_channel`/FFI under `trading/` and `analysis/`
(non-test), then a read of each hit's reachability from `Runner.run_backtest`. Under fork each child gets a private
copy, so none of this has mattered. Under domains each item is a data race or a determinism leak.

**Must fix before any domain use (reachable from the worker, mutated):**

1. `trading/trading/weinstein/strategy/lib/entry_audit_capture.ml:54-61`: `_position_counter = ref 0`, bumped by
   `gen_position_id` for every entry. Ids are `SYM-wein-N`. Races, and N depends on which job ran first. It is also
   snapshotted/restored by checkpointing (`weinstein_strategy_state.ml:83,92`), so the fix has to keep that API.
   Fix: make the counter a field of the strategy state (per run), or a `Domain.DLS` key reset at run start.
2. `trading/trading/orders/lib/create_order.ml:26-28`: `_next_id_counter = ref 0`, `ord-N` ids. The comment at
   :15-25 says ids only need to be stable within one run. Same race, same fix shape (per-`Manager.t` counter, or
   DLS). Do not use a shared `Atomic`: it removes the race but keeps cross-job id interleaving, which changes
   iteration order in the order book (the very bug that comment describes).
3. `trading/trading/strategy/lib/ema_strategy.ml:15`, `buy_and_hold_strategy.ml:13`: `_position_counter = ref 0`.
   Not on the Weinstein path; same fix, lower priority (used by tests and demo strategies).
4. `trading/trading/engine/lib/market_state.ml:93,102`: `_path_seed_salt = lazy (...Sys.getenv...)`, forced
   from the price-path code. In OCaml 5, concurrent `Lazy.force` of one lazy from two domains can raise
   `Lazy.Undefined`. Fix: compute at module init (it is an env read, no reason to be lazy) or `Atomic` once-cell.
5. `trading/analysis/weinstein/snapshot_runtime/lib/daily_panels.ml:64-81`: `Daily_panels.t` holds a `Hashtbl`, a
   `Doubly_linked` LRU, and `mutable bytes / mmap_open / hits / misses / evictions` (+ `Occupancy` counters,
   `daily_panels_occupancy.ml:18-23`); `get` mutates the LRU on every hit (:166, :200), eviction closes mmaps (:116).
   Per-run instances are fine. The problem is the **shared** handle built by `Bar_data_source.build_shared_panels`
   (`backtest/lib/bar_data_source.mli:56-80`) that the walk-forward path hands to every fold. Fork gave each child a
   COW copy. Domains would share one LRU. Fix options: one `Daily_panels.t` per domain (no sharing; fd budget
   becomes `domains x max_mmap_handles`, mind the #2882 handle-cap thrash), or a `Mutex` around `get`
   (serialises the hot read path, likely a bottleneck).

**Safe or needs only a check:**

6. Per-instance state in the strategy: `weekly_ma_cache.ml:18,119` (`Hashtbl.find_or_add` on `t.table`), local
   `Hashtbl`/`ref` in `backtest/lib/runner.ml:147`, `stop_log.ml:280`, `result_writer.ml:197`. These are created per
   run and never shared, so safe as long as one run stays on one domain. Verify nothing stores them in a global.
7. `Random`: no global `Random.*` in library code (grep: only `State.make [| seed |]` forms: `price_path.ml`,
   `variant_matrix.ml:137`, `rolling_start_runner.ml:23`, `bayesian_opt.ml:24`). `Random.self_init` appears only in
   two analysis scripts (`above_30w_ema/bin/main.ml:12`, `fetch_prices/bin/main.ml:12`), not workers. OCaml 5's
   default `Random` state is domain-local anyway. Safe.
8. mmap snapshot handles: `trading/trading/data_panel/panel_snapshot.ml:86,156` (`Caml_unix.map_file`) and the
   Bigarray panels. A read-only mapping can be read from many domains. `Daily_panels` ownership is item 5.
   Bigarray is not copied by `Marshal` between domains (no marshalling needed), a plus.
9. **ta-lib via ctypes** (`trading/analysis/technical/ta_ocaml/lib/dune`, `(concurrency sequential)`). Reached from the
   worker through `Ema.calculate_ema` (`panel_callbacks.ml:65`, `weekly_ma_cache.ml:60`,
   `simulation/lib/data/indicator_computer.ml:34`). `Ta.initialize` is only called in `compute_ema.ml:12`, never in
   the backtest path, so the library runs uninitialised. On OCaml 5 a C stub that does not enter a blocking
   section still runs **concurrently** with other domains' code, so ta-lib's thread safety is what matters, and I did not
   verify it. Cheapest resolution: replace the EMA call with a pure-OCaml EMA (a 10-line recurrence, and the
   result must match to the bit; pin with a test over real series), which also removes the FFI from the hot path.
10. **Owl**: only `Owl.Maths.erf/erfinv` (`backtest/stats/lib/normal_dist.ml:3,9`, pure functions) and
    `Owl.Mat/Linalg` in the Bayesian GP (`tuner/lib/bayesian_opt*.ml`). The GP runs in the driver, not in workers.
    Owl/BLAS state is global and unaudited, so keep GP work on the main domain.
11. Output and logging: ~186 `eprintf`/`printf`-family calls under `backtest/lib`, `weinstein/strategy/lib`,
    `walk_forward/lib`, `rolling_start/lib`. Core `eprintf` on stderr from several domains will not corrupt memory
    but will interleave lines (today children interleave too, but each is a separate process buffer). File writers
    (`result_writer.ml:72,138`, `gc_trace.ml:81`, `step_journal.ml:12`, `checkpoint_files.ml:12`,
    `backtest_progress.ml:18`) write per-run output dirs; safe only if two jobs never share a directory (walk-forward
    scenario dirs are keyed by variant+fold; confirm for rolling-start, where every start shares one scenario name).
    Fix: route progress through one mutex-guarded logger or collect per-job and print in the parent.
12. `Gc.compact` (`walk_forward_executor.ml:110`, `rolling_start_runner.ml:286`): stop-the-world on all domains in
    OCaml 5. Must not run inside a domain worker; the :110 call is already skipped on the shared-panels path.
13. `trading/analysis/data/universe/lib/asset_type_blocklist.ml:14`: toplevel `empty` Hashtbl. Never mutated
    (named `empty`), but make it immutable or assert so.
14. Environment: `Sys.getenv` reads are fine; the only `putenv` calls are in analysis chart scripts, not workers.

## 3. Which sites go where

| Site | Verdict | Why |
|---|---|---|
| 2 walk-forward, CSV source / small universe | **Domain pool candidate** (after items 1-5 fixed) | Folds are independent; no snapshot leak at small N. |
| 2 walk-forward, broad-universe snapshot (`fork_each`) | **Stay on fork** | The fork exists to reclaim ~340 MB/fold of uncollectible residue and to reset the `VMAllocationTracker` slab (crash at ~fold 13 in-process). Domains share one heap and one slab. |
| 3 rolling-start | **Domain candidate for small universes; fork for broad** | Same shape as 2. It already calls `Gc.compact` pre-fork because COW inherits the parent RSS (PR #1614). |
| 4 scenario_runner | **Stay on fork** | Crash isolation by design (a crashed scenario writes a sentinel `actual.sexp`, exit codes carry halt/checkpoint), and `Stdlib.exit` from a child. Domains cannot be killed or isolated; an uncaught OOM takes down the whole run. |
| 5 grid_search_runner | **Stay on fork** | Each cell loads its own 1-2 GB universe; memory isolation is the design (comment at :9-15). |
| 1 `Fork_pool` | **Keep**, add a sibling `Domain_pool` with the same `run_parallel ~parallel ~jobs` shape | Callers choose per site; no big-bang replacement. |

Interface for the sibling: `Domain_pool.run_parallel : parallel:int -> jobs:(unit -> 'a) array -> 'a array`, results in
input order, first failure re-raised with the job index (match `Fork_pool`'s message so
`test_walk_forward_executor_parallel.ml` assertions carry over). Implement with stdlib `Domain` + `Mutex` + an
`Atomic` next-index (about 40 lines) rather than adding Domainslib: the jobs are coarse, we need no work stealing, and a
new opam dependency costs a CI image rebuild. Revisit Domainslib only if a finer-grained fan-out appears.
No marshalling, so jobs may return any value, but they must not capture mutable parent state (same rule as today).

## 4. Determinism risks (backtests and goldens)

- **Id counters (items 1-2)** are the main one. Fork children start from the parent's counter value, so every job
  sees the same ids regardless of order. Any shared counter makes ids depend on scheduling; position ids feed
  `trades.csv`, the audit join key (`position_id` is the only join key) and checkpoints. Per-run counters keep output
  bit-identical to sequential.
- **Floating-point reduction order**: jobs are independent and results are reassembled by index, so no reduction
  crosses jobs. Keep it that way; do not add cross-job accumulation.
- **Output ordering**: stderr/progress order changes (item 11); goldens read files, not stderr.
- **Path-seed salt (item 4)**: `TRADING_PATH_SEED_SALT` is read once per process; all domains see the same value.
- **Float semantics**: unchanged between processes and domains on the same machine; the 5.4.1 goldens already passed (#3848).
- **Test for it**: a "domain vs sequential" equality test on the same jobs, run with several `parallel` values and
  with the order of jobs shuffled, comparing ids and trade lists, not just totals. The existing parallel executor test
  (`walk_forward/test/test_walk_forward_executor_parallel.ml`, modes `[1; 4]`) is the template.
- **Memory**: peak RSS = one heap holding all concurrent jobs, not N separate heaps; GC pressure is global. Domain count
  has to be capped by RSS budget, not just cores (12 cores / 25 GB on the dev Mac; CI is smaller).

## 5. Staged plan

**Stage 0 (first PR, small, additive): `Domain_pool` + measurement.** Add
`trading/trading/base/domain_pool/{lib,test}` with the interface above and unit tests (order, first-failure index,
`parallel = 1` runs inline, exception text matches `Fork_pool`). No call site changes. Add
`dev/scripts/domain_pool_bench.sh` that runs one pure numeric job (a kernel such as `Ema_kernel` over a synthetic
panel, which touches none of items 1-5; a real backtest cannot be used until Stage 1) under `Fork_pool` and `Domain_pool` at parallel 1/2/4/8 and prints wall time and
peak RSS. Local gates: `dune build` on the new dir and `@fmt`; tests run on CI.

**Stage 1: make the worker domain-safe, behaviour-preserving.** One PR per group, each pinned by an
unchanged-output test: (a) id counters to per-run state (items 1-3); (b) `_path_seed_salt` eager (4); (c) replace
ta-lib EMA with the OCaml recurrence, bit-identical test over goldens' series (9); (d) logger for progress (11).
Fork behaviour must stay byte-identical, so goldens do not move.

**Stage 2: opt-in domain mode for walk-forward on small universes.** Add `--executor domains|fork` (default `fork`) to
`Walk_forward_executor`; per-domain `Daily_panels` (item 5). Equality test from section 4. Run the full golden suite
in both modes on CI.

**Stage 3: rolling-start on the same switch, then decide on defaults.** Flip a default only through
`dev/rules/experiment-flag-discipline.md` / `config-default-blast-radius.md` and only if Stage 2 shows a win that is
not eaten by memory. Sites 4 and 5 and every broad-universe path remain fork.

## Measuring the speedup

- Metric: wall seconds and peak RSS (`/usr/bin/time -l` on macOS, `-f %M` on Linux, as `dev/scripts/perf_tier1_smoke.sh`
  does) for the same spec at `parallel` = 1, 2, 4, 8, `Fork_pool` vs `Domain_pool`, best of 3, warm cache, nothing
  else running (`dev/rules/container-capacity-scheduling.md`).
- Workloads: (a) Stage-0 synthetic job for pool overhead; (b) a small-golden walk-forward (CSV source) for the real
  worker; (c) a broad-universe cell only to confirm it should stay on fork (expect RSS blow-up, report it).
- Pass bar for adopting domains at a site: >= 1.3x faster than fork at the same `parallel`, peak RSS no more than
  1.5x, and output byte-identical to sequential. Record numbers in the Stage 2 PR body. If only RSS or speed
  wins, not both, stay on fork.
- Expected: fork already scales near-linearly on coarse jobs, so the gain is mostly the saved fork + marshal +
  COW page-fault cost, small against minutes-long jobs. The real upside is sharing one mmap'd snapshot and
  one decoded panel set across jobs (one decode instead of N), which is only a win if item 5 is solved without a
  global lock. Say so honestly before investing past Stage 1.

## Open questions

- Is ta-lib reentrant? Moot if item 9(c) lands.
- Does `rolling_start` give each start its own output dir (item 11)?
- Does 5.4's per-domain minor heap need `OCAMLRUNPARAM=s=` tuning for these allocation-heavy jobs? Measure in Stage 0.
