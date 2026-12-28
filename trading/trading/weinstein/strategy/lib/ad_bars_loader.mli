(** The strategy-config side of the A-D bar loader: applies [ad_splice_rescale]
    from a {!Weinstein_strategy_config.config}. *)

val load :
  config:Weinstein_strategy_config.config ->
  data_dir:string ->
  Macro.ad_bar list
(** [load ~config ~data_dir] is the composed A-D bars ({!Ad_bars.load_with} at
    {!Ad_bars.default_max_interior_gap_days}) with [config.ad_splice_rescale]
    applied. The one A-D loader of the backtest runner and
    [Snapshot_macro.load_breadth] (weekly picks, [macro_dump]), so both read the
    rescale the same way. With the default config it equals {!Ad_bars.load}. It
    does not read [config.skip_ad_breadth]: callers check that flag first. *)
