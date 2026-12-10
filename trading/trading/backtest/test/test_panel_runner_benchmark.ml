(* Pin the benchmark wiring through the real panel runner: the run's primary
   index ([config.indices.primary]) is recorded as the simulator's benchmark,
   so the antifragility and benchmark-relative metrics carry real values, and
   recording it leaves trades and NAV untouched. *)
open Core
open OUnit2
open Matchers
module M = Trading_simulation_types.Metric_types
module Sim_types = Trading_simulation_types.Simulator_types

let _start = Date.of_string "2024-01-02"
let _end = Date.of_string "2024-02-16"

(* Daily percent moves of the synthetic index, cycled over the window. Every
   move is under 1 %, so the stock's (1.5x + convex term) move stays inside the
   default 2 % entry StopLimit band and the day-1 buy fills. *)
let _index_moves = [ 0.6; -0.5; 0.9; -0.8; 0.3; -0.2; 1.0; -0.9; 0.1; 0.7 ]

(* The stock responds 1.5x to the index plus a convex [0.3 r^2] term, so the
   held position has a beta well above zero and a non-zero curvature. *)
let _stock_move r = (1.5 *. r) +. (0.3 *. r *. r)

let _weekdays =
  List.init (Date.diff _end _start + 1) ~f:(Date.add_days _start)
  |> List.filter ~f:(fun d -> not (Date.is_weekend d))

let _bar date price : Types.Daily_price.t =
  {
    date;
    open_price = price;
    high_price = price;
    low_price = price;
    close_price = price;
    adjusted_close = price;
    volume = 1_000_000;
    active_through = None;
  }

