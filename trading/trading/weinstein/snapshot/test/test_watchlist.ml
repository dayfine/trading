(** Tests for {!Watchlist} (issue #3850): each status transition, the window,
    the cells, the Markdown section and old-record parsing. *)

open Core
open OUnit2
open Matchers
open Status_matchers
open Weinstein_snapshot

let _date = Date.of_string

let _candidate ~symbol ~entry ~stop : Weekly_snapshot.candidate =
  {
    symbol;
    score = 70.0;
    grade = "A";
    entry;
    stop;
    sector = "Financials";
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

let _record ?(longs = []) ?(shorts = []) ?(skips = []) date : Weekly_snapshot.t
    =
  {
    schema_version = Weekly_snapshot.current_schema_version;
    system_version = "abc";
    date = _date date;
    macro = { regime = "Bullish"; score = 0.5 };
    sectors_strong = [];
    sectors_weak = [];
    long_candidates = longs;
    short_candidates = shorts;
    long_eligible_beyond_cap = 0;
    short_eligible_beyond_cap = 0;
    record_would_skip = skips;
    held_positions = [];
    standing_tickets = [];
    watchlist = [];
    warnings = [];
  }

let _bar ~date ~high ~low ~close : Types.Daily_price.t =
  {
    date = _date date;
    open_price = close;
    high_price = high;
    low_price = low;
    close_price = close;
    volume = 1000;
    adjusted_close = close;
    active_through = None;
  }

(* A long listed on 12-11 with trigger 50 and stop 45. *)
let _unm = _candidate ~symbol:"UNM" ~entry:50.0 ~stop:45.0
let _prior = [ _record ~longs:[ _unm ] "2026-12-11" ]

let _market ?(stage = Some 2) bars : Watchlist.market =
  { bars_for = (fun ~symbol:_ -> bars); stage_of = (fun _ -> stage) }

let _build ?(config = Watchlist.default_config) ?stage ~current bars prior =
  Watchlist.build ~config ~market:(_market ?stage bars) ~current prior

let _quiet_bars =
  [
    _bar ~date:"2026-12-11" ~high:60.0 ~low:40.0 ~close:48.0;
    _bar ~date:"2026-12-17" ~high:49.0 ~low:46.0 ~close:48.5;
  ]

let _row_fields ~symbol ~side ~first_listed ~weeks_listed ~status =
  all_of
    [
      field (fun (r : Weekly_snapshot.watch_row) -> r.symbol) (equal_to symbol);
      field (fun (r : Weekly_snapshot.watch_row) -> r.side) (equal_to side);
      field
        (fun (r : Weekly_snapshot.watch_row) -> r.first_listed)
        (equal_to (_date first_listed));
      field
        (fun (r : Weekly_snapshot.watch_row) -> r.weeks_listed)
        (equal_to weeks_listed);
      field (fun (r : Weekly_snapshot.watch_row) -> r.status) (equal_to status);
    ]

(* Neither level hit since the listing (the listing day's own wide bar is not
   read) and still listed this week: waiting, two weeks listed. *)
let test_waiting _ =
  let current = _record ~longs:[ _unm ] "2026-12-18" in
  assert_that
    (_build ~current _quiet_bars _prior)
    (elements_are
       [
         _row_fields ~symbol:"UNM" ~side:"long" ~first_listed:"2026-12-11"
           ~weeks_listed:2 ~status:Weekly_snapshot.Waiting;
       ])

let test_waiting_to_triggered _ =
  let bars =
    _quiet_bars @ [ _bar ~date:"2026-12-18" ~high:51.0 ~low:47.0 ~close:50.5 ]
  in
  assert_that
    (_build ~current:(_record "2026-12-18") bars _prior)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.watch_row) -> r.status)
           (equal_to (Weekly_snapshot.Triggered (_date "2026-12-18")));
       ])

