(** Zero-mean shocks with a variance that is known before each day begins.

    The day is cut into steps: step 0 is overnight, the others are intraday.
    Each step's shock is normal with the day's variance times the step's share
    of the day. The day's variance follows a GARCH(1,1) recursion on the
    {i previous} day's variance and total shock, so nothing that happens inside
    a day changes the variance used in it. *)

type source
(** A running shock process for one factor or one stock's own noise. *)

val step_shares : intraday_steps:int -> overnight_share:float -> float array
(** Share of the day's variance in each step: the overnight share first, then
    equal intraday shares. Length [intraday_steps + 1]; sums to 1. *)

val create :
  rng:Stdlib.Random.State.t ->
  shares:float array ->
  daily_variance:float ->
  alpha:float ->
  beta:float ->
  source
(** A process whose long-run and first-day variance are both [daily_variance].
*)

val next_day : source -> into:float array -> pos:int -> float
(** Writes the next day's shocks into [into] from [pos], one per step, and
    returns the variance that day used. *)

type recorded = {
  shocks : float array;  (** Day after day, one entry per step. *)
  variances : float array;  (** The variance used on each day. *)
}
(** A process run in full, so that many stocks can share it. *)

val record : source -> days:int -> recorded

val normal : Stdlib.Random.State.t -> float
(** One standard normal draw. *)
