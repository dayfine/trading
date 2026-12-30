(* Which rows make a placeholder run, and which traded days belong to a change,
   when one file freezes more than once. *)

open Core
open OUnit2
open Matchers
module Sc = Symbol_change_detector

let config = Sc.Config.default

(* ---- builders: synthetic prices, one row per calendar day --------------- *)

let day i = Date.add_days (Date.of_string "2020-01-01") i

(* The adjusted close never changes: only raw closes may end a run. *)
let bar i close volume =
  Types.Daily_price.make ~date:(day i) ~open_price:close ~high_price:close
    ~low_price:close ~close_price:close ~volume ~adjusted_close:7.0 ()

(* A 2 % move every day. *)
let price i = if i % 2 = 0 then 100.0 else 102.0

let traded ?(scale = 1.0) ~from n =
  List.init n ~f:(fun i -> bar (from + i) (scale *. price (from + i)) 1_000)

let frozen ~from n close = List.init n ~f:(fun i -> bar (from + i) close 0)

let series symbol parts : Sc.series =
  { symbol; bars = Array.of_list (List.concat parts) }

let old parts = series "OLD" parts

let change ?(from = 0) ~first rows : Sc.change =
  {
    symbol = "OLD";
    history_from = day from;
    change_date = day first;
    last_placeholder_date = day (first + rows - 1);
    placeholder_rows = rows;
  }

let has_changes expected = elements_are (List.map expected ~f:equal_to)

(* Every change of [old] judged against a successor that trades on every day. *)
let judged old =
  let candidate = series "NEW" [ traded ~from:0 100 ] in
  Sc.find_changes config old
  |> List.map ~f:(fun change -> Sc.judge config ~old ~change ~candidate)

let finding classification moving_days cover =
  all_of
    [
      field (fun (f : Sc.finding) -> f.classification) (equal_to classification);
      field
        (fun (f : Sc.finding) -> f.before.moving_days)
        (equal_to moving_days);
      field (fun (f : Sc.finding) -> f.cover) (float_equal cover);
    ]

(* ---- the close of a run -------------------------------------------------- *)

(* The last trade is at 102 and the file then repeats 40. *)
let frozen_at_a_new_price = old [ traded ~from:0 20; frozen ~from:20 12 40.0 ]

let test_a_freeze_at_a_new_price_is_a_change _ =
  assert_that
    (Sc.find_changes config frozen_at_a_new_price)
    (has_changes [ change ~first:20 12 ]);
  assert_that
    (judged frozen_at_a_new_price)
    (elements_are [ finding Sc.Substitute 19 1.0 ])

let test_a_close_change_splits_a_run _ =
  let split n =
    old
      [
        traded ~from:0 20;
        frozen ~from:20 n 102.0;
        frozen ~from:(20 + n) 10 40.0;
      ]
  in
  assert_that
    (List.map [ 10; 9 ] ~f:(fun n -> Sc.find_changes config (split n)))
    (elements_are
       [
         has_changes [ change ~first:20 10; change ~first:30 10 ];
         has_changes [ change ~first:29 10 ];
       ])

(* ---- the history of a change -------------------------------------------- *)

let test_history_starts_at_the_first_traded_row _ =
  assert_that
    (Sc.find_changes config
       (old
          [
            frozen ~from:0 12 50.0; traded ~from:12 20; frozen ~from:32 12 102.0;
          ]))
    (has_changes [ change ~from:12 ~first:32 12 ])

(* One day at another company's price between two runs: the days before the
   first run do not vouch for the second. *)
let test_one_traded_day_between_runs_is_too_little _ =
  let file =
    old
      [
        traded ~from:0 20;
        frozen ~from:20 12 102.0;
        traded ~scale:3.0 ~from:32 1;
        frozen ~from:33 12 300.0;
      ]
  in
  assert_that
    (Sc.find_changes config file)
    (has_changes [ change ~first:20 12; change ~from:32 ~first:33 12 ]);
  assert_that (judged file)
    (elements_are
       [ finding Sc.Substitute 19 1.0; finding Sc.Short_history 0 0.0 ])

(* No trade between the second and the third run: both have days 32 to 51. *)
let test_adjoining_runs_share_a_history _ =
  let file =
    old
      [
        traded ~scale:3.0 ~from:0 20;
        frozen ~from:20 12 306.0;
        traded ~from:32 20;
        frozen ~from:52 10 102.0;
        frozen ~from:62 10 40.0;
      ]
  in
  assert_that
    (Sc.find_changes config file)
    (has_changes
       [
         change ~first:20 12;
         change ~from:32 ~first:52 10;
         change ~from:32 ~first:62 10;
       ]);
  assert_that
    (List.drop (judged file) 1)
    (elements_are
       [ finding Sc.Substitute 19 1.0; finding Sc.Substitute 19 1.0 ])

(* Three histories. Between the first two there are quiet rows at another close
   and then two days without a row; before the third there are three such days. *)
let test_every_freeze_restarts_the_history _ =
  let file =
    old
      [
        traded ~from:0 20;
        frozen ~from:20 12 102.0;
        frozen ~from:32 3 40.0;
        traded ~from:37 20;
        frozen ~from:57 10 100.0;
        traded ~from:70 20;
        frozen ~from:90 10 102.0;
      ]
  in
  assert_that
    (Sc.find_changes config file)
    (has_changes
       [
         change ~first:20 12;
         change ~from:37 ~first:57 10;
         change ~from:70 ~first:90 10;
       ])

(* The nine quiet rows are not traded days: they count neither as cover nor in a
   return. Days 19 and 29 have the same close, so 38 of the 39 returns move. *)
let test_a_short_pause_does_not_restart_the_history _ =
  let file =
    old
      [
        traded ~from:0 20;
        frozen ~from:20 9 102.0;
        traded ~from:29 20;
        frozen ~from:49 12 100.0;
      ]
  in
  assert_that
    (Sc.find_changes config file)
    (has_changes [ change ~first:49 12 ]);
  assert_that (judged file) (elements_are [ finding Sc.Substitute 38 1.0 ])

let suite =
  "symbol_change_history"
  >::: [
         "a freeze at a new price is a change"
         >:: test_a_freeze_at_a_new_price_is_a_change;
         "a close change splits a run" >:: test_a_close_change_splits_a_run;
         "history starts at the first traded row"
         >:: test_history_starts_at_the_first_traded_row;
         "one traded day between runs is too little"
         >:: test_one_traded_day_between_runs_is_too_little;
         "adjoining runs share a history"
         >:: test_adjoining_runs_share_a_history;
         "every freeze restarts the history"
         >:: test_every_freeze_restarts_the_history;
         "a short pause does not restart the history"
         >:: test_a_short_pause_does_not_restart_the_history;
       ]

let () = run_test_tt_main suite
