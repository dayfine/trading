(** End-to-end pinning of {!Backtest.Result_writer.write}'s [trades.csv]
    [exit_trigger] column (PR #695, qc-behavioral B2).

    Every row's [exit_trigger] has exactly ONE source: the
    {!Backtest.Stop_log.exit_trigger} joined to the row by position id. A
    generic trigger renders its own token (["stop_loss"], ["take_profit"],
    ["end_of_period"]); a [Strategy_signal] renders its [label] verbatim, which
    is how ["force_liquidation"], ["stage3_force_exit"] and friends reach the
    column.

    Until 2026-09-14 there was a SECOND source: any row whose
    [(symbol, exit_date)] matched an entry in [result.force_liquidations] was
    re-labelled ["force_liquidation_position"] /
    ["force_liquidation_portfolio"]. That join keyed on the date the breaker
    {e fired}, not the date the exit {e filled}, so it stopped hitting entirely
    once exits began filling on the following bar — every breaker exit read as
    ["stop_loss"]. The override is gone; the tests below pin the single
    remaining source, including the negative: a force-liquidation event on its
    own relabels nothing.

    Also pins the reconciler-producer artefacts ([open_positions.csv],
    [splits.csv], [final_prices.csv]) — see
    [~/Projects/trading-reconciler/PHASE_1_SPEC.md]. The reconciler validates
    these files on header match and exits 2 on drift, so tests pin both the
    header and the row format strictly. *)

open Core
open OUnit2
open Matchers
module FL = Portfolio_risk.Force_liquidation

(* ------------------------------------------------------------------ *)
(* Helpers                                                              *)
(* ------------------------------------------------------------------ *)

let _date = Date.of_string

let _make_trade ?(symbol = "AAPL") ?(side = Trading_base.Types.Buy)
    ?(entry_date = _date "2024-01-02") ?(exit_date = _date "2024-04-29")
    ?(entry_price = 100.0) ?(exit_price = 40.0) ?(quantity = 100.0) ?position_id
    () : Trading_simulation.Metrics.trade_metrics =
  let days_held = Date.diff exit_date entry_date in
  {
    symbol;
    side;
    entry_date;
    exit_date;
    days_held;
    entry_price;
    exit_price;
    quantity;
    pnl_dollars = (exit_price -. entry_price) *. quantity;
    pnl_percent = (exit_price -. entry_price) /. entry_price *. 100.0;
    position_id;
  }

(** Build a force-liquidation event whose [date] coincides with a trade's
    [exit_date] — the most favourable case the removed [(symbol, exit_date)]
    join could ever have seen. Used by the negative test below to show that even
    an exact date coincidence no longer relabels anything. *)
let _make_event ~symbol ~exit_date ~reason : FL.event =
  {
    symbol;
    position_id = symbol ^ "-1";
    date = exit_date;
    side = Trading_base.Types.Long;
    entry_price = 100.0;
    current_price = 40.0;
    quantity = 100.0;
    cost_basis = 10_000.0;
    unrealized_pnl = -6_000.0;
    unrealized_pnl_pct = -0.6;
    reason;
  }

let _empty_summary ~start_date ~end_date : Backtest.Summary.t =
  {
    start_date;
    end_date;
    universe_size = 1;
    n_steps = 1;
    initial_cash = 100_000.0;
    final_portfolio_value = 100_000.0;
    n_round_trips = 1;
    stale_held_symbols = [];
    metrics = Trading_simulation_types.Metric_types.empty;
  }

let _make_result ?(dividend_max_price_fraction = 0.5) ?(steps = [])
    ?(final_prices = []) ?(stop_infos = []) ?(universe = []) ?final_portfolio
    ~round_trips ~force_liquidations () : Backtest.Runner.result =
  let start_date = _date "2024-01-02" in
  let end_date = _date "2024-04-29" in
  let final_portfolio =
    Option.value final_portfolio
      ~default:(Trading_portfolio.Portfolio.create ~initial_cash:100_000.0 ())
  in
  {
    summary = _empty_summary ~start_date ~end_date;
    round_trips;
    steps;
    final_portfolio;
    n_stop_eligible_positions =
      Backtest.Fold_health_runner.open_position_count final_portfolio;
    overrides = [];
    stop_infos;
    audit = [];
    cascade_summaries = [];
    candidate_weeks = [];
    force_liquidations;
    stale_holds = [];
    final_prices;
    universe;
    dividend_max_price_fraction;
  }

(** Build a [Trading_portfolio.Types.portfolio_position] with a single lot. The
    [quantity] sign carries the side: positive for longs, negative for shorts.
    [cost_basis] is the {e total} cost (entry_price × quantity), preserving the
    invariant {!Trading_portfolio.Calculations.avg_cost_of_position} relies on.
*)
let _make_position ~symbol ~quantity ~entry_price ~entry_date :
    Trading_portfolio.Types.portfolio_position =
  let cost_basis = entry_price *. Float.abs quantity in
  {
    symbol;
    accounting_method = Trading_portfolio.Types.AverageCost;
    lots =
      [
        {
          lot_id = symbol ^ "-1";
          quantity;
          cost_basis;
          acquisition_date = entry_date;
        };
      ];
  }

let _make_portfolio ~positions : Trading_portfolio.Portfolio.t =
  {
    initial_cash = 100_000.0;
    trade_history = [];
    current_cash = 50_000.0;
    positions;
    accounting_method = Trading_portfolio.Types.AverageCost;
    unrealized_pnl_per_position = [];
    locked_collateral = 0.0;
    accrued_borrow_fee = 0.0;
    exempt_closing_trades_from_cash_floor = false;
    long_margin_debit = 0.0;
  }

(** Build a [step_result] with the supplied portfolio + splits_applied. The
    [date] is the step's date; [trades] / [orders_submitted] are empty because
    the reconciler artefacts under test consume only [splits_applied] (split
    events) on the per-step list and the open-positions writer reads from
    [Runner.result.final_portfolio]. *)
let _make_step ~date ~(portfolio : Trading_portfolio.Portfolio.t)
    ?(splits_applied = []) () :
    Trading_simulation_types.Simulator_types.step_result =
  let portfolio_value = portfolio.current_cash in
  let portfolio_summary =
    Trading_simulation_types.Portfolio_summary.of_portfolio portfolio
      ~position_value_total:0.0
  in
  {
    date;
    portfolio = portfolio_summary;
    portfolio_value;
    trades = [];
    orders_submitted = [];
    splits_applied;
    benchmark_return = None;
    had_market_bars = true;
  }

(** Read a header-and-rows CSV back as [(header_columns, row_columns_list)].
    Each row is split on [,]. Mirrors [_read_trades_csv] but generalized so the
    new tests can read any of the three new CSVs through one helper. *)
let _read_csv ~path =
  match In_channel.read_lines path with
  | header :: rows ->
      let header_cols = String.split header ~on:',' in
      let rows_cols = List.map rows ~f:(fun r -> String.split r ~on:',') in
      (header_cols, rows_cols)
  | [] -> assert_failure ("CSV missing or empty: " ^ path)

(** Read [trades.csv] back into [(header, rows)] where [rows] are split on the
    first comma so callers can index into specific columns by header position
    without re-parsing CSV. *)
let _read_trades_csv ~output_dir =
  let path = output_dir ^ "/trades.csv" in
  match In_channel.read_lines path with
  | header :: rows ->
      let header_cols = String.split header ~on:',' in
      let rows_cols = List.map rows ~f:(fun r -> String.split r ~on:',') in
      (header_cols, rows_cols)
  | [] -> assert_failure ("trades.csv missing or empty: " ^ path)

(** Index of the [exit_trigger] column. Hard-pinning the column position here
    would mask drift; we look it up from the header instead. *)
let _exit_trigger_idx header =
  match
    List.findi header ~f:(fun _ name -> String.equal name "exit_trigger")
  with
  | Some (i, _) -> i
  | None -> assert_failure "exit_trigger column not present in trades.csv"

(** A [stop_info] whose [exit_trigger] is a breaker exit's [Strategy_signal],
    i.e. exactly what {!Backtest.Stop_log} records after
    {!Weinstein_strategy.Force_liquidation_runner} stamps the transition. *)
let _force_liq_stop_info ~symbol ~detail : Backtest.Stop_log.stop_info =
  {
    position_id = symbol ^ "-1";
    symbol;
    entry_date = Some (_date "2024-01-02");
    entry_stop = Some 95.0;
    exit_stop = Some 95.0;
    exit_trigger =
      Some
        (Backtest.Stop_log.Strategy_signal
           {
             label = Weinstein_strategy.Force_liquidation_runner.exit_label;
             detail = Some detail;
           });
    max_stop = Some 95.0;
    n_stop_raises = 0;
    tighten_trigger = None;
  }

(** Render one round-trip whose stop record carries [stop_info] and return its
    [exit_trigger] cell. *)
let _exit_trigger_cell_for ~prefix ~symbol ~stop_infos =
  let dir = Core_unix.mkdtemp prefix in
  Fun.protect
    ~finally:(fun () ->
      let _ = Core_unix.system (Printf.sprintf "rm -rf %s" dir) in
      ())
    (fun () ->
      let trade =
        _make_trade ~symbol ~exit_date:(_date "2024-04-29")
          ~position_id:(symbol ^ "-1") ()
      in
      let result =
        _make_result ~round_trips:[ trade ] ~force_liquidations:[] ~stop_infos
          ()
      in
      Backtest.Result_writer.write ~output_dir:dir result;
      let header, rows = _read_trades_csv ~output_dir:dir in
      let idx = _exit_trigger_idx header in
      List.map rows ~f:(fun cols -> List.nth_exn cols idx))

(* ------------------------------------------------------------------ *)
(* B2.1 — Per_position breaker exit labels exit_trigger                *)
(* ------------------------------------------------------------------ *)

let test_per_position_force_liq_labels_exit_trigger _ =
  assert_that
    (_exit_trigger_cell_for ~prefix:"/tmp/result_writer_per_pos_" ~symbol:"AAPL"
       ~stop_infos:
         [
           _force_liq_stop_info ~symbol:"AAPL"
             ~detail:"per_position loss_pct=60.00";
         ])
    (elements_are [ equal_to "force_liquidation" ])

(* ------------------------------------------------------------------ *)
(* B2.2 — Portfolio_floor breaker exit labels exit_trigger             *)
(* ------------------------------------------------------------------ *)

(** Both breaker branches share ONE column token. The branch that fired lives in
    the transition's [detail] and in [force_liquidations.sexp], so a reader
    counting breaker exits greps one string and a reader attributing them reads
    the sexp. *)
let test_portfolio_floor_force_liq_labels_exit_trigger _ =
  assert_that
    (_exit_trigger_cell_for ~prefix:"/tmp/result_writer_floor_" ~symbol:"TSLA"
       ~stop_infos:
         [
           _force_liq_stop_info ~symbol:"TSLA"
             ~detail:"portfolio_floor loss_pct=80.00";
         ])
    (elements_are [ equal_to "force_liquidation" ])

(* ------------------------------------------------------------------ *)
(* B2.3 — A force-liquidation EVENT alone relabels nothing             *)
(* ------------------------------------------------------------------ *)

(** The regression guard for the removed [(symbol, exit_date)] override: a
    [result.force_liquidations] entry that coincides exactly with the row's
    symbol AND exit date — the best case the old join ever had — leaves the
    column untouched. The label must come from the stop record or not at all, so
    there is exactly one place a breaker exit can be mislabelled. *)
let test_force_liq_event_alone_does_not_label _ =
  let dir = Core_unix.mkdtemp "/tmp/result_writer_no_match_" in
  Fun.protect
    ~finally:(fun () ->
      let _ = Core_unix.system (Printf.sprintf "rm -rf %s" dir) in
      ())
    (fun () ->
      let exit_date = _date "2024-04-29" in
      let trade = _make_trade ~symbol:"AAPL" ~exit_date () in
      let event =
        _make_event ~symbol:"AAPL" ~exit_date ~reason:FL.Per_position
      in
      let result =
        _make_result ~round_trips:[ trade ] ~force_liquidations:[ event ] ()
      in
      Backtest.Result_writer.write ~output_dir:dir result;
      let header, rows = _read_trades_csv ~output_dir:dir in
      let idx = _exit_trigger_idx header in
      (* No stop_info joined → blank cell. The point is that the event did not
         write anything into it. *)
      assert_that rows
        (elements_are
           [ field (fun cols -> List.nth_exn cols idx) (equal_to "") ]))

(* ------------------------------------------------------------------ *)
(* B2.4 — End_of_period stop_info renders "end_of_period" in trades.csv *)
(* ------------------------------------------------------------------ *)

(** When the simulator's end-of-run auto-close fires (no preceding
    [TriggerExit]), [Stop_log] tags the position with [End_of_period] and
    [Result_writer] must render that as ["end_of_period"] in the [exit_trigger]
    column. Pin this to avoid the empty-string regression seen in the
    sp500-2019-2023 run (JPM 2019-05-04, HD 2021-03-27 — see
    dev/notes/sp500-trade-quality-findings-2026-04-30.md). *)
