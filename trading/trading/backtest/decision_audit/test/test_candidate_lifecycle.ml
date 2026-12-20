(** Unit tests for [Decision_audit.Candidate_lifecycle] (issue #3851).

    Hand-built screening Fridays and weekly bars, so every transition (listed ->
    triggered / invalidated / dropped, re-listed) and the short sign adjustment
    of forward returns are known exactly. *)

open OUnit2
open Core
open Matchers
module CL = Decision_audit.Candidate_lifecycle
module LR = Decision_audit.Candidate_lifecycle_report
module TA = Backtest.Trade_audit
module Bar_reader = Weinstein_strategy.Bar_reader

let _anchor = Date.of_string "2020-01-03" (* a Friday *)
let _friday k = Date.add_days _anchor (7 * k)
let _fridays n = List.init n ~f:_friday

let _bar ~week ~high ~low ~close =
  Types.Daily_price.make ~date:(_friday week) ~open_price:close ~high_price:high
    ~low_price:low ~close_price:close ~volume:1000 ~adjusted_close:close ()

let _listing ?(side = Trading_base.Types.Long)
    ?(outcome = TA.Skipped TA.Insufficient_cash) ~symbol week : CL.listing =
  { screen_date = _friday week; symbol; side; outcome }

(* An episode listed on Friday 0 only, dropped on Friday 1 (or still listed when
   [dropped] is false). *)
let _episode ?(side = Trading_base.Types.Long) ?(dropped = true) () : CL.episode
    =
  {
    symbol = "AAA";
    side;
    episode_index = 1;
    first_listed = _friday 0;
    last_listed = _friday 0;
    weeks_listed = 1;
    first_outcome = TA.Skipped TA.Insufficient_cash;
    ever_placed = false;
    dropped_on = (if dropped then Some (_friday 1) else None);
  }

let _levels = { CL.trigger = 105.0; invalidation = 95.0 }

(* --- episodes ------------------------------------------------------------ *)

(* Listed on Fridays 0,1, absent on 2, listed again on 3: two episodes, the
   second marked re-listed, the first dropped on Friday 2. *)
let test_relisted_splits_episodes _ =
  let listings =
    [
      _listing ~symbol:"AAA" 0;
      _listing ~symbol:"AAA" ~outcome:TA.Placed 1;
      _listing ~symbol:"AAA" 3;
    ]
  in
  assert_that
    (CL.episodes ~screen_dates:(_fridays 4) listings)
    (elements_are
       [
         all_of
           [
             field (fun (e : CL.episode) -> e.episode_index) (equal_to 1);
             field (fun (e : CL.episode) -> e.weeks_listed) (equal_to 2);
             field (fun (e : CL.episode) -> e.ever_placed) (equal_to true);
             field
               (fun (e : CL.episode) -> e.dropped_on)
               (is_some_and (equal_to (_friday 2)));
           ];
         all_of
           [
             field (fun (e : CL.episode) -> e.episode_index) (equal_to 2);
             field
               (fun (e : CL.episode) -> e.first_listed)
               (equal_to (_friday 3));
             field (fun (e : CL.episode) -> e.dropped_on) is_none;
           ];
       ])

(* The same symbol on both sides is two candidates, not one. *)
let test_sides_are_separate_candidates _ =
  let listings =
    [
      _listing ~symbol:"AAA" 0;
      _listing ~symbol:"AAA" ~side:Trading_base.Types.Short 0;
    ]
  in
  assert_that
    (CL.episodes ~screen_dates:(_fridays 2) listings)
    (elements_are
       [
         field
           (fun (e : CL.episode) -> e.side)
           (equal_to Trading_base.Types.Long);
         field
           (fun (e : CL.episode) -> e.side)
           (equal_to Trading_base.Types.Short);
       ])

(* --- resolve ------------------------------------------------------------- *)

let test_trigger_past_window_ignored _ =
  (* Window ends one week past the last listing (Friday 1): the week-2 high
     that would trigger is outside it. *)
  let bars =
    [
      _bar ~week:1 ~high:104.0 ~low:99.0 ~close:100.0;
      _bar ~week:2 ~high:106.0 ~low:100.0 ~close:105.0;
    ]
  in
  assert_that
    (CL.resolve (_episode ~dropped:false ()) _levels ~bars)
    (equal_to CL.Still_listed)

let test_trigger_inside_window _ =
  let bars = [ _bar ~week:1 ~high:106.0 ~low:99.0 ~close:101.0 ] in
  assert_that
    (CL.resolve (_episode ()) _levels ~bars)
    (equal_to (CL.Triggered (_friday 1)))

let test_listed_to_invalidated _ =
  let bars = [ _bar ~week:1 ~high:100.0 ~low:90.0 ~close:94.0 ] in
  assert_that
    (CL.resolve (_episode ()) _levels ~bars)
    (equal_to (CL.Invalidated (_friday 1)))

let test_listed_to_dropped _ =
  let bars = [ _bar ~week:1 ~high:101.0 ~low:97.0 ~close:99.0 ] in
  assert_that
    (CL.resolve (_episode ()) _levels ~bars)
    (equal_to (CL.Dropped (_friday 1)))

(* A short triggers on a low at/below its trigger (the listing bar's low). *)
let test_short_trigger_mirrors _ =
  let levels =
    CL.levels_of_listing_bar Trading_base.Types.Short
      (_bar ~week:0 ~high:105.0 ~low:95.0 ~close:100.0)
  in
  let bars = [ _bar ~week:1 ~high:99.0 ~low:94.0 ~close:96.0 ] in
  assert_that
    (CL.resolve (_episode ~side:Trading_base.Types.Short ()) levels ~bars)
    (equal_to (CL.Triggered (_friday 1)))

(* --- build_rows: forward returns ---------------------------------------- *)

(* Listing week closes 100 (high 101), then the close climbs 10 a week. *)
let _rising =
  List.init 6 ~f:(fun k ->
      let c = 100.0 +. (10.0 *. Float.of_int k) in
      _bar ~week:k ~high:(c +. 1.0) ~low:(c -. 1.0) ~close:c)

let _row side =
  let bar_reader = Bar_reader.of_in_memory_bars [ ("AAA", _rising) ] in
  CL.build_rows ~bar_reader ~horizons_weeks:[ 4 ] ~fills:[]
    [ _episode ~side () ]
  |> List.hd_exn

(* Long on a rising tape: triggered in week 1, +40 % over 4 weeks from listing,
   +36.36 % from the trigger week's close (110 -> 150). *)
let test_long_forward_returns _ =
  assert_that
    (_row Trading_base.Types.Long)
    (all_of
       [
         field
           (fun (r : CL.row) -> r.status)
           (equal_to (CL.Triggered (_friday 1)));
         field (fun r -> CL.weeks_to_trigger r) (is_some_and (equal_to 1));
         field
           (fun (r : CL.row) -> r.forward_from_listing)
           (elements_are [ is_some_and (float_equal 0.40) ]);
         field
           (fun (r : CL.row) -> r.forward_from_trigger)
           (elements_are [ is_some_and (float_equal (40.0 /. 110.0)) ]);
       ])

(* Short on the same tape: never triggers (lows rise), the close-through-high
   invalidates it in week 1, and the forward return from listing is mirrored
   to -40 %. *)
let test_short_forward_return_sign_adjusted _ =
  assert_that
    (_row Trading_base.Types.Short)
    (all_of
       [
         field
           (fun (r : CL.row) -> r.status)
           (equal_to (CL.Invalidated (_friday 1)));
         field
           (fun (r : CL.row) -> r.forward_from_listing)
           (elements_are [ is_some_and (float_equal (-0.40)) ]);
         field
           (fun (r : CL.row) -> r.forward_from_trigger)
           (elements_are [ is_none ]);
       ])

(* --- summary ------------------------------------------------------------- *)

let test_summary_groups_by_side_and_reason _ =
  let rows = [ _row Trading_base.Types.Long; _row Trading_base.Types.Short ] in
  assert_that (LR.summarize rows)
    (elements_are
       [
         all_of
           [
             field
               (fun (s : LR.summary_row) -> s.reason)
               (equal_to "Insufficient_cash");
             field (fun (s : LR.summary_row) -> s.counts.triggered) (equal_to 1);
             field
               (fun (s : LR.summary_row) -> s.median_weeks_to_trigger)
               (is_some_and (float_equal 1.0));
           ];
         all_of
           [
             field
               (fun (s : LR.summary_row) -> s.side)
               (equal_to Trading_base.Types.Short);
             field
               (fun (s : LR.summary_row) -> s.counts.invalidated)
               (equal_to 1);
           ];
       ])

let suite =
  "Decision_audit.Candidate_lifecycle"
  >::: [
         "re-listed splits episodes" >:: test_relisted_splits_episodes;
         "sides are separate candidates" >:: test_sides_are_separate_candidates;
         "trigger past window is ignored" >:: test_trigger_past_window_ignored;
         "listed -> triggered" >:: test_trigger_inside_window;
         "listed -> invalidated" >:: test_listed_to_invalidated;
         "listed -> dropped" >:: test_listed_to_dropped;
         "short trigger mirrors" >:: test_short_trigger_mirrors;
         "long forward returns" >:: test_long_forward_returns;
         "short forward return sign adjusted"
         >:: test_short_forward_return_sign_adjusted;
         "summary groups by side and reason"
         >:: test_summary_groups_by_side_and_reason;
       ]

let () = run_test_tt_main suite
