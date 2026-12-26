(** Standing entry tickets: the resting orders the backtest simulator would
    still hold on a Friday, from tickets placed on earlier Fridays (issue
    #3825).

    The forward-track simulation fills about a third of its entries one or more
    weeks after the ticket was placed. A Friday list is a one-week view, so a
    trader following it never sees those orders. This module keeps a ledger of
    tickets across consecutive weekly reviews under the simulator's own rules
    and reports what is still resting.

    {1 The rules, and where they come from}

    - {b Which entries rest.} Only the StopLimit entry family rests ({!armed}):
      [enable_sim_entry_stoplimit] with a positive [entry_extension_max_pct],
      the same test as
      [Backtest.Execution_faithfulness.entry_order_kind_of_config]. Under the
      Market fill model every entry fills on the next bar, so nothing stands.
    - {b Placement} ({!place}): an actionable long (a sized row of the long
      list, every reconciliation class, {!Entry_reconciliation.Extended}
      included: the simulator places that [StopLimit (E, cap)] as well, and it
      fills if price returns into the band) whose symbol holds no ticket yet.
      Record-would-skip rows never reach the long list. The trigger is the
      candidate's [entry] when [sim_entry_trigger_at_suggested] is armed, else
      the placement close (the strategy's [Entry_walk] rule); the limit is the
      do-not-chase cap [E * (1 + entry_extension_max_pct/100)]
      ([Order_generator]'s arithmetic).
    - {b Fill} ({!fill_through}): a daily bar on which
      {!Trading_engine.Price_path.might_fill} admits the [StopLimit (E, cap)]
      buy, i.e. the high reaches [E] and the low reaches the cap. Bars are read
      from the day after placement when [sim_entry_stoplimit_fresh_bar_only] is
      armed, else from the placement day itself (the Saturday step's retained
      Friday bar). This is the engine's OHLC pre-check; the engine then walks a
      synthetic intraday path, which in rare bars (a gap past the cap that never
      trades back) blocks a fill this check admits.
    - {b Cancels}, each the strategy's or the simulator's own:
    - clock TTL and re-screen:
      {!Weinstein_strategy.Entry_ticket_ttl.cancellations} with
      [entry_order_max_rest_weeks] / [enable_entry_ticket_rescreen];
    - split while resting:
      {!Weinstein_strategy.Split_ticket_cancel.cancellations} under
      [cancel_resting_entry_on_split], with the split detector
      {!Weinstein_strategy.Stops_split_runner.detect_split}, checked on every
      daily bar after that bar's fill check;
    - delisted: the symbol's [active_through] marker is strictly before the
      review date ([Trading_simulation.Delisted_ticket_cancel]);
    - macro suspension ([entry_ticket_macro_suspend]): while [review.suspends]
      holds a live ticket is withdrawn (it cannot fill); on the first review
      that does not suspend it is re-issued, unless the clock has expired or the
      close trades above its trigger
      ({!Weinstein_strategy.Entry_ticket_suspend}).

    {1 Short tickets (issue #3849)}

    Under [enable_short_side] each short candidate also places a ticket
    ([?shorts] of {!place}): the same trigger rule, a sell-stop
    [StopLimit (E, E * (1 - entry_extension_max_pct/100))] filled when the low
    reaches [E] and the high reaches the cap. Its cancels are
    {!Weinstein_strategy.Short_ticket_policy.run}, the strategy's own pass: the
    macro-not-Bearish cancel under [short_cancel_on_non_bearish], the clock at
    [short_entry_order_max_rest_weeks] (inheriting [entry_order_max_rest_weeks]
    when [None]), and the re-screen asked with [~side:Short]; the split and
    delisted cancels are side-agnostic. The #2976 suspension is long-only, so a
    short ticket rests through it. The snapshot does not size shorts, so every
    listed short candidate places a ticket (its [shares] stay the candidate's,
    [0] when unsized); the strategy's short-only entry gates (min price, borrow)
    are not re-applied. With [enable_short_side] off no short ticket exists and
    every function behaves exactly as before.

    The portfolio-rejection cancel (not enough cash at fill time) only happens
    on a bar that triggers the ticket, which this ledger already counts as the
    ticket's end. *)

open Core
open Weinstein_snapshot

type ticket = {
  symbol : string;
  side : Trading_base.Types.position_side;  (** Long buys, short sells. *)
  placed : Date.t;  (** Review date that placed it. *)
  entry : float;  (** Trigger [E]. *)
  limit : float;  (** Do-not-chase cap. *)
  stop : float;  (** Initial stop. *)
  shares : int;  (** Sized share count. *)
  next_check : Date.t;  (** First daily bar date not yet checked for a fill. *)
  suspended : bool;  (** Withdrawn by the macro suspension. *)
}
[@@deriving sexp, eq, show]

type t = ticket list
(** The ledger, in placement order. *)

type review = {
  date : Date.t;
      (** The weekly review date: Friday, or the last session of a week whose
          Friday is an exchange holiday. *)
  macro : Macro.result;
      (** This week's macro read, for the short macro cancel
          ([short_cancel_on_non_bearish]). *)
  suspends : bool;
      (** {!Weinstein_strategy.Entry_ticket_suspend.suspends} for this week's
          macro read. *)
  still_qualifies :
    symbol:string -> side:Trading_base.Types.position_side -> bool;
      (** The F2 re-screen for a resting ticket on [symbol] and [side]
          ({!Weinstein_strategy.Entry_ticket_requalify.still_qualifies}). Read
          only when [enable_entry_ticket_rescreen] is armed. *)
}
(** What one weekly review knows besides the bars. *)

val armed : Weinstein_strategy.config -> bool
(** Whether entries rest at all under [config] (see the module doc). *)

val library_config :
  Weinstein_strategy.config ->
  Weinstein_strategy.Weinstein_strategy_config.config
(** The strategy library's config record for [config] (a re-declared twin,
    crossed over by sexp), which the strategy's ticket predicates take. *)

val actionable : Weekly_snapshot.candidate -> bool
(** A sized long ticket the simulator would place: [sized_shares > 0], in any
    reconciliation class ({!Entry_reconciliation.Extended} included). The
    record-would-skip rows are not in the long list, so they never reach it. *)

val held_symbols : t -> string list
(** Every symbol holding a ticket, live or suspended. *)

val place :
  ?shorts:Weekly_snapshot.candidate list ->
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  date:Date.t ->
  Weekly_snapshot.candidate list ->
  t ->
  t
(** [place ~config ~bar_reader ~date candidates ledger] appends one ticket per
    {!actionable} candidate whose symbol holds no ticket yet, placed on [date];
    then, only under [enable_short_side], one short ticket per candidate in
    [shorts] (default [[]]) whose symbol still holds none. *)

val fill_through :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  date:Date.t ->
  t ->
  t
(** [fill_through ~config ~bar_reader ~date ledger] plays the simulator's daily
    steps up to and including [date]: on each daily bar a live ticket's fill
    check, then its split check; then the delisted cancel. Filled and cancelled
    tickets leave the ledger; suspended tickets are not checked. *)

val review :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  review ->
  t ->
  t
(** [review ~config r ledger] is the strategy's weekly review of the resting
    tickets on [r.date], after the day's fills: the TTL / re-screen / short
    cancels ({!Weinstein_strategy.Short_ticket_policy.run}) on live tickets,
    then the clock prune of suspended ones, then either suspending every live
    long ticket ([r.suspends]) or dropping the suspended tickets whose close
    trades above their trigger and re-issuing the rest. A re-issued ticket keeps
    its placement date (the clock counts suspension time). *)

val screen_held : before:t -> after:t -> string list
(** The symbols the strategy treats as held when it screens on a review day: the
    live tickets before the review (a ticket cancelled this week is still held
    this tick) plus every ticket after it (suspended or re-issued). A suspended
    ticket dropped above the market is not held. *)

val rows : as_of:Date.t -> t -> Weekly_snapshot.standing_ticket list
(** The live (not suspended) tickets as report rows, aged at [as_of]. *)
