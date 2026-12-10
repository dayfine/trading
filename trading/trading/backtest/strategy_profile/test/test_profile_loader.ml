(** Unit tests for [Profile_loader]'s parsers on synthetic text. *)

open OUnit2
open Core
open Matchers
module T = Strategy_profile.Profile_types
module L = Strategy_profile.Profile_loader

let _d = Date.of_string

let test_parse_trades_by_header _ =
  let lines =
    [
      "symbol,side,entry_date,exit_date,days_held,entry_price,exit_price,quantity,pnl_dollars,pnl_percent,entry_stop,extra";
      "AAA,LONG,2024-01-02,2024-02-01,30,10.00,12.00,100,200.00,20.00,9.50,x";
      "BBB,LONG,2024-01-03,2024-01-09,6,20.00,19.00,50,-50.00,-5.00,,y";
    ]
  in
  assert_that (L.parse_trades_csv lines)
    (elements_are
       [
         all_of
           [
             field (fun (t : T.trade) -> t.symbol) (equal_to "AAA");
             field
               (fun (t : T.trade) -> t.exit_date)
               (equal_to (_d "2024-02-01"));
             field (fun (t : T.trade) -> t.quantity) (float_equal 100.0);
             field
               (fun (t : T.trade) -> t.entry_stop)
               (is_some_and (float_equal 9.5));
           ];
         all_of
           [
             field (fun (t : T.trade) -> t.pnl_dollars) (float_equal (-50.0));
             field (fun (t : T.trade) -> t.entry_stop) is_none;
           ];
       ])

let test_parse_trades_missing_column _ =
  assert_raises (Failure "trades.csv: missing column quantity") (fun () ->
      L.parse_trades_csv
        [
          "symbol,entry_date,exit_date,days_held,entry_price,pnl_dollars,pnl_percent";
        ])

let test_parse_equity _ =
  assert_that
    (L.parse_equity_csv [ "date,portfolio_value"; "2024-01-02,100.5"; "" ])
    (elements_are [ pair (equal_to (_d "2024-01-02")) (float_equal 100.5) ])

let test_parse_macro _ =
  let sexp =
    Sexp.of_string
      "(((date 2024-01-12) (trend Bearish) (breadth_state Bearish_breadth))\n\
      \ ((date 2024-01-05) (trend Bullish) (breadth_state Bullish_breadth)))"
  in
  assert_that (L.parse_macro_sexp sexp)
    (elements_are
       [
         equal_to ({ date = _d "2024-01-05"; trend = Bullish } : T.macro_week);
         equal_to ({ date = _d "2024-01-12"; trend = Bearish } : T.macro_week);
       ])

let test_parse_summary _ =
  let sexp =
    Sexp.of_string
      "((n_steps 10) (metrics ((metric_types.metric_type.t.maxdrawdown 43.01)\n\
      \ (metric_types.metric_type.t.ulcerindex 14.69)\n\
      \ (metric_types.metric_type.t.maxdrawdowndurationdays 1234))))"
  in
  assert_that
    (L.parse_summary_sexp sexp)
    (all_of
       [
         field
           (fun (p : T.pain) -> p.max_drawdown_pct)
           (is_some_and (float_equal 43.01));
         field
           (fun (p : T.pain) -> p.ulcer_index)
           (is_some_and (float_equal 14.69));
         field (fun (p : T.pain) -> p.time_in_drawdown_pct) is_none;
         field
           (fun (p : T.pain) -> p.max_drawdown_duration_days)
           (is_some_and (float_equal 1234.0));
       ])

(* An unreadable symbol (no data file) yields [None] instead of raising. *)
let test_bars_lookup_unreadable_is_none _ =
  let data_dir = Filename_unix.temp_dir "profile_loader_bars" "" in
  let lookup = L.bars_lookup ~data_dir in
  assert_that (lookup "NOSUCH") is_none;
  (* rmdir fails on a non-empty dir: the lookup must not create one. *)
  Core_unix.rmdir data_dir

let suite =
  "profile_loader"
  >::: [
         "parse trades by header" >:: test_parse_trades_by_header;
         "parse trades missing column" >:: test_parse_trades_missing_column;
         "parse equity" >:: test_parse_equity;
         "parse macro" >:: test_parse_macro;
         "parse summary" >:: test_parse_summary;
         "bars lookup unreadable is none"
         >:: test_bars_lookup_unreadable_is_none;
       ]

let () = run_test_tt_main suite
