(** The standing-ticket replay behind {!Weekly_snapshot_generator.generate}
    (issue #3825): one screen per earlier Friday on the same inputs, played
    through the {!Standing_tickets} ledger in the strategy's order, then the
    as-of review. Split out of the generator unchanged; the generator supplies
    each review date's analysis and screen through {!week}. *)

open Core
open Weinstein_snapshot

type week = {
  macro : Macro.result;  (** This date's macro read. *)
  sector_map : (string, Screener.sector_context) Hashtbl.t;
      (** Sector context per ticker. *)
  stocks : Stock_analysis.t list;  (** Per-stock analyses screened on. *)
  snapshot : extra_held:string list -> Weekly_snapshot.t;
      (** The date's snapshot, screening with [extra_held] held out on top of
          the live book; [standing_tickets] left empty. *)
}
(** One review date as the replay needs it. *)

val generate :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Date.t ->
  week_at:(Date.t -> week) ->
  Weekly_snapshot.t
(** [generate ~config ~bar_reader ~as_of ~week_at] is [as_of]'s snapshot with
    its standing tickets.

    - Entries do not rest ({!Standing_tickets.armed} is [false]): the plain
      snapshot, nothing replayed.
    - Unbounded clock ([entry_order_max_rest_weeks <= 0]): the plain snapshot
      plus a warning line saying the standing tickets were not computed.
    - Otherwise each of the [entry_order_max_rest_weeks] earlier Fridays (the
      [short_entry_order_max_rest_weeks] when shorts rest and it is longer),
      oldest first, on its week's review day (below): the day's fills, the
      ticket review (the strategy's macro suspension and F2 re-screen over that
      week's reads), the screen with every ticket symbol held, then placement of
      its actionable longs and, under [enable_short_side], its short candidates
      (issue #3849). [as_of] runs the same review and screen, and the tickets
      still resting fill [standing_tickets].

    A week's review day is its Friday, or the last session before it when the
    exchange was closed that Friday ({!Weinstein_strategy.Exchange_calendar}):
    the date that week's list was published under, so the orders it placed are
    carried. A week whose last session has no primary-index bar is skipped.

    The earlier Fridays are counted back from the Friday of [as_of]'s week, so
    an [as_of] before Friday (a list dated Thursday because Friday is an
    exchange holiday) replays the same Fridays a Friday [as_of] would. A
    ticket's [weeks_standing] is still whole weeks to [as_of] itself, so on such
    a list last Friday's ticket reads 0.

    Where the replay differs from the simulator (known, accepted):
    - Cold start: the ledger starts empty [entry_order_max_rest_weeks] weeks
      back, so a ticket placed before that window is not there to hold its
      symbol out of the earlier screens; the simulator carries it from the run
      start.
    - Fixed book: every earlier Friday is screened and sized against today's
      live holdings and cash (whatever [week_at] closes over), not the book the
      account had that week; sized shares and held-out symbols follow today.
    - Holiday Fridays: the replay reviews such a week on its last session, as
      the weekly list does, whatever [screen_holiday_friday_weeks] says; the
      strategy does so only with that flag on (default off: no review).
    - Unbounded short clock ([short_entry_order_max_rest_weeks = Some k] with
      [k <= 0]): the window stays at the long clock, so a short placed before it
      is not replayed, although the simulator would still hold it. *)
