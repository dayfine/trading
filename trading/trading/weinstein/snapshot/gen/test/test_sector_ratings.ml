open Core
open OUnit2
open Matchers
module Bar_reader = Weinstein_strategy.Bar_reader
module Sector_ratings = Weinstein_snapshot_gen.Sector_ratings

let _as_of = Date.of_string "2024-12-27"

(* A weekday series rising one point a day through [_as_of]. *)
let _rising start_price =
  List.init 400 ~f:(fun i -> Date.add_days _as_of (i - 399))
  |> List.filter ~f:(fun d -> not (Date.is_weekend d))
  |> List.mapi ~f:(fun i date ->
      let p = start_price +. Float.of_int i in
      Types.Daily_price.make ~date ~open_price:p ~high_price:(p +. 1.0)
        ~low_price:(p -. 1.0) ~close_price:p ~volume:1_000_000 ~adjusted_close:p
        ())

(* The live sector stage reads the slope band from the strategy config: the same
   rising ETF is Stage 2 on the default band and not on a band wider than its
   slope. *)
let test_slope_band_comes_from_config _ =
  let bar_reader =
    Bar_reader.of_in_memory_bars
      [ ("XLK", _rising 100.0); ("IDX", _rising 4500.0) ]
  in
  let is_stage2 slope_threshold =
    let base =
      Weinstein_strategy.default_config ~universe:[ "ABC" ] ~index_symbol:"IDX"
    in
    let config =
      {
        base with
        sector_etfs = [ ("XLK", "Information Technology") ];
        stage_config = { base.stage_config with slope_threshold };
      }
    in
    let index_bars =
      Bar_reader.weekly_bars_for bar_reader ~symbol:"IDX"
        ~n:config.lookback_bars ~as_of:_as_of
    in
    let map =
      Sector_ratings.sector_map ~config ~bar_reader ~as_of:_as_of
        ~ticker_sectors:[ ("ABC", "Information Technology") ]
        ~index_bars
    in
    match (Hashtbl.find_exn map "ABC").Screener.stage with
    | Weinstein_types.Stage2 _ -> true
    | _ -> false
  in
  assert_that (is_stage2 Stage.default_config.slope_threshold) (equal_to true);
  assert_that (is_stage2 10.0) (equal_to false)

(* XLE is configured but has no bars: it is named, XLK is not (issue #3941). *)
let test_fund_without_bars_is_named _ =
  let bar_reader = Bar_reader.of_in_memory_bars [ ("XLK", _rising 100.0) ] in
  let base =
    Weinstein_strategy.default_config ~universe:[ "ABC" ] ~index_symbol:"IDX"
  in
  let warnings sector_etfs =
    Sector_ratings.missing_fund_warnings ~config:{ base with sector_etfs }
      ~bar_reader ~as_of:_as_of
  in
  let xlk = ("XLK", "Information Technology") in
  assert_that
    (warnings [ xlk; ("XLE", "Energy") ])
    (elements_are
       [
         equal_to
           "XLE: no bars as of 2024-12-27, so the Energy sector is unrated and \
            its stocks are screened as Neutral (issue #3941)";
       ]);
  assert_that (warnings [ xlk ]) is_empty

let suite =
  "sector_ratings"
  >::: [
         "slope_band_comes_from_config" >:: test_slope_band_comes_from_config;
         "a sector fund without bars is named"
         >:: test_fund_without_bars_is_named;
       ]

let () = run_test_tt_main suite
