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

let market_exn config =
  let all = ref [] in
  match Market.generate config ~seed:11 ~f:(fun s -> all := s :: !all) with
  | Ok () -> Store.of_series (List.rev !all)
  | Error status -> failwith (Status.show status)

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

(* Stocks gain 15 % a year that the index does not have. *)
let test_drifting_stocks_fail _ =
  let drift (s : Store.stock) =
    let closes =
      Array.mapi s.closes ~f:(fun day c -> c *. growth_factor ~annual:0.15 day)
    in
    { s with closes }
  in
  assert_that
    (Check.hedged_drift Check.default (map_stocks (force honest) ~f:drift))
    (all_of
       [
         field (fun (r : Check.result) -> r.passed) (equal_to false);
         field (fun (r : Check.result) -> r.z) (gt (module Float_ord) 3.0);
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
       ]

let () = run_test_tt_main suite