let test_end_of_period_renders_label _ =
  let dir = Core_unix.mkdtemp "/tmp/result_writer_eop_" in
  Fun.protect
    ~finally:(fun () ->
      let _ = Core_unix.system (Printf.sprintf "rm -rf %s" dir) in
      ())
    (fun () ->
      let trade =
        _make_trade ~symbol:"JPM" ~exit_date:(_date "2024-04-29") ()
      in
      let stop_info : Backtest.Stop_log.stop_info =
        {
          position_id = "JPM-wein-1";
          symbol = "JPM";
          entry_date = Some (_date "2024-04-22");
          entry_stop = Some 95.0;
          exit_stop = Some 95.0;
          exit_trigger = Some Backtest.Stop_log.End_of_period;
          max_stop = Some 95.0;
          n_stop_raises = 0;
          tighten_trigger = None;
        }
      in
      let result =
        _make_result ~round_trips:[ trade ] ~force_liquidations:[]
          ~stop_infos:[ stop_info ] ()
      in
      Backtest.Result_writer.write ~output_dir:dir result;
      let header, rows = _read_trades_csv ~output_dir:dir in
      let idx = _exit_trigger_idx header in
      assert_that rows
        (elements_are
           [
             field
               (fun cols -> List.nth_exn cols idx)
               (equal_to "end_of_period");
           ]))

