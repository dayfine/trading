(** The weekly-pick candidate's initial stop, placed by the backtest entry
    walk's own stop check (issue #3726, stop parity).

    {!Screener.scored_candidate.suggested_stop} is a flat percentage below the
    entry: the pure screener has no daily bars. The backtest never installs that
    proxy; its entry walk asks {!Weinstein_strategy.entry_stop_check} (i.e.
    [Entry_walk.stop_check]) for the stop, which reads every entry-path stop
    knob in the strategy config: the E-anchored trigger, the entry-base
    re-anchor ([stop_anchor_at_entry_base]), the continuation pullback low, the
    minimum stop distance and the uncapped-trigger gate entry. Before #3726 the
    generator called the bare support-floor primitive instead, so under the
    record profile (which arms [stop_anchor_at_entry_base]) the live ticket's
    stop could differ from the one the backtest would install for the same
    candidate.

    Only the stop value changes here. The check's gate decision is acted on by
    {!Record_skip_gate}, which the generator feeds the same {!check}. *)

val check :
  config:Weinstein_strategy.config ->
  macro:Macro.result ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Core.Date.t ->
  Screener.scored_candidate ->
  Weinstein_strategy.Entry_stop_check.t
(** The walk's stop check for one candidate, run as {!apply} documents (the
    E-anchored trigger flags forced on, every other knob from [config]). Pure.
*)

val apply_check :
  Weinstein_strategy.Entry_stop_check.t ->
  Weinstein_snapshot.Weekly_snapshot.candidate ->
  Weinstein_snapshot.Weekly_snapshot.candidate
(** The stop half of {!apply}, given the {!check} already computed. *)

val apply :
  config:Weinstein_strategy.config ->
  macro:Macro.result ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Core.Date.t ->
  Screener.scored_candidate ->
  Weinstein_snapshot.Weekly_snapshot.candidate ->
  Weinstein_snapshot.Weekly_snapshot.candidate
(** [apply ~config ~macro ~bar_reader ~as_of scored candidate] is [candidate]
    (the display row built from [scored]) with [stop] set to the stop
    {!Weinstein_strategy.entry_stop_check} places for [scored] on [config] and
    [macro] at [as_of] ([Weinstein_stops.get_stop_level] of [stops.placed]), and
    [stop_is_structural] true iff that stop's [placed_kind] is [Support_floor].
    A stop the entry-base re-anchor moved off a too-deep floor is reported as
    not structural, as the backtest's audit records it.

    {b Trigger.} The check runs with [sim_entry_trigger_at_suggested] and
    [enable_sim_entry_stoplimit] both set, whatever [config] says: the live
    ticket is always a buy-stop resting at [scored.suggested_entry] (E), which
    is exactly the backtest's E-anchored ticket, so the stop is placed at E (the
    ticket's printed entry) and never at the latest close. Under the record
    profile both flags are already on, so this changes nothing there; with them
    off the walk would measure from the latest close, and on a candidate that
    has run above E that can put a long stop above the printed entry. The other
    knobs are read from [config] as given.

    No resident daily bar for the symbol at [as_of] (the check's
    [decision_bar = None]): [candidate] is returned unchanged, so [stop] stays
    the screener's proxy and [stop_is_structural] is untouched. Pure. *)
