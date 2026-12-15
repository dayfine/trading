open Core
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader

type inputs = {
  config : Weinstein_strategy.config;
  system_version : string;
  as_of : Date.t;
  bar_reader : Bar_reader.t;
  ticker_sectors : (string * string) list;
  live_portfolio : Live_portfolio.t;
  portfolio_is_placeholder : bool;
  breadth : Snapshot_macro.breadth;
}

(* Weekly bars for one symbol as of [as_of], using the strategy's own
   aggregation (so what the generator screens on is bit-identical to what the
   live strategy sees). Returns [] when the symbol has no resident bars. *)
let _weekly_bars ~(inputs : inputs) symbol =
  Bar_reader.weekly_bars_for inputs.bar_reader ~symbol
    ~n:inputs.config.lookback_bars ~as_of:inputs.as_of

(* Macro regime for [as_of] from the same inputs the backtest feeds (issue
   #3753): see [Snapshot_macro]. *)
let _macro_result ~(inputs : inputs) : Macro.result =
  Snapshot_macro.analyze ~config:inputs.config ~bar_reader:inputs.bar_reader
    ~as_of:inputs.as_of inputs.breadth

(* Analyse one sector ETF and write its context onto every ticker in that
   sector. ETFs with no bars are skipped; their tickers fall through to the
   screener's Neutral default. *)
let _set_sector_ctx_for_etf ~(inputs : inputs) ~index_bars ~by_sector
    ~sector_map (etf, sector_name) =
  let sector_bars = _weekly_bars ~inputs etf in
  if not (List.is_empty sector_bars) then begin
    let result =
      Sector.analyze ~config:Sector.default_config ~sector_name ~sector_bars
        ~benchmark_bars:index_bars ~constituent_analyses:[] ~prior_stage:None
    in
    let ctx = Sector.sector_context_of result in
    List.iter (Hashtbl.find_multi by_sector sector_name) ~f:(fun ticker ->
        Hashtbl.set sector_map ~key:ticker ~data:ctx)
  end

(* Sector context per ETF, expanded to every ticker in that sector. *)
let _build_sector_map ~(inputs : inputs) ~index_bars :
    (string, Screener.sector_context) Hashtbl.t =
  let sector_map = Hashtbl.create (module String) in
  let by_sector = String.Table.create () in
  List.iter inputs.ticker_sectors ~f:(fun (ticker, sector) ->
      Hashtbl.add_multi by_sector ~key:sector ~data:ticker);
  List.iter inputs.config.sector_etfs
    ~f:(_set_sector_ctx_for_etf ~inputs ~index_bars ~by_sector ~sector_map);
  sector_map

(* Reconstruct the chained prior-week stage the way the backtest does: roll the
   stage classifier over the weekly prefix threading [prior_stage], and return
   the stage AFTER the second-to-last week. The generator is a one-shot with no
   cross-week state, so without this it passed [prior_stage:None] and the
   classifier reset [weeks_advancing] to ~1 for EVERY Stage-2 stock — collapsing
   the whole Stage-2 lifecycle to "Early Stage2" and admitting extended
   advancers the <=4-week gate should reject. See
   [dev/notes/live-generator-prior-stage-bug-2026-07-01.md]. *)
let _chained_prior_stage ~(stage_config : Stage.config) weekly_bars =
  let arr = Array.of_list weekly_bars in
  let n = Array.length arr in
  if n <= 1 then None
  else begin
    let prior = ref None in
    for i = 0 to n - 2 do
      let bars = Array.to_list (Array.sub arr ~pos:0 ~len:(i + 1)) in
      prior :=
        Some
          (Stage.classify ~config:stage_config ~bars ~prior_stage:!prior).stage
    done;
    !prior
  end

(* Resistance-v2 sketch thunk for one ticker (§D4-D6, live bar-list path).
   When the overhead-supply score is armed ([overhead_supply = Some]), compute
   the sketch from the ticker's FULL daily history — the live path fetches the
   whole daily series ([daily_bars_for] has no lookback cap), which IS the deep
   history, so one Friday costs O(bars) (seconds), not the backtest 5h wall. A
   fetched window shorter than 520 weeks yields an honestly shallow sketch
   ([bars_seen] reflects it) rather than a fabricated one. Disarmed →
   [fun () -> None], bit-identical to the pre-feature bar-list path. *)
let _sketch_thunk ~(inputs : inputs) ~(analysis_config : Stock_analysis.config)
    ticker : unit -> Resistance_supply.sketch option =
  match analysis_config.overhead_supply with
  | None -> fun () -> None
  | Some _ ->
      let daily =
        Bar_reader.daily_bars_for inputs.bar_reader ~symbol:ticker
          ~as_of:inputs.as_of
      in
      let sketch = Live_resistance_sketch.of_daily_bars daily in
      fun () -> sketch

(* Analyse one ticker. Symbols with no weekly bars are dropped ([None]) — they
   cannot satisfy the screener's breakout / breakdown rules.

   Uses the callback shape directly ([callbacks_from_bars] +
   [analyze_with_callbacks], the same two steps [Stock_analysis.analyze] wraps)
   so the resistance-v2 [get_sketch] thunk can be injected. When the sketch is
   disarmed the thunk is [fun () -> None] — identical to the value
   [callbacks_from_bars] already installs, so the result is bit-identical to
   [Stock_analysis.analyze]. *)
let _analyze_ticker ~(inputs : inputs)
    ~(analysis_config : Stock_analysis.config) ~index_bars ticker :
    Stock_analysis.t option =
  let bars = _weekly_bars ~inputs ticker in
  if List.is_empty bars then None
  else
    let prior_stage =
      _chained_prior_stage ~stage_config:analysis_config.stage bars
    in
    let get_sketch = _sketch_thunk ~inputs ~analysis_config ticker in
    let callbacks =
      let base =
        Stock_analysis.callbacks_from_bars ~config:analysis_config ~bars
          ~benchmark_bars:index_bars
      in
      { base with get_sketch }
    in
    Some
      (Stock_analysis.analyze_with_callbacks ~config:analysis_config ~ticker
         ~callbacks ~prior_stage ~as_of_date:inputs.as_of)

let stock_analysis_config = Report_analysis_config.of_strategy_config

(* Per-stock analysis for the screened universe, on [stock_analysis_config].
   [eligible_tickers] is pre-filtered by the sparse-tail gate
   ([_eligible_tickers]); this fn no longer walks [inputs.ticker_sectors]. *)
let _analyze_universe ~(inputs : inputs) ~index_bars ~eligible_tickers :
    Stock_analysis.t list =
  let analysis_config = stock_analysis_config inputs.config in
  List.filter_map eligible_tickers ~f:(fun ticker ->
      _analyze_ticker ~inputs ~analysis_config ~index_bars ticker)

let analyze_ticker (inputs : inputs) ticker =
  _analyze_ticker ~inputs
    ~analysis_config:(stock_analysis_config inputs.config)
    ~index_bars:(_weekly_bars ~inputs inputs.config.indices.primary)
    ticker

(* Sparse-tail eligibility gate (issue #2083 fix 1, data hygiene not a Weinstein
   rule): the eligible tickers plus one warning line per dropped one. Disabled by
   default. See [Sparse_tail_gate.partition]. *)
let _eligible_tickers ~(inputs : inputs) tickers =
  Sparse_tail_gate.partition inputs.bar_reader ~as_of:inputs.as_of
    ~min_bars:inputs.config.sparse_tail_min_bars
    ~window_trading_days:inputs.config.sparse_tail_window_trading_days tickers

(* Live ticker-rename detection (issue #2083 fix 2, data hygiene not a Weinstein
   rule): the surviving tickers plus one warning line per detected succession,
   naming the successor so a dropped pick is actionable rather than merely
   absent. Runs BEFORE the sparse-tail gate, on the full ticker list — the
   zombie tail that identifies a superseded ticker is exactly what that gate
   removes. Disabled by default. See [Rename_gate.partition]. *)
let _live_tickers ~(inputs : inputs) tickers =
  Rename_gate.partition inputs.bar_reader ~as_of:inputs.as_of
    ~min_overlap_days:inputs.config.rename_detect_min_overlap_days
    ~match_fraction:inputs.config.rename_detect_match_fraction tickers

(* Rating of one sector ETF, or [None] when it has no bars. *)
let _etf_rating ~(inputs : inputs) ~index_bars (etf, sector_name) =
  let bars = _weekly_bars ~inputs etf in
  if List.is_empty bars then None
  else
    let result =
      Sector.analyze ~config:Sector.default_config ~sector_name
        ~sector_bars:bars ~benchmark_bars:index_bars ~constituent_analyses:[]
        ~prior_stage:None
    in
    Some result.rating

(* [sector_name] if its ETF analyses to the [wanted] rating, else [None]. ETFs
   with no bars are skipped. *)
let _sector_name_if_rated ~(inputs : inputs) ~index_bars ~wanted
    ((_etf, sector_name) as etf_sector) =
  match _etf_rating ~inputs ~index_bars etf_sector with
  | Some rating when Screener.equal_sector_rating rating wanted ->
      Some sector_name
  | Some _ | None -> None

(* Strong / weak sector labels from the ETF-level ratings (deduplicated). *)
let _sectors_by_rating ~(inputs : inputs) ~index_bars wanted =
  List.filter_map inputs.config.sector_etfs
    ~f:(_sector_name_if_rated ~inputs ~index_bars ~wanted)
  |> List.dedup_and_sort ~compare:String.compare

(* Size a long candidate against the live portfolio, mirroring the backtest's
   fixed-risk sizing. Shorts are left unsized (short entries are default-off in
   the live strategy); they keep the schema defaults. *)
let _size_long ~(inputs : inputs) ~portfolio_value ~sizing_cash candidate =
  Trade_sizing.size_candidate ~risk_config:inputs.config.portfolio_config
    ~portfolio_value ~sizing_cash ~side:`Long
    ~placeholder:inputs.portfolio_is_placeholder candidate

(* Issue #2103: classifies the candidate's CURRENT close against its (possibly
   weeks-stale) breakout entry — see [Entry_reconcile]. Must run BEFORE
   [_size_long]: the class decides [Weekly_snapshot.expected_fill_price], which
   is what the sizing pass sizes on. Disabled by default. *)
let _reconcile_entry ~(inputs : inputs) ~side candidate =
  Entry_reconcile.for_candidate inputs.bar_reader ~as_of:inputs.as_of ~side
    ~through_band_pct:inputs.config.entry_through_band_pct
    ~extension_max_pct:inputs.config.entry_extension_max_pct candidate

(* Ranked long / short candidate lists, fully decorated — structural stop
   overlay (#2084 F2; the entry walk's own check since #3726), the
   record-would-skip split (#3726, both sides), entry reconciliation (#2103,
   BOTH sides), fixed-risk sizing (longs only), then the post-sizing gates
   ([Candidate_gates]: the #3681 ADV-participation cap, the #2083 F3 spike
   flag) — plus the skipped rows and the warnings:
   [(longs, shorts, skips, warnings)].

   The split runs before sizing so a skipped row never carries shares.
   Reconciliation sits between the stop overlay and sizing on purpose: the stop
   it reconciles against must already be the structural one, and the class it
   produces is what sizing anchors the fill price to. *)
let _build_candidates ~(inputs : inputs) ~macro ~(result : Screener.result)
    ~portfolio_value ~sizing_cash =
  let sc = inputs.config.screening_config in
  let to_candidate =
    Snapshot_display.candidate_of_scored ~weights:sc.weights
      ~early_stage2_max_weeks:sc.early_stage2_max_weeks
  in
  (* Issue #2084 F2 / #3726: the walk-placed stop on every row, and the
     record-would-skip split — see [Record_skip_gate.screen]. *)
  let screen =
    Record_skip_gate.screen ~config:inputs.config ~macro
      ~bar_reader:inputs.bar_reader ~as_of:inputs.as_of ~to_candidate
  in
  let longs, long_skips = screen ~side:`Long result.buy_candidates in
  let shorts, short_skips = screen ~side:`Short result.short_candidates in
  let longs =
    List.map longs ~f:(fun c ->
        _reconcile_entry ~inputs ~side:`Long c
        |> _size_long ~inputs ~portfolio_value ~sizing_cash)
  in
  let shorts = List.map shorts ~f:(_reconcile_entry ~inputs ~side:`Short) in
  let longs, shorts, warnings =
    Candidate_gates.apply ~config:inputs.config inputs.bar_reader
      ~as_of:inputs.as_of ~longs ~shorts
  in
  (longs, shorts, long_skips @ short_skips, warnings)

(* Everything one review date's screen reads that does not depend on which
   symbols are held: the macro, the sector map, the per-stock analyses, the live
   book, and the data-hygiene warnings. *)
type _week = {
  index_bars : Types.Daily_price.t list;
  macro : Macro.result;
  sector_map : (string, Screener.sector_context) Hashtbl.t;
  stocks : Stock_analysis.t list;
  held_positions : Weekly_snapshot.held_position list;
  held_tickers : string list;
  hygiene_warnings : string list;
}

let _analyze_week (inputs : inputs) : _week =
  let index_bars = _weekly_bars ~inputs inputs.config.indices.primary in
  let live_tickers, rename_warnings =
    _live_tickers ~inputs (List.map inputs.ticker_sectors ~f:fst)
  in
  let eligible_tickers, sparse_warnings =
    _eligible_tickers ~inputs live_tickers
  in
  let held_positions, held_tickers =
    Held_position_row.enrich_all inputs.bar_reader ~config:inputs.config
      ~as_of:inputs.as_of inputs.live_portfolio.positions
  in
  {
    index_bars;
    macro = _macro_result ~inputs;
    sector_map = _build_sector_map ~inputs ~index_bars;
    stocks = _analyze_universe ~inputs ~index_bars ~eligible_tickers;
    held_positions;
    held_tickers;
    hygiene_warnings = rename_warnings @ sparse_warnings;
  }

(* The snapshot of one review date, screening with [extra_held] (the symbols
   resting entry tickets, issue #3825) excluded on top of the live book, as the
   strategy excludes every held symbol from its cascade. *)
let _snapshot_of_week ~(inputs : inputs) ~extra_held (w : _week) :
    Weekly_snapshot.t =
  let result =
    Screener.screen ~config:inputs.config.screening_config
      ~macro_trend:w.macro.trend ~sector_map:w.sector_map ~stocks:w.stocks
      ~held_tickers:(w.held_tickers @ extra_held)
  in
  let sizing_cash = inputs.live_portfolio.cash in
  let portfolio_value =
    sizing_cash +. Held_position_row.long_market_value w.held_positions
  in
  let long_candidates, short_candidates, record_would_skip, spike_warnings =
    _build_candidates ~inputs ~macro:w.macro ~result ~portfolio_value
      ~sizing_cash
  in
  (* Names that cleared every screener gate but were cut by the top-N cap
     (#2122 slice d): [grade_admitted - top_n_admitted] per side, floored at 0. *)
  let diag = result.cascade_diagnostics in
  {
    schema_version = Weekly_snapshot.current_schema_version;
    system_version = inputs.system_version;
    date = inputs.as_of;
    macro = Snapshot_display.macro_context w.macro;
    sectors_strong =
      _sectors_by_rating ~inputs ~index_bars:w.index_bars Screener.Strong;
    sectors_weak =
      _sectors_by_rating ~inputs ~index_bars:w.index_bars Screener.Weak;
    long_candidates;
    short_candidates;
    long_eligible_beyond_cap =
      Int.max 0 (diag.long_grade_admitted - diag.long_top_n_admitted);
    short_eligible_beyond_cap =
      Int.max 0 (diag.short_grade_admitted - diag.short_top_n_admitted);
    record_would_skip;
    held_positions = w.held_positions;
    standing_tickets = [];
    warnings = w.hygiene_warnings @ spike_warnings;
  }

(* This review date's resting-ticket review inputs: the macro suspension and the
   F2 re-screen, both the strategy's own predicates over this week's reads. *)
let _review_of ~(inputs : inputs) (w : _week) : Standing_tickets.review =
  (* The ticket predicates take the library config record, of which
     [Weinstein_strategy.config] is a re-declared twin: cross over by sexp, as
     [Snapshot_macro] does. *)
  let config =
    Weinstein_strategy.Weinstein_strategy_config.config_of_sexp
      (Weinstein_strategy.sexp_of_config inputs.config)
  in
  let stage_of = String.Table.create () in
  List.iter w.stocks ~f:(fun (a : Stock_analysis.t) ->
      Hashtbl.set stage_of ~key:a.ticker ~data:a.stage);
  {
    date = inputs.as_of;
    suspends =
      Weinstein_strategy.Entry_ticket_suspend.suspends ~config
        ~macro_result:w.macro;
    still_qualifies =
      (fun symbol ->
        Weinstein_strategy.Entry_ticket_requalify.still_qualifies ~config
          ~macro_result:w.macro ~sector_map:w.sector_map
          ~stage:(Hashtbl.find stage_of symbol)
          ~side:Trading_base.Types.Long ~symbol);
  }

(* One review date, in the strategy's order: the day's fills, the ticket review,
   then the screen with every ticket symbol held. Returns the reviewed ledger and
   the date's snapshot (no standing rows yet). *)
let _review_step ~(inputs : inputs) ledger =
  let config = inputs.config and bar_reader = inputs.bar_reader in
  let filled =
    Standing_tickets.fill_through ~config ~bar_reader ~date:inputs.as_of ledger
  in
  let week = _analyze_week inputs in
  let reviewed =
    Standing_tickets.review ~config ~bar_reader (_review_of ~inputs week) filled
  in
  let extra_held =
    Standing_tickets.screen_held ~before:filled ~after:reviewed
  in
  (reviewed, _snapshot_of_week ~inputs ~extra_held week)

(* The strategy reviews only on a day the primary index trades; an earlier
   Friday that was an exchange holiday had no review. *)
let _is_review_day ~(inputs : inputs) date =
  Bar_reader.daily_bars_for inputs.bar_reader
    ~symbol:inputs.config.indices.primary ~as_of:date
  |> List.last
  |> Option.exists ~f:(fun (b : Types.Daily_price.t) -> Date.equal b.date date)

let _days_per_week = 7

(* The earlier Fridays a ticket still standing on [as_of] can have been placed
   on: the TTL clock's [entry_order_max_rest_weeks] weeks back, oldest first. *)
let _earlier_review_dates ~(inputs : inputs) =
  List.range ~stride:(-1) inputs.config.entry_order_max_rest_weeks 0
  |> List.map ~f:(fun k -> Date.add_days inputs.as_of (-(k * _days_per_week)))
  |> List.filter ~f:(_is_review_day ~inputs)

(* The ledger entering [as_of]: every earlier review date replayed on this
   build and warehouse, each placing its actionable longs. *)
let _ledger_before ~(inputs : inputs) =
  List.fold (_earlier_review_dates ~inputs) ~init:[] ~f:(fun ledger date ->
      let week_inputs = { inputs with as_of = date } in
      let reviewed, snapshot = _review_step ~inputs:week_inputs ledger in
      Standing_tickets.place ~config:inputs.config ~bar_reader:inputs.bar_reader
        ~date snapshot.long_candidates reviewed)

let _unbounded_clock_warning =
  "standing tickets not computed: entry_order_max_rest_weeks <= 0 leaves the \
   resting-ticket clock unbounded"

let generate (inputs : inputs) : Weekly_snapshot.t =
  if not (Standing_tickets.armed inputs.config) then
    _snapshot_of_week ~inputs ~extra_held:[] (_analyze_week inputs)
  else if inputs.config.entry_order_max_rest_weeks <= 0 then
    let snapshot =
      _snapshot_of_week ~inputs ~extra_held:[] (_analyze_week inputs)
    in
    {
      snapshot with
      warnings = snapshot.warnings @ [ _unbounded_clock_warning ];
    }
  else
    let reviewed, snapshot = _review_step ~inputs (_ledger_before ~inputs) in
    {
      snapshot with
      standing_tickets = Standing_tickets.rows ~as_of:inputs.as_of reviewed;
    }
