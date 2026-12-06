(** Axis pin for B2 ([dev/plans/scoring-axes-2026-12-06.md], E1 arm RC): the
    [screening_config.weights.w_positive_rs_flat] field resolves through the
    real [Overlay_validator.apply_overrides] (the overlay-spec / sweep path),
    and the default config leaves it [None] (today's [w_positive_rs / 2]). *)

open OUnit2
open Core
open Matchers

let _default_config () =
  Weinstein_strategy.default_config ~universe:[ "GOOG" ] ~index_symbol:"GSPCX"

let _after overlays =
  Backtest.Overlay_validator.apply_overrides (_default_config ())
    (List.map overlays ~f:Sexp.of_string)

let _flat (c : Weinstein_strategy.config) =
  c.screening_config.weights.w_positive_rs_flat

let test_default_is_none _ = assert_that (_flat (_default_config ())) is_none

(* The E1-RC spec line, verbatim, plus a second value and an explicit reset, so
   the overlay reaches the field in both directions. *)
let test_resolves_via_overlay_validator _ =
  assert_that
    [
      _flat
        (_after
           [ "((screening_config ((weights ((w_positive_rs_flat (20)))))))" ]);
      _flat
        (_after
           [ "((screening_config ((weights ((w_positive_rs_flat (15)))))))" ]);
      _flat
        (_after
           [
             "((screening_config ((weights ((w_positive_rs_flat (20)))))))";
             "((screening_config ((weights ((w_positive_rs_flat ()))))))";
           ]);
    ]
    (elements_are [ equal_to (Some 20); equal_to (Some 15); is_none ])

let suite =
  "rs_flat_points_overlays"
  >::: [
         "default w_positive_rs_flat is None" >:: test_default_is_none;
         "w_positive_rs_flat resolves via Overlay_validator"
         >:: test_resolves_via_overlay_validator;
       ]

let () = run_test_tt_main suite