(* ------------------------------------------------------------------ *)
(* Reconciler-producer artefacts                                        *)
(*                                                                      *)
(* PHASE_1_SPEC.md §3 + §4 + §3.3 schemas pinned end-to-end. The        *)
(* downstream reconciler validates files on header match and exits 2 on *)
(* any drift, so these tests assert both the header text and the row    *)
(* shape exactly.                                                       *)
(* ------------------------------------------------------------------ *)

(** Run [Result_writer.write] inside a temp directory, then pass the directory
    path to [k]. The directory is removed even on test failure. *)
let _with_writer_output ~result ~prefix k =
  let dir = Core_unix.mkdtemp prefix in
  Fun.protect
    ~finally:(fun () ->
      let _ = Core_unix.system (Printf.sprintf "rm -rf %s" dir) in
      ())
    (fun () ->
      Backtest.Result_writer.write ~output_dir:dir result;
      k dir)

(* ------------------------------------------------------------------ *)
(* open_positions.csv                                                   *)
(* ------------------------------------------------------------------ *)

(** Per PHASE_1_SPEC §3, the file has columns
    [symbol,side,entry_date,entry_price,quantity] with one row per Holding
    position at run end, [side] is uppercase (LONG / SHORT), [entry_date] is
    [YYYY-MM-DD], and [quantity] is the entry-leg (positive) quantity. *)
