(** Unit tests for [Profile_card] on a synthetic two-arm profile. *)

open OUnit2
open Core
open Matchers
module T = Strategy_profile.Profile_types
module C = Strategy_profile.Profile_compute
module Card = Strategy_profile.Profile_card

let _d = Date.of_string

let _cell ~arm ~seed ~end_value : T.cell =
  {
    arm;
    seed;
    equity = [ (_d "2024-01-02", 100.0); (_d "2024-03-01", end_value) ];
    trades =
      [
        {
          symbol = "TICKA";
          entry_date = _d "2024-01-02";
          exit_date = _d "2024-02-01";
          days_held = 30;
          entry_price = 10.0;
          quantity = 1.0;
          pnl_dollars = end_value -. 100.0;
          pnl_percent = 50.0;
          entry_stop = Some 9.0;
        };
      ];
    macro = [];
    pain = Strategy_profile.Profile_loader.parse_summary_sexp (Sexp.List []);
  }

let _profile () =
  C.profile C.default_config ~index:[] ~reference:(Some "base")
    [
      _cell ~arm:"base" ~seed:"k0" ~end_value:150.0;
      _cell ~arm:"base" ~seed:"k1" ~end_value:170.0;
      _cell ~arm:"alt" ~seed:"k0" ~end_value:120.0;
    ]

let test_render_sections_and_columns _ =
  assert_that
    (Card.render (_profile ()))
    (all_of
       [
         contains_substring "## A. Trade payoff shape";
         contains_substring "## B. Market convexity";
         contains_substring "## C. Tail dependence";
         contains_substring "## D. Path fragility";
         contains_substring "## E. Pain";
         contains_substring "## F. Deployment by macro state";
         contains_substring "| metric | base | alt |";
         (* base median of end/start 1.5 and 1.7. *)
         contains_substring "| end / start | 1.60 | 1.20 |";
         contains_substring "upper bound";
         contains_substring "TICKA";
       ])

let test_strip_tickers _ =
  assert_that
    (Card.render (Card.strip_tickers (_profile ())))
    (all_of
       [
         not_ (contains_substring "TICKA");
         contains_substring "## C. Tail dependence";
       ])

let suite =
  "profile_card"
  >::: [
         "render sections and columns" >:: test_render_sections_and_columns;
         "strip tickers" >:: test_strip_tickers;
       ]

let () = run_test_tt_main suite
