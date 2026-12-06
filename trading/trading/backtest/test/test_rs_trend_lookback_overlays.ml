(** Axis pin for B3 ([dev/plans/scoring-axes-2026-12-06.md], E1 arms RL8 /
    RL13): the top-level [rs_trend_lookback] field resolves through the real
    [Overlay_validator.apply_overrides] (the overlay-spec / sweep path), and the
    default config leaves it [None] (the classifier's lookback of 4). *)

open OUnit2
open Core
open Matchers

let _default_config () =
  Weinstein_strategy.default_config ~universe:[ "GOOG" ] ~index_symbol:"GSPCX"

let _after overlays =
  Backtest.Overlay_validator.apply_overrides (_default_config ())
    (List.map overlays ~f:Sexp.of_string)

let _lookback (c : Weinstein_strategy.config) = c.rs_trend_lookback

let test_default_is_none _ =
  assert_that (_lookback (_default_config ())) is_none

(* The E1 RL8 / RL13 spec lines verbatim, plus an explicit reset. *)
let test_resolves_via_overlay_validator _ =
  assert_that
    [
      _lookback (_after [ "((rs_trend_lookback (8)))" ]);
      _lookback (_after [ "((rs_trend_lookback (13)))" ]);
      _lookback
        (_after [ "((rs_trend_lookback (13)))"; "((rs_trend_lookback ()))" ]);
    ]
    (elements_are [ equal_to (Some 8); equal_to (Some 13); is_none ])

let suite =
  "rs_trend_lookback_overlays"
  >::: [
         "default rs_trend_lookback is None" >:: test_default_is_none;
         "rs_trend_lookback resolves via Overlay_validator"
         >:: test_resolves_via_overlay_validator;
       ]

let () = run_test_tt_main suite
