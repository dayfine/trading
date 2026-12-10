(** Compute the six profile aspects from loaded cells. Pure: same inputs, same
    profile.

    - A {!payoff}: per-trade shape from [trades.csv].
    - B {!convexity}: weekly (Friday close) strategy vs index returns, plus
      fixed market drawdown episodes clipped to the run window.
    - C {!tail}: how much of the realized pnl rides on the best trades.
    - D {!fragility}: across-seed spread of log end value, per arm.
    - E: copied from the cell ([summary.sexp]).
    - F: {!Profile_deployment}. *)

open Core

type episode_window = { name : string; start_date : Date.t; end_date : Date.t }
(** A fixed market drawdown to compare strategy and index over. *)

type config = {
  episodes : episode_window list;
  remove_top_k : int list;
      (** Aspect C: report end value with the top [k] trades removed. *)
  n_top_trades : int;  (** Aspect C: how many best trades to list. *)
}

val default_config : config
(** Episodes 2000-03-24..2002-10-09, 2007-10-09..2009-03-09,
    2020-02-19..2020-03-23 and 2022-01-03..2022-10-12; [remove_top_k] =
    [[1; 3; 5]]; [n_top_trades] = 5. *)

val r_multiple : Profile_types.trade -> float option
(** [pnl_dollars / (quantity * |entry_price - entry_stop|)]; [None] when the
    stop is missing or the initial risk is not positive. *)

val payoff : Profile_types.trade list -> Profile_types.payoff
(** Aspect A. A winner has [pnl_dollars > 0]; everything else is a loser. *)

val convexity :
  config ->
  equity:(Date.t * float) list ->
  index:(Date.t * float) list ->
  Profile_types.convexity
(** Aspect B. Episode returns use the last value on or before each clipped
    endpoint; an episode outside the window (or without index data) is dropped.
*)

val tail :
  config -> end_value:float -> Profile_types.trade list -> Profile_types.tail
(** Aspect C. Shares are of the total realized pnl and are [None] when that
    total is not positive. [log_end_without_top] subtracts the top [k] pnl from
    [end_value] arithmetically (an upper bound on dependence); [None] when the
    remainder is not positive. *)

val cell_profile :
  ?bars:(string -> (Date.t * float) list option) ->
  config ->
  index:(Date.t * float) list ->
  Profile_types.cell ->
  Profile_types.cell_profile
(** Aspects A, B, C, E, F for one cell. Raises on an empty equity curve. [bars]
    (adjusted closes per traded symbol) switches on the marked-to-market
    exposure of aspect F; see {!Profile_deployment.deployment}. *)

val fragility :
  reference:string option ->
  Profile_types.cell_profile list ->
  Profile_types.fragility list
(** Aspect D, one row per arm in order of first appearance. Cells of the
    [reference] arm pair with the other arms' cells by equal [seed]. *)

val profile :
  ?bars:(string -> (Date.t * float) list option) ->
  config ->
  index:(Date.t * float) list ->
  reference:string option ->
  Profile_types.cell list ->
  Profile_types.profile
(** All cells' profiles plus {!fragility}. *)
