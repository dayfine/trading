(** Tests for {!Weinstein_snapshot_gen.Standing_ticket_replay} (issue #3825):
    the earlier-Friday replay visits the review dates oldest first, skips a week
    whose last session the primary index lacks, reviews an exchange-holiday week
    on its last session, holds every ticket symbol out of the later screens (the
    as-of list included), and lists the ticket still resting on the as-of date.

    [week_at] is a stub: it records each date and [extra_held] it is asked for,
    and lists [XYZ] (E = 110, flat bars at 100, so it never fills) only on
    2024-01-05 and only when [XYZ] is not held out. *)

open Core
open OUnit2
open Matchers
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader
module Replay = Weinstein_snapshot_gen.Standing_ticket_replay

let _symbol = "XYZ"
let _index = "IDX"
let _placed = Date.of_string "2024-01-05"
let _missing = Date.of_string "2024-01-12"
let _as_of = Date.of_string "2024-01-26"

let _bar date : Types.Daily_price.t =
  {
    date;
    open_price = 100.0;
    high_price = 101.0;
    low_price = 99.0;
    close_price = 100.0;
    volume = 1_000_000;
    adjusted_close = 100.0;
    active_through = None;
  }

let _weekdays =
  List.init
    (Date.diff _as_of (Date.of_string "2024-01-02") + 1)
    ~f:(Date.add_days (Date.of_string "2024-01-02"))
  |> List.filter ~f:Date.is_weekday

(* The index has no bar on [_missing], an ordinary Friday: a data gap, so that
   week has no review day. *)
let _reader =
  Bar_reader.of_in_memory_bars
    [
      (_symbol, List.map _weekdays ~f:_bar);
      ( _index,
        List.filter _weekdays ~f:(fun d -> not (Date.equal d _missing))
        |> List.map ~f:_bar );
    ]

(* Rests three weeks back: the earlier Fridays are 01-05, 01-12, 01-19. *)
let _config =
  let base =
    Weinstein_snapshot_gen.Generator_config.base
      ~ticker_sectors:[ (_symbol, "Information Technology") ]
      ~index_symbol:_index
  in
  {
    base with
    enable_sim_entry_stoplimit = true;
    entry_extension_max_pct = 2.0;
    sim_entry_trigger_at_suggested = true;
    sim_entry_stoplimit_fresh_bar_only = true;
    entry_order_max_rest_weeks = 3;
    enable_entry_ticket_rescreen = false;
    cancel_resting_entry_on_split = false;
  }

let _stage : Stage.result =
  {
    stage = Weinstein_types.Stage2 { weeks_advancing = 3; late = false };
    ma_value = 90.0;
    ma_direction = Weinstein_types.Rising;
    ma_slope_pct = 0.01;
    transition = None;
    above_ma_count = 3;
  }

let _macro : Macro.result =
  {
    index_stage = _stage;
    indicators = [];
    trend = Weinstein_types.Bullish;
    breadth_state = Weinstein_types.Bullish_breadth;
    confidence = 0.8;
    regime_changed = false;
    rationale = [ "fixture" ];
  }

let _candidate : Weekly_snapshot.candidate =
  {
    symbol = _symbol;
    score = 80.0;
    grade = "A";
    entry = 110.0;
    stop = 95.0;
    sector = "Information Technology";
    rationale = "test";
    rs_vs_spy = None;
    resistance_grade = None;
    sized_shares = 50;
    sized_position_value = 0.0;
    sized_position_pct = 0.0;
    sized_risk_amount = 0.0;
    sizing_note = None;
    stop_is_structural = true;
    data_suspect = false;
    reconciliation = Entry_reconciliation.Not_reconciled;
    score_components = [];
  }

let _snapshot ?(short_candidates = []) ~date ~long_candidates () :
    Weekly_snapshot.t =
  {
    schema_version = Weekly_snapshot.current_schema_version;
    system_version = "test";
    date;
    macro = { regime = "Bullish"; score = 0.8 };
    sectors_strong = [];
    sectors_weak = [];
    long_candidates;
    short_candidates;
    long_eligible_beyond_cap = 0;
    short_eligible_beyond_cap = 0;
    record_would_skip = [];
    held_positions = [];
    standing_tickets = [];
    watchlist = [];
    warnings = [];
  }

(* A [week_at] stub that appends every (date, extra_held) it is asked for to
   [calls]. *)
let _stub ?(short = false) ?(placed = _placed) calls date : Replay.week =
  let snapshot ~extra_held =
    calls := !calls @ [ (date, extra_held) ];
    let lists_xyz =
      Date.equal date placed
      && not (List.mem extra_held _symbol ~equal:String.equal)
    in
    let listed = if lists_xyz then [ _candidate ] else [] in
    if short then
      _snapshot ~short_candidates:listed ~date ~long_candidates:[] ()
    else _snapshot ~date ~long_candidates:listed ()
  in
  {
    macro = _macro;
    sector_map = Hashtbl.create (module String);
    stocks = [];
    snapshot;
  }

let _generate ?short ?placed ?(bar_reader = _reader) ?(as_of = _as_of) config =
  let calls = ref [] in
  let snapshot =
    Replay.generate ~config ~bar_reader ~as_of
      ~week_at:(_stub ?short ?placed calls)
  in
  (snapshot, !calls)

let _call date held = (Date.of_string date, held)

(* Oldest first, the Friday with no index bar skipped, [XYZ] held out of every
   screen after its placement (the as-of one too), and listed as standing. *)
let test_replay_order_held_and_listed _ =
  let snapshot, calls = _generate _config in
  assert_that calls
    (equal_to
       [
         _call "2024-01-05" [];
         _call "2024-01-19" [ _symbol ];
         _call "2024-01-26" [ _symbol ];
       ]);
  assert_that snapshot
    (all_of
       [
         field (fun (s : Weekly_snapshot.t) -> s.long_candidates) is_empty;
         field
           (fun (s : Weekly_snapshot.t) -> s.standing_tickets)
           (equal_to
              ([
                 {
                   symbol = _symbol;
                   placed = _placed;
                   weeks_standing = 3;
                   entry = 110.0;
                   stop = 95.0;
                   shares = 50;
                   ticket_side = "long";
                 };
               ]
                : Weekly_snapshot.standing_ticket list));
       ])

(* Entries that do not rest: only the as-of screen, nothing held, no rows. *)
let test_not_armed_replays_nothing _ =
  let snapshot, calls =
    _generate { _config with enable_sim_entry_stoplimit = false }
  in
  assert_that calls (equal_to [ _call "2024-01-26" [] ]);
  assert_that snapshot.standing_tickets is_empty

(* An unbounded clock: the as-of screen only, plus the warning line. *)
let test_unbounded_clock_warns _ =
  let snapshot, calls =
    _generate { _config with entry_order_max_rest_weeks = 0 }
  in
  assert_that calls (equal_to [ _call "2024-01-26" [] ]);
  assert_that snapshot
    (all_of
       [
         field (fun (s : Weekly_snapshot.t) -> s.standing_tickets) is_empty;
         field
           (fun (s : Weekly_snapshot.t) -> s.warnings)
           (elements_are
              [
                equal_to
                  "standing tickets not computed: entry_order_max_rest_weeks \
                   <= 0 leaves the resting-ticket clock unbounded";
              ]);
       ])

(* Issue #3849: a short candidate listed on 01-05 is held out of the later
   screens and listed as a standing short on the as-of date; with
   [enable_short_side false] it is never placed. Its sell-stop at 110 is already
   triggered (every low of 99 is below it); it rests because its sell-limit cap,
   110 * 0.98 = 107.8, sits above every high of 101. *)
let test_short_ticket_replayed_and_listed _ =
  let snapshot, calls = _generate ~short:true _config in
  assert_that calls
    (equal_to
       [
         _call "2024-01-05" [];
         _call "2024-01-19" [ _symbol ];
         _call "2024-01-26" [ _symbol ];
       ]);
  assert_that snapshot.standing_tickets
    (elements_are
       [
         field
           (fun (s : Weekly_snapshot.standing_ticket) ->
             (s.symbol, s.ticket_side, s.placed, s.weeks_standing))
           (equal_to (_symbol, "short", _placed, 3));
       ]);
  let off, _ =
    _generate ~short:true { _config with enable_short_side = false }
  in
  assert_that off.standing_tickets is_empty

(* Issue #3849: with a one-week long clock and a three-week short clock, the
   replay widens to the short clock, so the short placed on 01-05 is replayed
   and still stands on the as-of date. *)
let _short_clock_config =
  {
    _config with
    entry_order_max_rest_weeks = 1;
    short_entry_order_max_rest_weeks = Some 3;
  }

let test_short_clock_widens_replay _ =
  let snapshot, calls = _generate ~short:true _short_clock_config in
  assert_that calls
    (equal_to
       [
         _call "2024-01-05" [];
         _call "2024-01-19" [ _symbol ];
         _call "2024-01-26" [ _symbol ];
       ]);
  assert_that snapshot.standing_tickets
    (elements_are
       [
         field
           (fun (s : Weekly_snapshot.standing_ticket) ->
             (s.symbol, s.ticket_side, s.placed, s.weeks_standing))
           (equal_to (_symbol, "short", _placed, 3));
       ])

(* Control: with shorts off the short clock is ignored and the replay visits
   only the one-week long window, so 01-05 is never screened. *)
let test_short_clock_ignored_when_shorts_off _ =
  let snapshot, calls =
    _generate ~short:true { _short_clock_config with enable_short_side = false }
  in
  assert_that calls (equal_to [ _call "2024-01-19" []; _call "2024-01-26" [] ]);
  assert_that snapshot.standing_tickets is_empty

(* A list dated Thursday (the Friday of its week is a holiday) replays the earlier
   Fridays, not the earlier Thursdays; the ticket keeps its Friday placement, two
   whole weeks and six days old. *)
let test_thursday_as_of_replays_fridays _ =
  let snapshot, calls =
    _generate ~as_of:(Date.of_string "2024-01-25") _config
  in
  assert_that calls
    (equal_to
       [
         _call "2024-01-05" [];
         _call "2024-01-19" [ _symbol ];
         _call "2024-01-25" [ _symbol ];
       ]);
  assert_that snapshot.standing_tickets
    (elements_are
       [
         field
           (fun (s : Weekly_snapshot.standing_ticket) ->
             (s.symbol, s.placed, s.weeks_standing))
           (equal_to (_symbol, _placed, 2));
       ])

(* Good Friday 2024-03-29 is an exchange holiday: that week's list is dated
   Thursday 03-28, so the replay reviews it there and the order it placed is
   standing a week later. *)
let _good_friday = Date.of_string "2024-03-29"
let _good_friday_as_of = Date.of_string "2024-04-05"

let _good_friday_reader =
  let start = Date.of_string "2024-03-01" in
  let bars =
    List.init (Date.diff _good_friday_as_of start + 1) ~f:(Date.add_days start)
    |> List.filter ~f:(fun d ->
        Date.is_weekday d && not (Date.equal d _good_friday))
    |> List.map ~f:_bar
  in
  Bar_reader.of_in_memory_bars [ (_symbol, bars); (_index, bars) ]

let test_holiday_week_replays_its_last_session _ =
  let thursday = Date.of_string "2024-03-28" in
  let snapshot, calls =
    _generate ~placed:thursday ~bar_reader:_good_friday_reader
      ~as_of:_good_friday_as_of _config
  in
  assert_that calls
    (equal_to
       [
         _call "2024-03-15" [];
         _call "2024-03-22" [];
         _call "2024-03-28" [];
         _call "2024-04-05" [ _symbol ];
       ]);
  assert_that snapshot.standing_tickets
    (elements_are
       [
         field
           (fun (s : Weekly_snapshot.standing_ticket) ->
             (s.symbol, s.placed, s.weeks_standing))
           (equal_to (_symbol, thursday, 1));
       ])

(* The index lacks the whole week of 01-12: its last bar through that Friday is
   01-05, which already had its own review and is not reviewed again. *)
let test_week_without_index_bars_not_replayed_twice _ =
  let in_gap d =
    Date.between d ~low:(Date.of_string "2024-01-06") ~high:_missing
  in
  let bar_reader =
    Bar_reader.of_in_memory_bars
      [
        (_symbol, List.map _weekdays ~f:_bar);
        ( _index,
          List.filter _weekdays ~f:(fun d -> not (in_gap d)) |> List.map ~f:_bar
        );
      ]
  in
  let _, calls = _generate ~bar_reader _config in
  assert_that calls
    (equal_to
       [
         _call "2024-01-05" [];
         _call "2024-01-19" [ _symbol ];
         _call "2024-01-26" [ _symbol ];
       ])

let suite =
  "standing_ticket_replay"
  >::: [
         "replay_order_held_and_listed" >:: test_replay_order_held_and_listed;
         "thursday_as_of_replays_fridays"
         >:: test_thursday_as_of_replays_fridays;
         "holiday_week_replays_its_last_session"
         >:: test_holiday_week_replays_its_last_session;
         "week_without_index_bars_not_replayed_twice"
         >:: test_week_without_index_bars_not_replayed_twice;
         "not_armed_replays_nothing" >:: test_not_armed_replays_nothing;
         "unbounded_clock_warns" >:: test_unbounded_clock_warns;
         "short_ticket_replayed_and_listed"
         >:: test_short_ticket_replayed_and_listed;
         "short_clock_widens_replay" >:: test_short_clock_widens_replay;
         "short_clock_ignored_when_shorts_off"
         >:: test_short_clock_ignored_when_shorts_off;
       ]

let () = run_test_tt_main suite