let test_open_positions_csv_header_and_rows _ =
  let long_pos =
    _make_position ~symbol:"AAPL" ~quantity:100.0 ~entry_price:189.50
      ~entry_date:(_date "2024-11-15")
  in
  let short_pos =
    _make_position ~symbol:"TSLA" ~quantity:(-50.0) ~entry_price:420.00
      ~entry_date:(_date "2025-02-04")
  in
  let portfolio = _make_portfolio ~positions:[ long_pos; short_pos ] in
  let step = _make_step ~date:(_date "2024-04-29") ~portfolio () in
  let result =
    _make_result ~round_trips:[] ~force_liquidations:[] ~steps:[ step ]
      ~final_portfolio:portfolio ()
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_open_pos_" (fun dir ->
      let header, rows = _read_csv ~path:(dir ^ "/open_positions.csv") in
      assert_that header
        (elements_are
           [
             equal_to "symbol";
             equal_to "side";
             equal_to "entry_date";
             equal_to "entry_price";
             equal_to "quantity";
           ]);
      assert_that rows
        (elements_are
           [
             elements_are
               [
                 equal_to "AAPL";
                 equal_to "LONG";
                 equal_to "2024-11-15";
                 equal_to "189.50";
                 equal_to "100";
               ];
             elements_are
               [
                 equal_to "TSLA";
                 equal_to "SHORT";
                 equal_to "2025-02-04";
                 equal_to "420.00";
                 equal_to "50";
               ];
           ]))

(** Empty case: no open positions → header-only file. The reconciler still
    accepts this (an empty input means zero open positions to verify). *)
let test_open_positions_csv_empty_writes_header_only _ =
  let portfolio = _make_portfolio ~positions:[] in
  let step = _make_step ~date:(_date "2024-04-29") ~portfolio () in
  let result =
    _make_result ~round_trips:[] ~force_liquidations:[] ~steps:[ step ]
      ~final_portfolio:portfolio ()
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_open_pos_empty_"
    (fun dir ->
      let header, rows = _read_csv ~path:(dir ^ "/open_positions.csv") in
      assert_that header
        (elements_are
           [
             equal_to "symbol";
             equal_to "side";
             equal_to "entry_date";
             equal_to "entry_price";
             equal_to "quantity";
           ]);
      assert_that rows (elements_are []))

(* ------------------------------------------------------------------ *)
(* final_prices.csv                                                     *)
(* ------------------------------------------------------------------ *)

(** Per PHASE_1_SPEC §3.3, the file has columns [symbol,price] with one row per
    symbol present in [open_positions.csv]. The runner threads [final_prices] as
    an alist; [Result_writer] filters to held symbols. *)
let test_final_prices_csv_header_and_rows _ =
  let long_pos =
    _make_position ~symbol:"AAPL" ~quantity:100.0 ~entry_price:189.50
      ~entry_date:(_date "2024-11-15")
  in
  let short_pos =
    _make_position ~symbol:"TSLA" ~quantity:(-50.0) ~entry_price:420.00
      ~entry_date:(_date "2025-02-04")
  in
  let portfolio = _make_portfolio ~positions:[ long_pos; short_pos ] in
  let step = _make_step ~date:(_date "2024-04-29") ~portfolio () in
  (* Include extra symbols not held — they must be dropped. *)
  let final_prices = [ ("AAPL", 182.45); ("TSLA", 395.10); ("NVDA", 800.00) ] in
  let result =
    _make_result ~round_trips:[] ~force_liquidations:[] ~steps:[ step ]
      ~final_prices ~final_portfolio:portfolio ()
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_final_prices_"
    (fun dir ->
      let header, rows = _read_csv ~path:(dir ^ "/final_prices.csv") in
      assert_that header (elements_are [ equal_to "symbol"; equal_to "price" ]);
      assert_that rows
        (elements_are
           [
             elements_are [ equal_to "AAPL"; equal_to "182.45" ];
             elements_are [ equal_to "TSLA"; equal_to "395.10" ];
           ]))

(** Empty case: no open positions → header-only file regardless of how many
    [final_prices] entries the runner supplied. *)
let test_final_prices_csv_empty_writes_header_only _ =
  let portfolio = _make_portfolio ~positions:[] in
  let step = _make_step ~date:(_date "2024-04-29") ~portfolio () in
  let result =
    _make_result ~round_trips:[] ~force_liquidations:[] ~steps:[ step ]
      ~final_prices:[ ("AAPL", 100.0) ]
      ~final_portfolio:portfolio ()
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_final_prices_empty_"
    (fun dir ->
      let header, rows = _read_csv ~path:(dir ^ "/final_prices.csv") in
      assert_that header (elements_are [ equal_to "symbol"; equal_to "price" ]);
      assert_that rows (elements_are []))

