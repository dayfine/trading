(** Strategy profile card types. See .mli. *)

open Core

type trend = Bullish | Neutral | Bearish [@@deriving sexp, compare, equal]

let all_trends = [ Bullish; Neutral; Bearish ]

type trade = {
  symbol : string;
  entry_date : Date.t;
  exit_date : Date.t;
  days_held : int;
  entry_price : float;
  quantity : float;
  pnl_dollars : float;
  pnl_percent : float;
  entry_stop : float option;
}
[@@deriving sexp]

type macro_week = { date : Date.t; trend : trend } [@@deriving sexp]

type pain = {
  max_drawdown_pct : float option;
  ulcer_index : float option;
  time_in_drawdown_pct : float option;
  max_drawdown_duration_days : float option;
}
[@@deriving sexp]

type cell = {
  arm : string;
  seed : string;
  equity : (Date.t * float) list;
  trades : trade list;
  macro : macro_week list;
  pain : pain;
}

type payoff = {
  n_trades : int;
  n_zero_risk : int;
  win_rate_pct : float option;
  avg_win_pct : float option;
  avg_loss_pct : float option;
  win_loss_ratio : float option;
  r_skew : float option;
  worst_r : float option;
  mean_days_winners : float option;
  mean_days_losers : float option;
}
[@@deriving sexp]

type episode = {
  name : string;
  start_date : Date.t;
  end_date : Date.t;
  clipped : bool;
  strategy_return_pct : float;
  index_return_pct : float;
}
[@@deriving sexp]

type convexity = {
  n_weeks : int;
  gamma : float option;
  bucket_asymmetry : float option;
  up_capture : float option;
  down_capture : float option;
  beta : float option;
  episodes : episode list;
}
[@@deriving sexp]

type top_trade = {
  symbol : string;
  entry_date : Date.t;
  pnl_dollars : float;
  pnl_percent : float;
}
[@@deriving sexp]

type tail = {
  total_pnl : float;
  top1_share : float option;
  top5_share : float option;
  log_end_without_top : (int * float option) list;
  n_ge_100pct : int;
  n_ge_400pct : int;
  top_trades : top_trade list;
}
[@@deriving sexp]

type state_deployment = {
  trend : trend;
  n_weeks : int;
  log_return : float;
  mean_invested_pct : float option;
  mean_invested_marked_pct : float option;
}
[@@deriving sexp]

type deployment = {
  mean_invested_pct : float option;
  mean_invested_marked_pct : float option;
  n_cost_fallback_trades : int;
  by_state : state_deployment list;
}
[@@deriving sexp]

type cell_profile = {
  arm : string;
  seed : string;
  start_date : Date.t;
  end_date : Date.t;
  log_growth : float;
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
  sd_log_growth : float option;
  reference : string option;
  n_pairs : int;
  mean_log_diff : float option;
  sd_log_diff : float option;
}
[@@deriving sexp]

type profile = { cells : cell_profile list; fragility : fragility list }
[@@deriving sexp]
