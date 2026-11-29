(** Recompute an already-held position's stop from real bar history, via the
    same primitive the live strategy uses at fill / hold time
    ({!Weinstein_stops.compute_initial_stop_with_floor}).

    {1 Background (issue #2084 Finding 2, #3726)}

    {!Screener.scored_candidate.suggested_stop} is a flat percentage below entry
    — the pure screener has no daily bar access. This module once also held a
    [for_candidate] overlay that recomputed a weekly-pick candidate's stop with
    the bare primitive; since #3726 the generator instead calls the backtest
    entry walk's own check ({!Weinstein_strategy.entry_stop_check}), so the
    candidate stop carries every entry-path stop knob the backtest applies
    (entry-base anchor, continuation pullback low, minimum distance, gate
    entry). Only the held-position recompute remains here. *)

val for_held_long :
  stops_config:Weinstein_stops.config ->
  initial_stop_buffer:float ->
  entry_price:float ->
  bars:Types.Daily_price.t list ->
  as_of:Core.Date.t ->
  float option
(** [for_held_long ~stops_config ~initial_stop_buffer ~entry_price ~bars ~as_of]
    returns this week's recomputed Weinstein support-floor stop for a held long,
    shown beside the trader's current stop so the reader sees the delta. [None]
    when [bars] is empty (no bars to derive a floor from) — reuses the existing
    stop primitive; no new stop logic. The full trailing state machine is not
    threaded here (deferred to a later phase). Always [Long] side — held
    positions are long-only in the current live strategy. *)
