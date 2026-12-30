(** The file-free half of the symbol-change scan (#3957): which tickers to judge
    against a change, which judgement to keep, and the output table.

    A candidate successor is found by price. The last few traded days of a
    change's history are that change's {e key days}; a ticker whose file has the
    same raw close on at least [min_key_matches] of them is a candidate.
    {!Symbol_change_detector.judge} then decides. *)

open Core

module Config : sig
  type t = {
    detector : Symbol_change_detector.Config.t;
    key_days : int;  (** Key days kept per change. Default 12. *)
    min_key_matches : int;
        (** Fewest key days on which a candidate must have the same raw close,
            as {!Symbol_change_detector.same_close} defines it. Default 6: at 10
            the real store lost three substitutes to small close differences. A
            change with fewer traded days in its history has no candidate. *)
  }
  [@@deriving sexp, equal]

  val default : t
  (** Every field may be left out of a config sexp and then takes this value. *)
end

type keyed_change = {
  change : Symbol_change_detector.change;
  key_closes : (Date.t * float) list;
      (** The last [key_days] traded days of the change's history, with raw
          closes. *)
  is_later_change : bool;  (** The same file has an earlier change. *)
}
[@@deriving sexp_of, equal]

val keyed_changes :
  Config.t -> Symbol_change_detector.series -> keyed_change list
(** Every change of one series, oldest first. *)

type index
(** Key days of many changes, by date. *)

val index : keyed_change list -> index

val matches :
  Config.t ->
  index ->
  Symbol_change_detector.series ->
  Symbol_change_detector.change list
(** [matches config index series] is every indexed change for which [series] is
    a candidate, in index order. A ticker is never a candidate for its own
    change. The candidate need not have volume on a key day. *)

type row = {
  change : Symbol_change_detector.change;
  is_later_change : bool;
  finding : Symbol_change_detector.finding option;
      (** [None] when the change had no candidate. *)
}
[@@deriving sexp_of, equal]

val select : keyed_change -> Symbol_change_detector.finding list -> row
(** [select change findings] keeps {!Symbol_change_detector.choose}'s winner.
    When none qualifies it keeps the best finding by
    {!Symbol_change_detector.compare_preference}, whatever its class. *)

val select_all :
  keyed_change list -> Symbol_change_detector.finding list -> row list
(** [select] applied to each change with the findings about that change. One row
    per change, by old ticker and change date. *)

val to_csv : row list -> string
(** {!Symbol_change_detector.to_csv}'s table, in the given row order. A row
    without a candidate has the class [no_candidate] and leaves the successor
    and every measured column empty. *)

val summary : row list -> string
(** One [class,count] line per class, [no_candidate] included and zero counts
    shown, then [later_changes] and [later_changes_no_match]: the rows with
    [is_later_change], and those of them classed [No_match]. *)
