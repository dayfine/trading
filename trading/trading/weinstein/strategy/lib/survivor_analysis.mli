(** The screen's Phase-2 analysis of one Phase-1 survivor: build the full
    {!Stock_analysis.callbacks} bundle (stage / RS / volume / resistance) over
    the survivor's weekly view and run {!Stock_analysis.analyze_with_callbacks}.

    Extracted from [Weinstein_strategy_screening] so the exact composition the
    screen runs — including the RS-only deeper views of {!Rs_trend_depth} — is
    the one tests call ([test_rs_trend_lookback.ml]). *)

val analyzer :
  config:Weinstein_strategy_config.config ->
  stock_analysis_config:Stock_analysis.config ->
  bar_reader:Bar_reader.t ->
  index_view:Snapshot_runtime.Snapshot_bar_views.weekly_view ->
  current_date:Core.Date.t ->
  string
  * Snapshot_runtime.Snapshot_bar_views.weekly_view
  * Weinstein_types.stage option
  * 'a ->
  Stock_analysis.t
(** [analyzer ~config ~stock_analysis_config ~bar_reader ~index_view
     ~current_date] is the per-survivor analysis for one screen. Applying the
    labelled arguments reads, once, the deeper RS benchmark view
    ({!Rs_trend_depth.prepare}; nothing at the default config). The returned
    function takes a survivor [(ticker, stock_view, prior_stage, _)] and:

    - reads a deeper resistance view when [config.resistance_lookback_bars > 0]
      (the resistance-history feed);
    - builds the callbacks over [stock_view] and [index_view], then swaps the RS
      callbacks onto deeper views when [config.rs_trend_lookback] needs more
      than [lookback_bars] weeks ({!Rs_trend_depth.apply});
    - analyses as of [stock_view]'s newest date with [prior_stage] — the value
      Phase 1 captured before any [prior_stages] update, so every survivor on a
      Friday sees the same "previous Friday" snapshot.

    [stock_analysis_config] is the screen's
    [Weinstein_strategy.stock_analysis_config_for config]. The fourth tuple
    element (Phase 1's stage result) is ignored. *)
