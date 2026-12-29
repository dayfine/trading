(** generate_fair_market -- write one no-trend test market.

    {v
      generate_fair_market.exe -seed 1000 -output-dir <dir>
      generate_fair_market.exe -seed 1000 -trend -output-dir <dir>
      generate_fair_market.exe -seed 1000 -index-drift 0.08 -winners -output-dir <dir>
    v}

    Market seeds 0-79 belong to the pre-registered no-trend test and 100-119 to
    the planted-winners test; use 1000 and up for anything else.

    [-print-config] prints the default config; edit it and pass it back with
    [-config]. See [Synthetic.Fair_market] for the model and
    [Synthetic.Fair_market_store] for the files written. *)

open Core

let _load_config = function
  | None -> Synthetic.Fair_market_config.default
  | Some path ->
      Sexp.load_sexp_conv_exn path Synthetic.Fair_market_config.t_of_sexp

let _apply_flags (config : Synthetic.Fair_market_config.t) ~trend ~index_drift
    ~winners ~continuous_extremes =
  let config =
    if trend then Synthetic.Fair_market_config.with_trend config else config
  in
  let config =
    Option.fold index_drift ~init:config
      ~f:Synthetic.Fair_market_config.with_index_drift
  in
  let config =
    if winners then Synthetic.Fair_market_config.with_winners config else config
  in
  let calendar =
    {
      config.calendar with
      continuous_extremes =
        config.calendar.continuous_extremes || continuous_extremes;
    }
  in
  { config with calendar }

let _generate config ~seed ~output_dir =
  match Synthetic.Fair_market_store.write ~dir:output_dir config ~seed with
  | Ok () -> eprintf "Wrote market %d to %s\n%!" seed output_dir
  | Error status ->
      eprintf "Error: %s\n%!" (Status.show status);
      exit 1

let _run ~config ~trend ~index_drift ~winners ~continuous_extremes ~print_config
    ~seed ~output_dir =
  let config =
    _apply_flags (_load_config config) ~trend ~index_drift ~winners
      ~continuous_extremes
  in
  match output_dir with
  | _ when print_config ->
      print_s (Synthetic.Fair_market_config.sexp_of_t config)
  | Some output_dir -> _generate config ~seed ~output_dir
  | None ->
      eprintf "Error: -output-dir is required\n%!";
      exit 1

let command =
  Command.basic ~summary:"Generate a no-trend test market for the backtest"
    (let%map_open.Command seed =
       flag "seed"
         (optional_with_default 0 int)
         ~doc:"N Market seed (default 0)"
     and output_dir =
       flag "output-dir" (optional string)
         ~doc:"DIR New directory, usable as TRADING_DATA_DIR"
     and config =
       flag "config" (optional string)
         ~doc:"FILE Config sexp (default: the built-in config)"
     and trend = flag "trend" no_arg ~doc:" Turn the per-stock drift regimes on"
     and index_drift =
       flag "index-drift" (optional float)
         ~doc:"X Log drift a year of the market factor (default: the config's)"
     and winners =
       flag "winners" no_arg ~doc:" Plant big winners and write planted.csv"
     and continuous_extremes =
       flag "continuous-extremes" no_arg
         ~doc:" Highs and lows of a continuous path, not only of its points"
     and print_config =
       flag "print-config" no_arg ~doc:" Print the config and stop"
     in
     fun () ->
       _run ~config ~trend ~index_drift ~winners ~continuous_extremes
         ~print_config ~seed ~output_dir)

let () = Command_unix.run command