(* ------------------------------------------------------------------ *)
(* splits.csv                                                           *)
(* ------------------------------------------------------------------ *)

(** Per PHASE_1_SPEC §4, the file has columns [symbol,date,factor]. Splits are
    pulled from [step_result.splits_applied] across all steps — deduplicated on
    [(symbol, date)] in case the simulator emits the same event on multiple
    holding positions of the same symbol. *)
let test_splits_csv_header_and_rows _ =
  let portfolio = _make_portfolio ~positions:[] in
  let split_aapl : Trading_portfolio.Split_event.t =
    { symbol = "AAPL"; date = _date "2020-08-31"; factor = 4.0 }
  in
  let split_ge : Trading_portfolio.Split_event.t =
    { symbol = "GE"; date = _date "2021-08-02"; factor = 0.125 }
  in
  let step1 =
    _make_step ~date:(_date "2020-08-31") ~portfolio
      ~splits_applied:[ split_aapl ] ()
  in
  let step2 =
    _make_step ~date:(_date "2021-08-02") ~portfolio
      ~splits_applied:[ split_ge ] ()
  in
  let result =
    _make_result ~round_trips:[] ~force_liquidations:[] ~steps:[ step1; step2 ]
      ()
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_splits_" (fun dir ->
      let header, rows = _read_csv ~path:(dir ^ "/splits.csv") in
      assert_that header
        (elements_are [ equal_to "symbol"; equal_to "date"; equal_to "factor" ]);
      assert_that rows
        (elements_are
           [
             elements_are
               [ equal_to "AAPL"; equal_to "2020-08-31"; equal_to "4.0" ];
             elements_are
               [ equal_to "GE"; equal_to "2021-08-02"; equal_to "0.125" ];
           ]))

(** #3799: [result.dividend_max_price_fraction] reaches the [Trade_dividends]
    the writer hands [trades.csv]. A $30 row on $50 bars (0.6 of the close,
    AKR-shaped) held through its ex-date reads 0 under the 0.5 cap and
    [30 * 100] with the cap off; unarmed crediting yields no source. *)
let test_trade_dividends_cap_reaches_writer _ =
  let bar d : Types.Daily_price.t =
    {
      date = _date d;
      open_price = 50.0;
      high_price = 50.0;
      low_price = 50.0;
      close_price = 50.0;
      adjusted_close = 50.0;
      volume = 1_000_000;
      active_through = None;
    }
  in
  Test_helpers.with_test_data "result_writer_dividend_cap"
    [ ("AAPL", [ bar "2024-01-30"; bar "2024-01-31" ]) ]
    ~f:(fun data_dir ->
      Corporate_actions.write_dividends ~data_dir "AAPL"
        [
          {
            Corporate_actions.ex_date = _date "2024-02-01";
            unadjusted_amount = Some 30.0;
            adjusted_amount = 30.0;
          };
        ]
      |> Test_helpers.ok_or_fail_status;
      let trip =
        _make_trade ~entry_date:(_date "2024-01-02")
          ~exit_date:(_date "2024-02-05") ()
      in
      let received ?(armed = true) fraction =
        let result =
          _make_result ~dividend_max_price_fraction:fraction
            ~round_trips:[ trip ] ~force_liquidations:[] ()
        in
        let metrics =
          if armed then
            Map.set Trading_simulation_types.Metric_types.empty
              ~key:Trading_simulation_types.Metric_types.DividendIncomeTotal
              ~data:0.0
          else Trading_simulation_types.Metric_types.empty
        in
        let result =
          { result with summary = { result.summary with metrics } }
        in
        Backtest.Result_writer.trade_dividends ~data_dir result
        |> Option.map ~f:(fun src -> Backtest.Trade_dividends.received src trip)
      in
      assert_that
        (received 0.5, received 0.0, received ~armed:false 0.5)
        (equal_to (Some 0.0, Some 3000.0, None)))

(** Empty case: no splits across steps → header-only file. *)
let test_splits_csv_empty_writes_header_only _ =
  let portfolio = _make_portfolio ~positions:[] in
  let step = _make_step ~date:(_date "2024-04-29") ~portfolio () in
  let result =
    _make_result ~round_trips:[] ~force_liquidations:[] ~steps:[ step ] ()
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_splits_empty_"
    (fun dir ->
      let header, rows = _read_csv ~path:(dir ^ "/splits.csv") in
      assert_that header
        (elements_are [ equal_to "symbol"; equal_to "date"; equal_to "factor" ]);
      assert_that rows (elements_are []))

(* ------------------------------------------------------------------ *)
(* M5.2e — per-trade context columns in trades.csv                       *)
(* ------------------------------------------------------------------ *)

(** Build a minimal entry_decision with a Stage2 entry, volume_ratio 2.4,
    suggested_entry/installed_stop separated by 8% and cascade_score 75. Used by
    the M5.2e tests below to drive {!Trade_context.of_audit_and_stop_log} via
    {!Result_writer.write}. *)
