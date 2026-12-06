(** The RS trend lookback the screen classifies on, and the extra weekly history
    it needs (B3, [dev/plans/scoring-axes-2026-12-06.md]).

    {!Rs} labels a trend by comparing the newest normalized RS entry with the
    one [trend_lookback] entries back, so it needs
    {!Rs.min_aligned_bars_for_trend} aligned weekly bars. Under-sizing does not
    error: the comparison silently clamps to a shorter span
    ([test_rs_trend_live.clamp_band_compares_over_a_shorter_span]). The standard
    screen view is [Weinstein_strategy_config.lookback_bars] deep (56, exactly
    the floor at the default lookback of 4), so a longer [rs_trend_lookback]
    would be clamped back to the old window if nothing grew the history.

    This module grows it for RS {b only}: when the floor exceeds
    [lookback_bars], the screen's Phase-2 analyzer
    ({!Survivor_analysis.analyzer}) reads one deeper benchmark view per Friday
    and one deeper stock view per survivor, and swaps the RS callbacks onto
    them. Stage, volume, breakout and resistance keep the standard window, so an
    [rs_trend_lookback] arm moves the RS label alone. At the default
    ([rs_trend_lookback = None]) no extra view is read and the callbacks are
    returned unchanged, bit-identical to before the field existed. *)

val rs_config : config:Weinstein_strategy_config.config -> Rs.config
(** [rs_config ~config] is {!Rs.default_config} with
    [enable_positive_declining = config.enable_rs_positive_declining] and
    [trend_lookback = config.rs_trend_lookback] when set ([None] keeps
    {!Rs.default_config}'s 4). The screen's [Stock_analysis.config] carries this
    record (via [Weinstein_strategy.stock_analysis_config_for]).

    @raise Invalid_argument
      when [config.rs_trend_lookback = Some n] with [n < 1]. *)

val extra_depth : config:Weinstein_strategy_config.config -> int option
(** [extra_depth ~config] is
    [Some (Rs.min_aligned_bars_for_trend (rs_config ~config))] when that floor
    exceeds [config.lookback_bars], else [None] (the standard view already
    covers it). [None] at the default config. *)

type t
(** One Friday's deeper RS context: the depth and the benchmark view at it. *)

val prepare :
  config:Weinstein_strategy_config.config ->
  bar_reader:Bar_reader.t ->
  as_of:Core.Date.t ->
  t option
(** [prepare ~config ~bar_reader ~as_of] reads the primary index's weekly view
    at {!extra_depth} when it is [Some], once per screen. [None] — and no read —
    when {!extra_depth} is [None]. *)

val apply :
  t option ->
  bar_reader:Bar_reader.t ->
  symbol:string ->
  as_of:Core.Date.t ->
  Stock_analysis.callbacks ->
  Stock_analysis.callbacks
(** [apply deep ~bar_reader ~symbol ~as_of callbacks] replaces [callbacks.rs]
    with RS callbacks over [symbol]'s weekly view at the deeper depth and the
    prepared benchmark view. [None] returns [callbacks] unchanged. *)
