(** [Generator_config]: the CLI's base config mirrors the backtest runner's
    (global indices and SPDR sector ETFs, issue #3753), and the bar-load list
    covers the index, every ETF, every global index and every ticker. *)

open Core
open OUnit2
open Matchers
module Generator_config = Weinstein_snapshot_gen.Generator_config
module Macro_inputs = Weinstein_strategy.Macro_inputs

let _ticker_sectors =
  [ ("MSFT", "Information Technology"); ("AAPL", "Information Technology") ]

let _base () =
  Generator_config.base ~ticker_sectors:_ticker_sectors
    ~index_symbol:"GSPC.INDX"

let test_base_mirrors_runner _ =
  assert_that (_base ())
    (all_of
       [
         field
           (fun (c : Weinstein_strategy.config) -> c.indices.primary)
           (equal_to "GSPC.INDX");
         field
           (fun (c : Weinstein_strategy.config) -> c.indices.global)
           (all_of
              [ not_ is_empty; equal_to Macro_inputs.default_global_indices ]);
         field
           (fun (c : Weinstein_strategy.config) -> c.sector_etfs)
           (equal_to Macro_inputs.spdr_sector_etfs);
         field
           (fun (c : Weinstein_strategy.config) -> c.universe)
           (equal_to [ "MSFT"; "AAPL" ]);
       ])

let test_symbols_to_load _ =
  let expected =
    "GSPC.INDX" :: "MSFT" :: "AAPL"
    :: List.map Macro_inputs.default_global_indices ~f:fst
    @ List.map Macro_inputs.spdr_sector_etfs ~f:fst
    |> List.dedup_and_sort ~compare:String.compare
  in
  assert_that
    (Generator_config.symbols_to_load
       ~ticker_sectors:(("AAPL", "Information Technology") :: _ticker_sectors)
       (_base ()))
    (all_of
       [
         equal_to expected;
         size_is
           (3
           + List.length Macro_inputs.default_global_indices
           + List.length Macro_inputs.spdr_sector_etfs);
       ])

let suite =
  "generator_config"
  >::: [
         "base mirrors the runner's indices and sector ETFs"
         >:: test_base_mirrors_runner;
         "symbols_to_load: index, ETFs, globals and tickers, deduplicated"
         >:: test_symbols_to_load;
       ]

let () = run_test_tt_main suite
