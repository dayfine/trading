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

(* Two trading years cover the screener's longest daily lookback (the 30-week
   MA over daily bars plus the base / breakout-event windows). *)
let _base_warmup_days = 730
let _days_per_week = 7

(* Calendar slack on top of the resistance-history window. *)
let _resistance_buffer_days = 30

let warmup_days (config : Weinstein_strategy.config) =
  Int.max _base_warmup_days
    ((config.resistance_lookback_bars * _days_per_week)
    + _resistance_buffer_days)
  + (Int.max 0 config.entry_order_max_rest_weeks * _days_per_week)
