open Core
open OUnit2
open Matchers
module Config = Synthetic.Fair_market_config
module Market = Synthetic.Fair_market
module Store = Synthetic.Fair_market_store
module Check = Synthetic.Fair_market_check

(* Wide and short: enough stocks for the pooled statistics to be sharp. *)
let config : Config.t =
  let base = Config.default in
  {
    base with
    calendar = { base.calendar with years = 4; intraday_steps = 6 };
    stocks = { base.stocks with count = 150 };
    trend = { base.trend with annual_drift = 1.5 };
  }

let market_exn ?(seed = 11) config =
  let all = ref [] in
  assert_that
    (Market.generate config ~seed ~f:(fun s -> all := s :: !all))
    is_ok;
  Store.of_series (List.rev !all)

let honest = lazy (market_exn config)

let gated_failures market =
  Check.run Check.default market
  |> List.filter_map ~f:(fun (r : Check.result) ->
      Option.some_if (not r.passed) r.name)

let map_stocks (market : Store.market) ~f =
  { market with stocks = List.map market.stocks ~f }

let growth_factor ~annual day = Float.exp (annual *. Float.of_int day /. 261.0)

let test_honest_market_passes _ =
  assert_that (gated_failures (force honest)) is_empty

let test_trending_market_fails _ =
  let results =
    Check.run Check.default (market_exn (Config.with_trend config))
  in
  assert_that (Check.passed results) (equal_to false);
  assert_that
    (List.filter results ~f:(fun r ->
         String.is_substring r.name ~substring:"autocorrelation"))
    (* Persistence, not reversal: both correlations are positive. *)
    (elements_are
       [
         field (fun (r : Check.result) -> r.z) (gt (module Float_ord) 3.0);
         field (fun (r : Check.result) -> r.z) (gt (module Float_ord) 3.0);
       ])

(* Stocks gain or lose 15 % a year that the index does not have. *)
let test_drifting_stocks_fail _ =
  let check annual =
    let drift (s : Store.stock) =
      let closes =
        Array.mapi s.closes ~f:(fun day c -> c *. growth_factor ~annual day)
      in
      { s with closes }
    in
    Check.hedged_drift Check.default (map_stocks (force honest) ~f:drift)
  in
  let fails z_matcher =
    all_of
      [
        field (fun (r : Check.result) -> r.passed) (equal_to false);
        field (fun (r : Check.result) -> r.z) z_matcher;
      ]
  in
  assert_that
    (List.map [ 0.15; -0.15 ] ~f:check)
    (elements_are
       [
         fails (gt (module Float_ord) 3.0); fails (lt (module Float_ord) (-3.0));
       ])

(* A drift the index shares is invisible to the hedged check, so the plain end
   over start must catch it. *)
let test_market_wide_drift_fails _ =
  let lift closes =
    Array.mapi closes ~f:(fun day c -> c *. growth_factor ~annual:0.8 day)
  in
  let honest = force honest in
  let drifting =
    {
      (map_stocks honest ~f:(fun s -> { s with closes = lift s.closes })) with
      index_closes = lift honest.index_closes;
    }
  in
  assert_that
    (Check.end_over_start Check.default drifting)
    (field (fun (r : Check.result) -> r.passed) (equal_to false))

let test_volume_that_follows_sign_fails _ =
  let tie (s : Store.stock) =
    let volumes =
      Array.mapi s.volumes ~f:(fun day v ->
          if day > 0 && Float.(s.closes.(day) > s.closes.(Int.(day - 1))) then
            v *. 1.1
          else v)
    in
    { s with volumes }
  in
  assert_that
    (Check.volume_sign Check.default (map_stocks (force honest) ~f:tie))
    (all_of
       [
         field (fun (r : Check.result) -> r.passed) (equal_to false);
         field (fun (r : Check.result) -> r.z) (gt (module Float_ord) 3.0);
       ])

(* Stops filled at their trigger gain on separate points and break even on a
   continuous path. *)
let test_stop_fill_gain _ =
  let continuous =
    {
      config with
      calendar = { config.calendar with continuous_extremes = true };
    }
  in
  assert_that
    (List.map
       [ force honest; market_exn continuous ]
       ~f:(Check.stop_fill Check.default))
    (elements_are
       [
         all_of
           [
             field (fun (r : Check.result) -> r.z) (gt (module Float_ord) 10.0);
             field (fun (r : Check.result) -> r.passed) (equal_to true);
           ];
         field
           (fun (r : Check.result) -> r.z)
           (is_between (module Float_ord) ~low:(-3.0) ~high:3.0);
       ])

(* --- Error rate on fair markets ------------------------------------------- *)

let fair_market_results =
  lazy
    (let small =
       {
         config with
         calendar = { config.calendar with years = 2; intraday_steps = 1 };
         stocks = { config.stocks with count = 40 };
       }
     in
     List.map (List.range 0 60) ~f:(fun seed ->
         Check.run Check.default (market_exn ~seed small)))

let root_mean_square xs =
  Float.sqrt
    (List.sum (module Float) xs ~f:Float.square /. Float.of_int (List.length xs))

