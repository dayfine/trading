open Core
open OUnit2
open Matchers
open Status_matchers
module Config = Synthetic.Fair_market_config
module Market = Synthetic.Fair_market
module Day = Synthetic.Fair_day
module Shock = Synthetic.Fair_shock

(* A market small enough for a unit test: few stocks, years and steps. *)
let small ?(years = 2) () : Config.t =
  let base = Config.default in
  {
    base with
    calendar = { base.calendar with years; intraday_steps = 8 };
    stocks = { base.stocks with count = 12 };
  }

let generate_exn ?(seed = 7) config =
  let all = ref [] in
  assert_that
    (Market.generate config ~seed ~f:(fun s -> all := s :: !all))
    is_ok;
  List.rev !all

let with_start_price config price : Config.t =
  {
    config with
    Config.stocks =
      {
        config.Config.stocks with
        start_price_min = price;
        start_price_max = price;
      };
  }

(* Closes of the stocks, one list per stock. *)
let stock_closes series =
  List.filter_map series ~f:(fun (s : Market.series) ->
      match s.role with
      | Stock _ ->
          Some
            (List.map s.bars ~f:(fun (b : Types.Daily_price.t) -> b.close_price))
      | Index | Sector_etf _ | Global_index -> None)

let all_bars series =
  List.concat_map series ~f:(fun (s : Market.series) -> s.bars)

(* --- The step ------------------------------------------------------------- *)

(* E[exp (step)] over a normal shock, by the trapezoid rule on +-10 sd. *)
let expected_gross_return ~variance =
  let sd = Float.sqrt variance in
  let points = 4000 and width = 20.0 in
  let h = width /. Float.of_int points in
  let density z = Float.exp (-0.5 *. z *. z) /. Float.sqrt (2.0 *. Float.pi) in
  List.init (points + 1) ~f:(fun k ->
      let z = (-0.5 *. width) +. (Float.of_int k *. h) in
      let step = Day.step_log_return ~shock:(sd *. z) ~variance ~drift:0.0 in
      h *. density z *. Float.exp step)
  |> List.sum (module Float) ~f:Fn.id

let test_step_is_fair _ =
  assert_that
    (List.map [ 1e-6; 1e-3; 0.04; 1.0 ] ~f:(fun variance ->
         expected_gross_return ~variance))
    (each (float_equal ~epsilon:1e-9 1.0))

let test_step_shares _ =
  assert_that
    (Shock.step_shares ~intraday_steps:3 ~overnight_share:0.25 |> Array.to_list)
    (elements_are
       [
         float_equal 0.25; float_equal 0.25; float_equal 0.25; float_equal 0.25;
       ])

(* Each day's variance is the GARCH update of the day before, first day at the
   long-run level: nothing from the day itself enters it. *)
let test_variance_uses_only_the_past _ =
  let shares = Shock.step_shares ~intraday_steps:4 ~overnight_share:0.3 in
  let long_run = 4e-4 and alpha = 0.1 and beta = 0.8 in
  let recorded =
    Shock.create
      ~rng:(Stdlib.Random.State.make [| 3 |])
      ~shares ~daily_variance:long_run ~alpha ~beta
    |> Shock.record ~days:50
  in
  let day_shock day =
    Array.sum
      (module Float)
      ~f:Fn.id
      (Array.sub recorded.shocks ~pos:(day * 5) ~len:5)
  in
  let error day =
    let expected =
      if day = 0 then long_run
      else
        ((1.0 -. alpha -. beta) *. long_run)
        +. (alpha *. Float.square (day_shock (day - 1)))
        +. (beta *. recorded.variances.(day - 1))
    in
    recorded.variances.(day) -. expected
  in
  assert_that (List.init 50 ~f:error) (each (float_equal ~epsilon:1e-15 0.0))

(* --- Bars ----------------------------------------------------------------- *)

let test_bars_are_consistent _ =
  let is_bad (b : Types.Daily_price.t) =
    let on_grid p = Float.equal p (Float.round_decimal p ~decimal_digits:4) in
    let lowest = Float.min b.open_price b.close_price in
    let highest = Float.max b.open_price b.close_price in
    (not
       Float.(
         0.0 < b.low_price && b.low_price <= lowest && highest <= b.high_price
         && on_grid b.low_price && on_grid b.high_price && on_grid b.open_price
         && on_grid b.close_price))
    || b.volume < 1
  in
  assert_that
    (generate_exn (small ()) |> all_bars |> List.filter ~f:is_bad)
    is_empty

