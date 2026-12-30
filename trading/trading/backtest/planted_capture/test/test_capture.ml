(** Tests for the planted-winners counter: its readers and the plan's three
    measures. *)

open OUnit2
open Core
open Matchers
open Planted_capture
module CL = Backtest.Candidate_log
module T = Strategy_profile.Profile_types

let _date = Date.of_string

let _planted_header =
  "symbol,kind,window_kind,start_date,half_date,end_date,eve_close,half_close,end_close"

(* Doubles; half-way is itself a Friday. *)
let _winner = "A,plain_3x,plain_3x,2015-01-02,2015-07-03,2015-12-31,10,14,20"
let _planted line = Planted_inputs.parse_planted [ _planted_header; line ]

let _holding ?exit entry_date entry_price : Planted_inputs.holding =
  {
    symbol = "A";
    entry_date = _date entry_date;
    entry_price;
    exit = Option.map exit ~f:(fun (date, price) -> (_date date, price));
  }

let _signals =
  CL.signals_of_sexp
    (Sexp.of_string
       "((score 70)(grade B)(stage (Stage2 (weeks_advancing 1) (late \
        false)))(weeks_advancing ())(rs_value ())(volume_ratio ())(sector_name \
        x))")

let _candidate ?(side = Trading_base.Types.Long) ?gate ?walk outcome :
    CL.candidate =
  let walk =
    Option.map walk ~f:(fun result : CL.walk_result ->
        { result; stop_distance_pct = None })
  in
  {
    symbol = "A";
    side;
    outcome;
    breakout_gate = gate;
    signals = _signals;
    rank = None;
    walk;
    shadow = None;
  }

let _breakout gate = _candidate ~gate Dropped_at_breakout
let _skipped reason = _candidate ~walk:(Skipped reason) Admitted
let _ordered = _candidate ~walk:Funded Admitted

let _week (date, candidate) : CL.week =
  {
    date = _date date;
    candidates = [ candidate ];
    tickets_placed = None;
    long_cash_left_pct = None;
    long_resting_reserved_pct = None;
  }

let _ticket ?cancel_age placed =
  let cancel =
    Option.value_map cancel_age ~default:"" ~f:(fun weeks ->
        sprintf
          "(ticket_age_weeks_at_cancel %d)(cancel_reason \
           entry_fill_rejected_by_portfolio)"
          weeks)
  in
  ( "A",
    Sexp.of_string
      (sprintf
         "((placement_date %s)%s(freshness_basis \
          Ma_cross)(sized_down_wide_stop false)(triple_confirmation \
          ((breakout_volume_multiple ())(rs_zero_cross \
          false)(in_base_advance_pct ()))))"
         placed cancel)
    |> Backtest.Ticket_lifecycle.t_of_sexp )

let _long_tickets audit_records =
  Capture.long_tickets { audit_records; cascade_summaries = [] }

let _run ?(planted = _winner) ?(holdings = []) ?(tickets = []) ?(macro = [])
    weeks =
  Capture.rows ~planted:(_planted planted) ~holdings ~tickets
    ~log:(List.map weeks ~f:_week) ~macro
  |> List.hd_exn

let _outcome expected =
  field
    (fun (r : Capture.row) -> r.outcome)
    (equal_to (expected : Capture.outcome))

let _kept matcher = field (fun (r : Capture.row) -> r.kept_share) matcher

(* The share kept of a doubling by a position that multiplied by [m]. *)
let _kept_multiple m =
  _kept (is_some_and (float_equal (Float.log m /. Float.log 2.0)))

let test_missing_column_fails _ =
  let columns = String.split _planted_header ~on:',' in
  List.filter columns ~f:(fun c -> not (String.equal c "half_close"))
  |> List.iter ~f:(fun name ->
      let header =
        List.map columns ~f:(fun c -> if String.equal c name then "?" else c)
        |> String.concat ~sep:","
      in
      assert_raises
        (Failure ("planted.csv: missing column " ^ name))
        (fun () -> Planted_inputs.parse_planted [ header; _winner ]))

let test_dates_out_of_order_fail _ =
  assert_raises (Failure "planted.csv: window dates out of order for A")
    (fun () -> _planted "A,x,x,2015-07-03,2015-01-02,2015-12-31,10,14,20");
  assert_raises (Failure "planted.csv: window dates out of order for A")
    (fun () -> _planted "A,x,x,2015-01-02,2016-01-04,2015-12-31,10,14,20")