let test_waiting_to_invalidated_on_stop_breach _ =
  let bars =
    _quiet_bars @ [ _bar ~date:"2026-12-18" ~high:47.0 ~low:44.5 ~close:45.5 ]
  in
  assert_that
    (_build ~current:(_record ~longs:[ _unm ] "2026-12-18") bars _prior)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.watch_row) -> r.status)
           (equal_to (Weekly_snapshot.Invalidated (_date "2026-12-18")));
       ])

(* A bar touching both levels is a breach. *)
let test_bar_touching_both_levels_invalidates _ =
  let bars = [ _bar ~date:"2026-12-14" ~high:52.0 ~low:44.0 ~close:46.0 ] in
  assert_that
    (_build ~current:(_record "2026-12-18") bars _prior)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.watch_row) -> r.status)
           (equal_to (Weekly_snapshot.Invalidated (_date "2026-12-14")));
       ])

(* A short triggers on a low through its trigger, below the stop. *)
let test_short_triggered _ =
  let prior =
    [
      _record
        ~shorts:[ _candidate ~symbol:"ZION" ~entry:40.0 ~stop:44.0 ]
        "2026-12-11";
    ]
  in
  let bars = [ _bar ~date:"2026-12-15" ~high:42.0 ~low:39.5 ~close:41.0 ] in
  assert_that
    (_build ~stage:(Some 4) ~current:(_record "2026-12-18") bars prior)
    (elements_are
       [
         _row_fields ~symbol:"ZION" ~side:"short" ~first_listed:"2026-12-11"
           ~weeks_listed:1
           ~status:(Weekly_snapshot.Triggered (_date "2026-12-15"));
       ])

let test_dropped_left_stage _ =
  assert_that
    (_build ~stage:(Some 3) ~current:(_record "2026-12-18") _quiet_bars _prior)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.watch_row) -> r.status)
           (equal_to (Weekly_snapshot.Dropped "left Stage 2 (now Stage 3)"));
       ])

let test_dropped_not_in_screen _ =
  assert_that
    (_build ~current:(_record "2026-12-18") _quiet_bars _prior)
    (elements_are
       [
         field
           (fun (r : Weekly_snapshot.watch_row) -> r.status)
           (equal_to (Weekly_snapshot.Dropped "not in this week's screen"));
       ])

let test_dropped_no_bars _ =
  assert_that
    (_build ~stage:None ~current:(_record "2026-12-18") [] _prior)
    (elements_are
       [
         all_of
           [
             field
               (fun (r : Weekly_snapshot.watch_row) -> r.status)
               (equal_to (Weekly_snapshot.Dropped "no current bars"));
             field (fun (r : Weekly_snapshot.watch_row) -> r.close) is_none;
           ];
       ])

(* A gate-skipped name is watched on its own side; the levels come from the
   latest listing; a record older than the window is not read. *)
let test_skips_window_and_latest_levels _ =
  let skip : Weekly_snapshot.screened_skip =
    {
      symbol = "JPM";
      side = "long";
      entry = 310.0;
      stop = 280.0;
      stop_distance_pct = 0.097;
      reason = "fallback stop";
    }
  in
  let prior =
    [
      _record
        ~longs:[ _candidate ~symbol:"OLD" ~entry:10.0 ~stop:9.0 ]
        "2026-10-16";
      _record ~skips:[ { skip with entry = 300.0 } ] "2026-12-04";
      _record ~skips:[ skip ] "2026-12-11";
    ]
  in
  let bars = [ _bar ~date:"2026-12-18" ~high:305.0 ~low:295.0 ~close:300.0 ] in
  assert_that
    (_build ~current:(_record ~skips:[ skip ] "2026-12-18") bars prior)
    (elements_are
       [
         all_of
           [
             _row_fields ~symbol:"JPM" ~side:"long" ~first_listed:"2026-12-04"
               ~weeks_listed:3 ~status:Weekly_snapshot.Waiting;
             field
               (fun (r : Weekly_snapshot.watch_row) -> r.trigger)
               (float_equal 310.0);
           ];
       ])

