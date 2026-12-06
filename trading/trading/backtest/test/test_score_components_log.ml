(** Tests for the score-parts logging (scoring-axes plan, build B1 / E0): the
    screener's [(label, points)] decomposition of each candidate's score, plus
    its [rs_trend] and [resistance_quality], in the candidate log and in the
    trade audit's [score_components] fields.

    Pinned here:
    - the parts are the screener's own decomposition under the {b recorder's}
      scoring config (weights and [early_stage2_max_weeks]), routed by side, and
      they sum to the score the cascade computed;
    - the funded [entry_decision], its [alternatives_considered], the entry-walk
      (G1) rows and the cascade (G2) rows all carry them;
    - without a scoring config every one stays [[]] (the pre-B1 shape);
    - the new [signals] fields are omitted from [candidates.sexp] when empty,
      and a row written before them still parses.

    That the logging moves no trade is pinned end to end in
    [test_trade_audit_capture.ml]. *)

open OUnit2
open Core
open Matchers
module CL = Backtest.Candidate_log
module TA = Backtest.Trade_audit
module AR = Weinstein_strategy.Audit_recorder

let _date s = Date.of_string s
let _as_of = _date "2024-06-14"

(* 9 weeks into Stage 2: inside a 12-week early window, outside the default 4,
   so the "Early Stage2" part appears only when the recorder reads the config's
   [early_stage2_max_weeks]. *)
let _config : Screener.config =
  { Screener.default_config with early_stage2_max_weeks = 12 }

let _stage stage : Stage.result =
  {
    stage;
    ma_value = 97.5;
    ma_direction = Weinstein_types.Rising;
    ma_slope_pct = 0.01;
    transition = None;
    above_ma_count = 9;
  }

