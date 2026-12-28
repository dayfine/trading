(** Tests for {!Weinstein_snapshot.Public_summary_args}: flags parse in either
    order, and bad argument lists are rejected. *)

open Core
open OUnit2
open Matchers
module Args = Weinstein_snapshot.Public_summary_args

let _both : Args.t =
  {
    pick_path = "p.sexp";
    config_path = Some "c.sexp";
    overrides = Some "o.sexp";
  }

let test_config_path_then_overrides _ =
  assert_that
    (Args.parse [ "p.sexp"; "-config-path"; "c.sexp"; "-overrides"; "o.sexp" ])
    (is_ok_and_holds (equal_to _both))

let test_overrides_then_config_path _ =
  assert_that
    (Args.parse [ "p.sexp"; "-overrides"; "o.sexp"; "-config-path"; "c.sexp" ])
    (is_ok_and_holds (equal_to _both))

let test_overrides_alone_and_no_flags _ =
  assert_that
    (Args.parse [ "p.sexp"; "-overrides"; "o.sexp" ], Args.parse [ "p.sexp" ])
    (pair
       (is_ok_and_holds (equal_to ({ _both with config_path = None } : Args.t)))
       (is_ok_and_holds
          (equal_to
             ({ _both with config_path = None; overrides = None } : Args.t))))

let test_bad_lists_rejected _ =
  let bad args = Result.is_error (Args.parse args) in
  assert_that
    (List.map ~f:bad
       [
         [];
         [ "p.sexp"; "-overrides" ];
         [ "p.sexp"; "-bogus"; "x" ];
         [ "p.sexp"; "-overrides"; "a"; "-overrides"; "b" ];
       ])
    (equal_to [ true; true; true; true ])

let suite =
  "public_summary_args"
  >::: [
         "config-path then overrides" >:: test_config_path_then_overrides;
         "overrides then config-path" >:: test_overrides_then_config_path;
         "overrides alone and no flags" >:: test_overrides_alone_and_no_flags;
         "bad lists rejected" >:: test_bad_lists_rejected;
       ]

let () = run_test_tt_main suite
