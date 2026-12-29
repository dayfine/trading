(** Sector-ETF ratings for one weekly snapshot, split out of
    {!Weekly_snapshot_generator}: each sector ETF analysed with
    {!Sector.analyze} against the primary index, on the strategy's weekly bars
    as of the date, its stage classified with the config's [stage_config]. An
    ETF with no bars is skipped, and {!missing_fund_warnings} names it. *)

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

val missing_fund_warnings :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Date.t ->
  string list
(** One line per configured sector ETF that has no bars as of the date, naming
    the ETF and the sector left unrated. Empty when every ETF has bars. The
    2026-07-31 list was published with no sector rated and nothing said so
    (issue #3941). *)

val names_rated :
  config:Weinstein_strategy.config ->
  bar_reader:Weinstein_strategy.Bar_reader.t ->
  as_of:Date.t ->
  index_bars:Types.Daily_price.t list ->
  Screener.sector_rating ->
  string list
(** The sector names whose ETF analyses to the given rating, deduplicated and
    sorted. *)
