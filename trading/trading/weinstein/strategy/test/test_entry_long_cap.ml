(** [cap_longs_after_stop_gate] ({!Entry_long_cap}), driven through the real
    entry walk on daily-bar fixtures under the investor preset's
    [require_structural_stop], with [max_buy_candidates = 2].

    The two top-ranked longs ([NOFLOOR1], [NOFLOOR2]) have no correction, so
    only the automatic-percentage stop exists and the walk skips them with
    [No_structural_stop]; the three below ([FLOOR1..3]) have a ~5 % structural
    stop and pass.

    Pinned: flag off, the walk caps nothing (the screener's cap is upstream) and
    every name is walked; flag on, the walk reaches past the failing names and
    walks exactly two stop-passers, cutting the third; a passer the cash check
    turns away still uses a slot; a long whose structural stop is past the 15 %
    width gate ([WIDE]) is walked as [Stop_too_wide] without using a slot;
    shorts are never cut; and a config sexp without the field reads [false]. *)

open OUnit2
open Core
open Matchers
open Weinstein_strategy
module AR = Audit_recorder
module Position = Trading_strategy.Position

let _current_date = Date.of_string "2024-06-14"
let _max_longs = 2

let _bar ~date ~close : Types.Daily_price.t =
  {
    date;
    open_price = close;
    high_price = close;
    low_price = close;
    close_price = close;
    adjusted_close = close;
    volume = 1_000_000;
    active_through = None;
  }

let _daily closes =
  List.mapi closes ~f:(fun i close ->
      _bar
        ~date:(Date.add_days _current_date (i - List.length closes + 1))
        ~close)

(* A 9.1 % correction then 105: a structural stop ~5 % under the entry. *)
let _floor_series =
  _daily
    [
      100.0;
      104.0;
      108.0;
      110.0;
      106.0;
      102.0;
      100.0;
      101.0;
      103.0;
      104.0;
      105.0;
    ]

(* No correction: only the automatic-percentage fallback stop exists. *)
let _no_floor_series =
  _daily [ 95.0; 96.0; 97.0; 98.0; 99.0; 100.0; 101.0; 102.0; 103.0 ]

(* A steady decline with no rally: a short on it gets a narrow stop. *)
let _falling_series =
  _daily [ 105.0; 104.0; 103.0; 102.0; 101.0; 100.0; 99.0; 97.0; 95.0 ]

(* A 110 high, a 27 % dip to 80, then back to 105: the support floor is the dip
   after the high (window extreme), so the structural stop sits ~24 % under the
   entry, past the 15 % width gate. *)
let _wide_floor_series =
  _daily
    [
      90.0;
      100.0;
      110.0;
      104.0;
      96.0;
      88.0;
      82.0;
      80.0;
      86.0;
      94.0;
      100.0;
      105.0;
    ]

let _no_floor = [ "NOFLOOR1"; "NOFLOOR2" ]
let _floor = [ "FLOOR1"; "FLOOR2"; "FLOOR3" ]

let _bar_reader =
  Bar_reader.of_in_memory_bars
    (List.map _no_floor ~f:(fun t -> (t, _no_floor_series))
    @ List.map _floor ~f:(fun t -> (t, _floor_series))
    @ [ ("FALLING", _falling_series); ("WIDE", _wide_floor_series) ])

let _candidate ?(side = Trading_base.Types.Long) ticker :
    Screener.scored_candidate =
  {
    ticker;
    analysis =
      {
        ticker;
        stage =
          {
            stage = Weinstein_types.Stage2 { weeks_advancing = 8; late = false };
            ma_value = 100.0;
            ma_direction = Weinstein_types.Rising;
            ma_slope_pct = 0.01;
            transition = None;
            above_ma_count = 8;
          };
        rs = None;
        volume = None;
        resistance = None;
        support = None;
        breakout_price = None;
        breakdown_price = None;
        local_range_top = None;
        prior_stage = None;
        continuation = None;
        supply = None;
        virgin_readmission = false;
        range_top_freshness = None;
        require_breakout_volume = true;
        current_close = None;
        current_raw_close = None;
        as_of_date = _current_date;
      };
    sector =
      {
        sector_name = "Test";
        rating = Neutral;
        stage = Weinstein_types.Stage2 { weeks_advancing = 8; late = false };
      };
    side;
    grade = Weinstein_types.B;
    score = 60;
    suggested_entry = 105.0;
    suggested_stop = 100.0;
    risk_pct = 0.05;
    swing_target = None;
    rationale = [ "test breakout" ];
  }

(* The screener's ranked longs: the two failing names first. *)
let _ranked_longs = List.map (_no_floor @ _floor) ~f:_candidate

let _config ~cap_after =
  let base =
    Weinstein_strategy_config.default_config ~universe:(_no_floor @ _floor)
      ~index_symbol:"SPY"
  in
  {
    base with
    require_structural_stop = true;
    cap_longs_after_stop_gate = cap_after;
    screening_config =
      { base.screening_config with max_buy_candidates = _max_longs };
  }

(* [cash] plus a $1M held position the screener excluded. *)
let _portfolio ~cash : Trading_strategy.Portfolio_view.t =
  let held : Position.t =
    {
      id = "HELD-pos";
      symbol = "HELD";
      side = Trading_base.Types.Long;
      entry_reasoning = Position.PricePattern "test breakout";
      exit_reason = None;
      state =
        Position.Holding
          {
            quantity = 10_000.0;
            entry_price = 100.0;
            entry_date = _current_date;
            risk_params =
              {
                stop_loss_price = None;
                take_profit_price = None;
                max_hold_days = None;
              };
          };
      last_updated = _current_date;
      portfolio_lot_ids = [];
    }
  in
  { cash; positions = String.Map.singleton held.id held }

let _ample_cash = 10_000_000.0

(* Run the walk: the decisions as (ticker, outcome tag), the placed tickers and
   the report. *)
let _walk ?(cash = _ample_cash) ~cap_after candidates =
  let decisions = ref [] in
  let report = ref None in
  let transitions =
    Entry_walk.entries_from_candidates ~config:(_config ~cap_after) ~candidates
      ~stop_states:(ref String.Map.empty) ~bar_reader:_bar_reader
      ~portfolio:(_portfolio ~cash)
      ~get_price:(fun _ -> None)
      ~current_date:_current_date
      ~on_candidates_considered:(fun d -> decisions := d)
      ~on_walk_report:(fun r -> report := Some r)
      ()
  in
  let tag (d : AR.walk_decision) =
    let outcome =
      match d.outcome with
      | Placed -> "placed"
      | Skipped (No_structural_stop _) -> "no structural stop"
      | Skipped Insufficient_cash -> "insufficient cash"
      | Skipped Stop_too_wide -> "stop too wide"
      | Skipped _ -> "other skip"
    in
    (d.ranked.ticker, outcome)
  in
  let placed =
    List.filter_map transitions ~f:(fun (t : Position.transition) ->
        match t.kind with
        | Position.CreateEntering e -> Some e.symbol
        | _ -> None)
  in
  (List.map !decisions ~f:tag, placed, Option.value_exn !report)

(** Flag off: the walk caps nothing — every long handed to it is walked, the
    failing names skipped, all three passers placed, nothing cut. *)
let test_flag_off_walks_every_long _ =
  let decisions, placed, report = _walk ~cap_after:false _ranked_longs in
  assert_that
    (decisions, placed, Set.to_list report.long_cap_cut)
    (all_of
       [
         field
           (fun (d, _, _) -> d)
           (equal_to
              [
                ("NOFLOOR1", "no structural stop");
                ("NOFLOOR2", "no structural stop");
                ("FLOOR1", "placed");
                ("FLOOR2", "placed");
                ("FLOOR3", "placed");
              ]);
         field (fun (_, p, _) -> p) (equal_to [ "FLOOR1"; "FLOOR2"; "FLOOR3" ]);
         field (fun (_, _, c) -> c) is_empty;
       ])

(** Flag on: the two failing names do not use the cap; the walk reaches the next
    two passers, enters them, and cuts the third passer. *)
let test_flag_on_walks_exactly_cap_stop_passers _ =
  let decisions, placed, report = _walk ~cap_after:true _ranked_longs in
  assert_that
    (decisions, placed, Set.to_list report.long_cap_cut)
    (all_of
       [
         field
           (fun (d, _, _) -> d)
           (equal_to
              [
                ("NOFLOOR1", "no structural stop");
                ("NOFLOOR2", "no structural stop");
                ("FLOOR1", "placed");
                ("FLOOR2", "placed");
              ]);
         field (fun (_, p, _) -> p) (equal_to [ "FLOOR1"; "FLOOR2" ]);
         field (fun (_, _, c) -> c) (equal_to [ "FLOOR3" ]);
       ])

(** A passer the cash check turns away still uses a slot: with $100 of cash the
    first two passers are skipped for cash and the third is cut, not walked. *)
let test_cash_skipped_passer_uses_a_slot _ =
  let decisions, placed, report =
    _walk ~cash:100.0 ~cap_after:true (List.map _floor ~f:_candidate)
  in
  assert_that
    (decisions, placed, Set.to_list report.long_cap_cut)
    (all_of
       [
         field
           (fun (d, _, _) -> d)
           (equal_to
              [
                ("FLOOR1", "insufficient cash"); ("FLOOR2", "insufficient cash");
              ]);
         field (fun (_, p, _) -> p) is_empty;
         field (fun (_, _, c) -> c) (equal_to [ "FLOOR3" ]);
       ])

(** A long whose structural stop fails the width gate ([Width Drop]) does not
    use a slot: ranked first, it is walked as [Stop_too_wide], the next two
    passers are placed and the third is cut. *)
let test_width_drop_does_not_use_a_slot _ =
  let decisions, placed, report =
    _walk ~cap_after:true (List.map ("WIDE" :: _floor) ~f:_candidate)
  in
  assert_that
    (decisions, placed, Set.to_list report.long_cap_cut)
    (all_of
       [
         field
           (fun (d, _, _) -> d)
           (equal_to
              [
                ("WIDE", "stop too wide");
                ("FLOOR1", "placed");
                ("FLOOR2", "placed");
              ]);
         field (fun (_, p, _) -> p) (equal_to [ "FLOOR1"; "FLOOR2" ]);
         field (fun (_, _, c) -> c) (equal_to [ "FLOOR3" ]);
       ])

(** Shorts are never cut: a short ranked after the cap is reached is still
    walked, in its place. *)
let test_shorts_are_not_cut _ =
  let decisions, _, report =
    _walk ~cap_after:true
      (List.map _floor ~f:_candidate
      @ [ _candidate ~side:Trading_base.Types.Short "FALLING" ])
  in
  assert_that
    (List.map decisions ~f:fst, Set.to_list report.long_cap_cut)
    (equal_to ([ "FLOOR1"; "FLOOR2"; "FALLING" ], [ "FLOOR3" ]))

(** The screener's long cap: uncapped under the flag, the configured cap
    otherwise. *)
let test_screener_cap _ =
  assert_that
    ( Entry_long_cap.screener_max_buy_candidates (_config ~cap_after:false),
      Entry_long_cap.screener_max_buy_candidates (_config ~cap_after:true) )
    (equal_to (_max_longs, Int.max_value))

(* [sexp] with the [cap_longs_after_stop_gate] field removed. *)
let _without_field sexp =
  match sexp with
  | Sexp.List fields ->
      Sexp.List
        (List.filter fields ~f:(function
          | Sexp.List (Sexp.Atom key :: _) ->
              not (String.equal key "cap_longs_after_stop_gate")
          | _ -> true))
  | other -> other

(** Backward compatibility: a config sexp written before the field existed
    parses and reads [false]; a scenario override sets it. *)
let test_sexp_default_is_off _ =
  let sexp =
    Weinstein_strategy_config.sexp_of_config (_config ~cap_after:true)
    |> _without_field
  in
  let with_override =
    match sexp with
    | Sexp.List fields ->
        Sexp.List (Sexp.of_string "(cap_longs_after_stop_gate true)" :: fields)
    | other -> other
  in
  assert_that
    ( (Weinstein_strategy_config.config_of_sexp sexp).cap_longs_after_stop_gate,
      (Weinstein_strategy_config.config_of_sexp with_override)
        .cap_longs_after_stop_gate )
    (equal_to (false, true))

let () =
  run_test_tt_main
    ("entry_long_cap"
    >::: [
           "flag off walks every long" >:: test_flag_off_walks_every_long;
           "flag on walks exactly cap stop-passers"
           >:: test_flag_on_walks_exactly_cap_stop_passers;
           "a cash-skipped passer uses a slot"
           >:: test_cash_skipped_passer_uses_a_slot;
           "a width-gate drop does not use a slot"
           >:: test_width_drop_does_not_use_a_slot;
           "shorts are not cut" >:: test_shorts_are_not_cut;
           "screener cap" >:: test_screener_cap;
           "sexp default is off" >:: test_sexp_default_is_off;
         ])
