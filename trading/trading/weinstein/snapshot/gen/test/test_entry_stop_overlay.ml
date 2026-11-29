(** Tests for {!Weinstein_snapshot_gen.Entry_stop_overlay} (issue #3726): the
    weekly-pick candidate's stop is the one the backtest entry walk's own check
    places, not the bare support-floor primitive's. *)

open Core
open OUnit2
open Matchers
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader
module Overlay = Weinstein_snapshot_gen.Entry_stop_overlay

let _ticker = "ZZZZ"
let _as_of = Date.of_string "2024-06-14"
let _entry = 100.0

let _stage_result : Stage.result =
  {
    stage = Weinstein_types.Stage2 { weeks_advancing = 3; late = false };
    ma_value = 90.0;
    ma_direction = Weinstein_types.Rising;
    ma_slope_pct = 0.01;
    transition = None;
    above_ma_count = 3;
  }

let _analysis : Stock_analysis.t =
  {
    ticker = _ticker;
    stage = _stage_result;
    rs = None;
    volume = None;
    resistance = None;
    support = None;
    breakout_price = Some _entry;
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
    as_of_date = _as_of;
  }

(* A long breakout candidate at E = $100 with the screener's flat 8% proxy. *)
let _scored : Screener.scored_candidate =
  {
    ticker = _ticker;
    analysis = _analysis;
    sector =
      { sector_name = "Test"; rating = Neutral; stage = _stage_result.stage };
    side = Trading_base.Types.Long;
    grade = Weinstein_types.B;
    score = 60;
    suggested_entry = _entry;
    suggested_stop = _entry *. 0.92;
    risk_pct = 0.08;
    swing_target = None;
    rationale = [ "test breakout" ];
  }

let _macro : Macro.result =
  {
    index_stage = _stage_result;
    indicators = [];
    trend = Weinstein_types.Bullish;
    breadth_state = Weinstein_types.Bullish_breadth;
    confidence = 0.8;
    regime_changed = false;
    rationale = [ "fixture" ];
  }

(* AXTI-shaped weekly series (oldest first, consecutive Fridays ending at
   [_as_of]): a $200 peak, a deep $40 correction low, then a recovery to $95.
   The structural floor sits >50% below E, beyond the 15% book limit, which is
   exactly what [stop_anchor_at_entry_base] re-anchors. *)
let _deep_floor_hlc =
  [
    (150.0, 145.0, 148.0);
    (200.0, 190.0, 198.0);
    (180.0, 120.0, 130.0);
    (140.0, 70.0, 80.0);
    (90.0, 40.0, 45.0);
    (60.0, 45.0, 55.0);
    (70.0, 55.0, 65.0);
    (80.0, 65.0, 75.0);
    (88.0, 78.0, 85.0);
    (92.0, 85.0, 90.0);
    (95.0, 88.0, 93.0);
    (97.0, 90.0, 95.0);
  ]

let _deep_floor_bars () =
  let n = List.length _deep_floor_hlc in
  List.mapi _deep_floor_hlc ~f:(fun i (high, low, close) ->
      ({
         date = Date.add_days _as_of (-7 * (n - 1 - i));
         open_price = close;
         high_price = high;
         low_price = low;
         close_price = close;
         adjusted_close = close;
         volume = 1_000_000;
         active_through = None;
       }
        : Types.Daily_price.t))

let _deep_floor_reader () =
  Bar_reader.of_in_memory_bars [ (_ticker, _deep_floor_bars ()) ]

(* The record-profile stop knobs: E-anchored trigger (both StopLimit flags) and
   the entry-base re-anchor, on top of the default config. *)
let _config ~stop_anchor_at_entry_base : Weinstein_strategy.config =
  {
    (Weinstein_strategy.default_config ~universe:[ _ticker ] ~index_symbol:"SPY")
    with
    sim_entry_trigger_at_suggested = true;
    enable_sim_entry_stoplimit = true;
    stop_anchor_at_entry_base;
  }

let _display (config : Weinstein_strategy.config) =
  Weinstein_snapshot_gen.Snapshot_display.candidate_of_scored
    ~weights:config.screening_config.weights
    ~early_stage2_max_weeks:config.screening_config.early_stage2_max_weeks
    _scored

let _overlaid ~config ~bar_reader =
  Overlay.apply ~config ~macro:_macro ~bar_reader ~as_of:_as_of _scored
    (_display config)

(* The stop the walk's own check places for [_scored]. *)
let _walk_stop ~config ~bar_reader =
  Weinstein_strategy.entry_stop_check ~config ~macro:(Some _macro) ~bar_reader
    ~current_date:_as_of _scored
  |> fun (c : Weinstein_strategy.Entry_stop_check.t) ->
  Weinstein_stops.get_stop_level c.stops.placed

(* The pre-#3726 overlay: the bare support-floor primitive at E. *)
let _old_path_stop (config : Weinstein_strategy.config) =
  Weinstein_stops.compute_initial_stop_with_floor ~config:config.stops_config
    ~side:Trading_base.Types.Long ~entry_price:_entry
    ~bars:(_deep_floor_bars ()) ~as_of:_as_of
    ~fallback_buffer:config.initial_stop_buffer
  |> Weinstein_stops.get_stop_level

(* With [stop_anchor_at_entry_base] armed, the ticket's stop is the walk's
   re-anchored stop just under E (and reported non-structural, as the
   backtest's audit records it), not the $40-region crash floor the old
   primitive placed. *)
let test_armed_anchor_matches_walk_and_differs_from_old_path _ =
  let config = _config ~stop_anchor_at_entry_base:true in
  let bar_reader = _deep_floor_reader () in
  let walk_stop = _walk_stop ~config ~bar_reader in
  let old_stop = _old_path_stop config in
  assert_that
    (_overlaid ~config ~bar_reader, old_stop)
    (all_of
       [
         field
           (fun ((c : Weekly_snapshot.candidate), _) -> c.stop)
           (all_of
              [
                float_equal walk_stop;
                is_between (module Float_ord) ~low:94.0 ~high:99.0;
              ]);
         field
           (fun ((c : Weekly_snapshot.candidate), _) -> c.stop_is_structural)
           (equal_to false);
         field (fun (_, old) -> old) (lt (module Float_ord) 50.0);
       ])

(* Knob off: the walk installs the structural floor verbatim, so the overlay
   agrees with the old primitive and flags the stop structural. *)
let test_unarmed_anchor_keeps_structural_floor _ =
  let config = _config ~stop_anchor_at_entry_base:false in
  let bar_reader = _deep_floor_reader () in
  assert_that
    (_overlaid ~config ~bar_reader)
    (all_of
       [
         field
           (fun (c : Weekly_snapshot.candidate) -> c.stop)
           (all_of
              [
                float_equal (_walk_stop ~config ~bar_reader);
                float_equal (_old_path_stop config);
              ]);
         field
           (fun (c : Weekly_snapshot.candidate) -> c.stop_is_structural)
           (equal_to true);
       ])

(* The overlay's trigger override: a profile with both trigger flags OFF (the
   walk would then measure from the latest close, $95, where the entry-base
   re-anchor is inert and the $40-region floor stands) still gets the stop of
   the E-anchored ticket the live order is, the re-anchored stop just under the
   $100 entry. Fails if the override is dropped (the overlay then returns the
   flags-off walk stop, < $50). *)
let test_trigger_flags_off_still_measured_at_entry _ =
  let flags_on = _config ~stop_anchor_at_entry_base:true in
  let flags_off =
    {
      flags_on with
      sim_entry_trigger_at_suggested = false;
      enable_sim_entry_stoplimit = false;
    }
  in
  let bar_reader = _deep_floor_reader () in
  let walk_flags_off = _walk_stop ~config:flags_off ~bar_reader in
  assert_that
    (_overlaid ~config:flags_off ~bar_reader, walk_flags_off)
    (all_of
       [
         field
           (fun ((c : Weekly_snapshot.candidate), _) -> c.stop)
           (all_of
              [
                float_equal (_walk_stop ~config:flags_on ~bar_reader);
                is_between (module Float_ord) ~low:94.0 ~high:99.0;
              ]);
         field (fun (_, off) -> off) (lt (module Float_ord) 50.0);
       ])

(* No resident daily bars: the display row comes back unchanged (the
   screener's proxy stop, [stop_is_structural] untouched), as before #3726. *)
let test_candidate_without_bars_unchanged _ =
  let config = _config ~stop_anchor_at_entry_base:true in
  assert_that
    (_overlaid ~config ~bar_reader:(Bar_reader.empty ()))
    (equal_to (_display config : Weekly_snapshot.candidate))

let suite =
  "entry_stop_overlay"
  >::: [
         "armed anchor matches the walk and differs from the old path"
         >:: test_armed_anchor_matches_walk_and_differs_from_old_path;
         "unarmed anchor keeps the structural floor"
         >:: test_unarmed_anchor_keeps_structural_floor;
         "trigger flags off: stop still measured at the entry"
         >:: test_trigger_flags_off_still_measured_at_entry;
         "candidate without bars returned unchanged"
         >:: test_candidate_without_bars_unchanged;
       ]

let () = run_test_tt_main suite