let _m5_2e_entry ~symbol ~entry_date ~position_id :
    Backtest.Trade_audit.entry_decision =
  {
    symbol;
    entry_date;
    position_id;
    macro_trend = Weinstein_types.Bullish;
    macro_confidence = 0.72;
    macro_indicators = [];
    stage = Weinstein_types.Stage2 { weeks_advancing = 4; late = false };
    ma_direction = Weinstein_types.Rising;
    ma_slope_pct = 0.018;
    rs_trend = Some Weinstein_types.Positive_rising;
    rs_value = Some 1.05;
    volume_quality = Some (Weinstein_types.Strong 2.4);
    volume_ratio = Some 2.4;
    resistance_quality = Some Weinstein_types.Clean;
    support_quality = Some Weinstein_types.Clean;
    sector_name = "Tech";
    sector_rating = Screener.Strong;
    cascade_score = 75;
    cascade_grade = Weinstein_types.A;
    cascade_score_components = [];
    cascade_rationale = [];
    side = Trading_base.Types.Long;
    suggested_entry = 100.0;
    close_at_decision = None;
    adjusted_close_at_decision = None;
    ma_value = None;
    local_range_top = None;
    screener_proxy_stop = 92.0;
    installed_stop = 92.0;
    stop_floor_kind = Backtest.Trade_audit.Buffer_fallback;
    split_safe_basis = Backtest.Trade_audit.Flag_off;
    risk_pct = 0.08;
    initial_position_value = 10_000.0;
    initial_risk_dollars = 800.0;
    ticket_lifecycle = None;
    alternatives_considered = [];
  }

(** Header row for trades.csv ends with the M5.2e per-trade context column names
    in canonical order. Pins schema drift on the writer side. *)
let test_trades_csv_header_includes_m5_2e_columns _ =
  let trade =
    _make_trade ~symbol:"AAPL" ~entry_date:(_date "2024-01-02")
      ~exit_date:(_date "2024-04-29") ()
  in
  let result = _make_result ~round_trips:[ trade ] ~force_liquidations:[] () in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_m5_2e_header_"
    (fun dir ->
      let header, _rows = _read_trades_csv ~output_dir:dir in
      assert_that header
        (all_of
           [
             field
               (fun cells -> List.exists cells ~f:(String.equal "entry_stage"))
               (equal_to true);
             field
               (fun cells ->
                 List.exists cells ~f:(String.equal "entry_volume_ratio"))
               (equal_to true);
             field
               (fun cells ->
                 List.exists cells ~f:(String.equal "stop_initial_distance_pct"))
               (equal_to true);
             field
               (fun cells ->
                 List.exists cells ~f:(String.equal "stop_trigger_kind"))
               (equal_to true);
             field
               (fun cells ->
                 List.exists cells
                   ~f:(String.equal "days_to_first_stop_trigger"))
               (equal_to true);
             field
               (fun cells ->
                 List.exists cells ~f:(String.equal "screener_score_at_entry"))
               (equal_to true);
           ]))

(** Look up the index of [name] in [header]; assert_failure if missing. *)
let _col_idx header ~name =
  match List.findi header ~f:(fun _ n -> String.equal n name) with
  | Some (i, _) -> i
  | None -> assert_failure ("column not present: " ^ name)

(** With matching audit + stop_log, the 6 trailing context columns populate with
    the canonical values: Stage2 / 2.4000 / 0.0800 / intraday / 117 / 75. Pins
    the join + formatting end-to-end through Result_writer.write. *)
let test_trades_csv_populates_context_from_audit_and_stop_log _ =
  let entry_date = _date "2024-01-02" in
  let exit_date = _date "2024-04-29" in
  let trade =
    _make_trade ~symbol:"AAPL" ~entry_date ~exit_date ~exit_price:91.99 ()
  in
  let entry =
    _m5_2e_entry ~symbol:"AAPL" ~entry_date ~position_id:"AAPL-wein-1"
  in
  let audit : Backtest.Trade_audit.audit_record list =
    [
      {
        entry;
        exit_ = None;
        external_exit = None;
        execution = None;
        stop_decisions = [];
      };
    ]
  in
  let stop_info : Backtest.Stop_log.stop_info =
    {
      position_id = "AAPL-wein-1";
      symbol = "AAPL";
      entry_date = Some entry_date;
      entry_stop = Some 92.0;
      exit_stop = Some 92.0;
      exit_trigger =
        Some
          (Backtest.Stop_log.Stop_loss
             { stop_price = 92.0; actual_price = 91.99 });
      max_stop = Some 92.0;
      n_stop_raises = 0;
      tighten_trigger = None;
    }
  in
  let result : Backtest.Runner.result =
    {
      summary = _empty_summary ~start_date:entry_date ~end_date:exit_date;
      round_trips = [ trade ];
      steps = [];
      final_portfolio =
        Trading_portfolio.Portfolio.create ~initial_cash:100_000.0 ();
      n_stop_eligible_positions = 0;
      overrides = [];
      stop_infos = [ stop_info ];
      audit;
      cascade_summaries = [];
      candidate_weeks = [];
      force_liquidations = [];
      stale_holds = [];
      final_prices = [];
      universe = [];
      dividend_max_price_fraction = 0.5;
    }
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_m5_2e_row_"
    (fun dir ->
      let header, rows = _read_trades_csv ~output_dir:dir in
      let stage_idx = _col_idx header ~name:"entry_stage" in
      let volratio_idx = _col_idx header ~name:"entry_volume_ratio" in
      let stopdist_idx = _col_idx header ~name:"stop_initial_distance_pct" in
      let triggerkind_idx = _col_idx header ~name:"stop_trigger_kind" in
      let days_idx = _col_idx header ~name:"days_to_first_stop_trigger" in
      let score_idx = _col_idx header ~name:"screener_score_at_entry" in
      assert_that rows
        (elements_are
           [
             all_of
               [
                 field
                   (fun cols -> List.nth_exn cols stage_idx)
                   (equal_to "Stage2");
                 field
                   (fun cols -> List.nth_exn cols volratio_idx)
                   (equal_to "2.4000");
                 field
                   (fun cols -> List.nth_exn cols stopdist_idx)
                   (equal_to "0.0800");
                 field
                   (fun cols -> List.nth_exn cols triggerkind_idx)
                   (equal_to "intraday");
                 field
                   (fun cols -> List.nth_exn cols days_idx)
                   (equal_to (Int.to_string (Date.diff exit_date entry_date)));
                 field (fun cols -> List.nth_exn cols score_idx) (equal_to "75");
               ];
           ]))

