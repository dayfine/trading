(* The generated path itself is a fair game, and the trend switch adds exactly
   the drift it says. *)
open Core
open OUnit2
open Matchers
open Status_matchers
module Config = Synthetic.Fair_market_config
module Market = Synthetic.Fair_market
module Day = Synthetic.Fair_day

let generate_exn ~seed config =
  let all = ref [] in
  assert_that
    (Market.generate config ~seed ~f:(fun s -> all := s :: !all))
    is_ok;
  List.rev !all

(* Bars of the stocks, one array per stock. *)
let stock_bars ~seed config =
  generate_exn ~seed config
  |> List.filter ~f:(fun (s : Market.series) ->
      match s.role with
      | Stock _ -> true
      | Index | Sector_etf _ | Global_index -> false)
  |> List.map ~f:(fun (s : Market.series) -> Array.of_list s.bars)

(* Few stocks and steps, one start price, no context series. *)
let small ~years ~count ~intraday_steps ~start_price : Config.t =
  let base = Config.default in
  {
    base with
    calendar = { base.calendar with years; intraday_steps };
    stocks =
      {
        base.stocks with
        count;
        start_price_min = start_price;
        start_price_max = start_price;
      };
    context = { base.context with write_context_series = false };
  }

(* --- One day by hand ------------------------------------------------------ *)

(* The highest point comes after step 1 and the lowest after step 2, so neither
   is the open, the close or the point before the close. *)
let walk_by_hand ~drift =
  Day.walk
    ~shares:[| 0.4; 0.15; 0.15; 0.15; 0.15 |]
    ~extremes:None ~from:2.0
    { shocks = [| 0.1; 0.3; -0.5; 0.2; 0.05 |]; variance = 0.04; drift }

let bar_is ~open_ ~high ~low ~close =
  let near = float_equal ~epsilon:1e-12 in
  all_of
    [
      field (fun (b : Day.log_bar) -> b.open_) (near open_);
      field (fun (b : Day.log_bar) -> b.high) (near high);
      field (fun (b : Day.log_bar) -> b.low) (near low);
      field (fun (b : Day.log_bar) -> b.close) (near close);
    ]

(* Half the variance is 0.008 overnight and 0.003 in each later step. *)
let test_fair_day_by_hand _ =
  assert_that (walk_by_hand ~drift:0.0)
    (bar_is ~open_:2.092 ~high:2.389 ~low:1.886 ~close:2.13)

(* A drift of 0.1 a day adds 0.04 overnight and 0.015 in each later step. *)
let test_drifting_day_by_hand _ =
  assert_that (walk_by_hand ~drift:0.1)
    (bar_is ~open_:2.132 ~high:2.444 ~low:1.956 ~close:2.23)

(* --- The whole generator -------------------------------------------------- *)

(* Shocks so large that a missing or wrong [variance / 2], in any part of the
   total variance or in one step, moves the mean by many standard errors. *)
let volatile : Config.t =
  let config = small ~years:1 ~count:4 ~intraday_steps:1 ~start_price:1e8 in
  {
    config with
    calendar = { config.calendar with overnight_variance_share = 0.5 };
    volatility =
      {
        market_annual = 1.3;
        sector_annual = 1.0;
        own_annual_min = 1.5;
        own_annual_max = 1.5;
        garch_alpha = 0.0;
        garch_beta = 0.0;
      };
    stocks = { config.stocks with beta_min = 2.0; beta_max = 2.0 };
  }

(* Each day's gross return, averaged over the stocks: they share factors, so
   only different days are independent. *)
let daily_gross_returns bars =
  let gross day (stock : Types.Daily_price.t array) =
    stock.(day).close_price /. stock.(day - 1).close_price
  in
  let days = Array.length (List.hd_exn bars) in
  List.init (days - 1) ~f:(fun t ->
      List.sum (module Float) bars ~f:(gross (t + 1))
      /. Float.of_int (List.length bars))

let z_against ~expected xs =
  let count = Float.of_int (List.length xs) in
  let mean = List.sum (module Float) xs ~f:Fn.id /. count in
  let squares =
    List.sum (module Float) xs ~f:(fun x -> Float.square (x -. mean))
  in
  (mean -. expected) /. (Float.sqrt squares /. count)

let test_generated_returns_are_fair _ =
  let returns =
    List.concat_map (List.range 0 100) ~f:(fun seed ->
        daily_gross_returns (stock_bars ~seed volatile))
  in
  assert_that
    (z_against ~expected:1.0 returns)
    (is_between (module Float_ord) ~low:(-3.0) ~high:3.0)

