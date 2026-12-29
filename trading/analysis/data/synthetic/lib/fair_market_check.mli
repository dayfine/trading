(** Does a generated market really hold no trend? Statistics on its bars, read
    without knowing how it was made.

    All stocks share the market factor, so they are not independent samples: in
    an honest market the average stock often ends far from where it began. Every
    standard error here therefore treats a {i day} (or week) as one observation,
    summed over stocks first. Under a fair game those daily terms are
    uncorrelated with mean 0, so [z = sum / sqrt (sum of squares)]. *)

type config = {
  z_limit : float;  (** A gated check passes when [abs z] is at most this. *)
  min_price : float;
      (** Return checks skip a stock's step when the price before it is below
          this, where 4-decimal rounding starts to show. *)
  week_days : int;  (** Trading days in one weekly return. *)
  stop_distance : float;
      (** Distance from the open of the imaginary stops in {!stop_fill}. *)
}
[@@deriving sexp, eq, show]

val default : config
(** Limit 3 standard errors, prices from 1 dollar, 5-day weeks, stops 1 % away.
*)

type result = {
  name : string;
  value : float;
  standard_error : float;
  z : float;
  gated : bool;  (** [false]: reported only, never fails the market. *)
  passed : bool;  (** Always [true] when not gated. *)
}
[@@deriving show]

val end_over_start : config -> Fair_market_store.market -> result
(** Gated. Mean of last close / first close over stocks, minus 1. The standard
    error is the root of the summed squares of that mean's daily changes. *)

val naive_end_over_start : config -> Fair_market_store.market -> result
(** Reported only. The same value with the spread across stocks as its error, as
    if stocks were independent. *)

val hedged_drift : config -> Fair_market_store.market -> result
(** Gated. Mean daily return of the equal-weight portfolio after removing its
    exposure to the index: the sensitive test for drift, because the shared
    market move no longer hides it. *)

val daily_autocorrelation : config -> Fair_market_store.market -> result
(** Gated. Correlation of a stock's return with its previous one, after taking
    out the day's average over stocks, pooled over all stocks. *)

val weekly_autocorrelation : config -> Fair_market_store.market -> result
(** Gated. The same on non-overlapping weekly returns. *)

val volume_sign : config -> Fair_market_store.market -> result
(** Gated. Correlation of a stock's log volume with the sign of its log return,
    the return taken around [- variance / 2], its mean in a fair game; raw signs
    lean down. *)

val stop_fill : config -> Fair_market_store.market -> result
(** Reported only. Gain to the day's close, as a fraction of the price, of a buy
    or sell stop filled exactly at its trigger when the bar touches it. A bar
    whose extremes come from separate points jumps past the trigger, so this
    exact fill is slightly kinder than the path allowed. *)

val run : config -> Fair_market_store.market -> result list
(** All of the above, in that order. *)

val passed : result list -> bool
(** Every gated check passed. *)
