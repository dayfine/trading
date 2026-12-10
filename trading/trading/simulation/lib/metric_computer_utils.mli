(** Shared utilities for metric computers. *)

val trading_days_per_year : float
(** Standard trading days per year (252). *)

val is_trading_day_step :
  Trading_simulation_types.Simulator_types.step_result -> bool
(** True if the step has real market data — i.e. the simulator saw at least one
    bar for any symbol on [step.date]. Reads [step_result.had_market_bars]
    directly. *)

val paired_step_return :
  prev_value:float option ->
  Trading_simulation_types.Simulator_types.step_result ->
  (float * float) option
(** [(strategy_return_pct, benchmark_return_pct)] for one trading-day step, both
    over the same interval: the strategy return is [step.portfolio_value]
    against [prev_value] (the previous trading-day step's portfolio value); the
    benchmark return is [step.benchmark_return]. [None] when there is no
    previous value (the first step, whose benchmark return spans a bar before
    the run), when the step carries no benchmark return, or when
    [prev_value <= 0]. Pairing per step keeps the two series date-aligned when
    the benchmark has no bar on some step. *)