let test_calendar_is_every_weekday _ =
  let config = small ~years:1 () in
  let dates = Market.weekdays config.calendar in
  assert_that dates
    (all_of
       [
         size_is 261;
         each (field Date.is_weekday (equal_to true));
         field List.hd (is_some_and (equal_to (Date.of_string "2010-01-01")));
         field List.last (is_some_and (equal_to (Date.of_string "2010-12-31")));
       ])

(* The same market at 1000 times the price has 1000 times finer rounding. If
   rounding fed back into the path, the two would drift apart. *)
let test_rounding_does_not_accumulate _ =
  let closes price =
    generate_exn (with_start_price (small ()) price)
    |> stock_closes |> List.concat
  in
  let half_ticks = 0.5 *. Day.price_tick *. 1.01 in
  assert_that
    (List.map2_exn (closes 10.0) (closes 10000.0) ~f:(fun coarse fine ->
         coarse -. (fine /. 1000.0)))
    (each (float_equal ~epsilon:half_ticks 0.0))

let test_continuous_extremes_only_widen _ =
  let config = small () in
  let continuous =
    {
      config with
      calendar = { config.calendar with continuous_extremes = true };
    }
  in
  let pairs =
    List.zip_exn
      (all_bars (generate_exn config))
      (all_bars (generate_exn continuous))
  in
  let differs ((a : Types.Daily_price.t), (b : Types.Daily_price.t)) =
    not
      Float.(
        a.open_price = b.open_price
        && a.close_price = b.close_price
        && a.high_price <= b.high_price
        && a.low_price >= b.low_price)
  in
  assert_that (List.filter pairs ~f:differs) is_empty

(* --- Volume --------------------------------------------------------------- *)

(* Volume is a function of the size of the shock: a stock with no other shock
   source and no volume noise trades more exactly when it moves more. *)
let test_volume_rises_with_move_size _ =
  let base = small () in
  let config = { base with volume = { base.volume with noise_sd = 0.0 } } in
  let index =
    generate_exn config
    |> List.find_exn ~f:(fun s -> Market.equal_role s.role Index)
  in
  let bars = Array.of_list index.bars in
  let moves =
    List.init
      (Array.length bars - 1)
      ~f:(fun t ->
        let before = bars.(t).close_price and after = bars.(t + 1) in
        (Float.abs (Float.log (after.close_price /. before)), after.volume))
  in
  let by_size =
    List.sort moves ~compare:(fun (a, _) (b, _) -> Float.compare a b)
  in
  let half = List.length by_size / 2 in
  let mean_volume part = List.sum (module Int) part ~f:snd / half in
  assert_that
    (mean_volume (List.drop by_size half) - mean_volume (List.take by_size half))
    (gt (module Int_ord) 0)

(* --- Seeds and the trend switch ------------------------------------------- *)

let test_same_seed_same_market _ =
  let bars seed = all_bars (generate_exn ~seed (small ())) in
  assert_that (bars 1) (equal_to (bars 1 : Types.Daily_price.t list));
  assert_that
    (List.equal Types.Daily_price.equal (bars 1) (bars 2))
    (equal_to false)

let test_trend_changes_only_stock_prices _ =
  let config = small () in
  let plain = generate_exn config in
  let trending = generate_exn (Config.with_trend config) in
  let context series =
    List.filter series ~f:(fun (s : Market.series) ->
        match s.role with
        | Stock _ -> false
        | Index | Sector_etf _ | Global_index -> true)
    |> all_bars
  in
  let volumes series =
    List.map (all_bars series) ~f:(fun (b : Types.Daily_price.t) -> b.volume)
  in
  assert_that (context trending)
    (equal_to (context plain : Types.Daily_price.t list));
  assert_that (volumes trending) (equal_to (volumes plain));
  assert_that
    (List.equal (List.equal Float.equal) (stock_closes trending)
       (stock_closes plain))
    (equal_to false)

