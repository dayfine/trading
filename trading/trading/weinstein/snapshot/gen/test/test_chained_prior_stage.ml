(** Direct unit tests for {!Weinstein_snapshot_gen.Chained_prior_stage}: which
    week the chained stage is read at, and the no-history case. *)

open Core
open OUnit2
open Matchers
module Chained_prior_stage = Weinstein_snapshot_gen.Chained_prior_stage

let _first_friday = Date.of_string "2022-01-07"

(* [n] weekly bars, each closing 1 % above the last. *)
let _rising_weeks n : Types.Daily_price.t list =
  List.init n ~f:(fun w ->
      let close = 50.0 *. (1.01 ** Float.of_int w) in
      Types.Daily_price.make
        ~date:(Date.add_days _first_friday (7 * w))
        ~open_price:close ~high_price:close ~low_price:close ~close_price:close
        ~volume:1_000_000 ~adjusted_close:close ())

let _of_rising_weeks n =
  Chained_prior_stage.of_weekly_bars ~stage_config:Stage.default_config
    (_rising_weeks n)

(* The 30-week average first exists in week 30 and is first seen rising in week
   31, so week 33 is the third advancing week. Reading the last week (34) would
   give 4. *)
let test_reads_the_second_to_last_week _ =
  assert_that (_of_rising_weeks 34)
    (is_some_and
       (equal_to
          (Weinstein_types.Stage2 { weeks_advancing = 3; late = false }
            : Weinstein_types.stage)))

let test_no_prior_week _ =
  assert_that
    [ _of_rising_weeks 0; _of_rising_weeks 1 ]
    (elements_are [ is_none; is_none ])

let suite =
  "chained_prior_stage"
  >::: [
         "reads the second-to-last week" >:: test_reads_the_second_to_last_week;
         "no prior week for one bar or fewer" >:: test_no_prior_week;
       ]

let () = run_test_tt_main suite
