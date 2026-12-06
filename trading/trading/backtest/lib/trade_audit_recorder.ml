(** Backtest-side recorder: drains strategy events into a {!Trade_audit.t}
    collector. See [trade_audit_recorder.mli]. *)

open Core
module AR = Weinstein_strategy.Audit_recorder

(* Enum hops live in [Trade_audit_enum_hops] (file-length split). *)
let _stop_floor_kind_of_event = Trade_audit_enum_hops.stop_floor_kind_of_event
let _split_safe_basis_of_event = Trade_audit_enum_hops.split_safe_basis_of_event
let _skip_reason_of_event = Trade_audit_enum_hops.skip_reason_of_event

(* PR-5 schema hops. Same discipline as [Trade_audit_enum_hops]: written
   out per-constructor rather than cast, so a new upstream constructor fails the
   build here — the last point before [trade_audit.sexp] where a dropped value
   would become invisible. *)
let _fill_volume_of_confirmation :
    Volume.breakout_confirmation option -> Ticket_lifecycle.fill_volume_verdict
    = function
  | None -> Ticket_lifecycle.No_verdict
  | Some (Volume.Spike ratio) -> Ticket_lifecycle.Confirmed_spike ratio
  | Some (Volume.Buildup multiple) ->
      Ticket_lifecycle.Confirmed_buildup multiple
  | Some (Volume.Unconfirmed { spike_ratio; buildup_multiple }) ->
      Ticket_lifecycle.Unconfirmed { spike_ratio; buildup_multiple }

let _fill_volume_outcome_of_event :
    AR.fill_volume_outcome -> Ticket_lifecycle.fill_volume_outcome = function
  | Ejected -> Ticket_lifecycle.Ejected
  | Skipped_other_exit -> Ticket_lifecycle.Skipped_other_exit
  | Held -> Ticket_lifecycle.Held

(* The verdict and the outcome travel together: the eject population is narrower
   than the audit population, so a verdict alone cannot say what happened. *)
let _fill_volume_check_of_event (e : AR.fill_volume_event) :
    Ticket_lifecycle.fill_volume_check =
  {
    verdict = _fill_volume_of_confirmation e.confirmation;
    outcome = _fill_volume_outcome_of_event e.outcome;
  }

let _freshness_basis_of_event :
    Weinstein_strategy.Entry_freshness.basis ->
    Ticket_lifecycle.entry_freshness_basis = function
  | Ma_cross -> Ticket_lifecycle.Ma_cross
  | Range_top_breakout -> Ticket_lifecycle.Range_top_breakout

let _triple_confirmation_of_event
    (t : Weinstein_strategy.Entry_ticket_tags.triple_confirmation) :
    Ticket_lifecycle.triple_confirmation =
  {
    breakout_volume_multiple = t.breakout_volume_multiple;
    rs_zero_cross = t.rs_zero_cross;
    in_base_advance_pct = t.in_base_advance_pct;
  }

(** The placement-time half of the lifecycle record. The resolution half
    ([fill_volume], [cancel], [ticket_age_weeks_at_fill]) is unknowable at
    placement and is merged in later — by {!Trade_audit.record_fill_volume} /
    {!Trade_audit.record_transitions} at drain time and by
    {!Execution_faithfulness.enrich} at the runner. *)
let _ticket_lifecycle_of_event (e : AR.entry_event) : Ticket_lifecycle.t =
  {
    placement_date = e.current_date;
    cancel = None;
    ticket_age_weeks_at_fill = None;
    fill_volume = None;
    freshness_basis = _freshness_basis_of_event e.freshness_basis;
    entry_anchor =
      Some (Trade_audit_enum_hops.entry_anchor_of_kind e.entry_anchor);
    sized_down_wide_stop = e.sized_down_wide_stop;
    triple_confirmation = _triple_confirmation_of_event e.triple_confirmation;
    reissued_from = None;
    cash_rejection = None;
  }

(** [weeks_advancing] for a [Stage2] classification, [None] otherwise. Surfaced
    on the near-miss so the audit need not re-derive it from [stage]. *)
