(** Sector-ETF ratings for one weekly snapshot, split out of
    {!Weekly_snapshot_generator}: each sector ETF analysed with
    {!Sector.analyze} against the primary index, on the strategy's weekly bars
    as of the date, its stage classified with the config's [stage_config]. An
    ETF with no bars is skipped. *)

open Core

val sector_map :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Date.t ->
  ticker_sectors:(string * string) list ->
  index_bars:Types.Daily_price.t list ->
  (string, Screener.sector_context) Hashtbl.t
(** Each ETF's sector context written onto every ticker of its sector in
    [ticker_sectors]. Tickers of a skipped ETF are absent (the screener's
    Neutral default). *)

val names_rated :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Date.t ->
  index_bars:Types.Daily_price.t list ->
  Screener.sector_rating ->
  string list
(** The sector names whose ETF analyses to the given rating, deduplicated and
    sorted. *)
