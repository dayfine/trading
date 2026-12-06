(* Resistance-history feed: when armed (> 0), a second, deeper weekly view for
   the resistance/support callbacks only. Survivors-only, so the extra view is
   fetched for the small Phase-1-surviving fraction. *)
let _resistance_stock ~resistance_lookback_bars ~bar_reader ~symbol ~as_of =
  if resistance_lookback_bars <= 0 then None
  else
    Some
      (Bar_reader.weekly_view_for bar_reader ~symbol ~n:resistance_lookback_bars
         ~as_of)

let _callbacks ~stock_analysis_config ~resistance_stock ~bar_reader ~index_view
    ~ticker ~stock_view =
  Panel_callbacks.stock_analysis_callbacks_of_weekly_views
    ?ma_cache:(Bar_reader.ma_cache bar_reader)
    ?resistance_stock ~stock_symbol:ticker
    ?weekly_sidetable:
      (Bar_reader.weekly_sidetable_for bar_reader ~symbol:ticker)
    ~snapshot_cb:(Bar_reader.snapshot_callbacks bar_reader)
    ~sketch_warehouse:(Bar_reader.sketch_warehouse bar_reader)
    ~sidetable_basis:(Bar_reader.sidetable_basis bar_reader)
    ~config:stock_analysis_config ~stock:stock_view ~benchmark:index_view ()

let _analyze ~(config : Weinstein_strategy_config.config) ~stock_analysis_config
    ~rs_deep ~bar_reader ~index_view
    ( ticker,
      (stock_view : Snapshot_runtime.Snapshot_bar_views.weekly_view),
      prior_stage,
      _ ) =
  let as_of_date = stock_view.dates.(stock_view.n - 1) in
  let resistance_stock =
    _resistance_stock ~resistance_lookback_bars:config.resistance_lookback_bars
      ~bar_reader ~symbol:ticker ~as_of:as_of_date
  in
  let callbacks =
    _callbacks ~stock_analysis_config ~resistance_stock ~bar_reader ~index_view
      ~ticker ~stock_view
    (* B3: RS-only deeper views when [rs_trend_lookback] outgrows the window. *)
    |> Rs_trend_depth.apply rs_deep ~bar_reader ~symbol:ticker ~as_of:as_of_date
  in
  Stock_analysis.analyze_with_callbacks ~config:stock_analysis_config ~ticker
    ~callbacks ~prior_stage ~as_of_date

let analyzer ~config ~stock_analysis_config ~bar_reader ~index_view
    ~current_date =
  let rs_deep =
    Rs_trend_depth.prepare ~config ~bar_reader ~as_of:current_date
  in
  _analyze ~config ~stock_analysis_config ~rs_deep ~bar_reader ~index_view
