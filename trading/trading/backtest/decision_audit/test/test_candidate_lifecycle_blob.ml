(** Unit tests for the [trade_audit.sexp] entry points of
    [Decision_audit.Candidate_lifecycle] (issue #3851): [fills_of_audit_records]
    and [of_audit_blob] — screen dates from every cascade summary (an empty
    Friday ends open episodes), fills from the audit records, and nothing for an
    audit written before the weekly decision record (#3139). *)

open OUnit2
open Core
open Matchers
module CL = Decision_audit.Candidate_lifecycle
module TA = Backtest.Trade_audit
module Bar_reader = Weinstein_strategy.Bar_reader

let _anchor = Date.of_string "2020-01-03" (* a Friday *)
let _friday k = Date.add_days _anchor (7 * k)

(* Weekly bars closing 100, 110, ... 150 on Fridays 0..5. *)
let _bar_reader =
  Bar_reader.of_in_memory_bars
    [
      ( "AAA",
        List.init 6 ~f:(fun k ->
            let c = 100.0 +. (10.0 *. Float.of_int k) in
            Types.Daily_price.make ~date:(_friday k) ~open_price:c
              ~high_price:(c +. 1.0) ~low_price:(c -. 1.0) ~close_price:c
              ~volume:1000 ~adjusted_close:c ()) );
    ]

let _lifecycle ~placed ~fill_weeks : Backtest.Ticket_lifecycle.t =
  {
    placement_date = _friday placed;
    cancel = None;
    ticket_age_weeks_at_fill = fill_weeks;
    fill_volume = None;
    freshness_basis = Backtest.Ticket_lifecycle.Ma_cross;
    entry_anchor = None;
    sized_down_wide_stop = false;
    triple_confirmation =
      {
        breakout_volume_multiple = None;
        rs_zero_cross = false;
        in_base_advance_pct = None;
      };
    reissued_from = None;
    cash_rejection = None;
  }

(** Minimal [entry_decision]: only [symbol], [side], [entry_date] and
    [ticket_lifecycle] are read by the lens; the rest are inert. *)
let _entry ~placed ticket_lifecycle : TA.entry_decision =
  {
    symbol = "AAA";
    entry_date = _friday placed;
    position_id = "AAA-1";
    macro_trend = Weinstein_types.Bullish;
    macro_confidence = 0.7;
    macro_indicators = [];
    stage = Weinstein_types.Stage2 { weeks_advancing = 2; late = false };
    ma_direction = Weinstein_types.Rising;
    ma_slope_pct = 0.01;
    rs_trend = None;
    rs_value = None;
    volume_quality = None;
    volume_ratio = None;
    resistance_quality = None;
    support_quality = None;
    sector_name = "Tech";
    sector_rating = Screener.Neutral;
    cascade_score = 80;
    cascade_grade = Weinstein_types.A;
    cascade_score_components = [];
    cascade_rationale = [];
    side = Trading_base.Types.Long;
    suggested_entry = 100.0;
    close_at_decision = None;
    adjusted_close_at_decision = None;
    ma_value = None;
    local_range_top = None;
    screener_proxy_stop = 92.0;
    installed_stop = 92.0;
    stop_floor_kind = TA.Buffer_fallback;
    split_safe_basis = TA.Flag_off;
    risk_pct = 0.08;
    initial_position_value = 10_000.0;
    initial_risk_dollars = 800.0;
    ticket_lifecycle;
    alternatives_considered = [];
  }

let _record ~placed ticket_lifecycle : TA.audit_record =
  {
    entry = _entry ~placed ticket_lifecycle;
    exit_ = None;
    external_exit = None;
    execution = None;
    stop_decisions = [];
  }

let _summary ~week symbols : TA.cascade_summary =
  {
    date = _friday week;
    total_stocks = 20;
    candidates_after_held = 18;
    macro_trend = Weinstein_types.Bullish;
    breadth_state = Weinstein_types.Neutral_breadth;
    long_macro_admitted = 18;
    long_breakout_admitted = 5;
    long_sector_admitted = 5;
    long_grade_admitted = 3;
    long_top_n_admitted = List.length symbols;
    short_macro_admitted = 0;
    short_breakdown_admitted = 0;
    short_sector_admitted = 0;
    short_rs_hard_gate_admitted = 0;
    short_grade_admitted = 0;
    short_top_n_admitted = 0;
    entered = 0;
    decisions =
      List.map symbols ~f:(fun symbol : TA.weekly_decision ->
          {
            symbol;
            side = Trading_base.Types.Long;
            outcome = TA.Skipped TA.Insufficient_cash;
            stop_floor = None;
          });
  }

(* Only the record whose lifecycle carries a fill age yields a fill, dated
   placement + 7 x age. *)
let test_fills_of_audit_records _ =
  assert_that
    (CL.fills_of_audit_records
       [
         _record ~placed:0 None;
         _record ~placed:0 (Some (_lifecycle ~placed:0 ~fill_weeks:None));
         _record ~placed:1 (Some (_lifecycle ~placed:1 ~fill_weeks:(Some 2)));
       ])
    (elements_are
       [
         all_of
           [
             field (fun (f : CL.fill) -> f.symbol) (equal_to "AAA");
             field
               (fun (f : CL.fill) -> f.side)
               (equal_to Trading_base.Types.Long);
             field
               (fun (f : CL.fill) -> f.placement_date)
               (equal_to (_friday 1));
             field (fun (f : CL.fill) -> f.fill_date) (equal_to (_friday 3));
           ];
       ])

(* AAA listed on Friday 0, nothing listed on Friday 1 (a macro-blocked tape),
   AAA listed again on Friday 2: the empty Friday ends the first episode, and
   the ticket placed on Friday 0 that filled a week later is its fill. *)
let test_empty_friday_ends_episode _ =
  let blob : TA.audit_blob =
    {
      audit_records =
        [ _record ~placed:0 (Some (_lifecycle ~placed:0 ~fill_weeks:(Some 1))) ];
      cascade_summaries =
        [
          _summary ~week:0 [ "AAA" ];
          _summary ~week:1 [];
          _summary ~week:2 [ "AAA" ];
        ];
    }
  in
  assert_that
    (CL.of_audit_blob blob ~bar_reader:_bar_reader ~horizons_weeks:[ 1 ])
    (elements_are
       [
         all_of
           [
             field (fun (r : CL.row) -> r.episode.episode_index) (equal_to 1);
             field
               (fun (r : CL.row) -> r.episode.dropped_on)
               (is_some_and (equal_to (_friday 1)));
             field
               (fun (r : CL.row) -> r.actual_fill)
               (is_some_and (equal_to (_friday 1)));
           ];
         all_of
           [
             field (fun (r : CL.row) -> r.episode.episode_index) (equal_to 2);
             field
               (fun (r : CL.row) -> r.episode.first_listed)
               (equal_to (_friday 2));
             field (fun (r : CL.row) -> r.actual_fill) is_none;
           ];
       ])

(* An audit written before #3139 parses with [decisions = []] on every summary:
   no listings, so no rows, even with filled tickets in its records. An empty
   blob gives nothing too. *)
let test_pre_3139_audit_is_empty _ =
  let pre_3139 : TA.audit_blob =
    {
      audit_records =
        [ _record ~placed:0 (Some (_lifecycle ~placed:0 ~fill_weeks:(Some 1))) ];
      cascade_summaries = [ _summary ~week:0 []; _summary ~week:1 [] ];
    }
  in
  let empty : TA.audit_blob = { audit_records = []; cascade_summaries = [] } in
  assert_that
    (List.map [ pre_3139; empty ] ~f:(fun blob ->
         CL.of_audit_blob blob ~bar_reader:_bar_reader ~horizons_weeks:[ 1 ]))
    (elements_are [ is_empty; is_empty ])

let suite =
  "Decision_audit.Candidate_lifecycle (audit blob)"
  >::: [
         "fills of audit records" >:: test_fills_of_audit_records;
         "empty friday ends episode" >:: test_empty_friday_ends_episode;
         "pre-3139 audit is empty" >:: test_pre_3139_audit_is_empty;
       ]

let () = run_test_tt_main suite
