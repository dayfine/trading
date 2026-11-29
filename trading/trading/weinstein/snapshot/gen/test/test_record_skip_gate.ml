(** Tests for {!Weinstein_snapshot_gen.Record_skip_gate} (issue #3726, PR 2): a
    weekly-pick candidate the record would not place leaves the sized list for
    the unsized "record would skip" section, with its reason. *)

open Core
open OUnit2
open Matchers
open Weinstein_snapshot
module Gate = Weinstein_snapshot_gen.Record_skip_gate
module Check = Weinstein_strategy.Entry_stop_check

(* The width gate's drop threshold the reason text quotes (15 %). *)
let _drop_threshold = 0.15

let _candidate ~symbol ~entry ~stop : Weekly_snapshot.candidate =
  {
    symbol;
    score = 60.0;
    grade = "B";
    entry;
    stop;
    sector = "Test";
    rationale = "";
    rs_vs_spy = None;
    resistance_grade = None;
    sized_shares = 0;
    sized_position_value = 0.0;
    sized_position_pct = 0.0;
    sized_risk_amount = 0.0;
    sizing_note = None;
    stop_is_structural = true;
    data_suspect = false;
    reconciliation = Entry_reconciliation.Not_reconciled;
    score_components = [];
  }

let _verdict decision distance_pct : Gate.walk_verdict option =
  Some { decision; distance_pct }

let _partition ~side rows =
  Gate.partition ~drop_threshold:_drop_threshold ~side rows

(* [(kept symbols, skipped rows)] — the section each ticket lands in. *)
let _sections ~side rows =
  let kept, skipped = _partition ~side rows in
  (List.map kept ~f:(fun (c : Weekly_snapshot.candidate) -> c.symbol), skipped)

let _skipped_only ~symbol ~side ~entry ~stop ~stop_distance_pct ~reason =
  equal_to
    (( [],
       [
         ({ symbol; side; entry; stop; stop_distance_pct; reason }
           : Weekly_snapshot.screened_skip);
       ] )
      : string list * Weekly_snapshot.screened_skip list)

let test_fallback_stop_skipped _ =
  assert_that
    (_sections ~side:`Long
       [
         ( _verdict Check.Lacks_structural_stop 0.08,
           _candidate ~symbol:"FALL" ~entry:100.0 ~stop:92.0 );
       ])
    (_skipped_only ~symbol:"FALL" ~side:"long" ~entry:100.0 ~stop:92.0
       ~stop_distance_pct:0.08 ~reason:"fallback stop")

let test_width_over_max_skipped _ =
  assert_that
    (_sections ~side:`Long
       [
         ( _verdict (Check.Width Drop) 0.22,
           _candidate ~symbol:"WIDE" ~entry:100.0 ~stop:78.0 );
       ])
    (_skipped_only ~symbol:"WIDE" ~side:"long" ~entry:100.0 ~stop:78.0
       ~stop_distance_pct:0.22 ~reason:"stop > 15% from entry")

let test_long_stop_above_entry_skipped _ =
  assert_that
    (_sections ~side:`Long
       [
         ( _verdict (Check.Width Admit) 0.02,
           _candidate ~symbol:"LUP" ~entry:100.0 ~stop:102.0 );
       ])
    (_skipped_only ~symbol:"LUP" ~side:"long" ~entry:100.0 ~stop:102.0
       ~stop_distance_pct:0.02 ~reason:"stop on wrong side of entry")

let test_short_stop_below_entry_skipped _ =
  assert_that
    (_sections ~side:`Short
       [
         ( _verdict (Check.Width Admit) 0.04,
           _candidate ~symbol:"SDN" ~entry:50.0 ~stop:48.0 );
       ])
    (_skipped_only ~symbol:"SDN" ~side:"short" ~entry:50.0 ~stop:48.0
       ~stop_distance_pct:0.04 ~reason:"stop on wrong side of entry")

(* No daily bar means no walk verdict: the record could not place it, so it is
   skipped, at the distance measured from the row itself. *)
let test_no_daily_bar_skipped _ =
  assert_that
    (_sections ~side:`Long
       [ (None, _candidate ~symbol:"NOBAR" ~entry:100.0 ~stop:92.0) ])
    (_skipped_only ~symbol:"NOBAR" ~side:"long" ~entry:100.0 ~stop:92.0
       ~stop_distance_pct:0.08 ~reason:"no daily bar")

(* [Admit] and [Admit_sized_down] stay sized, on both sides, in input order. *)
let test_passing_candidates_kept _ =
  let long_rows =
    [
      ( _verdict (Check.Width Admit) 0.08,
        _candidate ~symbol:"OK1" ~entry:100.0 ~stop:92.0 );
      ( _verdict (Check.Width Admit_sized_down) 0.18,
        _candidate ~symbol:"OK2" ~entry:100.0 ~stop:82.0 );
    ]
  in
  let short_rows =
    [
      ( _verdict (Check.Width Admit) 0.06,
        _candidate ~symbol:"OK4" ~entry:50.0 ~stop:53.0 );
    ]
  in
  assert_that
    (_sections ~side:`Long long_rows, _sections ~side:`Short short_rows)
    (equal_to
       ((([ "OK1"; "OK2" ], []), ([ "OK4" ], []))
         : (string list * Weekly_snapshot.screened_skip list)
           * (string list * Weekly_snapshot.screened_skip list)))

(* Wrong side is checked first: a long with its stop above entry AND a
   fallback stop, one with its stop above entry AND a width drop, and one with
   its stop above entry AND no daily bar all report the wrong side, at the
   distance measured from the row itself. *)
let test_wrong_side_takes_precedence _ =
  let _, skipped =
    _partition ~side:`Long
      [
        ( _verdict Check.Lacks_structural_stop 0.08,
          _candidate ~symbol:"P1" ~entry:100.0 ~stop:105.0 );
        ( _verdict (Check.Width Drop) 0.30,
          _candidate ~symbol:"P2" ~entry:100.0 ~stop:110.0 );
        (None, _candidate ~symbol:"P3" ~entry:100.0 ~stop:103.0);
      ]
  in
  assert_that skipped
    (elements_are
       [
         all_of
           [
             field
               (fun (s : Weekly_snapshot.screened_skip) -> s.reason)
               (equal_to "stop on wrong side of entry");
             field
               (fun (s : Weekly_snapshot.screened_skip) -> s.stop_distance_pct)
               (float_equal 0.05);
           ];
         all_of
           [
             field
               (fun (s : Weekly_snapshot.screened_skip) -> s.reason)
               (equal_to "stop on wrong side of entry");
             field
               (fun (s : Weekly_snapshot.screened_skip) -> s.stop_distance_pct)
               (float_equal 0.10);
           ];
         all_of
           [
             field
               (fun (s : Weekly_snapshot.screened_skip) -> s.reason)
               (equal_to "stop on wrong side of entry");
             field
               (fun (s : Weekly_snapshot.screened_skip) -> s.stop_distance_pct)
               (float_equal 0.03);
           ];
       ])

(* The threshold comes from the profile's config: [max_stop_distance_pct]
   under the default [Drop_over_max], the sanity ceiling under [Size_down]. *)
let test_drop_threshold_from_config _ =
  let base = Weinstein_strategy.default_config ~universe:[] ~index_symbol:"X" in
  let tightened =
    {
      base with
      stops_config = { base.stops_config with max_stop_distance_pct = 0.12 };
    }
  in
  let size_down =
    {
      tightened with
      stop_width_mode = Weinstein_strategy.Stop_width_mode.Size_down;
      stop_width_size_down_max_pct = 0.25;
    }
  in
  assert_that
    (Gate.drop_threshold tightened, Gate.drop_threshold size_down)
    (all_of [ field fst (float_equal 0.12); field snd (float_equal 0.25) ])

let suite =
  "record_skip_gate"
  >::: [
         "fallback stop skipped" >:: test_fallback_stop_skipped;
         "width over max skipped" >:: test_width_over_max_skipped;
         "long stop above entry skipped" >:: test_long_stop_above_entry_skipped;
         "short stop below entry skipped"
         >:: test_short_stop_below_entry_skipped;
         "no daily bar skipped" >:: test_no_daily_bar_skipped;
         "passing candidates kept" >:: test_passing_candidates_kept;
         "wrong side takes precedence" >:: test_wrong_side_takes_precedence;
         "drop threshold from config" >:: test_drop_threshold_from_config;
       ]

let () = run_test_tt_main suite
