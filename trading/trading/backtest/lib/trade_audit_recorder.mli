(** Construct a {!Weinstein_strategy.Audit_recorder.t} that drains every
    captured event into a {!Trade_audit.t} collector.

    The strategy library does not depend on Backtest, so the strategy emits raw
    events ({!Audit_recorder.entry_event} / [exit_event]) carrying the analysis
    values it has at decision time. This module is the backtest-side translator:
    it builds {!Trade_audit.entry_decision} / [exit_decision] records from the
    events and accumulates them into the collector. *)

val of_collector :
  ?candidate_log:Candidate_log.collector ->
  ?stop_log:Stop_log.t ->
  ?screening_config:Screener.config ->
  trade_audit:Trade_audit.t ->
  force_liquidation_log:Force_liquidation_log.t ->
  unit ->
  Weinstein_strategy.Audit_recorder.t
(** [of_collector ~trade_audit ~force_liquidation_log ()] returns a recorder
    bundle whose:
    - [record_entry] / [record_exit] / [record_cascade_summary] callbacks
      construct the corresponding {!Trade_audit} records from the strategy's
      events and route them into [trade_audit].
    - [record_force_liquidation] callback appends the event to
      [force_liquidation_log] verbatim — the event already carries every
      audit-relevant field.
    - [record_stop_decision] callback appends each stop decision to its
      position's row via {!Trade_audit.record_stop_decision} (issue #2977) — the
      decision record is already the on-disk shape, so no translation. Its
      [tighten_trigger] (Stage 3/4, MA flat or falling in Stage 2, ...) is
      therefore written to [trade_audit.sexp] on every tightened-state row.

    [?candidate_log] (issue #2490) is the opt-in per-week candidate sink. When
    [Some c], the returned bundle carries [capture_candidates = true], so the
    strategy populates [Audit_recorder.cascade_event.candidates] and
    [record_cascade_summary] additionally drains one {!Candidate_log.week} per
    screened Friday into [c] — including Fridays that funded nothing. When
    absent (the default), [capture_candidates] is [false], the strategy skips
    the projection, and this module's behaviour is bit-identical to the
    pre-#2490 recorder. The candidate weeks accumulate in their own collector
    rather than on [Trade_audit.t], so [trade_audit.sexp]'s on-disk shape does
    not move.

    [?screening_config] (scoring-axes plan, E0) is the run's screener config,
    read only for its scoring weights and [early_stage2_max_weeks]. When given,
    every candidate's score is broken into its parts with
    {!Screener.long_score_components} / {!Screener.short_score_components} — the
    same signal lists the cascade summed, so the parts sum to the row's score —
    and written to [entry_decision.cascade_score_components],
    [alternative_candidate.score_components] and, under capture, each
    {!Candidate_log.signals.score_components}. When absent all three stay [[]].
    Logging only: nothing the strategy reads changes.

    [?stop_log] (issue #2974) routes the two stop facts only the strategy knows
    into the per-trade stop log: [record_entry] additionally books the event's
    [installed_stop] via {!Stop_log.record_installed_stop} (the simulator's
    [EntryComplete] carries no stop), and [record_stop_move] feeds
    {!Stop_log.record_stop_move} (the [Entered_tightening] install, which emits
    no transition). [record_stop_decision] additionally feeds
    {!Stop_log.record_stop_decision} (issue #3075), so the log's [entry_stop] /
    [max_stop] / [exit_stop] follow the level the stop machine actually held —
    including a split rescale of a resting ticket or a held position, which no
    transition reports. It also carries the decision's tightening trigger onto
    [Stop_log.stop_info.tighten_trigger]. When absent, [record_stop_move] drops
    its events and [record_entry] / [record_stop_decision] touch only
    [trade_audit]. Either way [trade_audit] is fed exactly as before. *)
