(** The weekly report's watchlist: names an earlier Friday listed or skipped,
    followed week to week (issue #3850).

    A Friday list is a one-week view; the book uses a screen to build a watch
    list and then wait for the breakout or breakdown. This module builds that
    list from the earlier Fridays' records already on disk (no new screening)
    plus the current bars: every name listed long or short, or skipped by a
    record gate ({!Weekly_snapshot.t.record_would_skip}), in the last
    [config.weeks] weeks, with its status this week (see
    {!Weekly_snapshot.watch_status}).

    {1 Rules}

    - {b Window.} Earlier records dated strictly before the current snapshot and
      at most [7 * weeks] calendar days before it. Two records with one date
      keep the later one in the input list.
    - {b Levels.} The trigger and stop of a [(symbol, side)] come from its
      latest earlier listing; bars are read from the day after that listing.
    - {b Status.} The first bar to reach the trigger makes it [Triggered], the
      first to breach the stop first makes it [Invalidated] (a bar touching both
      is a breach). A skipped name whose stop does not mark a failed setup
      ({!Skip_reason.stop_marks_failure}) cannot be [Invalidated]: it is
      followed on its trigger and stage alone. Otherwise it is [Waiting] when
      this week's snapshot lists or skips it on the same side, else [Dropped]
      with the reason: no current bars, the stage it left (Stage 2 for a long,
      Stage 4 for a short), or "not in this week's screen".
    - Names first listed this week are not on the watchlist: they are the
      candidate tables.

    Prices are compared as recorded: a split inside the window leaves the
    recorded levels in pre-split terms. Pure: no I/O. *)

type config = { weeks : int  (** How many earlier Fridays to look back. *) }
[@@deriving sexp, eq, show]

val default_config : config
(** [{ weeks = 8 }]. *)

type market = {
  bars_for : symbol:string -> Types.Daily_price.t list;
      (** Daily bars through the snapshot date, oldest first. *)
  stage_of : string -> int option;
      (** The symbol's current Weinstein stage (1-4), [None] if unclassified. *)
}
(** What the builder reads about the market today. *)

val build :
  config:config ->
  market:market ->
  current:Weekly_snapshot.t ->
  Weekly_snapshot.t list ->
  Weekly_snapshot.watch_row list
(** [build ~config ~market ~current prior] is the watchlist for [current]'s date
    from the [prior] records, ordered by first-listed date, then symbol, then
    side. *)

val title : string
(** ["Watchlist from earlier weeks"]. *)

val columns : string list
(** Symbol, Side, First listed, Weeks listed, Trigger, Close, Distance, Stage,
    Status. *)

val cells : Weekly_snapshot.watch_row -> string list
(** The row's cells in {!columns} order: prices as ["$12.34"], distance as the
    signed percent of the close from the trigger (["-3.2%"]), ["-"] for a
    missing close or stage, and the status as ["waiting"],
    ["triggered 2026-12-15"], ["invalidated 2026-12-15"] or
    ["dropped: <reason>"]. *)
