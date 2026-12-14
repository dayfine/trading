(** The generator CLI's base strategy config and the symbols it loads bars for.

    The base mirrors the backtest runner's ([Runner._runner_base_config]): the
    default config over the universe, the SPDR sector ETFs, and the global
    indices of the macro's global-consensus vote (issue #3753). Config overrides
    are applied on top by the caller. *)

val base :
  ticker_sectors:(string * string) list ->
  index_symbol:string ->
  Weinstein_strategy.config
(** [base ~ticker_sectors ~index_symbol] is {!Weinstein_strategy.default_config}
    over the tickers of [ticker_sectors], with [indices.global] set to
    {!Weinstein_strategy.Macro_inputs.default_global_indices} and [sector_etfs]
    to {!Weinstein_strategy.Macro_inputs.spdr_sector_etfs}. *)

val symbols_to_load :
  ticker_sectors:(string * string) list ->
  Weinstein_strategy.config ->
  string list
(** [symbols_to_load ~ticker_sectors config] is every symbol the generator reads
    bars for: the primary index, every sector ETF, every global index and the
    universe tickers, deduplicated and sorted. *)
