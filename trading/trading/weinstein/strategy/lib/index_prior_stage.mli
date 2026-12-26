(** The primary index's previous stage for the macro check (issue #3883).

    The one function both macro paths use: the strategy's Friday tick and the
    weekly picks both reach it through
    {!Weinstein_strategy_macro.run_macro_only}. *)

open Core

val search_weeks : int
(** How many weeks of index history are read, and so how far back
    {!Stage_prior.of_callbacks} can look for its anchor week. On 3,194 GSPC
    weeks to 2026 the anchor was never more than 17 weeks back. A bound on the
    read, not a tuning knob: a longer read cannot change an answer already
    found. *)

val from_bars :
  bar_reader:Bar_reader.t ->
  stage_config:Stage.config ->
  index_symbol:string ->
  current_date:Date.t ->
  Weinstein_types.stage option
(** [from_bars ~bar_reader ~stage_config ~index_symbol ~current_date] is the
    stage of the week before the newest index week at or before [current_date].
    No bar after [current_date] is read.

    It depends on the bars alone, not on earlier calls or on when the run
    started. A backtest over in-process CSV bars holds about a year of history
    on its first trading Friday and the weekly picks hold decades; both get the
    same stage once the anchor week and its averaging window lie inside the
    shorter history. Before that, and with no index bars, the result is [None]:
    the macro then runs as it does with the flag off. *)