(* A right standard error gives z a spread of 1. The stocks share factors, so
   treating them as independent would give several times that. *)
let test_fair_markets_are_not_rejected _ =
  let results = force fair_market_results in
  let spreads =
    List.transpose_exn results
    |> List.filter ~f:(fun check -> (List.hd_exn check : Check.result).gated)
    |> List.map ~f:(fun check ->
        List.map check ~f:(fun (r : Check.result) -> r.z) |> root_mean_square)
  in
  assert_that spreads
    (all_of
       [ size_is 5; each (is_between (module Float_ord) ~low:0.7 ~high:1.35) ]);
  assert_that
    (List.count results ~f:(fun r -> not (Check.passed r)))
    (le (module Int_ord) 3)

let test_what_is_gated _ =
  assert_that
    (Check.run Check.default (force honest)
    |> List.map ~f:(fun (r : Check.result) -> (r.name, r.gated)))
    (elements_are
       [
         equal_to ("end/start - 1", true);
         equal_to ("end/start - 1, stocks as independent", false);
         equal_to ("daily drift, index removed", true);
         equal_to ("daily autocorrelation", true);
         equal_to ("weekly autocorrelation", true);
         equal_to ("volume vs sign of return", true);
         equal_to ("gain per stop filled at its trigger", false);
       ])

(* --- What each check looks at --------------------------------------------- *)

let value_and_z (r : Check.result) = (r.value, r.z)

(* Moving the closes inside a week leaves every weekly return as it was. *)
let test_weekly_check_uses_weekly_returns _ =
  let bump (s : Store.stock) =
    let closes =
      Array.mapi s.closes ~f:(fun day c -> if day % 5 = 2 then c *. 1.2 else c)
    in
    { s with closes }
  in
  let weekly market =
    value_and_z (Check.weekly_autocorrelation Check.default market)
  in
  assert_that
    (weekly (map_stocks (force honest) ~f:bump))
    (equal_to (weekly (force honest)))

(* Log returns cycle through +0.2, -0.2 and -0.005. Half the mean square is
   0.0133, so -0.005 is above the fair-game mean and counts as up, though its raw
   sign is down. Only those days have high volume: log volumes 0, 0, 2 around
   their mean, over their sd, times signs +, -, + average sqrt 2 / 3. *)
let test_volume_signs_are_around_the_fair_mean _ =
  let days = 301 in
  let step day = match day % 3 with 1 -> 0.2 | 2 -> -0.2 | _ -> -0.005 in
  let closes = Array.create ~len:days 100.0 in
  for day = 1 to days - 1 do
    closes.(day) <- closes.(day - 1) *. Float.exp (step day)
  done;
  let volumes =
    Array.init days ~f:(fun day ->
        1000.0 *. if day % 3 = 0 then Float.exp 2.0 else 1.0)
  in
  let stock : Store.stock =
    {
      symbol = "A";
      opens = closes;
      highs = closes;
      lows = closes;
      closes;
      volumes;
    }
  in
  assert_that
    (Check.volume_sign Check.default
       { index_closes = closes; stocks = [ stock ] })
    (field
       (fun (r : Check.result) -> r.value)
       (float_equal ~epsilon:1e-9 (Float.sqrt 2.0 /. 3.0)))

(* A stock trading between 1 and 50 cents. *)
let test_prices_below_the_floor_are_skipped _ =
  let honest = force honest in
  let prices =
    Array.mapi honest.index_closes ~f:(fun day _ ->
        if day % 7 < 3 then 0.01 else 0.5)
  in
  let penny : Store.stock =
    {
      symbol = "PENNY";
      opens = prices;
      highs = Array.map prices ~f:(fun p -> 2.0 *. p);
      lows = prices;
      closes = prices;
      volumes = Array.map prices ~f:(fun _ -> 1000.0);
    }
  in
  let results market =
    List.map
      [
        Check.hedged_drift;
        Check.daily_autocorrelation;
        Check.weekly_autocorrelation;
        Check.stop_fill;
      ] ~f:(fun check -> value_and_z (check Check.default market))
  in
  assert_that
    (results { honest with stocks = honest.stocks @ [ penny ] })
    (equal_to (results honest))

let suite =
  "fair_market_check"
  >::: [
         "honest market passes" >:: test_honest_market_passes;
         "trending market fails" >:: test_trending_market_fails;
         "drifting stocks fail" >:: test_drifting_stocks_fail;
         "market-wide drift fails" >:: test_market_wide_drift_fails;
         "volume that follows sign fails"
         >:: test_volume_that_follows_sign_fails;
         "stop fill gain" >:: test_stop_fill_gain;
         "fair markets are not rejected" >:: test_fair_markets_are_not_rejected;
         "what is gated" >:: test_what_is_gated;
         "weekly check uses weekly returns"
         >:: test_weekly_check_uses_weekly_returns;
         "volume signs are around the fair mean"
         >:: test_volume_signs_are_around_the_fair_mean;
         "prices below the floor are skipped"
         >:: test_prices_below_the_floor_are_skipped;
       ]

let () = run_test_tt_main suite
