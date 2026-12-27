(** Issue #3883: [index_prior_stage_from_bars] gives the macro check the index's
    previous stage, the same one in the weekly picks and in the strategy.

    Fixture Friday: the primary index advanced for a year, then went sideways
    for 35 weeks, so its 30-week average is flat. After an advance that is a
    Stage 3 top; with no previous stage the classifier reads a Stage 1 base. A
    rising global index supplies the only other vote. *)

open Core
open OUnit2
open Matchers
open Status_matchers
module Bar_reader = Weinstein_strategy.Bar_reader
module Snapshot_macro = Weinstein_snapshot_gen.Snapshot_macro
module Strategy_config = Weinstein_strategy.Weinstein_strategy_config

let _index_symbol = "GSPCX"
let _global_symbol = "GLOBX"
let _friday = Date.of_string "2025-05-09"
let _history_weeks = 90
let _plateau_start = Date.add_days _friday (-35 * 7)

(* Every weekday of the [weeks] weeks ending on [_friday], oldest first. *)
let _weekdays ~weeks =
  List.init (7 * weeks) ~f:(fun i ->
      Date.add_days _friday (i + 1 - (7 * weeks)))
  |> List.filter ~f:(fun d ->
      not (Day_of_week.is_sun_or_sat (Date.day_of_week d)))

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

(* Prices are a function of the date, so a shorter history is a suffix. *)
let _advance_then_flat date =
  let days_before_plateau = Int.max 0 (Date.diff _plateau_start date) in
  _bar date (300.0 -. (0.4 *. Float.of_int days_before_plateau))

let _rising date =
  _bar date (900.0 -. (0.5 *. Float.of_int (Date.diff _friday date)))

let _reader ?(weeks = _history_weeks) ?(later_index_bars = []) () =
  let days = _weekdays ~weeks in
  Bar_reader.of_in_memory_bars
    [
      (_index_symbol, List.map days ~f:_advance_then_flat @ later_index_bars);
      (_global_symbol, List.map days ~f:_rising);
    ]

let _config ~from_bars : Weinstein_strategy.config =
  let base =
    Weinstein_strategy.default_config ~universe:[] ~index_symbol:_index_symbol
  in
  {
    base with
    indices =
      { primary = _index_symbol; global = [ (_global_symbol, "Global") ] };
    index_prior_stage_from_bars = from_bars;
  }

let _picks_macro ~from_bars bar_reader =
  Snapshot_macro.analyze ~config:(_config ~from_bars) ~bar_reader ~as_of:_friday
    Snapshot_macro.no_breadth

(* One [on_market_close] tick of the real strategy over a fresh state. *)
let _strategy_macro ~from_bars bar_reader : Macro.result option =
  let state =
    Weinstein_strategy.Weinstein_strategy_state.init
      ~initial_stop_states:String.Map.empty
  in
  let (module S) =
    Weinstein_strategy.make_with_state ~ad_bars:[] ~bar_reader ~state
      (_config ~from_bars)
  in
  let get_price symbol =
    List.last (Bar_reader.daily_bars_for bar_reader ~symbol ~as_of:_friday)
  in
  assert_that
    (S.on_market_close ~get_price
       ~get_indicator:(fun _ _ _ _ -> None)
       ~portfolio:
         ({ cash = 100_000.0; positions = String.Map.empty }
           : Trading_strategy.Portfolio_view.t))
    is_ok;
  !(state.prior_macro_result)

