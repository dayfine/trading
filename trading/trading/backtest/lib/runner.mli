(** Load universe / AD bars / sector map, build a fresh Weinstein strategy, run
    the simulator, and return a [result] holding the summary plus the
    post-filter steps and trades. Pure orchestration — no output is written. *)

open Core

val default_initial_cash : float
(** Starting cash, in dollars, of a run that does not pass [?initial_cash] to
    {!run_backtest}: $1,000,000. Every pre-#3696 run used this value, so a
    scenario that omits [initial_cash] stays byte-identical. *)

val warmup_days_for : Strategy_choice.t -> int
(** Number of calendar days the runner prepends before a scenario's [start_date]
    when it runs [strategy] — i.e.
    [warmup_start = start_date - warmup_days_for strategy]. Every
    Weinstein-family strategy needs ~52 weeks (364 days): the larger of the
    30-week stage-MA window and the 52-week RS window (was 210 — stage MA only —
    which starved the RS analyzer for the first 22 weeks of every window; see
    dev/notes/rs-warmup-gap-2026-07-07.md). The stateless Buy-and-Hold benchmark
    needs none (0). Exposed (#882-dispatched) so snapshot-warehouse tooling
    derives the same warmup window the runner uses, rather than copying the
    magic numbers. *)

val primary_index_symbol : string
(** The primary index ([GSPC.INDX]) every run loads bars for and feeds into the
    macro / relative-strength pipeline. Exposed so warehouse-building tooling
    stages the same benchmark symbol the runner reads, instead of hardcoding it.
*)

val all_snapshot_symbols : universe:string list -> string list
(** [all_snapshot_symbols ~universe] is the deduped, sorted union of every
    symbol a default [Weinstein] run stages bars for over [universe]: the
    universe itself, {!primary_index_symbol}, every SPDR sector ETF
    ({!Weinstein_strategy.Macro_inputs.spdr_sector_etfs}), and every global
    macro index ({!Weinstein_strategy.Macro_inputs.default_global_indices}).
    Reuses the exact assembly the runner builds its internal [all_symbols] from
    (with the hypothesis-testing skip toggles at their defaults), so a snapshot
    warehouse built over this set carries every macro / RS column the runner
    reads. Omitting these auxiliary symbols leaves those columns degenerate and
    the strategy produces zero trades. *)

type result = {
  summary : Summary.t;
  round_trips : Trading_simulation.Metrics.trade_metrics list;
      (** Completed round-trips derived from *every* step in
          [start_date..end_date] — the [is_trading_day] mark-to-market filter is
          NOT applied here, since trade fills are recorded independently of
          mark-to-market portfolio valuation. *)
  steps : Trading_simulation_types.Simulator_types.step_result list;
      (** Steps filtered to [start_date..end_date] on real trading days only.
          Used for the equity curve and any downstream consumer that needs a
          meaningful mark-to-market portfolio value per row. Each step carries a
          {!Trading_simulation_types.Portfolio_summary.t} projection rather than
          the full portfolio — see [final_portfolio] for the full end-of-run
          state. *)
  final_portfolio : Trading_portfolio.Portfolio.t;
      (** The full {!Trading_portfolio.Portfolio.t} as of the simulator's last
          step (i.e. the end of [warmup_start..end_date]). Carries lots,
          accounting method, and full trade history — the canonical source of
          truth for end-of-run reconciler artefacts ([open_positions.csv],
          [final_prices.csv]). Per-step [step_result.portfolio] is a skinny
          {!Portfolio_summary.t} projection that omits these details to keep
          [step_history] memory bounded; reconciler consumers must read this
          field instead. *)
  n_stop_eligible_positions : int;
      (** Count of strategy positions still under active stop evaluation (in the
          [Holding] state) at the end of the run, threaded straight through from
          {!Trading_simulation_types.Simulator_types.run_result}. Paired with
          the open-position count of [final_portfolio] by {!divergence_findings}
          to surface the portfolio↔strategy divergence the stuck-[Exiting]
          zombie produces (#1553). In a healthy run this equals the
          open-position count and the divergence check is silent. *)
  overrides : Sexp.t list;
      (** The override sexps used for this run, echoed into params.sexp *)
  stop_infos : Stop_log.stop_info list;
      (** Per-position stop info captured from strategy transitions. Each entry
          records the initial stop level, the stop level at exit, and the exit
          trigger (stop-loss, take-profit, etc.). Keyed by position_id; joinable
          with [round_trips] via symbol + entry_date. *)
  audit : Trade_audit.audit_record list;
      (** Per-trade decision-trail records captured by the strategy. Empty until
          PR-2 of the trade-audit plan wires capture sites in [_run_screen] /
          [entries_from_candidates] / the exit path. When non-empty,
          [Result_writer.write] persists it as [trade_audit.sexp]. *)
  cascade_summaries : Trade_audit.cascade_summary list;
      (** Per-Friday cascade-rejection counts captured by the strategy at the
          end of every screen call. Complements [audit] — where [audit] only
          covers candidates that were ENTERED (plus immediate rivals), this
          field records the per-cascade-phase activity for every Friday,
          including those where the cascade filtered everything. Persisted
          alongside [audit] in [trade_audit.sexp] when either is non-empty. *)
  candidate_weeks : Candidate_log.t;
      (** Per-Friday {b named} candidate populations (issue #2490). Where
          [cascade_summaries] carries the same Fridays as counts, this carries
          the names and their decision-time signals — and unlike [audit]'s
          [alternatives_considered], it is emitted even on a Friday that funded
          nothing, which is the gap it exists to close.

          [[]] unless the run was started with a [~candidate_log]; the default
          is off and costs nothing. Filtered to weeks at or after [start_date],
          matching [cascade_summaries]. Persisted as [candidates.sexp] by
          {!Candidate_log.emit}. *)
  force_liquidations : Portfolio_risk.Force_liquidation.event list;
      (** Per-position force-liquidation events recorded by the strategy (G4 —
          see [dev/notes/short-side-gaps-2026-04-29.md]). Empty when no forced
          close fired during the run. When non-empty, [Result_writer.write]
          persists it as [force_liquidations.sexp]. Each event is evidence the
          primary stop machinery failed to protect a trade — non-zero counts on
          a release run flag a regression. *)
  stale_holds : Trading_simulation.Stale_hold.event list;
      (** Per-step records of held positions whose underlying bars stopped
          arriving (typical signature of a corporate action — cash merger, stock
          merger, bankruptcy delisting, suspension — the strategy did not
          anticipate). One event per (held position, step) pair while the
          position remains stale. Filtered to events whose [date >= start_date].
          Persisted to [stale_holds.sexp] by [Result_writer.write] when
          non-empty. The detector is a recorder, not a force-closer; the
          position continues to be valued via forward-fill of the last-known
          close in {!Trading_simulation.Simulator}'s portfolio-value
          computation. *)
  final_prices : (string * float) list;
      (** Snapshot of close prices on the run's final calendar day, keyed by
          symbol. Populated by [Panel_runner.run] from the snapshot's [Close]
          field at [end_date] for every symbol still held in
          [final_portfolio.positions]; empty when the simulation never reached
          the final calendar day or no positions were held at end. Consumed by
          [Result_writer] to emit [final_prices.csv] for the external
          [trading-reconciler] tool — see
          [~/Projects/trading-reconciler/PHASE_1_SPEC.md] §3.3. *)
  universe : string list;
      (** Post-cap, sorted list of symbols the simulator actually traded over
          (excludes the primary index and sector ETFs). Persisted to
          [universe.txt] by [Result_writer.write] so downstream counterfactual
          tooling — [optimal_strategy] in particular — can scope its analysis to
          the same universe rather than reloading [data/sectors.csv] (the full
          ~10k-symbol set, which over-states what the strategy could have
          picked). *)
  dividend_max_price_fraction : float;
      (** The run's [config.dividend_max_price_fraction] (#3790). Carried so
          [Result_writer] applies the same implausible-dividend cap to
          [trades.csv]'s [dividends_received] column (#3799). *)
}

(** {1 Measurement-window restriction}

    The five values below are re-exports of {!Window_filter}, which owns the
    whole warmup-window-restriction family and documents each contract in full.
    They keep their historical [Backtest.Runner.*] names because [Result_writer]
    and [test_runner_filter] call them that way. *)

val round_trips_in_window :
  ?order_links:string String.Map.t ->
  Trading_simulation_types.Simulator_types.step_result list ->
  start_date:Date.t ->
  Trading_simulation.Metrics.trade_metrics list
(** Extract round-trips from the full (warmup-inclusive) step series, then keep
    only those whose entry landed in-window ([entry_date >= start_date]).
    Pairing must see the warmup steps or a warmup-opened long is mis-read as a
    short — full rationale in {!Window_filter.round_trips_in_window}. *)

val filter_stop_infos_in_window :
  Stop_log.stop_info list -> start_date:Date.t -> Stop_log.stop_info list
(** Drop [stop_info]s whose [entry_date] is before [start_date] — i.e. positions
    opened during the warmup window, which would otherwise corrupt [trades.csv]
    stop columns. See {!Window_filter.filter_stop_infos_in_window}. *)

val filter_force_liquidations_in_window :
  Portfolio_risk.Force_liquidation.event list ->
  start_date:Date.t ->
  Portfolio_risk.Force_liquidation.event list
(** Drop force-liquidation events that fired during the warmup window, which
    would otherwise inflate the visible event count. See
    {!Window_filter.filter_force_liquidations_in_window}. *)

val filter_audit_records_in_window :
  Trade_audit.audit_record list ->
  start_date:Date.t ->
  Trade_audit.audit_record list
(** Drop audit records whose entry-decision date is before [start_date]. See
    {!Window_filter.filter_audit_records_in_window}. *)

val filter_cascade_summaries_in_window :
  Trade_audit.cascade_summary list ->
  start_date:Date.t ->
  Trade_audit.cascade_summary list
(** Drop cascade-summary rows whose Friday [date] is before [start_date]. See
    {!Window_filter.filter_cascade_summaries_in_window}. *)

val is_trading_day :
  Trading_simulation_types.Simulator_types.step_result -> bool
(** True if [step] represents a real trading day — i.e. the simulator saw at
    least one bar for any symbol on [step.date], per the authoritative
    [step_result.had_market_bars] flag. Must NOT be applied before
    [Metrics.extract_round_trips]. See {!Window_filter.is_trading_day}. *)

val run_backtest :
  start_date:Date.t ->
  end_date:Date.t ->
  ?initial_cash:float ->
  ?overrides:Sexp.t list ->
  ?sector_map_override:(string, string) Core.Hashtbl.t ->
  ?strategy_choice:Strategy_choice.t ->
  ?trace:Trace.t ->
  ?gc_trace:Gc_trace.t ->
  ?bar_data_source:Bar_data_source.t ->
  ?shared_panels:Snapshot_runtime.Daily_panels.t ->
  ?progress_emitter:Backtest_progress.emitter ->
  ?slippage_bps:int ->
  ?cost_model:Backtest_cost_model.Cost_model.t ->
  ?candidate_log:Candidate_log.collector ->
  ?on_step_setup:Panel_runner.step_hook_setup ->
  ?universe_membership_at:(string -> Date.t -> bool) ->
  ?checkpoint:Backtest_checkpoint.request ->
  unit ->
  result
(** Run the simulator from [start_date - warmup] to [end_date], filter to the
    requested range and to trading days only, and return the [result].

    @raise Window_filter.Empty_measurement_window
      when [start_date..end_date] contains no trading day — typically because
      [start_date] is past the last bar in the loaded data. Callers that map
      this function over many windows (the weekly-start sweep, walk-forward
      folds, rolling-start cells) should catch it per window so one degenerate
      window does not abort the others; see
      {!Window_filter.Empty_measurement_window} for why the runner raises rather
      than returning a flat, zero-return [result]. Before issue #2632 this case
      escaped as a raw stdlib [Invalid_argument "List.last"].

    [initial_cash] (default {!default_initial_cash}) is the run's starting cash.
    It seeds the simulator portfolio, is recorded as
    [result.summary.initial_cash], and is the config value the in-window metric
    recompute ({!Runner_metrics.align_summary_metrics}) reads, so the summary
    and the metrics never disagree on it (#3696). Sizing is a fraction of
    portfolio value, so a smaller [initial_cash] scales position sizes down
    proportionally up to integer-share rounding.

    [universe_membership_at] is the run's dated point-in-time universe schedule:
    [f symbol as_of] answers whether [symbol] is a member of the universe on the
    screening date [as_of]. The screener cascade rejects non-members before
    stage classification; nothing else consults it, so a held position whose
    symbol leaves the schedule is held to its normal exit. [None] (the default)
    is bit-equal to the pre-schedule baseline. Callers that pass it must also
    widen [sector_map_override] to the UNION of every scheduled list, so a name
    that has dropped out still prices while held —
    {!Scenario_lib.Universe_schedule.union_sector_map} builds that union.

    [candidate_log] opts into per-week candidate capture (issue #2490),
    populating [result.candidate_weeks] as well as the passed collector. Build
    it with {!Candidate_log.create_if} from whatever flag the caller already
    has. Observability only: the gate reaches the strategy on the audit
    recorder, never on the strategy config, so it moves no strategy behaviour
    and no golden. Omitted (the default) the strategy computes no candidate
    projection and [candidate_weeks] is [[]].

    [overrides] are partial config sexps deep-merged into the default config in
    order. Each must be a record sexp with fields matching
    [Weinstein_strategy.config]. Example:
    {[
    [
      Sexp.of_string "((initial_stop_buffer 1.08))";
      Sexp.of_string "((stage_config ((ma_period 40))))";
    ]
    ]}

    [sector_map_override], when passed, replaces the sector-map normally loaded
    from [data/sectors.csv]. The backtest universe becomes exactly the keys of
    this hashtable. This is the wiring point for scenario-level universe
    selection (small / broad tiers). When [None] (the default), the runner falls
    back to [Sector_map.load] — pre-migration behaviour.

    [trace], when passed, instruments the run with per-phase timing and memory
    measurements via {!Trace.record}. Wraps these coarse phases at the runner
    level:
    - [Load_universe] — resolving the sector map
    - [Macro] — loading AD breadth bars
    - [Fill] — running the simulator main loop (all per-bar strategy work)
    - [Teardown] — extracting round-trips and gathering stop infos

    The actual simulator construction + run-loop is delegated to
    {!Panel_runner.run}, which builds [Ohlcv_panels] + [Indicator_panels] over
    the universe and threads a panel-backed [get_indicator_fn] into the
    strategy. Parity is pinned by [test_panel_loader_parity].

    Finer-grained wrap points for the per-bar phases inside [Simulator.run]
    (Sector_rank / Rs_rank / Stage_classify / Screener / Stop_update /
    Order_gen) require strategy-level instrumentation and are tracked as a
    follow-up. When [trace] is omitted, instrumentation is a no-op.

    [gc_trace], when passed, records [Gc.stat] snapshots at the same coarse
    phase boundaries as [trace] (universe-load done, macro-load done, fill done,
    teardown done). Used by Phase 1 of the hybrid-tier architecture plan to
    discriminate among load-time / per-tick / Friday-cycle residency hypotheses.

    Additionally, the panel runner snapshots [Gc.stat] before and after every
    simulator step (one step = one calendar day in the [Daily] cadence = one
    [Engine.update_market] call). Phase labels are shaped
    [step_<YYYY-MM-DD>_before] / [step_<YYYY-MM-DD>_after] so the per-day delta
    is recoverable from the CSV by pairing labels. Used by PR-1 of the
    engine-pooling plan ([dev/plans/engine-layer-pooling-2026-04-27.md]) to
    confirm on real data that [Engine.update_market] dominates the per-tick
    allocator profile before the buffer-reuse refactors land.

    Independent measurement plane from [trace]'s per-phase wall-time + RSS
    readings; both can be passed in the same run. When [gc_trace] is omitted, no
    snapshots are taken.

    [strategy_choice], when passed, selects which trading strategy the simulator
    runs (#882). Defaults to {!Strategy_choice.Weinstein} — behaviour-preserving
    for every pre-#882 caller. Set to {!Strategy_choice.Bah_benchmark} to swap
    in a Buy-and-Hold benchmark on a single symbol; the runner still loads the
    standard universe / sector-map / AD-bars machinery (wasted work for BAH but
    minimally invasive), and the [Panel_runner] dispatch picks
    {!Trading_strategy.Bah_benchmark_strategy.make} in place of
    {!Weinstein_strategy.make}. The BAH symbol must be present in the resolved
    [sector_map_override] so its CSV gets staged into the snapshot — see
    [universes/spy-only.sexp].

    [bar_data_source], when passed, selects the OHLCV backend for the
    simulator's per-tick price reads. Default is {!Bar_data_source.Csv} (the
    pre-Phase-D behaviour). {!Bar_data_source.Snapshot} switches the simulator
    to read OHLCV from a snapshot directory written by Phase B. See
    {!Bar_data_source.t} and the Phase D plan
    ([dev/plans/snapshot-engine-phase-d-2026-05-02.md]) for the full contract.

    [shared_panels], when [Some p], reuses a caller-owned
    [Snapshot_runtime.Daily_panels.t] for this run's snapshot reads instead of
    allocating + closing a fresh cache. Threaded straight through to
    {!Panel_runner.run}; see its [shared_panels] doc for the contract and the
    walk-forward cache-reuse motivation. [None] (the default) is byte-identical
    to the prior per-run create/close behaviour.

    [progress_emitter], when passed, threads a Friday-cycle checkpoint hook
    through the simulator step loop. See {!Backtest_progress.emitter}. Used by
    [backtest_runner.exe]'s [--progress-every] flag to emit a tail-able
    [progress.sexp] mid-run; tests install a recording emitter to pin emission
    cadence. That checkpoint is read-only progress information; resumable state
    is [checkpoint] below.

    [checkpoint], when passed, is threaded to {!Panel_runner.run}: write a
    resumable checkpoint every [every_n_fridays] Fridays and/or resume from the
    one in [scenario_dir] (#3477 PR 7). [None] (the default) is bit-identical.

    [on_step_setup], when passed, is threaded to {!Panel_runner.run} as its
    per-step observer — the mid-run artefact-streaming seam (#2502). Build it
    with {!Result_writer.with_trades_stream}, which owns the [trades.csv]
    stream's lifecycle; this function only forwards. Observability only: the
    hook reads the run's recorders and moves no metric, no golden, and no
    strategy behaviour, and omitting it is bit-identical.

    [cost_model], when passed, threads a {!Backtest_cost_model.Cost_model.t}
    overlay through the simulator. The runner builds a per-trade post-fill
    adjustment from {!Backtest_cost_model.Cost_model.apply_per_trade_commission}
    and threads it through {!Panel_runner.run} into
    {!Trading_simulation.Simulator.create_deps}. [None] (the default) preserves
    the zero-cost baseline byte-for-byte — every existing scenario file omits
    the field and is unaffected. Item 2 of the four-item cost-model wiring plan
    tracked in [dev/status/cost-model.md]; the per-share-commission,
    bid-ask-spread and market-impact components are not yet routed through the
    runner. *)
