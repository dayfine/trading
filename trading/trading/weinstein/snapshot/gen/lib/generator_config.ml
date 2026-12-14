open Core

let base ~ticker_sectors ~index_symbol : Weinstein_strategy.config =
  let universe = List.map ticker_sectors ~f:fst in
  let config = Weinstein_strategy.default_config ~universe ~index_symbol in
  {
    config with
    indices =
      {
        primary = index_symbol;
        global = Weinstein_strategy.Macro_inputs.default_global_indices;
      };
    sector_etfs = Weinstein_strategy.Macro_inputs.spdr_sector_etfs;
  }

let symbols_to_load ~ticker_sectors (config : Weinstein_strategy.config) =
  let tickers = List.map ticker_sectors ~f:fst in
  let etfs = List.map config.sector_etfs ~f:fst in
  let globals = List.map config.indices.global ~f:fst in
  (config.indices.primary :: etfs) @ globals @ tickers
  |> List.dedup_and_sort ~compare:String.compare
