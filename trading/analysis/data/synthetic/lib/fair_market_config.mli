(** Configuration of the no-trend ("fair game") test market.

    One record holds every number the generator uses, so a market is fully
    described by its config and its seed. See {!Fair_market} for the model. *)

open Core

type calendar = {
  start_date : Date.t;
      (** First day; bars start on the first weekday from here. *)
  years : int;  (** Calendar years covered; every weekday gets a bar. *)
  days_per_year : float;  (** Bars per year, used to annualise. *)
  intraday_steps : int;  (** Steps between the open and the close. *)
  overnight_variance_share : float;
      (** Share of a day's variance in the close-to-open step, in (0, 1). *)
  continuous_extremes : bool;
      (** [false]: high and low are the extremes of the simulated points.
          [true]: they also include what a continuous path reaches between two
          points. The high and the low each follow the exact Brownian-bridge
          extreme law, but are drawn independently within a step, so not from
          their joint law. The points themselves are the same either way. *)
}
[@@deriving sexp, eq, show]

type volatility = {
  market_annual : float;
  sector_annual : float;
  own_annual_min : float;  (** Own-shock volatility is uniform per stock... *)
  own_annual_max : float;  (** ...between these two values. *)
  garch_alpha : float;
      (** Weight of yesterday's squared shock in today's variance. *)
  garch_beta : float;  (** Weight of yesterday's variance. *)
}
[@@deriving sexp, eq, show]

type stocks = {
  count : int;
  symbol_prefix : string;  (** Symbols are the prefix and a 4-digit number. *)
  beta_min : float;
  beta_max : float;
  start_price_min : float;  (** Start prices are log-uniform. *)
  start_price_max : float;
}
[@@deriving sexp, eq, show]

type volume = {
  start_dollars_min : float;
      (** Typical dollar volume a day at the start price, log-uniform. *)
  start_dollars_max : float;
  move_sensitivity : float;
      (** Added log volume per long-run standard deviation of the day's move,
          whatever its sign. *)
  noise_sd : float;  (** Standard deviation of the daily log-volume noise. *)
}
[@@deriving sexp, eq, show]

type trend = {
  enabled : bool;  (** Off for the test, on for the positive control. *)
  annual_drift : float;  (** Log drift a year in an up regime, minus in down. *)
  mean_duration_days : float;  (** Mean length of one regime. *)
}
[@@deriving sexp, eq, show]

type context = {
  index_symbol : string;
  index_start_price : float;
  sector_etfs : (string * string) list;
      (** [(ETF symbol, sector name)]. These sectors are also the ones stocks
          are assigned to. *)
  global_indices : string list;
  global_beta : float;
  global_own_annual : float;
  write_context_series : bool;
      (** Also generate the ETFs and global indices, not only the index. *)
}
[@@deriving sexp, eq, show]
(** Series the strategy reads as market context and never trades. *)

type t = {
  calendar : calendar;
  volatility : volatility;
  stocks : stocks;
  volume : volume;
  trend : trend;
  context : context;
  index_annual_drift : float;
      (** Log drift a year of the market factor, any sign. Every series gets its
          beta's share. *)
  winners : Fair_winners.config;
      (** Stocks with a planted advance. Not together with [trend], whose
          regimes would give a base a drift. *)
}
[@@deriving sexp, eq, show]
(** A field added after the first markets were made is left out of the sexp at
    its default, so older config files parse and a market that does not use it
    keeps its [market_config.sexp] byte for byte. *)

val default : t
(** The market of [dev/plans/no-trend-market-test-2026-12-28.md]: 500 stocks, 13
    years from 2010-01-01, 78 intraday steps, trends off, no index drift, no
    winners. *)

val with_trend : t -> t
(** The same market with the trend switch on. The default regimes are those of
    the plan's amendment 2: drift 0.8 a year, 500 days on average. *)

val with_index_drift : t -> float -> t
(** The same market with this [index_annual_drift]. *)

val with_winners : t -> t
(** The same market with the planted winners on. *)

val last_date : calendar -> Date.t
(** The last calendar day covered. *)

val validate : t -> (unit, Status.t) Result.t
(** Every range is ordered and positive, counts are at least 1, and the variance
    recursion is stationary, and the winners, if on, fit in the calendar. All
    problems are reported together. *)
