(* The exact limits, the order of the classes and the row rules of
   Symbol_change_detector. The plan's cases are in
   test_symbol_change_detector.ml. *)

open Core
open OUnit2
open Matchers
module Sc = Symbol_change_detector

(* ---- builders: one row per calendar day, closes given as (old, new) ------ *)

let bar i close volume =
  Types.Daily_price.make
    ~date:(Date.add_days (Date.of_string "2020-01-01") i)
    ~open_price:close ~high_price:close ~low_price:close ~close_price:close
    ~volume ~adjusted_close:close ()

let bars ?(from = 0) ?(volume = 1_000) closes =
  List.mapi closes ~f:(fun i close -> bar (from + i) close volume)

let series symbol bars : Sc.series = { symbol; bars = Array.of_list bars }
let run_rows = 10

(* [before] trades from day 0, the old ticker is then frozen for ten rows, of
   which the new one trades the first [run_traded], and [later] follows. [edit]
   replaces or removes rows of the new ticker by day number. *)
let judge ?(config = Sc.Config.default) ?(run_traded = run_rows) ?(later = [])
    ?(edit = fun _ row -> Some row) before =
  let n = List.length before in
  let last_old, last_new = List.last_exn before in
  let old_later, new_later = List.unzip later in
  let old_before, new_before = List.unzip before in
  let run close = List.init run_rows ~f:(fun _ -> close) in
  let old =
    bars old_before
    @ bars ~from:n ~volume:0 (run last_old)
    @ bars ~from:(n + run_rows) old_later
  in
  let new_run =
    List.init run_rows ~f:(fun i ->
        bar (n + i) last_new (if i < run_traded then 1_000 else 0))
  in
  let candidate =
    bars new_before @ new_run @ bars ~from:(n + run_rows) new_later
    |> List.filter_mapi ~f:edit
  in
  let old = series "OLD" old in
  let change = List.hd_exn (Sc.find_changes config old) in
  Sc.judge config ~old ~change ~candidate:(series "NEW" candidate)

let alternate n even odd =
  List.init n ~f:(fun i -> if i % 2 = 0 then even else odd)

(* [n] days between 100 and 102 dollars, a 2 % move each day. On the first
   [misses] peaks the new ticker closes at [peak] instead, which spoils two
   returns each time. *)
let moving ?(misses = 0) ?(peak = 102.9) n =
  List.init n ~f:(fun i ->
      if i % 2 = 0 then (100.0, 100.0)
      else (102.0, if i / 2 < misses then peak else 102.0))

let has_class expected =
  field (fun (f : Sc.finding) -> f.classification) (equal_to expected)

let classes expected = elements_are (List.map expected ~f:has_class)

let agreement moving_days match_fraction =
  equal_to ({ moving_days; match_fraction } : Sc.agreement)

let before m = field (fun (f : Sc.finding) -> f.before) m
let cover x = field (fun (f : Sc.finding) -> f.cover) (float_equal x)

(* ---- limits are inclusive ----------------------------------------------- *)

(* Each pair is one judgement exactly at the limit and one just past it. *)
let test_share_limits _ =
  assert_that
    [
      (* 5 and 4 of the 10 placeholder dates *)
      judge ~run_traded:5 (moving 21);
      judge ~run_traded:4 (moving 21);
      (* 10 and 8 of 20 returns before the change *)
      judge (moving 21 ~misses:5);
      judge (moving 21 ~misses:6);
      (* 10 and 8 of 20 returns after the run *)
      judge (moving 21) ~later:(moving 21 ~misses:5);
      judge (moving 21) ~later:(moving 21 ~misses:6);
      (* 49 and 48 of 50 days *)
      judge (moving 50 ~misses:1 ~peak:105.0);
      judge (moving 50 ~misses:2 ~peak:105.0);
    ]
    (classes
       [
         Sc.Substitute;
         Successor_not_trading;
         Substitute;
         No_match;
         Same_company_two_lines;
         Substitute;
         Substitute;
         Partial_cover;
       ])

(* 3.00 to 2.97 is exactly 1 % but computes as just under it. The way back up is
   1.01 %. *)
let test_moving_day_limit _ =
  let same a b = alternate 21 (a, a) (b, b) in
  assert_that
    [ judge (same 3.0 2.97); judge (same 3.0 2.98) ]
    (elements_are [ before (agreement 20 1.0); before (agreement 0 0.0) ])

(* 8.00 to 7.60 against 8.00 to 7.62 differs by exactly 0.0025 but computes as
   just over it. The ten returns back up differ by more. *)
let test_return_limit _ =
  let new_low low = judge (alternate 21 (8.0, 8.0) (7.6, low)) in
  assert_that
    [ new_low 7.62; new_low 7.63 ]
    (elements_are [ before (agreement 20 0.5); before (agreement 20 0.0) ])

(* 101.00 and 102.01 are exactly 1 % apart but compute as just over it, and so
   do 103.00 and 104.03. *)
let test_close_limit _ =
  assert_that
    [
      judge (alternate 21 (101.0, 102.01) (103.0, 104.03));
      judge (alternate 21 (101.0, 102.02) (103.0, 104.04));
    ]
    (elements_are [ cover 1.0; cover 0.0 ])

(* Several defaults are equal, so each limit is moved on its own: the class must
   follow that limit and no other. Every input here is judged the other way, or
   as a substitute, under the defaults. *)
