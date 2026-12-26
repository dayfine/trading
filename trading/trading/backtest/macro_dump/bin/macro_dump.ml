(** [macro_dump] — print the macro analyzer's per-indicator readings for every
    Friday in a window, as the Weinstein strategy computes them in a backtest.

    Usage:
    {[
      macro_dump.exe --spec <scenario.sexp> [--start D] [--end D] \
        [--data-dir DIR] [--breadth-data-dir DIR] \
        [--ad-advn CSV --ad-decln CSV] [--out FILE]
    ]}

    The macro config is the backtest runner's base config (primary index,
    default global indices, SPDR sector ETFs) with the spec's [config_overrides]
    applied by {!Backtest.Overlay_validator.apply_overrides}, so the record
    config and any overlay on it is what runs. Each Friday's result comes from
    {!Weinstein_snapshot_gen.Snapshot_macro.analyze}, which calls the strategy's
    own [Weinstein_strategy_macro.run_macro_only] with the inputs
    [Weinstein_strategy.make_with_state] builds: the index weekly view, the
    global-index views via [Macro_inputs], the A-D series ([Ad_bars.load] ->
    [Ad_bars_aggregation.daily_to_weekly] -> [Ad_series_cache]) and the
    participation breadth. The index's previous stage follows the config, as in
    the backtest (see [Snapshot_macro]).

    Output: TSV, one row per screening day, columns per
    {!Macro_dump.Macro_dump_row.header}. Index-level data only. *)

open Core
module Bar_reader = Weinstein_strategy.Bar_reader
module Snapshot_macro = Weinstein_snapshot_gen.Snapshot_macro
module Row = Macro_dump.Macro_dump_row

