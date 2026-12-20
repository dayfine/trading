(** Candidate lifecycle — follow each screened candidate across Fridays (issue
    #3851).

    {!Screen_record} / {!Counterfactual} look at one Friday at a time and only
    at the entries plus their {b alternatives}. This lens follows a
    [(symbol, side)] from the first Friday it is listed, through the weeks it
    stays listed, to one of four ends: its trigger was hit, its setup was
    invalidated, it dropped off the list, or it was still listed when the run
    ended. Forward returns are measured from the first listing and from the
    trigger, for every candidate class: placed, skipped for any reason, long and
    short.

    {1 Source}

    The listings are {!Backtest.Trade_audit.cascade_summary.decisions} (#3139):
    every top-N candidate the entry walk classified on a screening Friday, both
    sides, with [Placed] or the skip reason (cash, caps, [No_structural_stop],
    [Stop_too_wide], [Already_held], ...). Candidates the cascade cut before the
    top-N, and admitted candidates an entry-assembly gate removed before the
    walk, are {b not} in [trade_audit.sexp] and so not covered here.

    {1 Definitions}

    - {b Episode.} A run of {b consecutive} screening Fridays on which the
      candidate is listed. Consecutive is over the run's screen dates (every
      [cascade_summary.date]), so a Friday on which nothing was listed (a
      macro-blocked tape) ends every open episode. A later listing starts a new
      episode ([episode_index >= 2], "re-listed").
    - {b Levels.} One definition for every class, read off the weekly bar of the
      first listing Friday (the last bar dated at or before it): a long triggers
      on a later weekly high at or above that bar's high and is invalidated by a
      later weekly close below its low; a short mirrors both (low / high). The
      skipped candidates carry no recorded entry level in the audit, so a proxy
      shared by all classes keeps the classes comparable; a placed ticket's real
      fill is reported beside it ({!row.actual_fill}).
    - {b Window.} Weekly bars dated after the first listing and up to the end of
      the episode: the Friday it was first absent, or one week past its last
      listing when it was listed to the end of the run.
    - {b Transitions.} The first bar in the window that hits the trigger ⇒
      [Triggered]; else the first that closes through the invalidation level ⇒
      [Invalidated]. A bar that does both counts as [Triggered] (the stop fills
      intra-week before the close). No event ⇒ [Dropped] on the first absent
      Friday, or [Still_listed].
    - {b Forward returns} reuse {!Counterfactual.signed_forward_return}: from
      the listing Friday, and from the trigger week's close, side-adjusted (a
      short's sign is mirrored).

    Pure given a fixed {!Weinstein_strategy.Bar_reader.t}. *)

open Core

type listing = {
  screen_date : Date.t;
  symbol : string;
  side : Trading_base.Types.position_side;
  outcome : Backtest.Trade_audit.weekly_outcome;
}
[@@deriving sexp]
(** One candidate on one screening Friday. *)

val listings_of_summaries :
  Backtest.Trade_audit.cascade_summary list -> listing list
(** Every [decisions] row of every summary, stamped with the summary's [date].
*)

type episode = {
  symbol : string;
  side : Trading_base.Types.position_side;
  episode_index : int;
      (** 1 for the candidate's first listing; [>= 2] for a re-listing. *)
  first_listed : Date.t;
  last_listed : Date.t;
  weeks_listed : int;  (** Screening Fridays listed in this episode. *)
  first_outcome : Backtest.Trade_audit.weekly_outcome;
      (** What the entry walk did on the first listing Friday. *)
  ever_placed : bool;  (** [Placed] on any Friday of the episode. *)
  dropped_on : Date.t option;
      (** The first screen date after [last_listed] (on which the candidate was
          absent); [None] when [last_listed] is the run's last screen. *)
}
[@@deriving sexp]
(** One listing episode of one [(symbol, side)]. *)

val episodes : screen_dates:Date.t list -> listing list -> episode list
(** [episodes ~screen_dates listings] splits each [(symbol, side)]'s listings
    into episodes of consecutive [screen_dates] (deduplicated and sorted
    internally). Listings dated off [screen_dates] are ignored; a symbol listed
    twice on one Friday counts once (first row wins). Sorted by [first_listed],
    then symbol, then side. *)

type levels = { trigger : float; invalidation : float } [@@deriving sexp]
(** The proxy entry trigger and invalidation level of an episode. *)

val levels_of_listing_bar :
  Trading_base.Types.position_side -> Types.Daily_price.t -> levels
(** Long: trigger = the bar's high, invalidation = its low. Short: trigger = its
    low, invalidation = its high. *)

type status =
  | Triggered of Date.t  (** Date of the weekly bar that hit the trigger. *)
  | Invalidated of Date.t
      (** Date of the weekly bar that closed through the invalidation level. *)
  | Dropped of Date.t  (** Left the list un-triggered: [episode.dropped_on]. *)
  | Still_listed  (** Listed to the end of the run, no event. *)
[@@deriving sexp, eq]

val resolve : episode -> levels -> bars:Types.Daily_price.t list -> status
(** Apply the transition rules above to [bars] (weekly, any order; bars outside
    the episode's window are ignored). *)

type fill = {
  symbol : string;
  side : Trading_base.Types.position_side;
  placement_date : Date.t;
  fill_date : Date.t;
      (** [placement_date + 7 * ticket_age_weeks_at_fill]: week-granular. *)
}
[@@deriving sexp]
(** A placed ticket that filled. *)

val fills_of_audit_records : Backtest.Trade_audit.audit_record list -> fill list
(** The filled tickets of a run: every entry whose [ticket_lifecycle] carries a
    [ticket_age_weeks_at_fill]. *)

type row = {
  episode : episode;
  levels : levels option;  (** [None] when no bar precedes the listing. *)
  status : status;
  actual_fill : Date.t option;
      (** Fill of a ticket of this [(symbol, side)] placed during the episode,
          when there was one. *)
  forward_from_listing : float option list;  (** One per horizon. *)
  forward_from_trigger : float option list;
      (** One per horizon; all [None] unless [status] is [Triggered]. *)
}
[@@deriving sexp]
(** One per-candidate lifecycle row. *)

val build_rows :
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  horizons_weeks:int list ->
  fills:fill list ->
  episode list ->
  row list
(** Read each episode's weekly bars, derive its levels, {!resolve} it, and
    measure the forward returns at each of [horizons_weeks]. One row per
    episode, in input order. *)

val weeks_to_trigger : row -> int option
(** Whole weeks from [first_listed] to the trigger; [None] unless triggered. *)

val of_audit_blob :
  Backtest.Trade_audit.audit_blob ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  horizons_weeks:int list ->
  row list
(** The whole lens over one [trade_audit.sexp]: listings from its
    [cascade_summaries] (screen dates = every summary's [date]), episodes, and
    rows with the fills of its [audit_records]. Empty for an audit written
    before #3139 (no weekly decision records). *)