let test_no_drift_without_shocks _ =
  let config = small ~years:2 ~count:5 ~intraday_steps:4 ~start_price:100.0 in
  let still =
    {
      config with
      volatility =
        {
          config.volatility with
          market_annual = 1e-9;
          sector_annual = 0.0;
          own_annual_min = 1e-9;
          own_annual_max = 1e-9;
        };
    }
  in
  let closes =
    stock_bars ~seed:7 still
    |> List.concat_map ~f:(fun bars ->
        List.map (Array.to_list bars) ~f:(fun b -> b.close_price))
  in
  assert_that closes (each (float_equal ~epsilon:1e-9 100.0))

(* --- The trend switch ----------------------------------------------------- *)

(* What the switch adds to one stock on each day: to the overnight step, and to
   the whole day. Both markets start at the same price. *)
let added_drifts ~(plain : Types.Daily_price.t array)
    ~(trending : Types.Daily_price.t array) =
  let gap price day = Float.log (price trending.(day) /. price plain.(day)) in
  let open_gap = gap (fun (b : Types.Daily_price.t) -> b.open_price) in
  let close_gap = gap (fun (b : Types.Daily_price.t) -> b.close_price) in
  List.init (Array.length plain) ~f:(fun day ->
      let before = if day = 0 then 0.0 else close_gap (day - 1) in
      (open_gap day -. before, close_gap day -. before))

(* High prices, so that rounding stays far below one day's drift. *)
let test_switch_adds_the_regime_drift _ =
  let config = small ~years:3 ~count:12 ~intraday_steps:4 ~start_price:1e6 in
  let added =
    List.map2_exn
      (stock_bars ~seed:7 config)
      (stock_bars ~seed:7 (Config.with_trend config))
      ~f:(fun plain trending -> added_drifts ~plain ~trending)
    |> List.concat
  in
  let daily = config.trend.annual_drift /. config.calendar.days_per_year in
  let units = List.map added ~f:(fun (_, day) -> day /. daily) in
  let near = each (float_equal ~epsilon:1e-4 0.0) in
  (* Up, flat and down all occur, and nothing else does. *)
  assert_that
    (List.map units ~f:Float.iround_nearest_exn
    |> List.dedup_and_sort ~compare:Int.compare)
    (elements_are [ equal_to (-1); equal_to 0; equal_to 1 ]);
  assert_that (List.map units ~f:(fun u -> u -. Float.round_nearest u)) near;
  let share = config.calendar.overnight_variance_share in
  assert_that
    (List.map added ~f:(fun (night, day) -> (night -. (share *. day)) /. daily))
    near

(* 10,000 regimes: the mean length has a standard error of 0.2 days. *)
let test_regimes_end _ =
  let base = Config.with_trend Config.default in
  let config =
    { base with trend = { base.trend with mean_duration_days = 20.0 } }
  in
  let days = 200_000 in
  let drifts =
    Day.drifts config ~rng:(Stdlib.Random.State.make [| 5 |]) ~days
    |> Array.to_list
  in
  let regimes = List.group drifts ~break:(fun a b -> not (Float.equal a b)) in
  assert_that
    (Float.of_int days /. Float.of_int (List.length regimes))
    (is_between (module Float_ord) ~low:19.0 ~high:21.0);
  let share_of sign =
    let days_in = List.count drifts ~f:(fun d -> Float.sign_exn d |> sign) in
    Float.of_int days_in /. Float.of_int days
  in
  (* No regime is favoured, so the switch adds trends and not a net drift. *)
  assert_that
    (List.map ~f:share_of
       [ Sign.equal Sign.Neg; Sign.equal Sign.Zero; Sign.equal Sign.Pos ])
    (each (is_between (module Float_ord) ~low:0.31 ~high:0.36))

let suite =
  "fair_market_fairness"
  >::: [
         "fair day by hand" >:: test_fair_day_by_hand;
         "drifting day by hand" >:: test_drifting_day_by_hand;
         "generated returns are fair" >:: test_generated_returns_are_fair;
         "no drift without shocks" >:: test_no_drift_without_shocks;
         "switch adds the regime drift" >:: test_switch_adds_the_regime_drift;
         "regimes end" >:: test_regimes_end;
       ]

let () = run_test_tt_main suite
