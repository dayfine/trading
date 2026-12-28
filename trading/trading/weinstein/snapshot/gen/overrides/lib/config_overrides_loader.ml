open Core

let load_and_apply ~overrides_path config =
  let overlays =
    try Sexp.load_sexps overrides_path
    with exn ->
      failwith
        (Printf.sprintf "Failed to load config overrides from %s: %s"
           overrides_path (Exn.to_string exn))
  in
  Backtest.Overlay_validator.apply_overrides config overlays

let enable_short_side ?overrides_path () =
  let base =
    Weinstein_strategy.default_config ~universe:[] ~index_symbol:"GSPC.INDX"
  in
  let config =
    match overrides_path with
    | None -> base
    | Some overrides_path -> load_and_apply ~overrides_path base
  in
  config.enable_short_side
