(** B3 ([dev/plans/scoring-axes-2026-12-06.md], E1 arms RL8 / RL13): the
    strategy-level [rs_trend_lookback] reaches the {!Rs} classifier, and the
    history the screen reads grows with it so the label is computed over the
    requested span rather than clamped back to the standard window.

    Runs the screen's own Phase-2 analyzer ({!Survivor_analysis.analyzer}, the
    function [screen_universe] binds per Friday), with the
    [Stock_analysis.config] taken from
    {!Weinstein_strategy.stock_analysis_config_for}, so both the config thread
    and the depth wiring are under test. *)

open OUnit2
open Core
open Matchers
open Weinstein_strategy

let _index_symbol = "BENCH"
let _start_friday = Date.of_string "2023-01-06"

let _bar ~date ~price =
  {
    Types.Daily_price.date;
    open_price = price;
    high_price = price *. 1.01;
    low_price = price *. 0.99;
    close_price = price;
    adjusted_close = price;
    volume = 1_000_000;
    active_through = None;
  }

let _series ~n ~price_at =
  List.init n ~f:(fun i ->
      _bar ~date:(Date.add_days _start_friday (i * 7)) ~price:(price_at i))

(* 65 = Rs.min_aligned_bars_for_trend at trend_lookback 13 (52 - 1 + 13 + 1). *)
let _lookback = 13
let _n_bars = 65

(* Drifts below its own 52-week average until bar 55, then jumps. Against a
   flat benchmark the normalized RS is below 1.0 at bar 51 (13 history entries
   before the newest bar 64) and above 1.0 from bar 60 on. So a full 13-entry
   comparison reports [Bullish_crossover], while any span of 4 or fewer entries
   (the standard 56-bar view leaves 5 history entries, bars 60..64) stays
   above the line and reports [Positive_rising]. *)
let _late_cross_price i =
  if i < 56 then 100.0 -. (0.1 *. Float.of_int i)
  else 110.0 +. (10.0 *. Float.of_int (i - 56))

let _reader () =
  Bar_reader.of_in_memory_bars
    [
      (_index_symbol, _series ~n:_n_bars ~price_at:(fun _ -> 100.0));
      ("LATE", _series ~n:_n_bars ~price_at:_late_cross_price);
    ]

let _as_of = Date.add_days _start_friday ((_n_bars - 1) * 7)

let _config rs_trend_lookback =
  {
    (Weinstein_strategy.default_config ~universe:[ "LATE" ]
       ~index_symbol:_index_symbol)
    with
    rs_trend_lookback;
  }

(* The same config typed at {!Weinstein_strategy_config.config}, which is what
   {!Rs_trend_depth} takes. *)
let _depth_config rs_trend_lookback =
  {
    (Weinstein_strategy_config.default_config ~universe:[ "LATE" ]
       ~index_symbol:_index_symbol)
    with
    Weinstein_strategy_config.rs_trend_lookback;
  }

(* The screen's own Phase-2 analysis of "LATE" ({!Survivor_analysis.analyzer},
   the function [screen_universe] binds), with the screen's
   [Stock_analysis.config] at [rs_trend_lookback = lookback]. [~clamp:true]
   hands the analyzer the default config instead, reproducing a screen that
   threads the lookback into the classifier but never reads the deeper history:
   it fails the pin below exactly as dropping [Rs_trend_depth.prepare] or
   [Rs_trend_depth.apply] from the analyzer would. *)
let _analysis ?(clamp = false) lookback =
  let config = _config lookback in
  let reader = _reader () in
  let view_for s =
    Bar_reader.weekly_view_for reader ~symbol:s ~n:config.lookback_bars
      ~as_of:_as_of
  in
  let analyze =
    Survivor_analysis.analyzer
      ~config:(_depth_config (if clamp then None else lookback))
      ~stock_analysis_config:
        (Weinstein_strategy.stock_analysis_config_for ~config)
      ~bar_reader:reader ~index_view:(view_for _index_symbol)
      ~current_date:_as_of
  in
  analyze ("LATE", view_for "LATE", None, ())

