(** Pure numeric helpers for the strategy profile card.

    The quadratic fit and the quintile bucket asymmetry mirror the formulas of
    [Trading_simulation.Antifragility_computer] (whose helpers are private to
    the simulator metric); here they run on {e weekly} returns. Every function
    returns [None] where the statistic is undefined rather than a silent 0. *)

open Core

val mean : float list -> float option
(** Arithmetic mean; [None] on an empty list. *)

val sample_sd : float list -> float option
(** Sample standard deviation (n - 1 denominator); [None] below 2 values. *)

val skewness : float list -> float option
(** Fisher-Pearson moment skewness [m3 / m2^1.5]; [None] below 3 values or at
    zero variance. *)

val median : float list -> float option
(** Median (mean of the two middle values for an even count). *)

val quadratic_gamma : (float * float) list -> float option
(** [quadratic_gamma pairs] fits [y = a + b x + g x²] by OLS over [(y, x)] pairs
    and returns [g]. [None] below 5 pairs or on a singular system. *)

val bucket_asymmetry : (float * float) list -> float option
(** [bucket_asymmetry pairs] sorts [(y, x)] by [x], cuts five equal buckets (the
    last absorbs the remainder) and returns
    [(mean Q1 + mean Q5) / (mean Q2 + mean Q3 + mean Q4)] of [y]. [None] below 5
    pairs or when the middle sum is 0. *)

val beta : (float * float) list -> float option
(** [cov(y, x) / var(x)] over [(y, x)] pairs; [None] below 2 pairs or at zero
    variance of [x]. *)

val capture : up:bool -> (float * float) list -> float option
(** [capture ~up pairs] is [mean y / mean x] over the pairs where [x > 0] ([up])
    or [x < 0] (not [up]); arithmetic, not geometric. [None] when no pair
    qualifies. *)

val consecutive_pairs : 'a list -> ('a * 'a) list
(** [consecutive_pairs [a; b; c]] is [[(a, b); (b, c)]]. *)

val week_key : Date.t -> Date.t
(** The Friday of the Monday-Friday week containing the date (Saturday maps to
    the Friday before, Sunday to the Friday after). *)

val weekly_closes : (Date.t * float) list -> (Date.t * float) list
(** [weekly_closes daily] keeps the last value of each week (by {!week_key}),
    keyed by that week's Friday, date-ascending. Input must be date-ascending.
*)

val paired_weekly_returns :
  strategy:(Date.t * float) list ->
  index:(Date.t * float) list ->
  (Date.t * float * float) list
(** [paired_weekly_returns ~strategy ~index] takes two daily series, reduces
    each to {!weekly_closes}, keeps the weeks present in both, and returns
    [(week, strategy pct return, index pct return)] between consecutive common
    weeks, keyed by the later week. *)

val value_on_or_before : (Date.t * float) list -> Date.t -> float option
(** Last value dated on or before the date, in a date-ascending series. *)