let _weeks_advancing_of_stage : Weinstein_types.stage -> int option = function
  | Stage2 { weeks_advancing; _ } -> Some weeks_advancing
  | Stage1 _ | Stage3 _ | Stage4 _ -> None

(** The screener's own [(label, points)] decomposition of a candidate's score
    under [screening_config]'s weights — the same signal lists the cascade
    summed into [score] (never re-derived here). [[]] without a config. *)
let _score_parts (screening_config : Screener.config option) :
    Candidate_log.score_parts =
 fun ~side ~sector analysis ->
  match screening_config with
  | None -> []
  | Some sc -> (
      match side with
      | Trading_base.Types.Long ->
          Screener.long_score_components
            ~early_stage2_max_weeks:sc.early_stage2_max_weeks
            ~weights:sc.weights ~sector analysis
      | Trading_base.Types.Short ->
          Screener.short_score_components ~weights:sc.weights ~sector analysis)

let _parts_of_candidate ~score_parts (cand : Screener.scored_candidate) =
  score_parts ~side:cand.side ~sector:cand.sector cand.analysis

(** Project a near-miss into a {!Trade_audit.alternative_candidate}, sourcing
    the same decision-time features the funded {!_entry_decision_of_event} reads
    from the candidate's [Screener.scored_candidate]. [score_components] is the
    same decomposition the funded path's [cascade_score_components] carries. *)
let _alternative_of_event ~score_parts (alt : AR.alternative_input) :
    Trade_audit.alternative_candidate =
  let cand = alt.candidate in
  let analysis = cand.analysis in
  {
    symbol = cand.ticker;
    side = cand.side;
    score = cand.score;
    grade = cand.grade;
    reason_skipped = _skip_reason_of_event alt.reason;
    stage = analysis.stage.stage;
    weeks_advancing = _weeks_advancing_of_stage analysis.stage.stage;
    rs_value =
      Option.map analysis.rs ~f:(fun (r : Rs.result) -> r.current_normalized);
    volume_ratio =
      Option.map analysis.volume ~f:(fun (v : Volume.result) -> v.volume_ratio);
    sector_name = cand.sector.sector_name;
    score_components = _parts_of_candidate ~score_parts cand;
  }

(** Translate one {!AR.entry_event} into a {!Trade_audit.entry_decision}. Pure
    projection — every field is derived from the event (and the score parts from
    the run's scoring config). *)
let _entry_decision_of_event ~score_parts (e : AR.entry_event) :
    Trade_audit.entry_decision =
  let cand = e.candidate in
  let analysis = cand.analysis in
  {
    symbol = cand.ticker;
    entry_date = e.current_date;
    position_id = e.position_id;
    macro_trend = e.macro.trend;
    macro_confidence = e.macro.confidence;
    macro_indicators = e.macro.indicators;
    stage = analysis.stage.stage;
    ma_direction = analysis.stage.ma_direction;
    ma_slope_pct = analysis.stage.ma_slope_pct;
    rs_trend = Option.map analysis.rs ~f:(fun (r : Rs.result) -> r.trend);
    rs_value =
      Option.map analysis.rs ~f:(fun (r : Rs.result) -> r.current_normalized);
    volume_quality =
      Option.map analysis.volume ~f:(fun (v : Volume.result) -> v.confirmation);
    volume_ratio =
      Option.map analysis.volume ~f:(fun (v : Volume.result) -> v.volume_ratio);
    resistance_quality =
      Option.map analysis.resistance ~f:(fun (r : Resistance.result) ->
          r.quality);
    support_quality =
      Option.map analysis.support ~f:(fun (s : Support.result) -> s.quality);
    sector_name = cand.sector.sector_name;
    sector_rating = cand.sector.rating;
    cascade_score = cand.score;
    cascade_grade = cand.grade;
    cascade_score_components = _parts_of_candidate ~score_parts cand;
    cascade_rationale = cand.rationale;
    side = cand.side;
    suggested_entry = cand.suggested_entry;
    close_at_decision = e.close_at_decision;
    adjusted_close_at_decision = e.adjusted_close_at_decision;
    ma_value = Some analysis.stage.ma_value;
    local_range_top = analysis.local_range_top;
    screener_proxy_stop = cand.suggested_stop;
    installed_stop = e.installed_stop;
    stop_floor_kind = _stop_floor_kind_of_event e.stop_floor_kind;
    split_safe_basis = _split_safe_basis_of_event e.split_safe_basis;
    risk_pct = cand.risk_pct;
    initial_position_value = e.initial_position_value;
    initial_risk_dollars = e.initial_risk_dollars;
    ticket_lifecycle = Some (_ticket_lifecycle_of_event e);
    alternatives_considered =
      List.map e.alternatives ~f:(_alternative_of_event ~score_parts);
  }

(** Translate one {!AR.exit_event} into a {!Trade_audit.exit_decision}.

    [max_favorable_excursion_pct] / [max_adverse_excursion_pct] are now computed
    at exit-capture time (over the hold's weekly-bar high/low vs entry price)
    and threaded through verbatim. The remaining during-hold counters
    ([weeks_macro_was_bearish], [weeks_stage_left_2]) still require per-step
    instrumentation through the simulator's step stream and stay at [0] until a
    follow-up wires them. The state-at-decision fields (macro / stage / rs /
    distance_from_ma) are populated from the strategy's snapshot captured at the
    moment the [TriggerExit] fired. *)
let _exit_decision_of_event (e : AR.exit_event) : Trade_audit.exit_decision =
  {
    symbol = e.symbol;
    exit_date = e.exit_date;
    position_id = e.position_id;
    exit_trigger = Stop_log.exit_trigger_of_reason e.exit_reason;
    macro_trend_at_exit = e.macro_trend_at_exit;
    macro_confidence_at_exit = e.macro_confidence_at_exit;
    stage_at_exit = e.stage_at_exit;
    rs_trend_at_exit = e.rs_trend_at_exit;
    distance_from_ma_pct = e.distance_from_ma_pct;
    max_favorable_excursion_pct = e.max_favorable_excursion_pct;
    max_adverse_excursion_pct = e.max_adverse_excursion_pct;
    weeks_macro_was_bearish = 0;
    weeks_stage_left_2 = 0;
  }

(** Translate one {!AR.cascade_event} into a {!Trade_audit.cascade_summary}.
    Pure projection — copies the screener's diagnostic counts verbatim and adds
    the strategy-side [entered] count. *)
let _cascade_summary_of_event (e : AR.cascade_event) :
    Trade_audit.cascade_summary =
  let d = e.diagnostics in
  {
    date = e.date;
    total_stocks = d.total_stocks;
    candidates_after_held = d.candidates_after_held;
    macro_trend = d.macro_trend;
    breadth_state = e.breadth_state;
    long_macro_admitted = d.long_macro_admitted;
    long_breakout_admitted = d.long_breakout_admitted;
    long_sector_admitted = d.long_sector_admitted;
    long_grade_admitted = d.long_grade_admitted;
    long_top_n_admitted = d.long_top_n_admitted;
    short_macro_admitted = d.short_macro_admitted;
    short_breakdown_admitted = d.short_breakdown_admitted;
    short_sector_admitted = d.short_sector_admitted;
    short_rs_hard_gate_admitted = d.short_rs_hard_gate_admitted;
    short_grade_admitted = d.short_grade_admitted;
    short_top_n_admitted = d.short_top_n_admitted;
    entered = e.entered;
    decisions =
      List.map e.decisions ~f:Trade_audit_enum_hops.weekly_decision_of_event;
  }

(** One cascade event as a [candidates.sexp] week. The near-miss projection is
    {!_alternative_of_event}, the one [trade_audit.sexp] uses, so the two cannot
    disagree about a candidate's signals; the G2 rows ride through untranslated
    ({!Candidate_log.week_of} owns the on-disk mapping and supersede rule). *)
let _candidate_week_of ~score_parts (e : AR.cascade_event) =
  let alternative (alt : AR.alternative_input) =
    (_alternative_of_event ~score_parts alt, alt.candidate.analysis)
  in
  Candidate_log.week_of ~score_parts ~date:e.date
    ~alternatives:(List.map e.candidates ~f:alternative)
    ~drops:e.drops ~tickets_placed:e.entered
    ~long_cash_left_pct:e.long_cash_left_pct
    ~long_resting_reserved_pct:e.long_resting_reserved_pct ()

let _record_candidate_week ~score_parts ~candidate_log e =
  Option.iter candidate_log ~f:(fun c ->
      Candidate_log.record c (_candidate_week_of ~score_parts e))

(* Issue #2974: the entry-decision event is the only place the Weinstein
   strategy's installed initial stop surfaces (the simulator's [EntryComplete]
   carries none), so book it on the stop log as the position's initial stop. *)
let _record_installed_stop ~stop_log (e : AR.entry_event) =
  Option.iter stop_log ~f:(fun log ->
      let cand = e.candidate in
      Stop_log.record_installed_stop log ~position_id:e.position_id
        ~symbol:cand.ticker ~level:e.installed_stop)

(* Issue #2974: a stop move no transition carries (the [Entered_tightening]
   install) — counted on the stop log like an [UpdateRiskParams]. *)
let _record_stop_move ~stop_log (e : AR.stop_move_event) =
  Option.iter stop_log ~f:(fun log ->
      Stop_log.record_stop_move log ~position_id:e.position_id
        ~level:e.stop_level)

(* Issue #3075: the stop machine's own level, so the stop log follows what the
   machine enforces (a split rescale of a resting ticket or a held position
   reaches no transition). [trade_audit] records the decision as before. *)
let _record_stop_decision ~trade_audit ~stop_log
    (d : Weinstein_stops.Stop_decision.t) =
  Trade_audit.record_stop_decision trade_audit d;
  Option.iter stop_log ~f:(fun log ->
      Stop_log.record_stop_decision log ~position_id:d.position_id
        ~stop_before:d.stop_before ~stop_after:d.stop_after
        ~tighten_trigger:d.tighten_trigger)

(* #2989: copy the original placement row forward under the re-issued id, and
   book its installed stop there too (the re-issue re-installs the same plan). *)
let _record_reissue ~trade_audit ~stop_log (e : AR.reissue_event) =
  let copy =
    Trade_audit.record_reissue trade_audit ~position_id:e.reissued_position_id
      ~original_position_id:e.original_position_id ~reissue_date:e.reissue_date
  in
  Option.iter (Option.both stop_log copy) ~f:(fun (log, entry) ->
      Stop_log.record_installed_stop log ~position_id:e.reissued_position_id
        ~symbol:entry.symbol ~level:entry.installed_stop)

let of_collector ?candidate_log ?stop_log ?screening_config
    ~(trade_audit : Trade_audit.t)
    ~(force_liquidation_log : Force_liquidation_log.t) () : AR.t =
  let score_parts = _score_parts screening_config in
  {
    capture_candidates = Option.is_some candidate_log;
    record_entry =
      (fun event ->
        Trade_audit.record_entry trade_audit
          (_entry_decision_of_event ~score_parts event);
        _record_installed_stop ~stop_log event);
    record_exit =
      (fun event ->
        Trade_audit.record_exit trade_audit (_exit_decision_of_event event));
    record_cascade_summary =
      (fun event ->
        Trade_audit.record_cascade_summary trade_audit
          (_cascade_summary_of_event event);
        _record_candidate_week ~score_parts ~candidate_log event);
    record_force_liquidation =
      Force_liquidation_log.record force_liquidation_log;
    record_fill_volume =
      (fun (event : AR.fill_volume_event) ->
        Trade_audit.record_fill_volume trade_audit
          ~position_id:event.position_id
          (_fill_volume_check_of_event event));
    record_stop_move = _record_stop_move ~stop_log;
    record_reissue = _record_reissue ~trade_audit ~stop_log;
    record_stop_decision = _record_stop_decision ~trade_audit ~stop_log;
    record_stop_split =
      (fun ~position_id ~factor ->
        (* #3127: rescale the stop columns by the machine's split factor *)
        Option.iter stop_log
          ~f:(Stop_log.record_stop_split ~position_id ~factor));
  }
