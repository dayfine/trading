(* @large-module: backtest orchestration covers config-override deep-merge,
   universe + sector-map resolution, AD-breadth + sector-ETF loading (each
   gated by hypothesis-testing toggles in [Weinstein_strategy.config]), and
   the dispatch into the panel-backed runner. The actual simulator
   construction + run-loop lives in [panel_runner.ml]; this module owns
   the dependency-loading orchestration only. *)
open Core
open Trading_simulation
module Sim_types = Trading_simulation_types.Simulator_types

(* Configuration constants *)

let index_symbol = "GSPC.INDX"
let default_initial_cash = 1_000_000.0
let commission = { Trading_engine.Types.per_share = 0.01; minimum = 1.0 }

(** Number of calendar days to prepend before [start_date] when the simulator
    runs. The RS analyzer needs [rs_ma_period] (52wk default) aligned weekly
    bars to compute a Mansfield RS score, so every Weinstein-family strategy
    warms up against the larger of its 30-week stage MA and the 52-week RS
    window — ~52 weeks = ~364 days. (Was 210 — sized for the stage MA only —
    which left [analysis.rs = None] for every symbol in the first 22 weeks of
    every window; see dev/notes/rs-warmup-gap-2026-07-07.md.) The Buy-and-Hold
    benchmark is stateless and would otherwise enter its single position at
    [warmup_start] instead of [start_date], which corrupts the day-1-entry
    semantics the BAH baseline is pinned against. Strategy-dispatched (#882):
    the shared non-BAH value is named [_weekly_strategy_warmup_days]. *)
let _weekly_strategy_warmup_days = 364

let warmup_days_for : Strategy_choice.t -> int = function
  | Bah_benchmark _ -> 0
  | Weinstein | Spy_only_weinstein _ | Sector_rotation_weinstein _
  | Breaker_spy_sleeve _ ->
      _weekly_strategy_warmup_days

(* Public types *)

type result = {
  summary : Summary.t;
  round_trips : Metrics.trade_metrics list;
  steps : Sim_types.step_result list;
  final_portfolio : Trading_portfolio.Portfolio.t;
  n_stop_eligible_positions : int;
  overrides : Sexp.t list;
  stop_infos : Stop_log.stop_info list;
  audit : Trade_audit.audit_record list;
  cascade_summaries : Trade_audit.cascade_summary list;
  candidate_weeks : Candidate_log.t;
  force_liquidations : Portfolio_risk.Force_liquidation.event list;
  stale_holds : Trading_simulation.Stale_hold.event list;
      (** Per-step records of held positions whose underlying bars stopped
          arriving (typical signature of a corporate action — cash merger, stock
          merger, bankruptcy delisting, suspension — the strategy did not
          anticipate). One event per (held position, step) pair while the
          position remains stale. Filtered to events whose [date >= start_date]
          (i.e. dropping warmup-window staleness). Persisted to
          [stale_holds.sexp]. See {!Trading_simulation.Stale_hold}. *)
  final_prices : (string * float) list;
  universe : string list;
      (** Post-cap, sorted list of symbols the simulator actually traded over
          (excludes the primary index and sector ETFs). Persisted to
          [universe.txt] by [Result_writer.write] so downstream counterfactual
          tooling — [optimal_strategy] in particular — can scope its analysis to
          the same universe rather than reloading [data/sectors.csv] (the full
          ~10k-symbol set, which over-states what the strategy could have
          picked). *)
  dividend_max_price_fraction : float;
      (** The run's [config.dividend_max_price_fraction] (#3790). *)
}

(* Measurement-window restriction — the whole family (the trading-day
   predicate, the two step views, and the per-recorder warmup-prefix drops)
   lives in {!Window_filter}. Re-exported here because these five were already
   part of the public [Backtest.Runner] surface ([Result_writer] and
   [test_runner_filter] call them by that name); [Window_filter] owns the
   contracts. *)

let is_trading_day = Window_filter.is_trading_day
let round_trips_in_window = Window_filter.round_trips_in_window
let filter_stop_infos_in_window = Window_filter.filter_stop_infos_in_window

let filter_audit_records_in_window =
  Window_filter.filter_audit_records_in_window

let filter_cascade_summaries_in_window =
  Window_filter.filter_cascade_summaries_in_window

let filter_force_liquidations_in_window =
  Window_filter.filter_force_liquidations_in_window

(* Config overrides via sexp deep-merge — see {!Overlay_validator} for the
   deep-merge + unknown-key validation. Extracted to a sibling module to keep
   this file under the @large-module size limit. *)

let _apply_overrides = Overlay_validator.apply_overrides

(* Dependency loading *)

type _deps = {
  data_dir_fpath : Fpath.t;
  ticker_sectors : (string, string) Hashtbl.t;
  universe : string list;
      (** Post-cap, sorted list of universe symbols (excluding the primary index
          and sector ETFs). Same set the runner trades over and the value
          carried forward into [Runner.result.universe] / [universe.txt]. *)
  universe_size : int;
  ad_bars : Macro.ad_bar list;
  breadth_bars : Macro.breadth_bar list;
  config : Weinstein_strategy.config;
  all_symbols : string list;
  cash_yield : Trading_simulation_cash_yield.Cash_yield.t option;
      (** #3137: [config.cash_yield] resolved once; [None] at the default. *)
}

(* #3137: resolve the cash-yield source (reads the series file iff armed). An
   unreadable or empty series fails the run loudly rather than earning 0. *)
let _resolve_cash_yield ~data_dir (config : Weinstein_strategy.config) =
  Trading_simulation_cash_yield.Cash_yield.resolve config.cash_yield
    ~fee_bp:config.cash_yield_fee_bp ~data_dir
  |> Result.map_error ~f:(fun e ->
      "Backtest.Runner: cash_yield: " ^ Status.show e)
  |> Result.ok_or_failwith

let _resolve_ticker_sectors ~data_dir sector_map_override =
  match sector_map_override with
  | Some tbl ->
      eprintf "Using scenario-provided sector map (%d symbols)...\n%!"
        (Hashtbl.length tbl);
      tbl
  | None ->
      eprintf "Loading universe from sectors.csv...\n%!";
      Sector_map.load ~data_dir

(** Apply [config.universe_cap] to the (sorted) universe + sector map.

    [universe_cap = Some n] truncates the universe to the first [n] symbols
    after the existing [String.compare] sort and rebuilds [ticker_sectors] with
    only the kept symbols. Hypothesis-testing field — see [config] doc. [None]
    (default) returns the inputs unchanged. *)
let _apply_universe_cap ~ticker_sectors ~universe ~cap =
  match cap with
  | None -> (ticker_sectors, universe)
  | Some n when n >= List.length universe -> (ticker_sectors, universe)
  | Some n ->
      let kept = List.take universe n in
      let kept_set = String.Set.of_list kept in
      let trimmed = Hashtbl.create (module String) in
      Hashtbl.iteri ticker_sectors ~f:(fun ~key ~data ->
          if Set.mem kept_set key then Hashtbl.set trimmed ~key ~data);
      eprintf
        "universe_cap = Some %d: truncated universe from %d to %d symbols\n%!" n
        (List.length universe) (List.length kept);
      (trimmed, kept)

(** The composed A-D bars, rescaled per [config.ad_splice_rescale]. *)
let _read_ad_bars ~data_dir ~(config : Weinstein_strategy.config) =
  Weinstein_strategy.Ad_bars.load_with ~rescale:config.ad_splice_rescale
    ~max_interior_gap_days:
      Weinstein_strategy.Ad_bars.default_max_interior_gap_days ~data_dir

(** Load AD breadth bars unless [config.skip_ad_breadth = true]. The skip path
    short-circuits to the same [[]] value [Ad_bars.load] returns when the
    underlying CSVs are absent, so downstream macro readers experience the same
    degraded mode. Hypothesis-testing flag — see [config] doc. *)
let _load_ad_bars ?trace ~data_dir ~universe_size
    ~(config : Weinstein_strategy.config) () =
  if config.skip_ad_breadth then (
    eprintf "skip_ad_breadth = true: AD breadth bars NOT loaded (degraded)\n%!";
    [])
  else (
    eprintf "Loading AD breadth bars...\n%!";
    Trace.record ?trace ~symbols_out:universe_size Trace.Phase.Macro (fun () ->
        _read_ad_bars ~data_dir ~config))

(** Load the daily universe-breadth series, honouring the same
    [config.skip_ad_breadth] switch as {!_load_ad_bars}: the flag means "run
    without exchange-breadth inputs", and participation breadth is the same
    class of input. The skip path returns [[]], which is exactly what
    {!Weinstein_strategy.Breadth_bars.load} returns for a missing CSV, so
    downstream readers experience one degraded mode rather than two. *)
let _load_breadth_bars ~data_dir ~(config : Weinstein_strategy.config) =
  if config.skip_ad_breadth then []
  else Weinstein_strategy.Breadth_bars.load ~data_dir

(** Honor [config.skip_sector_etf_load] by clearing [config.sector_etfs] so no
    sector-ETF bars are loaded downstream. Hypothesis-testing flag — see
    [config] doc. *)
let _maybe_clear_sector_etfs (config : Weinstein_strategy.config) =
  if config.skip_sector_etf_load then (
    eprintf "skip_sector_etf_load = true: sector ETFs NOT loaded (degraded)\n%!";
    { config with sector_etfs = [] })
  else config

(** Build the runner's base config: defaults + the canonical macro pipeline
    (full SPDR sector ETF list + global indices). Returns a config that still
    has the C1 hypothesis-testing toggles at their defaults; [_load_deps]
    threads [overrides] through this and then honors any toggles set there. *)
let _runner_base_config ~universe =
  let cfg = Weinstein_strategy.default_config ~universe ~index_symbol in
  {
    cfg with
    indices =
      {
        primary = index_symbol;
        global = Weinstein_strategy.Macro_inputs.default_global_indices;
      };
    sector_etfs = Weinstein_strategy.Macro_inputs.spdr_sector_etfs;
  }

(** Union of all symbols the runner needs bar data for: primary index, the
    (post-cap) universe, and every sector ETF + global index that survived the
    [skip_sector_etf_load] toggle. Deduped + sorted so callers can rely on a
    stable order. *)
let _all_runner_symbols ~(config : Weinstein_strategy.config) ~universe =
  let sector_etf_symbols =
    List.map config.sector_etfs ~f:(fun (sym, _) -> sym)
  in
  let global_index_symbols =
    List.map config.indices.global ~f:(fun (sym, _) -> sym)
  in
  (index_symbol :: universe) @ sector_etf_symbols @ global_index_symbols
  |> List.dedup_and_sort ~compare:String.compare

(* The primary index symbol every run loads bars for and feeds the macro / RS
   pipeline. Surfaced via [runner.mli] so warehouse-building tooling can stage
   the same benchmark the runner reads, rather than hardcoding it. *)
let primary_index_symbol = index_symbol

(* All symbols a default [Weinstein] run would stage bars for over [universe]:
   the (post-cap) universe, the primary index, and the full SPDR sector-ETF +
   global-index macro set with the hypothesis-testing skip toggles at their
   defaults (i.e. nothing skipped). Reuses the same [_runner_base_config] +
   [_all_runner_symbols] the runner builds [_deps.all_symbols] from, so the two
   agree by construction. See [runner.mli]. *)
let all_snapshot_symbols ~universe =
  _all_runner_symbols ~config:(_runner_base_config ~universe) ~universe

let _load_deps ?trace ?gc_trace ~overrides ~sector_map_override () =
  let data_dir_fpath = Data_path.default_data_dir () in
  let data_dir = Fpath.to_string data_dir_fpath in
  let ticker_sectors =
    Trace.record ?trace Trace.Phase.Load_universe (fun () ->
        _resolve_ticker_sectors ~data_dir:data_dir_fpath sector_map_override)
  in
  Gc_trace.record ?trace:gc_trace ~phase:"load_universe_done" ();
  let universe =
    Hashtbl.keys ticker_sectors |> List.sort ~compare:String.compare
  in
  (* Build the base config + apply overrides FIRST so the hypothesis-testing
     toggles are populated before we use them to gate AD-breadth +
     sector-ETF loads and to apply the universe cap. *)
  let config = _apply_overrides (_runner_base_config ~universe) overrides in
  let ticker_sectors, universe =
    _apply_universe_cap ~ticker_sectors ~universe ~cap:config.universe_cap
  in
  let universe_size = List.length universe in
  eprintf "Universe: %d stocks\n%!" universe_size;
  let config = _maybe_clear_sector_etfs { config with universe } in
  (* #3015: fill the share-class map from the committed file iff the flag is
     armed (no-op, no file read, when it is off). *)
  let config = Weinstein_strategy.resolve_share_class_map ~data_dir config in
  let ad_bars = _load_ad_bars ?trace ~data_dir ~universe_size ~config () in
  let breadth_bars = _load_breadth_bars ~data_dir ~config in
  Gc_trace.record ?trace:gc_trace ~phase:"macro_done" ();
  let all_symbols = _all_runner_symbols ~config ~universe in
  {
    data_dir_fpath;
    ticker_sectors;
    universe;
    universe_size;
    ad_bars;
    breadth_bars;
    config;
    all_symbols;
    cash_yield = _resolve_cash_yield ~data_dir config;
  }

(* Simulation *)

(** Build the [Panel_runner.input] view of the loaded deps — the only fields the
    panel-backed runner needs. *)
let _panel_input_of_deps (deps : _deps) : Panel_runner.input =
  {
    data_dir_fpath = deps.data_dir_fpath;
    ticker_sectors = deps.ticker_sectors;
    ad_bars = deps.ad_bars;
    breadth_bars = deps.breadth_bars;
    config = deps.config;
    all_symbols = deps.all_symbols;
    cash_yield = deps.cash_yield;
  }

let _run_panel_backtest ~deps ~start_date ~end_date ~warmup_days ~initial_cash
    ?on_step_setup ?strategy_choice ?trace ?gc_trace ?bar_data_source
    ?shared_panels ?progress_emitter ?slippage_bps ?cost_model ?candidate_log
    ?universe_membership_at ?checkpoint () =
  Panel_runner.run
    ~input:(_panel_input_of_deps deps)
    ~start_date ~end_date ~warmup_days ~initial_cash ~commission
    ?strategy_choice ?trace ?gc_trace ?bar_data_source ?shared_panels
    ?progress_emitter ?slippage_bps ?cost_model ?candidate_log ?on_step_setup
    ?universe_membership_at ?checkpoint ()

let _make_summary ~start_date ~end_date ~initial_cash ~deps ~steps_in_range
    ~steps ~final_value ~round_trips ~sim_result ~stale_holds : Summary.t =
  let stale_held_symbols =
    stale_holds
    |> List.map ~f:(fun (e : Trading_simulation.Stale_hold.event) -> e.symbol)
    |> List.dedup_and_sort ~compare:String.compare
  in
  {
    start_date;
    end_date;
    universe_size = deps.universe_size;
    n_steps = List.length steps;
    initial_cash;
    final_portfolio_value = final_value;
    n_round_trips = List.length round_trips;
    stale_held_symbols;
    metrics =
      Runner_metrics.align_summary_metrics ?cash_yield:deps.cash_yield
        ~initial_cash ~sim_result ~round_trips ~steps_in_range ~start_date
        ~end_date ();
  }

(** Symbol accessor for [portfolio_position]. *)
let _position_symbol (p : Trading_portfolio.Types.portfolio_position) = p.symbol

(** Filter [final_close_prices] to symbols that are still held in the run's
    [final_portfolio]. Empty result when no positions are open at end of run.
    The reconciler only references [final_prices.csv] via the join key against
    [open_positions.csv], so prices for never-held or already-closed symbols are
    not needed and would just bloat the artefact. *)
let _final_prices_for_held_symbols
    ~(final_portfolio : Trading_portfolio.Portfolio.t) ~final_close_prices =
  let held =
    final_portfolio.positions
    |> List.map ~f:_position_symbol
    |> String.Set.of_list
  in
  List.filter final_close_prices ~f:(fun (sym, _) -> Set.mem held sym)

(** Collect all in-window teardown artefacts (round trips, stop infos, audit
    records, cascade summaries, force liquidations) from the simulation logs.
    [all_steps] is the warmup-inclusive step series ([sim_result.steps]). *)
let _collect_teardown_artefacts ~stop_log ~trade_audit ~force_liquidation_log
    ~all_steps ~order_links ~start_date =
  ( round_trips_in_window ~order_links all_steps ~start_date,
    filter_stop_infos_in_window (Stop_log.get_stop_infos stop_log) ~start_date,
    filter_audit_records_in_window
      (Trade_audit.get_audit_records trade_audit)
      ~start_date,
    filter_cascade_summaries_in_window
      (Trade_audit.get_cascade_summaries trade_audit)
      ~start_date,
    filter_force_liquidations_in_window
      (Force_liquidation_log.events force_liquidation_log)
      ~start_date )

(** Extract and in-window-filter all post-simulation artefacts: round trips,
    stop infos, audit records, cascade summaries, force liquidations, and stale
    holds. Wrapped in a [Trace.Teardown] span. *)
let _extract_filtered_logs ?trace ?gc_trace ~stop_log ~trade_audit
    ~force_liquidation_log ~stale_hold_log ~all_steps ~order_links ~start_date
    () =
  let round_trips, stop_infos, audit, cascade_summaries, force_liquidations =
    Trace.record ?trace Trace.Phase.Teardown (fun () ->
        _collect_teardown_artefacts ~stop_log ~trade_audit
          ~force_liquidation_log ~all_steps ~order_links ~start_date)
  in
  Gc_trace.record ?trace:gc_trace ~phase:"teardown_done" ();
  let stale_holds =
    Window_filter.filter_stale_holds_in_window
      (Trading_simulation.Stale_hold.Log.events stale_hold_log)
      ~start_date
  in
  ( round_trips,
    stop_infos,
    audit,
    cascade_summaries,
    force_liquidations,
    stale_holds )

(* Widest breadth hole, in calendar days, that setup accepts silently. 14
   calendar days can hold at most 10 trading days, so any reported gap is more
   than 10 missing sessions (issue #3238). *)
let _ad_breadth_warn_gap_days = 14

(** Warn on stderr, one line per gap, when the composed A-D breadth series has a
    hole wider than [_ad_breadth_warn_gap_days] inside
    [[warmup_start, end_date]]. A missing breadth input otherwise reads to the
    macro analyzer as a frozen indicator, never as n/a (issue #3238). Silent
    when [skip_ad_breadth] is armed: that degraded mode is announced at load.
    The lines come from {!Weinstein_strategy.Ad_bars.gap_warnings}, which is
    unit-tested in [test_ad_bars_compose.ml]. *)
let _warn_ad_breadth_gaps ~(deps : _deps) ~warmup_start ~end_date =
  Weinstein_strategy.Ad_bars.gap_warnings deps.ad_bars
    ~skip:deps.config.skip_ad_breadth ~start_date:warmup_start ~end_date
    ~max_gap_days:_ad_breadth_warn_gap_days
  |> List.iter ~f:(eprintf "%s\n%!")

let _log_backtest_window ~start_date ~end_date ~warmup_start ~deps =
  _warn_ad_breadth_gaps ~deps ~warmup_start ~end_date;
  eprintf "Total symbols (universe + index + sector ETFs): %d\n%!"
    (List.length deps.all_symbols);
  eprintf "Running backtest (%s to %s, warmup from %s)...\n%!"
    (Date.to_string start_date)
    (Date.to_string end_date)
    (Date.to_string warmup_start)

(* Post-simulation assembly: filter steps to the requested window, extract the
   teardown artefacts, and build the [result] record. Split out of
   [run_backtest] to keep that function under the length limit.

   Raises {!Window_filter.Empty_measurement_window} when the requested window
   holds no trading day (previously a raw [Invalid_argument "List.last"] from
   the final-value read — issue #2632). *)
let _assemble_result ~start_date ~end_date ~initial_cash ~deps ~overrides
    ~(sim_result : Sim_types.run_result) ~stop_log ~trade_audit
    ~force_liquidation_log ~stale_hold_log ~final_close_prices ~candidate_log
    ?trace ?gc_trace () =
  let {
    Window_filter.steps_in_range;
    steps;
    final_portfolio_value = final_value;
  } =
    Window_filter.of_steps sim_result.steps ~start_date ~end_date
  in
  let ( round_trips,
        stop_infos,
        audit_raw,
        cascade_summaries,
        force_liquidations,
        stale_holds ) =
    _extract_filtered_logs ?trace ?gc_trace ~stop_log ~trade_audit
      ~force_liquidation_log ~stale_hold_log ~all_steps:sim_result.steps
      ~order_links:sim_result.order_position_links ~start_date ()
  in
  let summary =
    _make_summary ~start_date ~end_date ~initial_cash ~deps ~steps_in_range
      ~steps ~final_value ~round_trips ~sim_result ~stale_holds
  in
  let final_portfolio = sim_result.final_portfolio in
  {
    summary;
    round_trips;
    steps;
    final_portfolio;
    n_stop_eligible_positions = sim_result.n_stop_eligible_positions;
    overrides;
    stop_infos;
    audit =
      Execution_faithfulness.enrich_for_config ~audit:audit_raw ~round_trips
        ~config:deps.config;
    cascade_summaries;
    candidate_weeks = Candidate_log.weeks_in_window candidate_log ~start_date;
    force_liquidations;
    stale_holds;
    final_prices =
      _final_prices_for_held_symbols ~final_portfolio ~final_close_prices;
    universe = deps.universe;
    dividend_max_price_fraction = deps.config.dividend_max_price_fraction;
  }

let run_backtest ~start_date ~end_date ?(initial_cash = default_initial_cash)
    ?(overrides = []) ?sector_map_override
    ?(strategy_choice = Strategy_choice.default) ?trace ?gc_trace
    ?bar_data_source ?shared_panels ?progress_emitter ?slippage_bps ?cost_model
    ?candidate_log ?on_step_setup ?universe_membership_at ?checkpoint () =
  let deps = _load_deps ?trace ?gc_trace ~overrides ~sector_map_override () in
  let warmup_days = warmup_days_for strategy_choice in
  let warmup_start = Date.add_days start_date (-warmup_days) in
  _log_backtest_window ~start_date ~end_date ~warmup_start ~deps;
  let ( sim_result,
        stop_log,
        trade_audit,
        force_liquidation_log,
        stale_hold_log,
        final_close_prices ) =
    _run_panel_backtest ~deps ~start_date ~end_date ~warmup_days ~initial_cash
      ?on_step_setup ~strategy_choice ?trace ?gc_trace ?bar_data_source
      ?shared_panels ?progress_emitter ?slippage_bps ?cost_model ?candidate_log
      ?universe_membership_at ?checkpoint ()
  in
  Gc_trace.record ?trace:gc_trace ~phase:"fill_done" ();
  _assemble_result ~start_date ~end_date ~initial_cash ~deps ~overrides
    ~sim_result ~stop_log ~trade_audit ~force_liquidation_log ~stale_hold_log
    ~final_close_prices ~candidate_log ?trace ?gc_trace ()
