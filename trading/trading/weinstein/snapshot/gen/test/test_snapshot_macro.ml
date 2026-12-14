(** Issue #3753: the weekly snapshot's macro regime equals the backtest's.

    Fixture Friday: a steadily rising primary index (the index-only macro reads
    it bullish), a steadily falling global index, and an A-D series in which
    decliners outnumber advancers every day. The old generator's index-only read
    ([Macro.analyze] with no A-D, no globals, no prior stage) and the full-input
    read differ on this Friday; the generator must report the regime the real
    strategy computes on the same Friday from the same bars and A-D rows. *)

open Core
open OUnit2
open Matchers
module Bar_reader = Weinstein_strategy.Bar_reader
module Generator = Weinstein_snapshot_gen.Weekly_snapshot_generator
module Snapshot_macro = Weinstein_snapshot_gen.Snapshot_macro
module Snapshot_display = Weinstein_snapshot_gen.Snapshot_display

let _index_symbol = "GSPCX"
let _global_symbol = "GLOBX"
let _friday = Date.of_string "2025-05-09"
let _calendar_days = 600

(* Every weekday of the [_calendar_days] ending on [_friday], oldest first. *)
let _weekdays =
  List.init _calendar_days ~f:(fun i ->
      Date.add_days _friday (i - (_calendar_days - 1)))
  |> List.filter ~f:(fun d ->
      not (Day_of_week.is_sun_or_sat (Date.day_of_week d)))

let _bars ~start_price ~step =
  List.mapi _weekdays ~f:(fun i date ->
      let price = start_price +. (Float.of_int i *. step) in
      {
        Types.Daily_price.date;
        open_price = price;
        high_price = price *. 1.01;
        low_price = price *. 0.99;
        close_price = price;
        adjusted_close = price;
        volume = 1_000_000;
        active_through = None;
      })

(* Decliners outnumber advancers every day: the cumulative A-D line falls and
   the momentum index is negative, against a rising index. *)
let _ad_bars : Macro.ad_bar list =
  List.map _weekdays ~f:(fun date ->
      { Macro.date; advancing = 1000; declining = 2000 })

let _bar_reader () =
  Bar_reader.of_in_memory_bars
    [
      (_index_symbol, _bars ~start_price:100.0 ~step:0.5);
      (_global_symbol, _bars ~start_price:400.0 ~step:(-0.5));
    ]

let _config : Weinstein_strategy.config =
  let base =
    Weinstein_strategy.default_config ~universe:[] ~index_symbol:_index_symbol
  in
  {
    base with
    indices =
      { primary = _index_symbol; global = [ (_global_symbol, "Global") ] };
  }

let _full_breadth : Snapshot_macro.breadth =
  { ad_bars = _ad_bars; breadth_bars = [] }

(* The real strategy's macro on [_friday]: one [on_market_close] tick over a
   fresh state, then the macro result the tick stored. *)
let _strategy_macro bar_reader : Macro.result option =
  let state =
    Weinstein_strategy.Weinstein_strategy_state.init
      ~initial_stop_states:String.Map.empty
  in
  let (module S) =
    Weinstein_strategy.make_with_state ~ad_bars:_ad_bars ~bar_reader ~state
      _config
  in
  let get_price symbol =
    List.last (Bar_reader.daily_bars_for bar_reader ~symbol ~as_of:_friday)
  in
  let _ : Trading_strategy.Strategy_interface.output Status.status_or =
    S.on_market_close ~get_price
      ~get_indicator:(fun _ _ _ _ -> None)
      ~portfolio:
        ({ cash = 100_000.0; positions = String.Map.empty }
          : Trading_strategy.Portfolio_view.t)
  in
  !(state.prior_macro_result)

(* What the generator computed before #3753: the primary index alone. *)
let _index_only_macro bar_reader : Macro.result =
  let index_bars =
    Bar_reader.weekly_bars_for bar_reader ~symbol:_index_symbol
      ~n:_config.lookback_bars ~as_of:_friday
  in
  Macro.analyze ~config:_config.macro_config ~index_bars ~ad_bars:[]
    ~global_index_bars:[] ~prior_stage:None ~prior:None

let _inputs bar_reader : Generator.inputs =
  {
    config = _config;
    system_version = "macro-parity";
    as_of = _friday;
    bar_reader;
    ticker_sectors = [];
    live_portfolio =
      {
        Weinstein_snapshot_gen.Live_portfolio.cash = 100_000.0;
        as_of = _friday;
        positions = [];
      };
    portfolio_is_placeholder = true;
    breadth = _full_breadth;
  }

let _trend (r : Macro.result) = r.trend

let test_index_only_and_full_input_differ _ =
  let bar_reader = _bar_reader () in
  let full =
    Snapshot_macro.analyze ~config:_config ~bar_reader ~as_of:_friday
      _full_breadth
  in
  assert_that
    (_trend (_index_only_macro bar_reader), _trend full)
    (matching ~msg:"the two reads disagree"
       (fun (a, b) ->
         if Weinstein_types.equal_market_trend a b then None else Some ())
       (equal_to ()))

let test_snapshot_macro_equals_strategy _ =
  let bar_reader = _bar_reader () in
  assert_that
    (_strategy_macro bar_reader)
    (is_some_and
       (equal_to
          (Snapshot_macro.analyze ~config:_config ~bar_reader ~as_of:_friday
             _full_breadth)))

let test_generator_regime_equals_strategy _ =
  let bar_reader = _bar_reader () in
  let snap = Generator.generate (_inputs bar_reader) in
  assert_that
    (_strategy_macro bar_reader)
    (is_some_and (field Snapshot_display.macro_context (equal_to snap.macro)))

let test_skip_ad_breadth_loads_nothing _ =
  let config = { _config with skip_ad_breadth = true } in
  assert_that
    (Snapshot_macro.load_breadth ~config ~data_dir:"/nonexistent")
    (all_of
       [
         field (fun (b : Snapshot_macro.breadth) -> b.ad_bars) is_empty;
         field (fun (b : Snapshot_macro.breadth) -> b.breadth_bars) is_empty;
       ])

let suite =
  "snapshot_macro"
  >::: [
         "index-only and full-input macro differ on the fixture Friday"
         >:: test_index_only_and_full_input_differ;
         "snapshot macro equals the strategy's macro result"
         >:: test_snapshot_macro_equals_strategy;
         "generator regime equals the strategy's"
         >:: test_generator_regime_equals_strategy;
         "skip_ad_breadth loads no breadth rows"
         >:: test_skip_ad_breadth_loads_nothing;
       ]

let () = run_test_tt_main suite
