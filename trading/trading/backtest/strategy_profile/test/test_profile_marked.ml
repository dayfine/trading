(** Unit tests for the marked-to-market series of [Profile_deployment]. Flat
    1000 equity on five dates; one trade of 10 shares at 10 (cost 100, 10 %)
    open on the first four dates and closed on the fifth. *)

open OUnit2
open Core
open Matchers
module T = Strategy_profile.Profile_types
module D = Strategy_profile.Profile_deployment

let _d = Date.of_string

let _dates =
  List.map ~f:_d
    [ "2024-01-02"; "2024-01-03"; "2024-01-04"; "2024-01-05"; "2024-01-08" ]

let _equity = List.map _dates ~f:(fun d -> (d, 1000.0))

let _trade : T.trade =
  {
    symbol = "AAA";
    entry_date = _d "2024-01-02";
    exit_date = _d "2024-01-08";
    days_held = 6;
    entry_price = 10.0;
    quantity = 10.0;
    pnl_dollars = 0.0;
    pnl_percent = 0.0;
    entry_stop = None;
  }

let _bars prices = Some (List.map prices ~f:(fun (d, p) -> (_d d, p)))

let _pcts ~bars =
  let series, n = D.marked_invested_pct ~equity:_equity ~bars [ _trade ] in
  (List.map series ~f:snd, n)

let _expect_pcts expected n_fallback =
  all_of
    [
      field fst (elements_are (List.map expected ~f:float_equal));
      field snd (equal_to n_fallback);
    ]

let _doubling =
  [
    ("2024-01-02", 10.0);
    ("2024-01-03", 15.0);
    ("2024-01-04", 20.0);
    ("2024-01-05", 20.0);
    ("2024-01-08", 20.0);
  ]

let test_price_doubles _ =
  assert_that
    (_pcts ~bars:(fun _ -> _bars _doubling))
    (_expect_pcts [ 10.0; 15.0; 20.0; 20.0; 0.0 ] 0)

(* Adjusted closes are continuous across a 2:1 split (raw would halve): the
   marked series follows them and never drops. *)
let test_split_has_no_drop _ =
  let adjusted =
    [
      ("2024-01-02", 10.0);
      ("2024-01-03", 11.0);
      ("2024-01-04", 12.0);
      ("2024-01-05", 12.0);
    ]
  in
  assert_that
    (_pcts ~bars:(fun _ -> _bars adjusted))
    (_expect_pcts [ 10.0; 11.0; 12.0; 12.0; 0.0 ] 0)

let test_no_bars_falls_back_to_cost _ =
  assert_that
    (_pcts ~bars:(fun _ -> None))
    (_expect_pcts [ 10.0; 10.0; 10.0; 10.0; 0.0 ] 1)

let test_no_bar_before_entry_falls_back _ =
  assert_that
    (_pcts ~bars:(fun _ -> _bars [ ("2024-01-03", 15.0) ]))
    (_expect_pcts [ 10.0; 10.0; 10.0; 10.0; 0.0 ] 1)

let test_missing_bar_carried_forward _ =
  let bars =
    [ ("2024-01-02", 10.0); ("2024-01-03", 15.0); ("2024-01-05", 20.0) ]
  in
  assert_that
    (_pcts ~bars:(fun _ -> _bars bars))
    (_expect_pcts [ 10.0; 15.0; 15.0; 20.0; 0.0 ] 0)

(* Bullish from 01-02, Bearish from 01-04. Marked: Bullish (10 + 15) / 2,
   Bearish (20 + 20 + 0) / 3; overall 65 / 5. At cost: Bullish 10, Bearish
   20 / 3. *)
let test_by_state_means _ =
  let macro : T.macro_week list =
    [
      { date = _d "2024-01-02"; trend = Bullish };
      { date = _d "2024-01-04"; trend = Bearish };
    ]
  in
  let d =
    D.deployment
      ~bars:(fun _ -> _bars _doubling)
      ~equity:_equity ~macro [ _trade ]
  in
  let marked trend =
    (List.find_exn d.by_state ~f:(fun s -> T.equal_trend s.trend trend))
      .mean_invested_marked_pct
  in
  let cost trend =
    (List.find_exn d.by_state ~f:(fun s -> T.equal_trend s.trend trend))
      .mean_invested_pct
  in
  assert_that d
    (all_of
       [
         field (fun _ -> marked Bullish) (is_some_and (float_equal 12.5));
         field
           (fun _ -> marked Bearish)
           (is_some_and (float_equal (40.0 /. 3.0)));
         field (fun _ -> marked Neutral) is_none;
         field (fun _ -> cost Bullish) (is_some_and (float_equal 10.0));
         field (fun _ -> cost Bearish) (is_some_and (float_equal (20.0 /. 3.0)));
         field
           (fun (x : T.deployment) -> x.mean_invested_marked_pct)
           (is_some_and (float_equal 13.0));
         field (fun (x : T.deployment) -> x.n_cost_fallback_trades) (equal_to 0);
       ])

let test_without_bars_marked_is_none _ =
  assert_that
    (D.deployment ~equity:_equity ~macro:[] [ _trade ])
    (all_of
       [
         field (fun (x : T.deployment) -> x.mean_invested_marked_pct) is_none;
         field (fun (x : T.deployment) -> x.n_cost_fallback_trades) (equal_to 0);
       ])

let test_non_positive_anchor_falls_back _ =
  assert_that
    (_pcts ~bars:(fun _ -> _bars [ ("2024-01-02", 0.0); ("2024-01-03", 15.0) ]))
    (_expect_pcts [ 10.0; 10.0; 10.0; 10.0; 0.0 ] 1)

let suite =
  "profile_marked"
  >::: [
         "price doubles" >:: test_price_doubles;
         "split has no drop" >:: test_split_has_no_drop;
         "no bars falls back to cost" >:: test_no_bars_falls_back_to_cost;
         "no bar before entry falls back"
         >:: test_no_bar_before_entry_falls_back;
         "non-positive anchor falls back"
         >:: test_non_positive_anchor_falls_back;
         "missing bar carried forward" >:: test_missing_bar_carried_forward;
         "by state means" >:: test_by_state_means;
         "without bars marked is none" >:: test_without_bars_marked_is_none;
       ]

let () = run_test_tt_main suite
