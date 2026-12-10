(** Input and output types of the strategy profile card
    ([dev/plans/strategy-profile-card-2026-12-09.md], step 2).

    Inputs are one backtest {e cell} (one arm at one seed): its daily equity
    curve, closed trades, weekly macro trend and the pain metrics the simulator
    already wrote to [summary.sexp]. Outputs are one {!cell_profile} per cell
    covering aspects A (trade payoff), B (market convexity), C (tail
    dependence), E (pain) and F (deployment), plus aspect D (path fragility)
    across cells of one arm. Every ratio that can be undefined on a degenerate
    input (no trades, no losers, zero variance) is a [float option]. *)

open Core

(** {1 Inputs} *)

(** Macro trend state as written by the strategy into [macro_trend.sexp]. *)
type trend = Bullish | Neutral | Bearish [@@deriving sexp, compare, equal]

val all_trends : trend list
(** [[Bullish; Neutral; Bearish]], the order the card prints them in. *)

type trade = {
  symbol : string;
  entry_date : Date.t;
  exit_date : Date.t;
  days_held : int;
  entry_price : float;
  quantity : float;
  pnl_dollars : float;
  pnl_percent : float;
  entry_stop : float option;  (** [None] when the column is absent or blank. *)
}
[@@deriving sexp]
(** One closed round trip from [trades.csv]. *)

type macro_week = { date : Date.t; trend : trend } [@@deriving sexp]
(** One weekly row of [macro_trend.sexp]; the trend is in force from [date]'s
    close until the next row. *)

type pain = {
  max_drawdown_pct : float option;
  ulcer_index : float option;
  time_in_drawdown_pct : float option;
  max_drawdown_duration_days : float option;
}
[@@deriving sexp]
(** Aspect E, read verbatim from [summary.sexp] (never recomputed). *)

type cell = {
  arm : string;
  seed : string;
  equity : (Date.t * float) list;  (** Daily, date-ascending. *)
  trades : trade list;
  macro : macro_week list;  (** Date-ascending; may be empty. *)
  pain : pain;
}
(** Everything the profile reads about one run cell. *)

(** {1 Outputs} *)

type payoff = {
  n_trades : int;
  n_zero_risk : int;
      (** Trades skipped from the R statistics: no stop or zero initial risk. *)
  win_rate_pct : float option;
  avg_win_pct : float option;
  avg_loss_pct : float option;
  win_loss_ratio : float option;  (** [avg_win_pct / |avg_loss_pct|]. *)
  r_skew : float option;
  worst_r : float option;
  mean_days_winners : float option;
  mean_days_losers : float option;
}
[@@deriving sexp]
(** Aspect A. R per trade is
    [pnl_dollars / (quantity * |entry_price - entry_stop|)]. *)

type episode = {
  name : string;
  start_date : Date.t;  (** After clipping to the run window. *)
  end_date : Date.t;
  clipped : bool;  (** The run window cut the episode short. *)
  strategy_return_pct : float;
  index_return_pct : float;
}
[@@deriving sexp]
(** Strategy vs index return over one fixed market drawdown. *)

type convexity = {
  n_weeks : int;  (** Paired weekly (Friday close) returns. *)
  gamma : float option;  (** Quadratic coefficient of strat on index. *)
  bucket_asymmetry : float option;
  up_capture : float option;
  down_capture : float option;
  beta : float option;
  episodes : episode list;
}
[@@deriving sexp]
(** Aspect B, on weekly percent returns vs the index. *)

type top_trade = {
  symbol : string;
  entry_date : Date.t;
  pnl_dollars : float;
  pnl_percent : float;
}
[@@deriving sexp]

type tail = {
  total_pnl : float;  (** Sum of realized [pnl_dollars]. *)
  top1_share : float option;  (** Of [total_pnl]; [None] when it is <= 0. *)
  top5_share : float option;
  log_end_without_top : (int * float option) list;
      (** [(k, ln((end - top-k pnl) / end))]; an upper bound on dependence,
          since a removed trade's cash would have bought something else. *)
  n_ge_100pct : int;
  n_ge_400pct : int;
  top_trades : top_trade list;  (** Best first. *)
}
[@@deriving sexp]
(** Aspect C. *)

type state_deployment = {
  trend : trend;
  n_weeks : int;
  log_return : float;  (** Chained weekly log return while in this state. *)
  mean_invested_pct : float option;
  mean_invested_marked_pct : float option;
      (** As [mean_invested_pct] but marked to market; [None] when no bars were
          supplied. *)
}
[@@deriving sexp]

type deployment = {
  mean_invested_pct : float option;
      (** Daily open-trade value {e at cost} over portfolio value. Positions
          still open at the end of the run are not in [trades.csv] and are
          missed. *)
  mean_invested_marked_pct : float option;
      (** Same, with each open trade marked to market on its adjusted closes;
          [None] when no bars lookup was supplied. *)
  n_cost_fallback_trades : int;
      (** Trades the marked series valued at cost for lack of bars. [0] when no
          bars lookup was supplied. *)
  by_state : state_deployment list;
}
[@@deriving sexp]
(** Aspect F. *)

type cell_profile = {
  arm : string;
  seed : string;
  start_date : Date.t;
  end_date : Date.t;
  log_growth : float;  (** [ln(end value / start value)]. *)
  payoff : payoff;
  convexity : convexity;
  tail : tail;
  pain : pain;
  deployment : deployment;
}
[@@deriving sexp]

type fragility = {
  arm : string;
  n_cells : int;
  sd_log_growth : float option;  (** Sample SD; [None] below 2 cells. *)
  reference : string option;
  n_pairs : int;  (** Seeds present in both this arm and the reference. *)
  mean_log_diff : float option;
  sd_log_diff : float option;
}
[@@deriving sexp]
(** Aspect D for one arm. *)

type profile = { cells : cell_profile list; fragility : fragility list }
[@@deriving sexp]
(** The whole [profile.sexp]. *)
