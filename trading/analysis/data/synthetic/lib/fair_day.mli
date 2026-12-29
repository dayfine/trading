(** One day of one series: from the day's shocks to a price bar and a volume.
    {!Fair_market} describes the model. *)

type t = {
  shocks : float array;  (** Total zero-mean shock of each step. *)
  variance : float;  (** Total variance of the day, known before it starts. *)
  drift : float;  (** Total log drift of the day; 0 in a fair game. *)
}

type log_bar = { open_ : float; high : float; low : float; close : float }
(** The day's bar in log prices, not rounded. *)

val price_tick : float
(** Smallest price written, 0.0001. A path below it is reported at the tick. *)

val step_log_return : shock:float -> variance:float -> drift:float -> float
(** [shock - variance / 2 + drift]. With [shock] normal of mean 0 and the given
    variance, and no drift, the expected gross return is exactly 1. *)

val walk :
  shares:float array ->
  extremes:Stdlib.Random.State.t option ->
  from:float ->
  t ->
  log_bar
(** Walks the day's steps from the log price [from], the previous close. The
    open is the price after the overnight step 0. High and low cover the open
    and every later point; given a random stream in [extremes], also the highest
    and lowest value a continuous path reaches between points. *)

val bar : date:Core.Date.t -> volume:int -> log_bar -> Types.Daily_price.t
(** The bar in prices, rounded to 4 decimals. *)

val volume :
  Fair_market_config.volume ->
  rng:Stdlib.Random.State.t ->
  log_level:float ->
  long_run_sd:float ->
  t ->
  int
(** Shares traded, at least 1: lognormal around [log_level], higher the larger
    the day's total shock is next to [long_run_sd]. The shock's sign is never
    used. *)

val drifts :
  Fair_market_config.t -> rng:Stdlib.Random.State.t -> days:int -> float array
(** Each day's drift under the trend switch: up, flat and down regimes of
    geometric length, moving to one of the other two when one ends. *)
