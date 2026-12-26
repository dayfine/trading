(** The weekly snapshot's macro regime, computed the way the backtest computes
    it (issue #3753).

    The generator used to call {!Macro.analyze} on the primary index alone (no
    A-D breadth, no global indices, no prior stage). The backtest feeds the A-D
    series, the participation-breadth series and the global indices, so the two
    disagreed at turning points: on 6 of the 10 first non-Bearish Fridays after
    a backtest bear run the picks read Bearish and listed nothing.

    {!analyze} now calls the strategy's own
    {!Weinstein_strategy.Weinstein_strategy_macro.run_macro_only} with the same
    inputs the strategy builds in [Weinstein_strategy.make_with_state]:

    - the weekly A-D series ({!Ad_bars_aggregation.daily_to_weekly} of the daily
      rows, cached by {!Weinstein_strategy.Ad_series_cache}) and the
      participation-breadth series, both loaded from [<data_dir>/breadth/] by
      {!load_breadth} with the runner's loaders and its [skip_ad_breadth]
      switch;
    - the global indices named by [config.indices.global], read from the same
      bar reader as everything else;
    - the index's previous stage, by the strategy's own rule. By default that is
      a lookup in the per-symbol [prior_stages] table, which only the universe
      screen and the held-position stop pass write. The index is neither, so the
      strategy finds nothing and the empty table passed here matches it. That is
      a gap in the strategy, not a design choice (issue #3883). With
      [config.index_prior_stage_from_bars] both callers derive the stage from
      the index's weekly bars ([Index_prior_stage]) and never read the table, so
      a generator that starts afresh each Friday still matches without replaying
      earlier weeks. *)

type breadth = {
  ad_bars : Macro.ad_bar list;
      (** Daily advance/decline rows ({!Weinstein_strategy.load_ad_bars}, the
          backtest runner's loader, so [config.ad_splice_rescale] applies). *)
  breadth_bars : Macro.breadth_bar list;
      (** Daily participation-breadth rows
          ({!Weinstein_strategy.Breadth_bars.load}). *)
}
(** The breadth inputs of the macro, loaded once per run. *)

val no_breadth : breadth
(** No breadth rows: the macro's A-D indicators read nothing and its
    [breadth_state] is the projection of its trend. The degraded mode the
    backtest runs in when the CSVs are missing or [skip_ad_breadth] is set. *)

val load_breadth :
  config:Weinstein_strategy.config -> data_dir:string -> breadth
(** [load_breadth ~config ~data_dir] reads [<data_dir>/breadth/] with the
    backtest runner's two loaders, or returns {!no_breadth} when
    [config.skip_ad_breadth] is set (the runner's switch). Missing files load as
    empty. *)

val analyze :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Core.Date.t ->
  breadth ->
  Macro.result
(** [analyze ~config ~bar_reader ~as_of breadth] is the macro result the
    strategy computes on the Friday [as_of] from the same bars and breadth. Rows
    of [breadth] dated after [as_of] are not read. *)