(* Compound [moves_of] the cycled index moves from [start_price] over the
   window's weekdays. *)
let _series ~start_price ~move =
  let n_moves = List.length _index_moves in
  List.foldi _weekdays ~init:(start_price, []) ~f:(fun i (price, acc) d ->
      let r = List.nth_exn _index_moves (i % n_moves) in
      let next = price *. (1.0 +. (move r /. 100.0)) in
      (next, _bar d price :: acc))
  |> snd |> List.rev

let _bars =
  [
    ("AAPL", _series ~start_price:50.0 ~move:_stock_move);
    ("IDX", _series ~start_price:4000.0 ~move:Fn.id);
  ]

(* Run Buy-and-Hold AAPL with [primary] as the config's primary index. "IDX"
   has bars; "NOBENCH" is in no data, so the benchmark return is [None] on
   every step — the shape of a run with no benchmark. *)
let _run name ~primary =
  Test_helpers.with_test_data name _bars ~f:(fun data_dir ->
      let base =
        Weinstein_strategy.default_config ~universe:[ "AAPL" ]
          ~index_symbol:primary
        |> fun c ->
        Backtest.Overlay_validator.apply_overrides c
          [
            Sexp.of_string "((cash_yield No_yield) (dividend_crediting false))";
          ]
      in
      let config = { base with indices = { base.indices with primary } } in
      let input : Backtest.Panel_runner.input =
        {
          data_dir_fpath = data_dir;
          ticker_sectors = Hashtbl.create (module String);
          ad_bars = [];
          breadth_bars = [];
          config;
          all_symbols = [ "AAPL"; "IDX" ];
          cash_yield = None;
        }
      in
      let result, _, _, _, _, _ =
        Backtest.Panel_runner.run ~input ~start_date:_start ~end_date:_end
          ~warmup_days:0 ~initial_cash:100_000.0
          ~commission:{ Trading_engine.Types.per_share = 0.0; minimum = 0.0 }
          ~strategy_choice:
            (Backtest.Strategy_choice.Bah_benchmark { symbol = "AAPL" })
          ()
      in
      result)

(* What "trading behaviour" means here: every fill and the NAV path. Trade ids
   and timestamps are left out — they are bookkeeping, not behaviour. *)
let _fills (r : Sim_types.run_result) =
  List.concat_map r.steps ~f:(fun (s : Sim_types.step_result) ->
      List.map s.trades ~f:(fun (t : Trading_base.Types.trade) ->
          (Date.to_string s.date, t.symbol, t.quantity, t.price)))

let _nav (r : Sim_types.run_result) =
  List.map r.steps ~f:(fun (s : Sim_types.step_result) -> s.portfolio_value)

let _metric r key = Map.find r.Sim_types.metrics key

let test_benchmark_metrics_populated _ =
  let r = _run "panel_benchmark_on" ~primary:"IDX" in
  assert_that
    (_metric r M.ConcavityCoef, _metric r M.BenchmarkBeta, _fills r)
    (all_of
       [
         field (fun (c, _, _) -> c) (is_some_and (gt (module Float_ord) 0.0));
         field
           (fun (_, b, _) -> b)
           (is_some_and (is_between (module Float_ord) ~low:1.0 ~high:2.0));
         field (fun (_, _, f) -> f) (size_is 1);
       ])

let test_no_benchmark_metrics_zero _ =
  let r = _run "panel_benchmark_off" ~primary:"NOBENCH" in
  assert_that
    (_metric r M.ConcavityCoef, _metric r M.BenchmarkBeta)
    (pair (is_some_and (float_equal 0.0)) (is_some_and (float_equal 0.0)))

let test_trades_unchanged_by_benchmark _ =
  let on = _run "panel_benchmark_trades_on" ~primary:"IDX" in
  let off = _run "panel_benchmark_trades_off" ~primary:"NOBENCH" in
  assert_that
    (_fills on, _nav on)
    (pair (equal_to (_fills off)) (equal_to (_nav off)))

(* ---- Runner_metrics: both families are recomputed on in-window steps ---- *)

(* An in-window equity curve that moves 1.5x each benchmark return; every step
   after the seed carries its benchmark return. *)
let _in_window_steps () =
  let bench = [ 0.5; -0.3; 0.7; -0.2; 0.4; -0.5; 0.1 ] in
  let values =
    List.folding_map bench ~init:10_000.0 ~f:(fun v r ->
        let next = v *. (1.0 +. (1.5 *. r /. 100.0)) in
        (next, (next, Some r)))
  in
  List.mapi ((10_000.0, None) :: values)
    ~f:(fun i (portfolio_value, benchmark_return) : Sim_types.step_result ->
      {
        date = Date.add_days _start i;
        portfolio = Trading_simulation_types.Portfolio_summary.empty;
        portfolio_value;
        trades = [];
        orders_submitted = [];
        splits_applied = [];
        benchmark_return;
        had_market_bars = true;
      })

(* A simulator result whose own (warmup-inclusive) benchmark metrics are a
   sentinel the in-window recompute must replace. *)
let _sim_result_with_sentinels steps : Sim_types.run_result =
  {
    steps;
    final_portfolio =
      Trading_portfolio.Portfolio.create ~initial_cash:10_000.0 ();
    n_stop_eligible_positions = 0;
    order_position_links = String.Map.empty;
    metrics =
      M.of_alist_exn [ (M.BenchmarkBeta, 99.0); (M.ConcavityCoef, 99.0) ];
  }

let test_in_window_recompute_replaces_sim_values _ =
  let steps = _in_window_steps () in
  let metrics =
    Backtest.Runner_metrics.align_summary_metrics ~initial_cash:10_000.0
      ~sim_result:(_sim_result_with_sentinels steps)
      ~round_trips:[] ~steps_in_range:steps ~start_date:_start ~end_date:_end ()
  in
  assert_that
    (Map.find metrics M.BenchmarkBeta, Map.find metrics M.ConcavityCoef)
    (pair
       (is_some_and (float_equal ~epsilon:1e-3 1.5))
       (is_some_and (float_equal ~epsilon:1e-3 0.0)))

let () =
  run_test_tt_main
    ("panel_runner_benchmark"
    >::: [
           "primary index as benchmark yields nonzero concavity and beta"
           >:: test_benchmark_metrics_populated;
           "benchmark with no bars leaves the metrics at zero"
           >:: test_no_benchmark_metrics_zero;
           "trades and NAV are identical with and without a benchmark"
           >:: test_trades_unchanged_by_benchmark;
           "in-window recompute replaces the simulator's benchmark metrics"
           >:: test_in_window_recompute_replaces_sim_values;
         ])
