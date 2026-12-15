(** The F2 re-screen predicate for a resting entry ticket, as one exported
    question (issue #3825).

    A symbol resting an unfilled entry ticket is held, so the cascade never
    screens it; the re-screen ({!Entry_ticket_ttl}, armed by
    [config.enable_entry_ticket_rescreen]) re-asks the cascade's own gates
    directly. Moved here unchanged from [Weinstein_strategy_screening] so the
    weekly picks generator's standing-ticket list asks the identical question
    the strategy asks, instead of a copy that could drift. *)

open Core

val survives_sector_filter :
  sector_map:(string, Screener.sector_context) Hashtbl.t ->
  symbol:string ->
  Stage.result ->
  bool
(** The cascade's sector pre-filter: [false] for a Stage-2 symbol in a [Weak]
    sector (longs) or a Stage-4 symbol in a [Strong] sector (shorts); [true]
    otherwise, including symbols absent from [sector_map] (the screener's
    [Neutral] fallback). *)

val still_qualifies :
  config:Weinstein_strategy_config.config ->
  macro_result:Macro.result ->
  sector_map:(string, Screener.sector_context) Hashtbl.t ->
  stage:Stage.result option ->
  side:Trading_base.Types.position_side ->
  symbol:string ->
  bool
(** Would [symbol], resting a ticket on [side], still be admitted this week?
    [true] iff [stage] is the side's stage (Stage 2 long, Stage 4 short), the
    macro gate admits the side ({!Long_entry_macro_gate.admits} for longs,
    {!Screener.shorts_admitted_by_macro} for shorts) and
    {!survives_sector_filter} passes. [stage = None] (no classification this
    week) is [false]: the symbol is no longer screenable. *)