let test_unparsable_value_fails _ =
  let parse line () = ignore (_planted line : Planted_inputs.planted list) in
  let raises f = Result.is_error (Result.try_with f) in
  assert_that
    [
      raises (parse _winner);
      raises (parse "A,x,x,2015-01-02,2015-07-03,2015-12-31,x,14,20");
      raises (parse "A,x,x,x,2015-07-03,2015-12-31,10,14,20");
    ]
    (elements_are [ equal_to false; equal_to true; equal_to true ])

let test_long_tickets_only _ =
  let ticket placed = snd (_ticket placed) in
  assert_that
    (_long_tickets
       [
         Audit_fixture.audit_record "A" (Some (ticket "2014-12-05"));
         Audit_fixture.audit_record "B" (Some (ticket "2014-12-12")) ~side:Short;
       ]
    |> List.map ~f:(fun (symbol, (t : Backtest.Ticket_lifecycle.t)) ->
        (symbol, t.placement_date)))
    (elements_are [ equal_to ("A", _date "2014-12-05") ])

let test_long_ticket_without_lifecycle_fails _ =
  assert_raises (Failure "trade_audit.sexp: no ticket_lifecycle for A")
    (fun () -> _long_tickets [ Audit_fixture.audit_record "A" None ])

let test_long_holdings_only _ =
  assert_that
    (Planted_inputs.parse_trades
       [
         "symbol,side,exit_date,entry_date,entry_price,exit_price";
         "A,LONG,2015-02-05,2015-01-05,10.00,12.50";
         "A,SHORT,2015-02-05,2015-01-05,10.00,12.50";
       ]
    @ Planted_inputs.parse_open_positions
        [
          "symbol,side,entry_date,entry_price,quantity";
          "A,LONG,2015-03-05,7.00,10";
          "A,SHORT,2015-03-05,7.00,10";
        ])
    (elements_are
       [
         equal_to (_holding "2015-01-05" 10.0 ~exit:("2015-02-05", 12.5));
         equal_to (_holding "2015-03-05" 7.0);
       ])

(* Each entry stops a miss one step further than the one before it. *)
let _ladder : (CL.candidate * Capture.step) list =
  [
    (_candidate Dropped_at_macro, Market_filter);
    (_breakout Stage_setup, Breakout_check);
    (_candidate Dropped_at_sector, Sector);
    (_candidate Dropped_at_grade, Grade);
    (_candidate Dropped_at_top_n, Top_n_cut);
    (_candidate ~walk:Not_reached Admitted, Not_reached);
    (_skipped Stop_too_wide, Stop_check);
    (_skipped Insufficient_cash, Cash_or_limits);
    (_ordered, Order_placed);
  ]

let test_steps_in_order _ =
  let steps = List.map _ladder ~f:snd in
  assert_that
    (List.map _ladder ~f:(fun (c, _) -> Capture.step_of_candidate c))
    (elements_are (List.map steps ~f:equal_to));
  assert_that
    (List.is_sorted_strictly
       (Capture.Not_in_log :: steps)
       ~compare:Capture.compare_step)
    (equal_to true);
  List.iter
    [ _candidate Admitted; _candidate Dropped_at_rs ]
    ~f:(fun c ->
      assert_raises (Failure "candidates.sexp: unexpected long row for A")
        (fun () -> Capture.step_of_candidate c))

let test_not_in_log _ =
  let macro : T.macro_week list =
    [
      { date = _date "2015-02-06"; trend = Neutral };
      { date = _date "2015-02-13"; trend = Bearish };
      { date = _date "2015-07-03"; trend = Bearish };
    ]
  in
  assert_that
    (_run ~macro [ ("2015-02-06", _candidate ~side:Short Dropped_at_grade) ])
    (all_of
       [
         _outcome (Missed (Not_in_log, None));
         field (fun (r : Capture.row) -> r.weeks) (equal_to 2);
         field (fun (r : Capture.row) -> r.weeks_bearish) (equal_to 1);
       ])

(* The expected step is neither the latest nor the most frequent. *)
let test_furthest_wins _ =
  let run middle =
    _run
      [
        ("2015-02-06", _breakout Stage_setup);
        ("2015-02-13", middle);
        ("2015-02-20", _breakout Stage_setup);
      ]
  in
  assert_that
    [ run (_skipped Stop_too_wide); run (_breakout Breakout_volume) ]
    (elements_are
       [
         _outcome (Missed (Stop_check, None));
         _outcome (Missed (Breakout_check, Some Breakout_volume));
       ])