let _analysis
    ?(stage = Weinstein_types.Stage2 { weeks_advancing = 9; late = false })
    ?(rs_trend = Weinstein_types.Bullish_crossover)
    ?(quality = Weinstein_types.Virgin_territory) ticker : Stock_analysis.t =
  {
    ticker;
    stage = _stage stage;
    rs =
      Some
        {
          current_rs = 1.05;
          current_normalized = 1.31;
          trend = rs_trend;
          history = [];
        };
    volume =
      Some
        {
          confirmation = Weinstein_types.Strong 2.4;
          event_volume = 2400;
          avg_volume = 1000.0;
          volume_ratio = 2.4;
        };
    resistance =
      Some
        {
          quality;
          breakout_price = 100.0;
          zones_above = [];
          nearest_zone = None;
        };
    support = None;
    breakout_price = Some 100.0;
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

let _sector : Screener.sector_context =
  {
    sector_name = "Technology";
    rating = Strong;
    stage = Weinstein_types.Stage2 { weeks_advancing = 9; late = false };
  }

let _long_parts analysis =
  Screener.long_score_components
    ~early_stage2_max_weeks:_config.early_stage2_max_weeks
    ~weights:_config.weights ~sector:_sector analysis

let _sum parts = List.sum (module Int) parts ~f:snd

(* A candidate whose [score] is what the cascade would have computed for it, so
   "the parts sum to the score" is a real check, not an identity. *)
let _candidate ?(side = Trading_base.Types.Long) analysis :
    Screener.scored_candidate =
  let score =
    match side with
    | Trading_base.Types.Long ->
        fst
          (Screener.score_long
             ~early_stage2_max_weeks:_config.early_stage2_max_weeks
             ~weights:_config.weights ~sector:_sector analysis)
    | Trading_base.Types.Short ->
        fst
          (Screener.score_short ~weights:_config.weights ~sector:_sector
             analysis)
  in
  {
    ticker = analysis.Stock_analysis.ticker;
    analysis;
    sector = _sector;
    side;
    grade = Weinstein_types.A;
    score;
    suggested_entry = 100.0;
    suggested_stop = 92.0;
    risk_pct = 0.08;
    swing_target = None;
    rationale = [];
  }

let _macro : Macro.result =
  {
    index_stage =
      _stage (Weinstein_types.Stage2 { weeks_advancing = 9; late = false });
    indicators = [];
    trend = Weinstein_types.Bullish;
    breadth_state = Weinstein_types.Bullish_breadth;
    confidence = 0.8;
    regime_changed = false;
    rationale = [];
  }

let _entry_event (candidate : Screener.scored_candidate) ~alternatives :
    AR.entry_event =
  {
    position_id = "AAAA-wein-1";
    candidate;
    macro = _macro;
    current_date = _as_of;
    close_at_decision = Some 99.0;
    adjusted_close_at_decision = Some 99.0;
    installed_stop = 92.0;
    stop_floor_kind = AR.Buffer_fallback;
    split_safe_basis = AR.Flag_off;
    shares = 100;
    initial_position_value = 10_000.0;
    initial_risk_dollars = 800.0;
    sized_down_wide_stop = false;
    entry_anchor = Screener.entry_anchor_kind candidate;
    freshness_basis = Weinstein_strategy.Entry_freshness.Ma_cross;
    triple_confirmation =
      {
        breakout_volume_multiple = None;
        rs_zero_cross = false;
        in_base_advance_pct = None;
      };
    alternatives;
  }

let _recorder ?screening_config ?candidate_log trade_audit =
  Backtest.Trade_audit_recorder.of_collector ?screening_config ?candidate_log
    ~trade_audit
    ~force_liquidation_log:(Backtest.Force_liquidation_log.create ())
    ()

(* The one entry decision an entry event records. *)
let _recorded_entry ?screening_config event =
  let trade_audit = TA.create () in
  (_recorder ?screening_config trade_audit).record_entry event;
  match TA.get_audit_records trade_audit with
  | [ r ] -> r.TA.entry
  | rs ->
      assert_failure
        (sprintf "expected 1 audit record, got %d" (List.length rs))

(* ------------------------------------------------------------------ *)
(* Trade audit                                                         *)
(* ------------------------------------------------------------------ *)

let _funded_analysis = _analysis "AAAA"
let _alt_analysis = _analysis ~quality:Weinstein_types.Clean "BBBB"

(** The funded row and its near-miss both carry the screener's decomposition
    under the recorder's config — including the "Early Stage2" part only the
    config's 12-week window grants — and each sums to its row's score. *)
let test_audit_rows_carry_the_score_parts _ =
  let event =
    _entry_event
      (_candidate _funded_analysis)
      ~alternatives:
        [
          {
            AR.candidate = _candidate _alt_analysis;
            reason = AR.Insufficient_cash;
          };
        ]
  in
  assert_that
    (_recorded_entry ~screening_config:_config event)
    (all_of
       [
         field
           (fun (e : TA.entry_decision) -> e.cascade_score_components)
           (equal_to (_long_parts _funded_analysis));
         field
           (fun (e : TA.entry_decision) ->
             ( _sum e.cascade_score_components,
               List.exists e.cascade_score_components ~f:(fun (l, _) ->
                   String.equal l "Early Stage2") ))
           (equal_to ((_candidate _funded_analysis).score, true));
         field
           (fun (e : TA.entry_decision) ->
             List.map e.alternatives_considered
               ~f:(fun (a : TA.alternative_candidate) ->
                 (a.score_components, _sum a.score_components)))
           (elements_are
              [
                equal_to
                  (_long_parts _alt_analysis, (_candidate _alt_analysis).score);
              ]);
       ])

(** Without a scoring config the recorder writes the pre-B1 shape: no parts on
    the funded row or its near-misses. *)
let test_no_config_leaves_the_parts_empty _ =
  let event =
    _entry_event
      (_candidate _funded_analysis)
      ~alternatives:
        [
          {
            AR.candidate = _candidate _alt_analysis;
            reason = AR.Insufficient_cash;
          };
        ]
  in
  assert_that (_recorded_entry event)
    (all_of
       [
         field
           (fun (e : TA.entry_decision) -> e.cascade_score_components)
           (equal_to []);
         field
           (fun (e : TA.entry_decision) ->
             List.concat_map e.alternatives_considered
               ~f:(fun (a : TA.alternative_candidate) -> a.score_components))
           (equal_to []);
       ])

(** A short candidate's parts come from the short-side scoring, not the long
    one: an early Stage 4 scores "Early Stage4", which the long side has no
    signal for. *)
let test_short_parts_use_the_short_scoring _ =
  let analysis =
    _analysis
      ~stage:(Weinstein_types.Stage4 { weeks_declining = 2 })
      ~rs_trend:Weinstein_types.Negative_declining "SSSS"
  in
  let candidate = _candidate ~side:Trading_base.Types.Short analysis in
  assert_that
    (_recorded_entry ~screening_config:_config
       (_entry_event candidate ~alternatives:[]))
    (field
       (fun (e : TA.entry_decision) ->
         ( e.cascade_score_components,
           _sum e.cascade_score_components,
           List.exists e.cascade_score_components ~f:(fun (l, _) ->
               String.equal l "Early Stage4") ))
       (equal_to
          ( Screener.short_score_components ~weights:_config.weights
              ~sector:_sector analysis,
            candidate.score,
            true )))

(* ------------------------------------------------------------------ *)
(* Candidate log                                                        *)
(* ------------------------------------------------------------------ *)

let _diagnostics : Screener.cascade_diagnostics =
  {
    total_stocks = 2;
    candidates_after_held = 2;
    macro_trend = Weinstein_types.Bullish;
    long_macro_admitted = 2;
    long_breakout_admitted = 2;
    long_failed_breakout_dropped = 0;
    long_sector_admitted = 2;
    long_grade_admitted = 2;
    long_top_n_admitted = 1;
    short_macro_admitted = 0;
    short_breakdown_admitted = 0;
    short_sector_admitted = 0;
    short_rs_hard_gate_admitted = 0;
    short_grade_admitted = 0;
    short_top_n_admitted = 0;
  }

(* The one week a cascade event records under capture, with the config. *)
let _recorded_week ~drops ~candidates =
  let c = CL.create () in
  (_recorder ~screening_config:_config ~candidate_log:c (TA.create ()))
    .record_cascade_summary
    {
      date = _as_of;
      diagnostics = _diagnostics;
      breadth_state = Weinstein_types.Bullish_breadth;
      entered = 0;
      candidates;
      drops;
      decisions = [];
      long_cash_left_pct = None;
      long_resting_reserved_pct = None;
    };
  match CL.weeks c with
  | [ w ] -> w.candidates
  | ws -> assert_failure (sprintf "expected 1 week, got %d" (List.length ws))

let _drop analysis ~(phase : Screener.cascade_phase) : AR.cascade_drop =
  let c = _candidate analysis in
  {
    analysis;
    sector = _sector;
    side = Trading_base.Types.Long;
    outcome =
      { ticker = c.ticker; phase; score = c.score; grade = Weinstein_types.A };
    top_n = None;
  }

let _signals_of (x : CL.candidate) =
  ( x.symbol,
    x.signals.score_components,
    _sum x.signals.score_components,
    x.signals.rs_trend,
    x.signals.resistance_quality )

(** Cascade (G2) rows — the kept [Admitted] name and the cut [Dropped_at_top_n]
    one — carry the parts (summing to the row's score), the RS trend and the
    resistance grade. *)
let test_cascade_rows_carry_parts_and_inputs _ =
  let cut =
    _analysis ~rs_trend:Weinstein_types.Positive_rising
      ~quality:Weinstein_types.Moderate_resistance "BBBB"
  in
  assert_that
    (_recorded_week ~candidates:[]
       ~drops:
         [
           _drop _funded_analysis ~phase:Admitted;
           _drop cut ~phase:Dropped_at_top_n;
         ])
    (elements_are
       [
         field _signals_of
           (equal_to
              ( "AAAA",
                _long_parts _funded_analysis,
                (_candidate _funded_analysis).score,
                Some Weinstein_types.Bullish_crossover,
                Some Weinstein_types.Virgin_territory ));
         field _signals_of
           (equal_to
              ( "BBBB",
                _long_parts cut,
                (_candidate cut).score,
                Some Weinstein_types.Positive_rising,
                Some Weinstein_types.Moderate_resistance ));
       ])

(** Entry-walk (G1) rows — the fallback when no cascade trace was captured —
    carry the same three things, read off the near-miss's own analysis. *)
let test_entry_walk_rows_carry_parts_and_inputs _ =
  assert_that
    (_recorded_week ~drops:[]
       ~candidates:
         [
           {
             AR.candidate = _candidate _alt_analysis;
             reason = AR.Insufficient_cash;
           };
         ])
    (elements_are
       [
         field _signals_of
           (equal_to
              ( "BBBB",
                _long_parts _alt_analysis,
                (_candidate _alt_analysis).score,
                Some Weinstein_types.Bullish_crossover,
                Some Weinstein_types.Clean ));
       ])

(* ------------------------------------------------------------------ *)
(* On-disk shape                                                        *)
(* ------------------------------------------------------------------ *)

let _bare_signals : CL.signals =
  CL.signals_of_analysis
    ~analysis:{ (_analysis "ZZZZ") with rs = None; resistance = None }
    ~sector_name:"Technology" ~score:0 ~grade:Weinstein_types.F
    ~score_components:[]

let _mentions sexp names =
  List.map names ~f:(fun substring ->
      String.is_substring (Sexp.to_string sexp) ~substring)

(** The three fields are omitted when empty, so a row with no parts and no RS /
    resistance analysis serialises as the pre-B1 writer did. *)
let test_empty_fields_are_omitted _ =
  assert_that
    (_mentions
       (CL.sexp_of_signals _bare_signals)
       [ "score_components"; "rs_trend"; "resistance_quality" ])
    (equal_to [ false; false; false ])

(** A populated row round-trips through the sexp, parts and all. *)
let test_populated_signals_round_trip _ =
  let signals =
    CL.signals_of_analysis ~analysis:_funded_analysis ~sector_name:"Technology"
      ~score:(_candidate _funded_analysis).score ~grade:Weinstein_types.A
      ~score_components:(_long_parts _funded_analysis)
  in
  assert_that
    (CL.signals_of_sexp (CL.sexp_of_signals signals))
    (equal_to signals)

(** A row written before the fields existed still parses, with them empty. *)
let test_parses_pre_b1_signals _ =
  let legacy =
    Sexp.of_string
      {|((score 71) (grade A) (stage (Stage2 (weeks_advancing 9) (late false)))
         (weeks_advancing (9)) (rs_value (1.31)) (volume_ratio (2.4))
         (sector_name Technology))|}
  in
  assert_that
    (CL.signals_of_sexp legacy)
    (all_of
       [
         field (fun (s : CL.signals) -> s.score_components) (equal_to []);
         field (fun (s : CL.signals) -> s.rs_trend) is_none;
         field (fun (s : CL.signals) -> s.resistance_quality) is_none;
       ])

let suite =
  "Score_components_log"
  >::: [
         "audit rows carry the score parts"
         >:: test_audit_rows_carry_the_score_parts;
         "no config leaves the parts empty"
         >:: test_no_config_leaves_the_parts_empty;
         "short parts use the short scoring"
         >:: test_short_parts_use_the_short_scoring;
         "cascade rows carry parts and inputs"
         >:: test_cascade_rows_carry_parts_and_inputs;
         "entry-walk rows carry parts and inputs"
         >:: test_entry_walk_rows_carry_parts_and_inputs;
         "empty fields are omitted" >:: test_empty_fields_are_omitted;
         "populated signals round-trip" >:: test_populated_signals_round_trip;
         "parses pre-B1 signals" >:: test_parses_pre_b1_signals;
       ]

let () = run_test_tt_main suite
