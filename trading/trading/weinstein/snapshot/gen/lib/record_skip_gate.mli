(** Removes from the weekly picks every candidate the record would not place
    (issue #3726, stop parity PR 2), and says why.

    {!Entry_stop_overlay} already sets each candidate's stop from the backtest
    entry walk's own check ({!Weinstein_strategy.entry_stop_check}). That check
    also decides whether the walk would enter at all: [Lacks_structural_stop]
    (the stop is the automatic-percentage fallback and the profile sets
    [require_structural_stop]) or [Width Drop] (the stop sits further from entry
    than the width gate admits) both end in a skip in the backtest. A live
    ticket for such a candidate is one the record never places, so it is listed
    unsized instead.

    One more case is checked first and takes precedence: a long whose stop is at
    or above entry, or a short whose stop is at or below it. Its order would be
    unprotected or exit at once, so it must never be emitted sized, whatever the
    walk's gates said.

    A candidate with no daily bar at the as-of date gets no walk verdict (the
    check had nothing to decide on), so the record could not place it either: it
    is listed unsized too, after the wrong-side check and before the walk's
    gates (user decision on #3747).

    [Width Admit] and [Width Admit_sized_down] stay sized. The walk sizes
    [Admit_sized_down] exactly as [Admit] (fixed-risk sizing off the installed
    stop; the outcome only tags the entry), so the generator's sizing already
    mirrors it.

    Every threshold comes from the profile's strategy config through the check
    and {!drop_threshold}; longs and shorts are treated alike. Pure. *)

open Weinstein_snapshot

type walk_verdict = {
  decision : Weinstein_strategy.Entry_stop_check.decision;
      (** What the walk's two pre-sizing gates decided. *)
  distance_pct : float;
      (** The entry-to-stop distance (fraction of entry) the deciding gate read:
          the width gate's [gate_distance_pct] for a [Width] outcome, the placed
          stop's distance for [Lacks_structural_stop]. *)
}
(** The part of {!Weinstein_strategy.Entry_stop_check.t} this gate reads. *)

val verdict_of_check :
  Weinstein_strategy.Entry_stop_check.t -> walk_verdict option
(** The check's verdict, or [None] when it had no daily bar to decide on
    ([decision_bar = None]). With no bar {!Entry_stop_overlay} leaves the
    screener's stop in place; {!skip_of} then skips the candidate as
    ["no daily bar"] unless its stop is on the wrong side of entry. *)

val drop_threshold : Weinstein_strategy.config -> float
(** The stop distance above which the width gate drops, from the config's
    [stops_config.max_stop_distance_pct] and stop-width policy
    ({!Weinstein_strategy.Stop_width_mode.drop_threshold}). Quoted as [N] in the
    ["stop > N% from entry"] reason. *)

val skip_of :
  drop_threshold:float ->
  side:[ `Long | `Short ] ->
  walk_verdict option ->
  Weekly_snapshot.candidate ->
  Weekly_snapshot.screened_skip option
(** [Some skip] when the record would not place [candidate], with reason, in
    precedence order:
    + ["stop on wrong side of entry"]: long [stop >= entry], short
      [stop <= entry];
    + ["no daily bar"]: no walk verdict ([None]), distance
      [|stop - entry| / entry];
    + ["fallback stop"]: [Lacks_structural_stop];
    + ["stop > N% from entry"]: [Width Drop], [N] = [drop_threshold] in percent.

    [None] otherwise ([Width Admit] / [Width Admit_sized_down]: the candidate
    stays sized). *)

val partition :
  drop_threshold:float ->
  side:[ `Long | `Short ] ->
  (walk_verdict option * Weekly_snapshot.candidate) list ->
  Weekly_snapshot.candidate list * Weekly_snapshot.screened_skip list
(** [(kept, skipped)] by {!skip_of}, each in input order. *)

val screen :
  config:Weinstein_strategy.config ->
  macro:Macro.result ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Core.Date.t ->
  to_candidate:(Screener.scored_candidate -> Weekly_snapshot.candidate) ->
  side:[ `Long | `Short ] ->
  Screener.scored_candidate list ->
  Weekly_snapshot.candidate list * Weekly_snapshot.screened_skip list
(** One side of the generator's candidate pass: each screened candidate's
    display row ([to_candidate]) with the walk-placed stop
    ({!Entry_stop_overlay.check} + {!Entry_stop_overlay.apply_check}, so the
    stop and the verdict come from one check), then {!partition} at
    {!drop_threshold}[ config]. *)
