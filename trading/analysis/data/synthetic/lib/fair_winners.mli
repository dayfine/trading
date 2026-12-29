(** Big winners planted in the test market, at known dates.

    Some stocks each get one {i advance}: a log drift that adds up to
    [log multiple] over a fixed number of weeks. A kind may also have a base
    before the advance, with lower own volatility, and a start week with extra
    drift and volume. Every other stock gets a {i placebo} window, drawn by the
    same date rule, that changes nothing.

    An advance starts on a Monday and ends on a Friday. The start week's jump is
    part of [log multiple]: it is spread over that week's five days, on top of
    the remainder, which is spread evenly over the whole advance. The stock's
    own noise, its beta and the usual [- variance / 2] come on top, so the
    realised multiple differs from the planted one. *)

open Core

type kind = {
  name : string;
  count : int;  (** Stocks that get this kind. *)
  multiple : float;  (** Planted end price over start price, above 1. *)
  advance_weeks : int;
  base_weeks : int;  (** Weeks of base just before the start; may be 0. *)
  base_volatility_factor : float;
      (** Multiplies the stock's own volatility during the base. *)
  start_log_jump : float;  (** Extra log drift in the start week. *)
  start_volume_factor : float;  (** Multiplies volume in the start week. *)
}
[@@deriving sexp, eq, show]

type config = {
  enabled : bool;
  first_date : Date.t;  (** No advance starts before this... *)
  last_date : Date.t;  (** ...or ends after this. *)
  kinds : kind list;
}
[@@deriving sexp, eq, show]

val default : config
(** Off, with the four kinds and the window of
    [dev/plans/planted-winners-test-2026-12-29.md]. *)

val validate :
  config ->
  calendar_start:Date.t ->
  calendar_end:Date.t ->
  stock_count:int ->
  (unit, Status.t) Result.t
(** Always [Ok] when off. When on: every number in range, enough stocks, room
    for each kind's advance between the two dates, and bars for its base (at
    least a week) before the first of them. *)

type window = {
  kind : kind;
  is_placebo : bool;  (** The dates of [kind], with no effect on the stock. *)
  start_date : Date.t;
  half_date : Date.t;
      (** First day by whose close half of [log multiple] has been applied.
          Always after [start_date]: one day carries at most a fifth of the
          total. *)
  end_date : Date.t;
}
[@@deriving eq, show]

val draw :
  config -> rng:Stdlib.Random.State.t -> stock_count:int -> window array
(** One window for each stock, in stock order. Which stocks win is random, as is
    each start, uniform over the Mondays that leave room for the advance.
    Placebos cycle through the kinds. Needs a valid config, and draws whether or
    not it is [enabled]: the caller checks that. *)

type day_change = {
  drift : float;  (** Added to the day's log drift. *)
  own_volatility : float;  (** Multiplies the stock's own shocks. *)
  volume : float;  (** Multiplies the day's volume. *)
}

val change : window option -> Date.t -> day_change
(** What a window does to its stock on a weekday: 0, 1 and 1 outside the base
    and the advance, for a placebo and for [None]. *)

val truth_header : string

val truth_row :
  symbol:string -> window -> bars:Types.Daily_price.t list -> string
(** One line of the truth file: symbol, kind ([placebo] for one), window kind
    (the winner's own kind, or the one whose length a placebo copies), the three
    dates, and the closes on the eve of the start, on the half-way date and on
    the end date. Raises unless [bars] has one before the start. *)