let _trend (a : Stock_analysis.t) = Option.map a.rs ~f:(fun r -> r.Rs.trend)

(* [None] keeps {!Rs.default_config} (lookback 4, positive-declining off), and
   [Some 13] reaches the classifier's [trend_lookback] through the production
   [stock_analysis_config_for] seam. *)
let test_config_threads_lookback _ =
  let rs (c : config) =
    let r = (Weinstein_strategy.stock_analysis_config_for ~config:c).rs in
    (r.rs_ma_period, r.trend_lookback, r.enable_positive_declining)
  in
  assert_that
    (rs (_config None), rs (_config (Some _lookback)))
    (equal_to
       ( ( Rs.default_config.rs_ma_period,
           Rs.default_config.trend_lookback,
           Rs.default_config.enable_positive_declining ),
         (Rs.default_config.rs_ma_period, _lookback, false) ))

(* The extra history is read only when the floor exceeds [lookback_bars] (56):
   none at the default or at a lookback the standard view already covers, and
   [rs_ma_period + N] bars at N = 8 and 13. *)
let test_extra_depth_grows_with_lookback _ =
  assert_that
    (List.map [ None; Some 2; Some 4; Some 8; Some _lookback ] ~f:(fun l ->
         Rs_trend_depth.extra_depth ~config:(_depth_config l)))
    (equal_to [ None; None; None; Some 60; Some _n_bars ])

(* The pin that fails if the history is clamped, through the screen's own
   analyzer. [Some 13] classifies on the entry 13 back ([Bullish_crossover]);
   the same lookback without the deeper history clamps to a 4-entry span and
   reports [Positive_rising], which is also what the default lookback reports.
   Deleting the [prepare] or [apply] step from {!Survivor_analysis} turns the
   first element into [Positive_rising]. *)
let test_lookback_13_classifies_on_the_13_back_entry _ =
  assert_that
    (List.map ~f:_trend
       [
         _analysis (Some _lookback);
         _analysis ~clamp:true (Some _lookback);
         _analysis None;
       ])
    (equal_to
       [
         Some Weinstein_types.Bullish_crossover;
         Some Weinstein_types.Positive_rising;
         Some Weinstein_types.Positive_rising;
       ])

(* The deeper history moves the RS label only: the stage and the newest
   normalized RS (an SMA-52 read at the newest bar) are the same as at the
   default lookback. *)
let test_deeper_rs_leaves_other_reads_unchanged _ =
  let reads (a : Stock_analysis.t) =
    (a.stage.stage, Option.map a.rs ~f:(fun r -> r.Rs.current_normalized))
  in
  assert_that
    (reads (_analysis (Some _lookback)))
    (equal_to (reads (_analysis None)))

(* A lookback below 1 is a spec error, not a silent mis-label. *)
let test_lookback_below_one_rejected _ =
  assert_raises (Invalid_argument "rs_trend_lookback must be >= 1, got 0")
    (fun () ->
      Weinstein_strategy.stock_analysis_config_for ~config:(_config (Some 0)))

(* The default config reads no extra view: [prepare] is [None]. *)
let test_default_prepares_nothing _ =
  assert_that
    (Rs_trend_depth.prepare ~config:(_depth_config None)
       ~bar_reader:(_reader ()) ~as_of:_as_of)
    is_none

let suite =
  "rs_trend_lookback"
  >::: [
         "config threads rs_trend_lookback into Rs.config"
         >:: test_config_threads_lookback;
         "extra depth grows with the lookback"
         >:: test_extra_depth_grows_with_lookback;
         "lookback 13 classifies on the 13-back entry"
         >:: test_lookback_13_classifies_on_the_13_back_entry;
         "default config prepares no extra view"
         >:: test_default_prepares_nothing;
         "deeper RS leaves stage and current RS unchanged"
         >:: test_deeper_rs_leaves_other_reads_unchanged;
         "rs_trend_lookback below 1 is rejected"
         >:: test_lookback_below_one_rejected;
       ]

let () = run_test_tt_main suite
