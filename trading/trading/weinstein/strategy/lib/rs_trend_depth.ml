open Core

(* A lookback below 1 would index past the RS history ([n < 0]) or never see a
   crossover ([0]); reject it as a spec error. *)
let _trend_lookback = function
  | None -> Rs.default_config.trend_lookback
  | Some n when n < 1 ->
      invalid_argf "rs_trend_lookback must be >= 1, got %d" n ()
  | Some n -> n

let rs_config ~(config : Weinstein_strategy_config.config) : Rs.config =
  {
    Rs.default_config with
    trend_lookback = _trend_lookback config.rs_trend_lookback;
    enable_positive_declining = config.enable_rs_positive_declining;
  }

let extra_depth ~(config : Weinstein_strategy_config.config) =
  let floor = Rs.min_aligned_bars_for_trend (rs_config ~config) in
  Option.some_if (floor > config.lookback_bars) floor

type t = {
  depth : int;
  benchmark : Snapshot_runtime.Snapshot_bar_views.weekly_view;
}

(* The deeper context at [depth]: the primary index's weekly view. *)
let _at_depth ~(config : Weinstein_strategy_config.config) ~bar_reader ~as_of
    depth =
  let symbol = config.indices.primary in
  let benchmark =
    Bar_reader.weekly_view_for bar_reader ~symbol ~n:depth ~as_of
  in
  { depth; benchmark }

let prepare ~config ~bar_reader ~as_of =
  Option.map (extra_depth ~config) ~f:(_at_depth ~config ~bar_reader ~as_of)

let apply deep ~bar_reader ~symbol ~as_of (callbacks : Stock_analysis.callbacks)
    =
  match deep with
  | None -> callbacks
  | Some { depth; benchmark } ->
      let stock =
        Bar_reader.weekly_view_for bar_reader ~symbol ~n:depth ~as_of
      in
      {
        callbacks with
        rs = Panel_callbacks.rs_callbacks_of_weekly_views ~stock ~benchmark;
      }