let test_window_is_configurable _ =
  assert_that
    (_build ~config:{ weeks = 0 } ~current:(_record "2026-12-18") _quiet_bars
       _prior)
    is_empty

let _row : Weekly_snapshot.watch_row =
  {
    symbol = "UNM";
    side = "long";
    first_listed = _date "2026-12-11";
    weeks_listed = 2;
    trigger = 50.0;
    stop = 45.0;
    close = Some 48.5;
    stage = Some 2;
    status = Waiting;
  }

let test_cells _ =
  assert_that
    (List.map
       [
         _row;
         { _row with close = None; stage = None; status = Dropped "x" };
         { _row with status = Triggered (_date "2026-12-15") };
       ]
       ~f:Watchlist.cells)
    (equal_to
       [
         [
           "UNM";
           "long";
           "2026-12-11";
           "2";
           "$50.00";
           "$48.50";
           "-3.0%";
           "Stage 2";
           "waiting";
         ];
         [
           "UNM";
           "long";
           "2026-12-11";
           "2";
           "$50.00";
           "-";
           "-";
           "-";
           "dropped: x";
         ];
         [
           "UNM";
           "long";
           "2026-12-11";
           "2";
           "$50.00";
           "$48.50";
           "-3.0%";
           "Stage 2";
           "triggered 2026-12-15";
         ];
       ])

let test_markdown_section _ =
  let md =
    Report_renderer.render { (_record "2026-12-18") with watchlist = [ _row ] }
  in
  assert_that
    (String.is_substring md
       ~substring:
         "## Watchlist from earlier weeks\n\
          | Symbol | Side | First listed | Weeks listed | Trigger | Close | \
          Distance | Stage | Status |\n\
          |---|---|---|---|---|---|---|---|---|\n\
          | UNM | long | 2026-12-11 | 2 | $50.00 | $48.50 | -3.0% | Stage 2 | \
          waiting |\n\n\
          ## Warnings")
    (equal_to true)

let test_no_watchlist_no_section _ =
  assert_that
    (String.is_substring
       (Report_renderer.render (_record "2026-12-18"))
       ~substring:"Watchlist")
    (equal_to false)

(* A record written before the field existed parses with an empty watchlist,
   and a non-empty one round-trips. *)
let test_old_record_parses _ =
  assert_that
    (Snapshot_reader.read_from_file "fixtures/picks/2bcf5b335-2026-07-24.sexp")
    (is_ok_and_holds
       (field (fun (t : Weekly_snapshot.t) -> t.watchlist) is_empty))

let test_watchlist_round_trips _ =
  let t = { (_record "2026-12-18") with watchlist = [ _row ] } in
  assert_that
    (Weekly_snapshot.t_of_sexp (Weekly_snapshot.sexp_of_t t))
    (equal_to (t : Weekly_snapshot.t))

let suite =
  "Watchlist"
  >::: [
         "waiting" >:: test_waiting;
         "waiting_to_triggered" >:: test_waiting_to_triggered;
         "waiting_to_invalidated_on_stop_breach"
         >:: test_waiting_to_invalidated_on_stop_breach;
         "bar_touching_both_levels_invalidates"
         >:: test_bar_touching_both_levels_invalidates;
         "short_triggered" >:: test_short_triggered;
         "dropped_left_stage" >:: test_dropped_left_stage;
         "dropped_not_in_screen" >:: test_dropped_not_in_screen;
         "dropped_no_bars" >:: test_dropped_no_bars;
         "skips_window_and_latest_levels"
         >:: test_skips_window_and_latest_levels;
         "window_is_configurable" >:: test_window_is_configurable;
         "cells" >:: test_cells;
         "markdown_section" >:: test_markdown_section;
         "no_watchlist_no_section" >:: test_no_watchlist_no_section;
         "old_record_parses" >:: test_old_record_parses;
         "watchlist_round_trips" >:: test_watchlist_round_trips;
       ]

let () = run_test_tt_main suite