(* The plan's amendment 2, and trend-config.sexp of the no-trend run. *)
let test_default_trend_is_the_planned_one _ =
  assert_that (Config.with_trend Config.default).trend
    (equal_to
       ({ enabled = true; annual_drift = 0.8; mean_duration_days = 500.0 }
         : Config.trend))

(* Two years at a drift of 0.08: every close of every series is up by its
   beta's share of the drift so far, one equal step a day, and nothing else
   moves. High prices keep the rounding out of it. *)
let test_index_drift_reaches_all_by_beta _ =
  let base = small () in
  let plain =
    {
      base with
      stocks =
        {
          base.stocks with
          beta_min = 1.5;
          beta_max = 1.5;
          start_price_min = 1e6;
          start_price_max = 1e6;
        };
      context = { base.context with index_start_price = 1e6; global_beta = 0.7 };
    }
  in
  let trading_days_per_year = 261.0 in
  let volumes series =
    List.map (all_bars series) ~f:(fun (b : Types.Daily_price.t) -> b.volume)
  in
  let errors (a : Market.series) (b : Market.series) =
    let beta =
      match a.role with
      | Stock _ -> 1.5
      | Index | Sector_etf _ -> 1.0
      | Global_index -> 0.7
    in
    List.map2_exn a.bars b.bars
      ~f:(fun (x : Types.Daily_price.t) (y : Types.Daily_price.t) ->
        Float.log (y.close_price /. x.close_price))
    |> List.mapi ~f:(fun day gain ->
        let years = Float.of_int (day + 1) /. trading_days_per_year in
        gain -. (beta *. 0.08 *. years))
  in
  List.iter
    [ plain; Config.with_trend plain ]
    ~f:(fun config ->
      let still = generate_exn config in
      let rising = generate_exn (Config.with_index_drift config 0.08) in
      assert_that (volumes rising) (equal_to (volumes still));
      assert_that
        (List.map2_exn still rising ~f:errors)
        (all_of [ size_is 27; each (each (float_equal ~epsilon:1e-8 0.0)) ]))

(* A config file written before the field existed has no such entry. *)
let test_default_drift_is_not_in_the_sexp _ =
  let round_trip config = Config.t_of_sexp (Config.sexp_of_t config) in
  let drifting = Config.with_index_drift Config.default 0.08 in
  let mentions config =
    String.is_substring
      (Sexp.to_string (Config.sexp_of_t config))
      ~substring:"index_annual_drift"
  in
  assert_that
    (List.map [ Config.default; drifting ] ~f:mentions)
    (elements_are [ equal_to false; equal_to true ]);
  assert_that
    (List.map [ Config.default; drifting ] ~f:round_trip)
    (elements_are
       [ equal_to (Config.default : Config.t); equal_to (drifting : Config.t) ])

let test_bad_config_is_refused _ =
  let base = Config.default in
  let bad =
    { base with volatility = { base.volatility with garch_beta = 0.95 } }
  in
  assert_that (Config.validate base) is_ok;
  assert_that (Market.generate bad ~seed:0 ~f:ignore) is_error;
  assert_that
    (Config.validate (Config.with_index_drift base Float.nan))
    is_error

let suite =
  "fair_market"
  >::: [
         "a step's expected gross return is 1" >:: test_step_is_fair;
         "step shares sum to a day" >:: test_step_shares;
         "variance uses only the past" >:: test_variance_uses_only_the_past;
         "bars are consistent" >:: test_bars_are_consistent;
         "calendar is every weekday" >:: test_calendar_is_every_weekday;
         "rounding does not accumulate" >:: test_rounding_does_not_accumulate;
         "continuous extremes only widen"
         >:: test_continuous_extremes_only_widen;
         "volume rises with move size" >:: test_volume_rises_with_move_size;
         "same seed, same market" >:: test_same_seed_same_market;
         "trend changes only stock prices"
         >:: test_trend_changes_only_stock_prices;
         "default trend is the planned one"
         >:: test_default_trend_is_the_planned_one;
         "index drift reaches all by beta"
         >:: test_index_drift_reaches_all_by_beta;
         "default drift is not in the sexp"
         >:: test_default_drift_is_not_in_the_sexp;
         "bad config is refused" >:: test_bad_config_is_refused;
       ]

let () = run_test_tt_main suite
