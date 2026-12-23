(** Summary and CSV rendering of the candidate-lifecycle rows
    ({!Candidate_lifecycle}, issue #3851): one CSV row per listing episode, and
    a side x first-outcome summary (counts, median weeks to trigger, median
    forward returns). Pure: same rows in, same text out. *)

type counts = {
  n : int;
  triggered : int;
  invalidated : int;
  dropped : int;
  still_listed : int;
}
[@@deriving sexp]
(** How a group of episodes ended; [n] is their total. *)

type summary_row = {
  side : Trading_base.Types.position_side;
  reason : string;
      (** [first_outcome] label: ["placed"] or the skip reason's constructor. *)
  counts : counts;
  median_weeks_to_trigger : float option;
  median_forward_from_listing : float option list;  (** One per horizon. *)
  median_forward_from_trigger : float option list;  (** One per horizon. *)
}
[@@deriving sexp]
(** One side x first-outcome group. Medians drop [None]s; [None] when the group
    has no value. *)

val outcome_label : Backtest.Trade_audit.weekly_outcome -> string
(** ["placed"], or the skip reason's constructor name (e.g.
    ["Insufficient_cash"]). *)

val summarize : Candidate_lifecycle.row list -> summary_row list
(** Group rows by side x {!outcome_label} of [first_outcome], sorted by side
    (long first) then label. *)

val rows_to_csv :
  horizons_weeks:int list -> Candidate_lifecycle.row list -> string
(** Per-candidate CSV with a header row; one forward-return column per horizon
    from listing and from trigger ([fwd_listing_<h>w], [fwd_trigger_<h>w]). *)

val summary_to_csv : horizons_weeks:int list -> summary_row list -> string
(** Side x skip-reason summary CSV with a header row. *)
