(** Pure detection of {b symbol changes}: a ticker whose file freezes because
    the company now trades under another ticker (#3957).

    After a change, the vendor's file for the old ticker repeats one close at
    zero volume. A backtest reads those rows as trading, so a held position
    freezes and is later sold at the stale price. This module finds the frozen
    rows ({!find_changes}), judges whether a given other ticker is the successor
    ({!judge}), and picks one successor among several ({!choose}).

    {b Relationship to {!Twin_detector}.} That module compares whole series.
    Here the old file may later carry an unrelated company, which pulls the
    whole-series match down, so this module compares only the days the change's
    own company traded before it (its {e history}, see {!change.history_from})
    and looks at the later days separately.

    {b Rows.} A row is {e traded} when it has volume above zero and a close
    above zero. Rows with a close of zero (some files end with one) are ignored
    everywhere: they are neither prices nor placeholders, and they do not
    interrupt a run. All prices are raw closes, because the successor's adjusted
    series can carry later splits.

    Pure functions of the config and the series: no filesystem, no clock. *)

open Core

module Config : sig
  type t = {
    min_placeholder_rows : int;  (** Shortest placeholder run. Default 10. *)
    moving_day_threshold : float;
        (** A day counts in a match when either ticker's raw close moved by at
            least this fraction. Default [0.01]. *)
    return_tolerance : float;
        (** Two returns agree when they differ by at most this. Default
            [0.0025]. *)
    min_moving_days : int;
        (** Fewest moving days in the change's history that allow a judgement.
            Default 10. *)
    min_match : float;
        (** Smallest share of those moving days on which the returns must agree.
            Default [0.50]. *)
    min_successor_traded : float;
        (** Smallest share of the placeholder dates on which the successor must
            have traded. Default [0.50]. *)
    min_later_match : float;
        (** At or above this share of agreeing moving days after the placeholder
            run, the pair is two lines of one company. Default [0.50]. *)
    min_cover : float;
        (** Smallest {!finding.cover} for a substitution. Default [0.98]. *)
    close_tolerance : float;
        (** Two raw closes on one date are the same for {!finding.cover} when
            they differ by at most this fraction of the old ticker's close.
            Default [0.01]: the two files often take the close from different
            prints, and on a thinly traded 10-dollar stock that is several
            cents. *)
  }
  [@@deriving sexp, equal]

  val default : t
end

type series = {
  symbol : string;
  bars : Types.Daily_price.t array;
      (** {b Strictly ascending by date}: one row per date. *)
}

type change = {
  symbol : string;  (** The ticker that froze. *)
  history_from : Date.t;
      (** First traded row of the change's {e history}: the traded rows between
          the previous change and this one, or from the start of the file. Days
          before it may belong to another company. Changes with no traded row
          between them share the history before the first of them. *)
  change_date : Date.t;  (** First placeholder row. *)
  last_placeholder_date : Date.t;
  placeholder_rows : int;
}
[@@deriving sexp_of, equal]

type classification =
  | Substitute  (** A successor that can replace the old ticker. *)
  | Partial_cover
      (** A successor whose file lacks too much of the old ticker's history. *)
  | Short_history  (** Too few moving days in the change's history. *)
  | No_match  (** The two did not move together before the change. *)
  | Same_company_two_lines
      (** Both trade on after the run and still move together. *)
  | Successor_not_trading
      (** The candidate did not trade through the placeholder run. *)
[@@deriving sexp, equal]

type agreement = {
  moving_days : int;
  match_fraction : float;
      (** Share of [moving_days] on which the returns agree; [0.] when there are
          none. *)
}
[@@deriving sexp_of, equal]

type finding = {
  change : change;
  successor : string;
  classification : classification;
  successor_traded : float;
      (** Share of the placeholder dates on which the successor traded. *)
  before : agreement;  (** Days of the change's history. *)
  later : agreement;  (** Days after the last placeholder date. *)
  cover : float;
      (** Share of the traded days in the change's history on which the
          successor's file has the same raw close. The successor need not have
          volume that day. *)
  successor_last_traded : Date.t option;
}
[@@deriving sexp_of, equal]

val is_traded : Types.Daily_price.t -> bool
(** Volume above zero and a close above zero. *)

val same_close : Config.t -> old:float -> float -> bool
(** [same_close config ~old other] is the raw-close test behind
    {!finding.cover}: [other] is within [close_tolerance] of [old]. *)

val find_changes : Config.t -> series -> change list
(** [find_changes config series] returns every placeholder run, oldest first: at
    least [min_placeholder_rows] consecutive rows with zero volume and one
    constant close. That close need not be the last traded one: some files
    freeze at a new price. A different close ends the run and may start another.
    Rows before the first traded row are never placeholders. *)

val judge :
  Config.t -> old:series -> change:change -> candidate:series -> finding
(** [judge config ~old ~change ~candidate] measures one candidate successor
    against one change of [old]. [change] must come from [find_changes] on
    [old].

    A return is taken between two days on which both tickers traded and that are
    adjacent among the days they share; no return crosses the placeholder run.

    The first of these that applies is the class: [Successor_not_trading],
    [Short_history], [No_match], [Same_company_two_lines], [Partial_cover],
    [Substitute]. All limits are inclusive.

    Raises when [candidate] has two rows with a price on one date. *)

val compare_preference : finding -> finding -> int
(** The order {!choose} uses, best first. It does not look at the class. *)

val choose : finding list -> finding option
(** [choose findings] picks the successor for one change among the candidates
    judged against it. Only [Substitute] and [Partial_cover] findings qualify.
    The best [before.match_fraction] wins, then the latest
    [successor_last_traded], then the first [successor] by name. *)

val csv_header : string
(** The header line of {!to_csv}, without a newline. *)

val csv_row : finding -> string
(** One row of {!to_csv}, without a newline. *)

val to_csv : finding list -> string
(** [to_csv findings] renders one row per finding, in the given order, under the
    header
    [old_symbol,history_from,change_date,last_placeholder_date,placeholder_rows,successor,class,successor_traded,moving_days,match,later_moving_days,later_match,cover,successor_last_traded].
    The class is in lower case ([partial_cover]); a missing last date is empty.
    Ends with a newline. *)