(** Without an audit record, the audit-derived context cells render as empty
    strings — no entry_stage label, no entry_volume_ratio, no
    stop_initial_distance_pct, no screener_score_at_entry. Stop_log-derived
    cells (stop_trigger_kind, days_to_first_stop_trigger) still populate. *)
let test_trades_csv_context_falls_back_to_empty_when_no_audit _ =
  let entry_date = _date "2024-01-02" in
  let exit_date = _date "2024-04-29" in
  let trade =
    _make_trade ~symbol:"AAPL" ~entry_date ~exit_date ~exit_price:91.99 ()
  in
  let stop_info : Backtest.Stop_log.stop_info =
    {
      position_id = "AAPL-wein-1";
      symbol = "AAPL";
      entry_date = Some entry_date;
      entry_stop = Some 92.0;
      exit_stop = Some 92.0;
      exit_trigger =
        Some
          (Backtest.Stop_log.Stop_loss
             { stop_price = 92.0; actual_price = 91.99 });
      max_stop = Some 92.0;
      n_stop_raises = 0;
      tighten_trigger = None;
    }
  in
  let result =
    _make_result ~round_trips:[ trade ] ~force_liquidations:[]
      ~stop_infos:[ stop_info ] ()
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_m5_2e_noaudit_"
    (fun dir ->
      let header, rows = _read_trades_csv ~output_dir:dir in
      let stage_idx = _col_idx header ~name:"entry_stage" in
      let volratio_idx = _col_idx header ~name:"entry_volume_ratio" in
      let triggerkind_idx = _col_idx header ~name:"stop_trigger_kind" in
      let days_idx = _col_idx header ~name:"days_to_first_stop_trigger" in
      assert_that rows
        (elements_are
           [
             all_of
               [
                 field (fun cols -> List.nth_exn cols stage_idx) (equal_to "");
                 field
                   (fun cols -> List.nth_exn cols volratio_idx)
                   (equal_to "");
                 field
                   (fun cols -> List.nth_exn cols triggerkind_idx)
                   (equal_to "intraday");
                 field
                   (fun cols -> List.nth_exn cols days_idx)
                   (equal_to (Int.to_string (Date.diff exit_date entry_date)));
               ];
           ]))

(* ------------------------------------------------------------------ *)
(* C2 — re-traded symbol: per-position trigger join                     *)
(* ------------------------------------------------------------------ *)

(** A symbol traded twice must have each row carry {b its own} position's
    trigger fields. The prior symbol-keyed FIFO pop fed [exit_trigger] /
    [entry_stop] / [exit_stop] from one stop_info while [stop_trigger_kind]
    (position-keyed via audit) came from another — producing the blank /
    contradictory rows validator V5 pins. Both joins now key by position_id, so
    the first round-trip (stop-loss → intraday) and the second (end-of-period)
    each render consistent trigger columns. The stop_infos are supplied in
    reverse of trade order to trip any residual order-dependent join, and the
    trailing [position_id] column is asserted per row. *)