(* The backtest runner's base config ([Runner._runner_base_config]) with the
   spec's overlays applied in order. Only the macro fields are read here. *)
let _config ~overrides : Weinstein_strategy.config =
  let index_symbol = Backtest.Runner.primary_index_symbol in
  let base = Weinstein_strategy.default_config ~universe:[] ~index_symbol in
  Backtest.Overlay_validator.apply_overrides
    {
      base with
      indices =
        {
          primary = index_symbol;
          global = Weinstein_strategy.Macro_inputs.default_global_indices;
        };
      sector_etfs = Weinstein_strategy.Macro_inputs.spdr_sector_etfs;
    }
    overrides

let _load_bars ~data_dir symbol : Types.Daily_price.t list =
  match Csv.Csv_storage.create ~data_dir:(Fpath.v data_dir) symbol with
  | Error _ -> []
  | Ok storage -> (
      match Csv.Csv_storage.get storage () with
      | Error _ -> []
      | Ok bars -> bars)

(* The primary index and every global index the macro reads, from CSV. *)
let _macro_bars ~data_dir (config : Weinstein_strategy.config) =
  config.indices.primary :: List.map config.indices.global ~f:fst
  |> List.map ~f:(fun symbol -> (symbol, _load_bars ~data_dir symbol))

let _symlink_if_exists ~src ~dst =
  if Sys_unix.file_exists_exn src then
    Core_unix.symlink ~target:src ~link_name:dst

(* A temporary data dir whose breadth/ holds [breadth_dir]'s CSVs with the
   synthetic A-D pair replaced by [advn] / [decln], so [Ad_bars.load] composes
   the alternate pair with the Unicorn rows exactly as it would in place. *)
let _stage_ad_pair ~breadth_data_dir ~advn ~decln =
  let root = Filename_unix.temp_dir "macro_dump" "" in
  let dst = root ^/ "breadth" in
  Core_unix.mkdir_p dst;
  let src = breadth_data_dir ^/ "breadth" in
  List.iter [ "nyse_advn.csv"; "nyse_decln.csv"; "synthetic_breadth_daily.csv" ]
    ~f:(fun f -> _symlink_if_exists ~src:(src ^/ f) ~dst:(dst ^/ f));
  let abs p = Filename_unix.realpath p in
  Core_unix.symlink ~target:(abs advn) ~link_name:(dst ^/ "synthetic_advn.csv");
  Core_unix.symlink ~target:(abs decln) ~link_name:(dst ^/ "synthetic_decln.csv");
  root

let _breadth ~config ~breadth_data_dir ~ad_pair =
  let data_dir =
    match ad_pair with
    | None -> breadth_data_dir
    | Some (advn, decln) -> _stage_ad_pair ~breadth_data_dir ~advn ~decln
  in
  Snapshot_macro.load_breadth ~config ~data_dir

(* [Screening_day.for_config] on the index's own trading days: a Friday, or
   with [screen_holiday_friday_weeks] the last trading day of a closed-Friday
   week. *)
let _is_screening_day (config : Weinstein_strategy.config) date =
  Day_of_week.equal Day_of_week.Fri (Date.day_of_week date)
  || config.screen_holiday_friday_weeks
     && Weinstein_strategy.Exchange_calendar.is_last_trading_day_of_week date

let _screening_days ~config ~index_bars ~start_date ~end_date =
  List.filter_map index_bars ~f:(fun (b : Types.Daily_price.t) ->
      Option.some_if
        (Date.between b.date ~low:start_date ~high:end_date
        && _is_screening_day config b.date)
        b.date)

let _warn_gaps ~(config : Weinstein_strategy.config)
    (breadth : Snapshot_macro.breadth) ~start_date ~end_date =
  Weinstein_strategy.Ad_bars.gap_warnings breadth.ad_bars
    ~skip:config.skip_ad_breadth ~start_date ~end_date
    ~max_gap_days:Weinstein_strategy.Ad_bars.default_max_interior_gap_days
  |> List.iter ~f:(eprintf "%s\n%!")

type _args = {
  overrides : Sexp.t list;
  start_date : Date.t;
  end_date : Date.t;
  data_dir : string;
  breadth_data_dir : string;
  ad_pair : (string * string) option;
}

let _run (a : _args) oc =
  let config = _config ~overrides:a.overrides in
  let symbol_bars = _macro_bars ~data_dir:a.data_dir config in
  let index_bars =
    List.Assoc.find_exn symbol_bars ~equal:String.equal config.indices.primary
  in
  let bar_reader = Bar_reader.of_in_memory_bars symbol_bars in
  let breadth =
    _breadth ~config ~breadth_data_dir:a.breadth_data_dir ~ad_pair:a.ad_pair
  in
  _warn_gaps ~config breadth ~start_date:a.start_date ~end_date:a.end_date;
  Out_channel.output_lines oc [ Row.header ];
  _screening_days ~config ~index_bars ~start_date:a.start_date
    ~end_date:a.end_date
  |> List.iter ~f:(fun as_of ->
      Snapshot_macro.analyze ~config ~bar_reader ~as_of breadth
      |> Row.render ~date:as_of
      |> fun line -> Out_channel.output_lines oc [ line ])

let _fail fmt =
  ksprintf
    (fun msg ->
      eprintf "%s\n" msg;
      exit 2)
    fmt

(* [--start] / [--end] win over the spec's period; with no spec both are
   required. *)
let _window ~(spec : Scenario_lib.Scenario.t option) ~start_date ~end_date =
  let pick flag given from_spec =
    match (given, spec) with
    | Some d, _ -> d
    | None, Some s -> from_spec s.Scenario_lib.Scenario.period
    | None, None -> _fail "%s is required without --spec" flag
  in
  ( pick "--start" start_date (fun p -> p.start_date),
    pick "--end" end_date (fun p -> p.end_date) )

let _ad_pair ~advn ~decln =
  match (advn, decln) with
  | None, None -> None
  | Some a, Some d -> Some (a, d)
  | _ -> _fail "--ad-advn and --ad-decln go together"

let _with_out out f =
  match out with
  | None -> f Out_channel.stdout
  | Some path -> Out_channel.with_file path ~f

let _args_of ~spec_path ~start_date ~end_date ~data_dir ~breadth_data_dir ~advn
    ~decln =
  let spec = Option.map spec_path ~f:Scenario_lib.Scenario.load in
  let start_date, end_date = _window ~spec ~start_date ~end_date in
  let data_dir =
    Option.value_or_thunk data_dir ~default:(fun () ->
        Fpath.to_string (Data_path.default_data_dir ()))
  in
  {
    overrides =
      Option.value_map spec ~default:[] ~f:(fun s ->
          s.Scenario_lib.Scenario.config_overrides);
    start_date;
    end_date;
    data_dir;
    breadth_data_dir = Option.value breadth_data_dir ~default:data_dir;
    ad_pair = _ad_pair ~advn ~decln;
  }

let command =
  Command.basic
    ~summary:
      "Dump the macro analyzer's per-indicator readings (TSV) for every \
       screening Friday in a window, computed as the backtest computes them."
    (let%map_open.Command spec_path =
       flag "--spec"
         (optional Filename_unix.arg_type)
         ~doc:
           "PATH Scenario spec whose config_overrides set the macro config and \
            whose period is the default window"
     and start_date = flag "--start" (optional date) ~doc:"DATE Window start"
     and end_date = flag "--end" (optional date) ~doc:"DATE Window end"
     and data_dir =
       flag "--data-dir"
         (optional Filename_unix.arg_type)
         ~doc:
           "DIR Bars data dir for the primary and global indices (default: \
            TRADING_DATA_DIR or /workspaces/trading-1/data)"
     and breadth_data_dir =
       flag "--breadth-data-dir"
         (optional Filename_unix.arg_type)
         ~doc:"DIR Dir whose breadth/ holds the A-D CSVs (default: --data-dir)"
     and advn =
       flag "--ad-advn"
         (optional Filename_unix.arg_type)
         ~doc:"CSV Alternate synthetic advances CSV (with --ad-decln)"
     and decln =
       flag "--ad-decln"
         (optional Filename_unix.arg_type)
         ~doc:"CSV Alternate synthetic declines CSV (with --ad-advn)"
     and out =
       flag "--out"
         (optional Filename_unix.arg_type)
         ~doc:"FILE Write the TSV here (default: stdout)"
     in
     fun () ->
       let args =
         _args_of ~spec_path ~start_date ~end_date ~data_dir ~breadth_data_dir
           ~advn ~decln
       in
       _with_out out (_run args))

let () = Command_unix.run command
