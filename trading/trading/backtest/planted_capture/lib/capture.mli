(** Which planted winners a run caught, how much of each it kept, and where each
    miss stopped ([dev/plans/planted-winners-test-2026-12-29.md], "Measures,
    fixed now"). Pure; long side only. *)

open Core

(** How far a stock got, shallowest first: the plan's order plus [Not_reached],
    which the plan does not name. *)
type step =
  | Not_in_log
      (** No long row in any counted week. The log has no long rows at all on a
          Bearish Friday, so stocks only the market filter kept out land here;
          see {!row.weeks_bearish}. Names with a resting order are absent too.
      *)
  | Market_filter  (** [Dropped_at_macro]; the strategy never logs it today. *)
  | Breakout_check
  | Sector
  | Grade
  | Top_n_cut
  | Not_reached
      (** In the top 20, but removed before the stop check: liquidity, bar
          recency, delisting or a declining average. *)
  | Stop_check
  | Cash_or_limits
  | Order_placed
[@@deriving sexp, compare, equal]

val step_of_candidate : Backtest.Candidate_log.candidate -> step
(** Raises on a row the long side cannot have: [Dropped_at_rs], or [Admitted]
    without a [walk]. *)

type outcome =
  | Caught of Date.t  (** First entry with [start_date <= entry < half_date]. *)
  | Held_at_start of Date.t
      (** Entry of a position with [entry < start_date <= exit]. Wins over
          [Caught]. *)
  | Missed of step * Backtest.Candidate_log.breakout_gate option
      (** Furthest step over the weeks with [start_date <= week < half_date]. At
          [Breakout_check], also the furthest gate, in the order the check
          evaluates them. *)
[@@deriving sexp, equal]

type row = {
  planted : Planted_inputs.planted;
  outcome : outcome;
  log_move : float;  (** [ln (end_close / eve_close)]. *)
  kept_share : float option;
      (** Sum of [ln (exit / entry)] over positions entered inside the window,
          over [log_move]; one held past [end_date] is valued at [end_close]. 0
          for a miss. [None] when held at the start, or when caught in a window
          whose price did not rise. *)
  weeks : int;  (** Screened weeks from the start to before half-way. *)
  weeks_bearish : int;  (** Of those, weeks the market filter blocked buys. *)
}

val rows :
  planted:Planted_inputs.planted list ->
  holdings:Planted_inputs.holding list ->
  log:Backtest.Candidate_log.t ->
  macro:Strategy_profile.Profile_types.macro_week list ->
  row list
(** One row per planted or placebo stock, in input order. *)

val to_csv : market:string -> row list -> string list
(** Header and one line per row, each starting with the [market] tag. An absent
    value is an empty cell. *)