(* The strategy's macro step with [stored] in the per-symbol stage table under
   the index's own symbol. *)
let _macro_with_stored_stage ~from_bars stored =
  let config =
    Strategy_config.config_of_sexp
      (Weinstein_strategy.sexp_of_config (_config ~from_bars))
  in
  let bar_reader = _reader () in
  Weinstein_strategy.Weinstein_strategy_macro.run_macro_only ~config
    ~ad_series:
      (Weinstein_strategy.Ad_series_cache.of_weekly_ad_bars
         ~momentum_period:
           config.macro_config.indicator_thresholds.momentum_period [])
    ~prior_macro:(ref Weinstein_types.Neutral)
    ~prior_macro_result:(ref None) ~bar_reader
    ~prior_stages:
      (Hashtbl.of_alist_exn (module String) [ (_index_symbol, stored) ])
    ~current_date:_friday
    ~index_view:
      (Bar_reader.weekly_view_for bar_reader ~symbol:_index_symbol
         ~n:config.lookback_bars ~as_of:_friday)
    ()

let _is_stage1 : Weinstein_types.stage matcher =
  matching ~msg:"Stage1"
    (function Weinstein_types.Stage1 _ -> Some () | _ -> None)
    (equal_to ())

let _is_stage3 : Weinstein_types.stage matcher =
  matching ~msg:"Stage3"
    (function Weinstein_types.Stage3 _ -> Some () | _ -> None)
    (equal_to ())

let _reads ~stage ~trend =
  all_of
    [
      field (fun (r : Macro.result) -> r.index_stage.stage) stage;
      field (fun (r : Macro.result) -> r.trend) (equal_to trend);
    ]

let test_flag_changes_the_trend _ =
  let bar_reader = _reader () in
  assert_that
    [
      _picks_macro ~from_bars:false bar_reader;
      _picks_macro ~from_bars:true bar_reader;
    ]
    (elements_are
       [
         _reads ~stage:_is_stage1 ~trend:Weinstein_types.Bullish;
         _reads ~stage:_is_stage3 ~trend:Weinstein_types.Bearish;
       ])

(* Off is the table lookup, on never reads the table. A stored Stage 2 makes the
   flat week Stage 3, a stored Stage 4 makes it Stage 1. *)
let test_off_reads_the_table_and_on_does_not _ =
  let stored =
    Weinstein_types.
      [
        Stage2 { weeks_advancing = 5; late = false };
        Stage4 { weeks_declining = 5 };
      ]
  in
  let stages ~from_bars =
    List.map stored ~f:(fun s ->
        (_macro_with_stored_stage ~from_bars s).index_stage.stage)
  in
  assert_that (stages ~from_bars:false)
    (elements_are [ _is_stage3; _is_stage1 ]);
  assert_that (stages ~from_bars:true) (elements_are [ _is_stage3; _is_stage3 ])

let test_picks_equal_strategy _ =
  let bar_reader = _reader () in
  assert_that
    (List.map [ false; true ] ~f:(fun from_bars ->
         _strategy_macro ~from_bars bar_reader))
    (elements_are
       (List.map [ false; true ] ~f:(fun from_bars ->
            is_some_and (equal_to (_picks_macro ~from_bars bar_reader)))))

(* The picks hold decades of bars, a backtest about a year at its start. *)
let test_history_length_does_not_matter _ =
  let whole = _picks_macro ~from_bars:true (_reader ()) in
  assert_that
    (_strategy_macro ~from_bars:true (_reader ~weeks:52 ()))
    (is_some_and
       (_reads ~stage:(equal_to whole.index_stage.stage) ~trend:whole.trend))

(* The previous stage uses the macro's stage settings, not the per-stock ones. A
   band this wide calls every week flat, so nothing would settle the stage. *)
let test_macro_stage_settings_are_used _ =
  let base = _config ~from_bars:true in
  let config =
    {
      base with
      stage_config = { base.stage_config with slope_threshold = 10.0 };
    }
  in
  assert_that
    (Snapshot_macro.analyze ~config ~bar_reader:(_reader ()) ~as_of:_friday
       Snapshot_macro.no_breadth)
    (_reads ~stage:_is_stage3 ~trend:Weinstein_types.Bearish)

let test_bars_after_the_date_are_not_read _ =
  let later_index_bars =
    List.map [ 3; 4; 5; 6; 7; 10; 17; 24 ] ~f:(fun days ->
        _bar (Date.add_days _friday days) 20.0)
  in
  assert_that
    (_picks_macro ~from_bars:true (_reader ~later_index_bars ()))
    (equal_to (_picks_macro ~from_bars:true (_reader ())))

(* On by default since 2026-12-27 (#3883), addressable under its own key, and a
   config that does not name the field reads as on. *)
let test_flag_is_a_default_on_config_field _ =
  let key = "index_prior_stage_from_bars" in
  let fields ~from_bars =
    match Weinstein_strategy.sexp_of_config (_config ~from_bars) with
    | Sexp.List fields -> fields
    | Sexp.Atom _ -> []
  in
  let has_key = function
    | Sexp.List (Sexp.Atom k :: _) -> String.equal k key
    | _ -> false
  in
  let without_field =
    Sexp.List (List.filter (fields ~from_bars:false) ~f:(Fn.non has_key))
  in
  assert_that
    (List.find (fields ~from_bars:false) ~f:has_key)
    (is_some_and (equal_to (Sexp.List [ Sexp.Atom key; Sexp.Atom "false" ])));
  assert_that
    [
      Weinstein_strategy.default_config ~universe:[] ~index_symbol:_index_symbol;
      Weinstein_strategy.config_of_sexp without_field;
    ]
    (each
       (field
          (fun (c : Weinstein_strategy.config) -> c.index_prior_stage_from_bars)
          (equal_to true)))

let suite =
  "snapshot_macro_prior_stage"
  >::: [
         "the flag changes the trend on a flat top"
         >:: test_flag_changes_the_trend;
         "off reads the stage table, on does not"
         >:: test_off_reads_the_table_and_on_does_not;
         "picks macro equals the strategy's, flag off and on"
         >:: test_picks_equal_strategy;
         "history length does not matter"
         >:: test_history_length_does_not_matter;
         "the macro's stage settings are used"
         >:: test_macro_stage_settings_are_used;
         "bars after the date are not read"
         >:: test_bars_after_the_date_are_not_read;
         "the flag is a default-on config field"
         >:: test_flag_is_a_default_on_config_field;
       ]

let () = run_test_tt_main suite
