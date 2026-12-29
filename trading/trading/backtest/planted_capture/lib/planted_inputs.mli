(** CSV readers for the planted-winners counter
    ([dev/plans/planted-winners-test-2026-12-29.md]). Columns are found by name;
    a missing one, or a value that does not parse, raises. *)

open Core

type planted = {
  symbol : string;
  kind : string;  (** [placebo] for a stock with a fake window. *)
  window_kind : string;  (** The kind whose window length the row uses. *)
  start_date : Date.t;
  half_date : Date.t;
      (** First day by which half the planted log advance has been applied. *)
  end_date : Date.t;
  eve_close : float;  (** Close on the last trading day before the start. *)
  end_close : float;  (** Close on [end_date]. *)
}
[@@deriving sexp, equal]
(** One stock's window. Each field is the [planted.csv] column of that name. *)

type holding = {
  symbol : string;
  entry_date : Date.t;
  entry_price : float;
  exit : (Date.t * float) option;  (** [None] while still open. *)
}
[@@deriving sexp, equal]
(** One long position. *)

val parse_planted : string list -> planted list
(** Lines of [planted.csv], header first. Also raises unless
    [start_date < half_date <= end_date]. *)

val parse_trades : string list -> holding list
(** Long rows of [trades.csv]. Reads [exit_price], which
    [Strategy_profile.Profile_loader.parse_trades_csv] does not keep. *)

val parse_open_positions : string list -> holding list
(** Long rows of [open_positions.csv]. *)