let test_retraded_symbol_keys_triggers_by_position_id _ =
  let entry1_date = _date "2024-01-02" in
  let exit1_date = _date "2024-02-15" in
  let entry2_date = _date "2024-03-01" in
  let exit2_date = _date "2024-04-29" in
  let trade1 =
    _make_trade ~symbol:"AAPL" ~entry_date:entry1_date ~exit_date:exit1_date
      ~exit_price:91.99 ()
  in
  let trade2 =
    _make_trade ~symbol:"AAPL" ~entry_date:entry2_date ~exit_date:exit2_date ()
  in
  let entry1 =
    _m5_2e_entry ~symbol:"AAPL" ~entry_date:entry1_date
      ~position_id:"AAPL-wein-1"
  in
  let entry2 =
    _m5_2e_entry ~symbol:"AAPL" ~entry_date:entry2_date
      ~position_id:"AAPL-wein-2"
  in
  let stop1 : Backtest.Stop_log.stop_info =
    {
      position_id = "AAPL-wein-1";
      symbol = "AAPL";
      entry_date = Some entry1_date;
      entry_stop = Some 92.0;
      exit_stop = Some 92.0;
      exit_trigger =
        Some
          (Backtest.Stop_log.Stop_loss
             { stop_price = 92.0; actual_price = 91.99 });
      max_stop = Some 92.0;
      n_stop_raises = 0;
      tighten_trigger = None;
    }
  in
  let stop2 : Backtest.Stop_log.stop_info =
    {
      position_id = "AAPL-wein-2";
      symbol = "AAPL";
      entry_date = Some entry2_date;
      entry_stop = Some 92.0;
      exit_stop = Some 92.0;
      exit_trigger = Some Backtest.Stop_log.End_of_period;
      max_stop = Some 92.0;
      n_stop_raises = 0;
      tighten_trigger = None;
    }
  in
  let result : Backtest.Runner.result =
    {
      summary = _empty_summary ~start_date:entry1_date ~end_date:exit2_date;
      round_trips = [ trade1; trade2 ];
      steps = [];
      final_portfolio =
        Trading_portfolio.Portfolio.create ~initial_cash:100_000.0 ();
      n_stop_eligible_positions = 0;
      overrides = [];
      (* Reversed vs trade order — a FIFO pop would mis-assign. *)
      stop_infos = [ stop2; stop1 ];
      audit =
        [
          {
            entry = entry1;
            exit_ = None;
            external_exit = None;
            execution = None;
            stop_decisions = [];
          };
          {
            entry = entry2;
            exit_ = None;
            external_exit = None;
            execution = None;
            stop_decisions = [];
          };
        ];
      cascade_summaries = [];
      candidate_weeks = [];
      force_liquidations = [];
      stale_holds = [];
      final_prices = [];
      universe = [];
      dividend_max_price_fraction = 0.5;
    }
  in
  _with_writer_output ~result ~prefix:"/tmp/result_writer_retraded_" (fun dir ->
      let header, rows = _read_trades_csv ~output_dir:dir in
      let trig_idx = _col_idx header ~name:"exit_trigger" in
      let kind_idx = _col_idx header ~name:"stop_trigger_kind" in
      let pid_idx = _col_idx header ~name:"position_id" in
      assert_that rows
        (elements_are
           [
             all_of
               [
                 field (fun c -> List.nth_exn c trig_idx) (equal_to "stop_loss");
                 field (fun c -> List.nth_exn c kind_idx) (equal_to "intraday");
                 field
                   (fun c -> List.nth_exn c pid_idx)
                   (equal_to "AAPL-wein-1");
               ];
             all_of
               [
                 field
                   (fun c -> List.nth_exn c trig_idx)
                   (equal_to "end_of_period");
                 field
                   (fun c -> List.nth_exn c kind_idx)
                   (equal_to "end_of_period");
                 field
                   (fun c -> List.nth_exn c pid_idx)
                   (equal_to "AAPL-wein-2");
               ];
           ]))

(* ------------------------------------------------------------------ *)
(* Suite                                                                *)
(* ------------------------------------------------------------------ *)

let suite =
  "result_writer"
  >::: [
         "per_position force-liq labels exit_trigger"
         >:: test_per_position_force_liq_labels_exit_trigger;
         "portfolio_floor force-liq labels exit_trigger"
         >:: test_portfolio_floor_force_liq_labels_exit_trigger;
         "force-liq event alone does not label exit_trigger"
         >:: test_force_liq_event_alone_does_not_label;
         "end_of_period stop_info renders end_of_period label"
         >:: test_end_of_period_renders_label;
         "open_positions.csv header and rows"
         >:: test_open_positions_csv_header_and_rows;
         "open_positions.csv empty writes header only"
         >:: test_open_positions_csv_empty_writes_header_only;
         "final_prices.csv header and rows"
         >:: test_final_prices_csv_header_and_rows;
         "final_prices.csv empty writes header only"
         >:: test_final_prices_csv_empty_writes_header_only;
         "splits.csv header and rows" >:: test_splits_csv_header_and_rows;
         "dividend price cap reaches Trade_dividends from the result"
         >:: test_trade_dividends_cap_reaches_writer;
         "splits.csv empty writes header only"
         >:: test_splits_csv_empty_writes_header_only;
         "trades.csv header includes M5.2e columns"
         >:: test_trades_csv_header_includes_m5_2e_columns;
         "trades.csv populates context from audit + stop_log"
         >:: test_trades_csv_populates_context_from_audit_and_stop_log;
         "trades.csv context falls back to empty when no audit"
         >:: test_trades_csv_context_falls_back_to_empty_when_no_audit;
         "trades.csv re-traded symbol keys triggers by position_id"
         >:: test_retraded_symbol_keys_triggers_by_position_id;
       ]

let () = run_test_tt_main suite