(* Every neighbouring pair, the deeper gate in the earlier week. *)
let test_gates_in_order _ =
  let gates : CL.breakout_gate list =
    [
      Price_floor;
      Stage_setup;
      Breakout_volume;
      Rs_declining;
      Failed_breakout;
      Volume_band;
    ]
  in
  let deeper = List.tl_exn gates in
  let furthest shallow deep =
    _run [ ("2015-02-06", _breakout deep); ("2015-02-13", _breakout shallow) ]
  in
  assert_that
    (List.map2_exn (List.drop_last_exn gates) deeper ~f:furthest)
    (elements_are
       (List.map deeper ~f:(fun gate ->
            _outcome (Missed (Breakout_check, Some gate)))))

let test_weeks_outside_ignored _ =
  let run first last =
    _run
      [
        ("2014-12-26", _ordered);
        ("2015-01-02", first);
        ("2015-06-26", last);
        ("2015-07-03", _ordered);
      ]
  in
  let sector = _candidate Dropped_at_sector in
  let grade = _candidate Dropped_at_grade in
  assert_that
    [ run sector grade; run grade sector ]
    (each (_outcome (Missed (Grade, None))))

let test_order_never_filled _ =
  assert_that
    (_run [ ("2015-02-06", _ordered) ])
    (_outcome (Missed (Order_placed, None)))

let _pending expected =
  field
    (fun (r : Capture.row) -> r.order_pending_at_start)
    (equal_to (expected : bool option))

(* The start is Friday 2015-01-02. *)
let test_order_pending_at_start _ =
  let run ?(holdings = []) ticket = _run [] ~holdings ~tickets:[ ticket ] in
  let placed = "2014-12-05" in
  let sold_before = _holding "2014-11-03" 9.0 ~exit:("2014-11-28", 10.0) in
  assert_that
    [
      run (_ticket placed);
      run (_ticket placed) ~holdings:[ _holding "2015-02-02" 10.0 ];
      run (_ticket placed) ~holdings:[ sold_before ];
      run (_ticket placed ~cancel_age:4);
      run (_ticket "2015-01-02");
    ]
    (elements_are
       [
         all_of [ _pending (Some true); _outcome (Missed (Not_in_log, None)) ];
         all_of [ _pending (Some true); _outcome (Caught (_date "2015-02-02")) ];
         _pending (Some true);
         _pending (Some true);
         _pending (Some false);
       ])

let test_order_resolved_before_start _ =
  let filled = _holding "2014-12-08" 10.0 ~exit:("2014-12-12", 9.0) in
  assert_that
    [
      _run [] ~tickets:[ _ticket "2014-12-05" ~cancel_age:3 ];
      _run [] ~tickets:[ _ticket "2014-12-05" ] ~holdings:[ filled ];
      _run [];
    ]
    (each (_pending (Some false)))

(* Placed on a Wednesday: the cancel fell between Dec 31 and Jan 6. *)
let test_order_cancel_day_unknown _ =
  let unknown = _ticket "2014-12-03" ~cancel_age:4 in
  assert_that
    [
      _run [] ~tickets:[ unknown ];
      _run [] ~tickets:[ unknown; _ticket "2014-12-10" ];
    ]
    (elements_are [ _pending None; _pending (Some true) ])

let test_caught_boundaries _ =
  let entered date = _run ~holdings:[ _holding date 15.0 ] [] in
  assert_that
    (List.map [ "2015-01-02"; "2015-07-02"; "2015-07-03" ] ~f:entered)
    (elements_are
       [
         _outcome (Caught (_date "2015-01-02"));
         _outcome (Caught (_date "2015-07-02"));
         all_of [ _outcome (Missed (Not_in_log, None)); _kept_multiple 1.0 ];
       ])

let test_first_entry_wins _ =
  assert_that
    (_run []
       ~holdings:
         [
           _holding "2015-04-01" 12.0;
           _holding "2015-02-02" 10.0 ~exit:("2015-03-02", 11.0);
         ])
    (_outcome (Caught (_date "2015-02-02")))

