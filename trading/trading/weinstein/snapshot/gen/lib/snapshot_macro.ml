open Core
module Bar_reader = Weinstein_strategy.Bar_reader
module Strategy_config = Weinstein_strategy.Weinstein_strategy_config

type breadth = {
  ad_bars : Macro.ad_bar list;
  breadth_bars : Macro.breadth_bar list;
}

let no_breadth = { ad_bars = []; breadth_bars = [] }

(* The A-D rows, rescaled per [config.ad_splice_rescale] as the runner does. *)
let _load_ad_bars ~(config : Weinstein_strategy.config) ~data_dir =
  Weinstein_strategy.Ad_bars.load_with ~rescale:config.ad_splice_rescale
    ~max_interior_gap_days:
      Weinstein_strategy.Ad_bars.default_max_interior_gap_days ~data_dir

let load_breadth ~(config : Weinstein_strategy.config) ~data_dir =
  if config.skip_ad_breadth then no_breadth
  else
    {
      ad_bars = _load_ad_bars ~config ~data_dir;
      breadth_bars = Weinstein_strategy.Breadth_bars.load ~data_dir;
    }

(* [Weinstein_strategy.config] is a re-declared twin of the library record that
   [run_macro_only] takes; cross over by sexp, as the strategy's own tests do. *)
let _strategy_config (config : Weinstein_strategy.config) =
  Strategy_config.config_of_sexp (Weinstein_strategy.sexp_of_config config)

(* The per-run A-D cache, built as [Weinstein_strategy.make_with_state] builds
   it. *)
let _ad_series ~(config : Strategy_config.config) ad_bars =
  Weinstein_strategy.Ad_series_cache.of_weekly_ad_bars
    ~momentum_period:config.macro_config.indicator_thresholds.momentum_period
    (Ad_bars_aggregation.daily_to_weekly ad_bars)

let _breadth_series = function
  | [] -> None
  | bars -> Some (Weinstein_strategy.Breadth_series_cache.of_daily_bars bars)

let analyze ~config ~bar_reader ~as_of breadth =
  let config = _strategy_config config in
  let index_view =
    Bar_reader.weekly_view_for bar_reader ~symbol:config.indices.primary
      ~n:config.lookback_bars ~as_of
  in
  (* Empty: see the .mli on why the strategy's index prior stage is [None]. *)
  let prior_stages = Hashtbl.create (module String) in
  Weinstein_strategy.Weinstein_strategy_macro.run_macro_only
    ?breadth_series:(_breadth_series breadth.breadth_bars)
    ~config
    ~ad_series:(_ad_series ~config breadth.ad_bars)
    ~prior_macro:(ref Weinstein_types.Neutral)
    ~prior_macro_result:(ref None) ~bar_reader ~prior_stages ~current_date:as_of
    ~index_view ()
