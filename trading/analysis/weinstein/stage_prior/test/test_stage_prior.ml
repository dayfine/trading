(** {!Stage_prior.of_callbacks}: last week's stage from the bars alone (#3883).

    The shapes are straight runs of weekly closes. On a plateau after an advance
    the 30-week average goes flat about 28 weeks in, so a 35-week plateau ends
    in flat weeks whose stage depends on the previous one, and the anchor lies
    some weeks back. *)

open Core
open OUnit2
open Matchers
open Weinstein_types

let _config = Stage.default_config
let _first_week = Date.of_string "2010-01-01"

let _bars closes : Types.Daily_price.t list =
  List.mapi closes ~f:(fun i price ->
      {
        Types.Daily_price.date = Date.add_days _first_week (7 * i);
        open_price = price;
        high_price = price;
        low_price = price;
        close_price = price;
        adjusted_close = price;
        volume = 1_000_000;
        active_through = None;
      })

let _run ~weeks ~from ~step =
  List.init weeks ~f:(fun i -> from +. (step *. Float.of_int i))

let _advance = _run ~weeks:60 ~from:100.0 ~step:2.0
let _plateau_high = _run ~weeks:35 ~from:220.0 ~step:0.0
let _decline = _run ~weeks:60 ~from:218.0 ~step:(-2.0)
let _plateau_low = _run ~weeks:35 ~from:98.0 ~step:0.0

let _previous ?(max_weeks = 260) closes =
  Stage_prior.of_callbacks ~config:_config
    ~callbacks:(Stage.callbacks_from_bars ~config:_config ~bars:(_bars closes))
    ~max_weeks

let _last n closes = List.drop closes (List.length closes - n)

let _kind = function
  | Stage1 _ -> "Stage1"
  | Stage2 { late = false; _ } -> "Stage2"
  | Stage2 { late = true; _ } -> "Stage2 late"
  | Stage3 _ -> "Stage3"
  | Stage4 _ -> "Stage4"

let _reads kind = is_some_and (field _kind (equal_to kind))

let test_decisive_week_is_its_own_anchor _ =
  assert_that
    [ _previous _advance; _previous _decline ]
    (elements_are
       [
         is_some_and (equal_to (Stage2 { weeks_advancing = 1; late = false }));
         is_some_and (equal_to (Stage4 { weeks_declining = 1 }));
       ])

(* The current week's average is flat in both, so without a previous stage both
   read Stage 1. *)
let test_flat_average_keeps_what_came_before _ =
  let topping = _advance @ _plateau_high and basing = _decline @ _plateau_low in
  let unseeded closes =
    _kind
      (Stage.classify ~config:_config ~bars:(_bars closes) ~prior_stage:None)
        .stage
  in
  assert_that
    [ unseeded topping; unseeded basing ]
    (elements_are [ equal_to "Stage1"; equal_to "Stage1" ]);
  assert_that
    [ _previous topping; _previous basing ]
    (elements_are [ _reads "Stage3"; _reads "Stage1" ])

(* Full equality, weeks counter included. *)
let test_older_history_does_not_matter _ =
  let closes = _decline @ _plateau_low @ _advance @ _plateau_high in
  let whole = _previous closes in
  assert_that whole (_reads "Stage3");
  assert_that
    (List.map [ 52; 95; 130 ] ~f:(fun n -> _previous (_last n closes)))
    (each (equal_to whole))

(* The stage a caller would hold had it classified every week from the start,
   on every week of a full cycle once the average has its full depth. *)
let test_matches_a_stage_stored_every_week _ =
  let closes =
    Array.of_list (_advance @ _plateau_high @ _decline @ _plateau_low)
  in
  let upto week = Array.to_list (Array.sub closes ~pos:0 ~len:(week + 1)) in
  let mismatches, _ =
    List.fold
      (List.range 0 (Array.length closes))
      ~init:([], None)
      ~f:(fun (bad, stored) week ->
        let derived = Option.map (_previous (upto week)) ~f:_kind in
        let differs =
          week >= 40
          && not
               (Option.equal String.equal derived (Option.map stored ~f:_kind))
        in
        let next =
          Stage.classify ~config:_config
            ~bars:(_bars (upto week))
            ~prior_stage:stored
        in
        ((if differs then week :: bad else bad), Some next.stage))
  in
  assert_that mismatches is_empty

let test_current_week_is_not_read _ =
  let before = _advance @ _plateau_high in
  assert_that
    (List.map [ 1.0; 220.0; 900.0 ] ~f:(fun close ->
         _previous (before @ [ close ])))
    (all_of
       [
         each (_reads "Stage3"); each (equal_to (_previous (before @ [ 1.0 ])));
       ])

let test_none_when_the_bars_do_not_settle_it _ =
  let topping = _advance @ _plateau_high in
  assert_that
    [
      _previous [];
      _previous (_last 20 _advance);
      (* 37 weeks give the average some values, but not the depth an anchor needs. *)
      _previous (_last 37 _advance);
      _previous _plateau_high;
      _previous ~max_weeks:2 topping;
      (* 38 weeks reach past the average's depth but not back to the anchor. *)
      _previous (_last 38 topping);
    ]
    (each is_none)

let suite =
  "stage_prior"
  >::: [
         "a decisive week is its own anchor"
         >:: test_decisive_week_is_its_own_anchor;
         "a flat average keeps what came before"
         >:: test_flat_average_keeps_what_came_before;
         "older history does not matter" >:: test_older_history_does_not_matter;
         "matches a stage stored every week"
         >:: test_matches_a_stage_stored_every_week;
         "the current week is not read" >:: test_current_week_is_not_read;
         "None when the bars do not settle it"
         >:: test_none_when_the_bars_do_not_settle_it;
       ]

let () = run_test_tt_main suite