(* Each stock reads only its own trades, orders and log rows. *)
let test_two_stocks _ =
  let b_line =
    "B,plain_3x,plain_3x,2015-01-02,2015-07-03,2015-12-31,10,14,20"
  in
  let b_row = { (_breakout Stage_setup) with symbol = "B" } in
  let stock name =
    field (fun (r : Capture.row) -> r.planted.symbol) (equal_to name)
  in
  assert_that
    (Capture.rows
       ~planted:
         (Planted_inputs.parse_planted [ _planted_header; _winner; b_line ])
       ~holdings:[ _holding "2015-02-02" 10.0 ]
       ~tickets:[ ("B", snd (_ticket "2014-12-05")) ]
       ~log:[ _week ("2015-02-06", b_row) ]
       ~macro:[])
    (elements_are
       [
         all_of
           [
             stock "A";
             _outcome (Caught (_date "2015-02-02"));
             _pending (Some false);
           ];
         all_of
           [
             stock "B";
             _outcome (Missed (Breakout_check, Some Stage_setup));
             _pending (Some true);
           ];
       ])

let test_held_at_start _ =
  let old = _holding "2014-11-03" 9.0 ~exit:("2015-01-02", 10.0) in
  assert_that
    (_run [] ~holdings:[ _holding "2015-03-02" 12.0; old ])
    (all_of [ _outcome (Held_at_start (_date "2014-11-03")); _kept is_none ]);
  assert_that
    (_run [] ~holdings:[ _holding "2014-11-03" 9.0 ])
    (_outcome (Held_at_start (_date "2014-11-03")))

(* 1.2 x 1.25; the trades before and after the window add nothing. *)
let test_kept_two_trades _ =
  assert_that
    (_run []
       ~holdings:
         [
           _holding "2014-10-01" 5.0 ~exit:("2015-01-01", 10.0);
           _holding "2015-02-02" 10.0 ~exit:("2015-04-01", 12.0);
           _holding "2015-08-03" 12.0 ~exit:("2015-12-31", 15.0);
           _holding "2016-01-04" 25.0 ~exit:("2016-02-01", 40.0);
         ])
    (all_of [ _outcome (Caught (_date "2015-02-02")); _kept_multiple 1.5 ])

let test_kept_stops_at_window_end _ =
  let straddles = _holding "2015-02-02" 12.5 ~exit:("2016-03-01", 50.0) in
  let still_open = _holding "2015-02-02" 12.5 in
  assert_that
    (List.map [ straddles; still_open ] ~f:(fun h -> _run [] ~holdings:[ h ]))
    (each (_kept_multiple 1.6))

(* A placebo whose price fell: caught has no kept share. *)
let test_placebo_csv _ =
  let run =
    _run ~planted:"A,placebo,plain_3x,2015-01-02,2015-07-03,2015-12-31,10,9,8"
  in
  assert_that
    (Capture.to_csv ~market:"m1"
       [
         run [] ~holdings:[ _holding "2015-02-02" 10.0 ];
         run [ ("2015-02-06", _breakout Stage_setup) ];
       ])
    (elements_are
       [
         equal_to
           "market,symbol,kind,window_kind,caught,held_at_start,entry_date,furthest_step,breakout_gate,kept_share,log_move,weeks,weeks_bearish,order_pending_at_start";
         equal_to "m1,A,placebo,plain_3x,1,0,2015-02-02,,,,-0.223144,0,0,0";
         equal_to
           "m1,A,placebo,plain_3x,0,0,,breakout_check,stage_setup,0.000000,-0.223144,0,0,0";
       ])

let suite =
  "planted_capture"
  >::: [
         "missing column fails" >:: test_missing_column_fails;
         "dates out of order fail" >:: test_dates_out_of_order_fail;
         "value that does not parse fails" >:: test_unparsable_value_fails;
         "only long tickets" >:: test_long_tickets_only;
         "long ticket without lifecycle fails"
         >:: test_long_ticket_without_lifecycle_fails;
         "only long positions" >:: test_long_holdings_only;
         "steps in the plan's order" >:: test_steps_in_order;
         "not in the log" >:: test_not_in_log;
         "furthest step and gate win" >:: test_furthest_wins;
         "breakout gates in order" >:: test_gates_in_order;
         "weeks outside ignored" >:: test_weeks_outside_ignored;
         "order never filled" >:: test_order_never_filled;
         "order pending at the start" >:: test_order_pending_at_start;
         "order resolved before the start" >:: test_order_resolved_before_start;
         "order cancelled on an unknown day" >:: test_order_cancel_day_unknown;
         "caught boundary dates" >:: test_caught_boundaries;
         "first entry wins" >:: test_first_entry_wins;
         "two stocks" >:: test_two_stocks;
         "held at start" >:: test_held_at_start;
         "kept over two trades" >:: test_kept_two_trades;
         "kept stops at window end" >:: test_kept_stops_at_window_end;
         "placebo rows" >:: test_placebo_csv;
       ]

let () = run_test_tt_main suite