let test_each_limit_is_read_from_the_config _ =
  let default = Sc.Config.default in
  assert_that
    [
      judge (moving 21)
        ~config:{ default with min_successor_traded = 0.6 }
        ~run_traded:5;
      judge (moving 21) ~config:{ default with min_moving_days = 21 };
      judge (moving 21) ~config:{ default with moving_day_threshold = 0.03 };
      judge (moving 21 ~misses:5) ~config:{ default with min_match = 0.6 };
      judge (moving 21 ~misses:6)
        ~config:{ default with return_tolerance = 0.01 };
      judge (moving 21)
        ~config:{ default with min_later_match = 0.6 }
        ~later:(moving 21 ~misses:5);
      judge
        (moving 50 ~misses:2 ~peak:105.0)
        ~config:{ default with min_cover = 0.9 };
      judge
        (moving 50 ~misses:2 ~peak:105.0)
        ~config:{ default with close_tolerance = 0.05 };
    ]
    (classes
       [
         Sc.Successor_not_trading;
         Short_history;
         Short_history;
         No_match;
         Substitute;
         Substitute;
         Substitute;
         Substitute;
       ])

let test_run_length_is_read_from_the_config _ =
  let rows = bars [ 10.0; 11.0 ] @ bars ~from:2 ~volume:0 [ 11.0; 11.0 ] in
  let changes min_placeholder_rows =
    Sc.find_changes
      { Sc.Config.default with min_placeholder_rows }
      (series "OLD" rows)
  in
  assert_that
    (List.map [ 2; 3 ] ~f:(fun n -> List.length (changes n)))
    (elements_are [ equal_to 1; equal_to 0 ])

(* ---- the first class that applies wins ---------------------------------- *)

(* Each input meets the conditions of two neighbouring classes. *)
let test_class_order _ =
  let wrong_partner n = moving n ~misses:n in
  let twice_the_price n =
    List.map (moving n) ~f:(fun (old, same) -> (old, 2.0 *. same))
  in
  assert_that
    [
      judge ~run_traded:0 (moving 5);
      judge (wrong_partner 5);
      judge (wrong_partner 21) ~later:(moving 21);
      judge (twice_the_price 21) ~later:(twice_the_price 21);
    ]
    (classes
       [
         Sc.Successor_not_trading;
         Short_history;
         No_match;
         Same_company_two_lines;
       ])

(* ---- which days count --------------------------------------------------- *)

let test_a_move_of_either_ticker_counts _ =
  let only_old = alternate 21 (100.0, 100.0) (102.0, 100.0) in
  let only_new = alternate 21 (100.0, 100.0) (100.0, 102.0) in
  assert_that
    [ judge only_old; judge only_new ]
    (each (before (agreement 20 0.0)))

(* Days 10 and 11 are missing: 19 shared days give 18 returns, one of them from
   day 9 to day 12. *)
let test_a_return_spans_a_missing_day _ =
  let edit i row = if i = 10 || i = 11 then None else Some row in
  assert_that (judge ~edit (moving 21)) (before (agreement 18 1.0))

(* Two parts of six rows around a quiet row at another close: neither part is
   long enough, and they are not one run. *)
let test_another_close_ends_a_run _ =
  let quiet from n close =
    bars ~from ~volume:0 (List.init n ~f:(fun _ -> close))
  in
  let rows =
    bars [ 10.0; 11.0 ] @ quiet 2 6 11.0 @ quiet 8 1 11.5 @ quiet 9 6 11.0
  in
  assert_that (Sc.find_changes Sc.Config.default (series "OLD" rows)) is_empty

(* The new ticker's file has zero closes, with volume, on days 10 and 11, on the
   last five placeholder dates (26-30) and at its end (31). The close tolerance
   of 1 would accept a zero close as cover if it counted as a price. *)
let test_zero_closes_of_the_successor_are_ignored _ =
  let config = { Sc.Config.default with close_tolerance = 1.0 } in
  let edit i row =
    let zero = i = 10 || i = 11 || i >= 26 in
    Some (if zero then bar i 0.0 1_000 else row)
  in
  assert_that
    (judge ~config ~edit (moving 21) ~later:(moving 1))
    (all_of
       [
         before (agreement 18 1.0);
         cover (19. /. 21.);
         field (fun (f : Sc.finding) -> f.successor_traded) (float_equal 0.5);
         field
           (fun (f : Sc.finding) -> f.successor_last_traded)
           (is_some_and (equal_to (bar 25 1.0 1).date));
       ])

(* The successor's last five placeholder rows, days 26 to 30, have no volume. *)
let test_last_traded_day_needs_volume _ =
  assert_that (judge ~run_traded:5 (moving 21)).successor_last_traded
    (is_some_and (equal_to (bar 25 1.0 1).date))

let test_repeated_successor_date_raises _ =
  let repeated close =
    let edit i row = Some (if i = 1 then bar 0 close 1_000 else row) in
    Or_error.try_with (fun () -> judge ~edit (moving 21))
  in
  assert_that (repeated 102.0) is_error;
  (* A zero close is not a price. *)
  assert_that (Or_error.is_ok (repeated 0.0)) (equal_to true)

let suite =
  "symbol_change_rules"
  >::: [
         "share limits" >:: test_share_limits;
         "moving day limit" >:: test_moving_day_limit;
         "return limit" >:: test_return_limit;
         "close limit" >:: test_close_limit;
         "each limit is read from the config"
         >:: test_each_limit_is_read_from_the_config;
         "run length is read from the config"
         >:: test_run_length_is_read_from_the_config;
         "class order" >:: test_class_order;
         "a move of either ticker counts"
         >:: test_a_move_of_either_ticker_counts;
         "a return spans a missing day" >:: test_a_return_spans_a_missing_day;
         "another close ends a run" >:: test_another_close_ends_a_run;
         "zero closes of the successor are ignored"
         >:: test_zero_closes_of_the_successor_are_ignored;
         "last traded day needs volume" >:: test_last_traded_day_needs_volume;
         "repeated successor date raises"
         >:: test_repeated_successor_date_raises;
       ]

let () = run_test_tt_main suite
