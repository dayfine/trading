open Core
module Bar_reader = Weinstein_strategy.Bar_reader

let _weekly_bars ~(config : Weinstein_strategy.config) ~bar_reader ~as_of symbol
    =
  Bar_reader.weekly_bars_for bar_reader ~symbol ~n:config.lookback_bars ~as_of

(* The ETF's sector analysis, or [None] when it has no bars. *)
let _analyze ~(config : Weinstein_strategy.config) ~bar_reader ~as_of
    ~index_bars (etf, sector_name) =
  let sector_bars = _weekly_bars ~config ~bar_reader ~as_of etf in
  if List.is_empty sector_bars then None
  else
    Some
      (Sector.analyze
         ~config:
           { Sector.default_config with stage_config = config.stage_config }
         ~sector_name ~sector_bars ~benchmark_bars:index_bars
         ~constituent_analyses:[] ~prior_stage:None)

(* Write one ETF's context onto every ticker in its sector. *)
let _set_for_etf ~config ~bar_reader ~as_of ~index_bars ~by_sector ~sector_map
    ((_etf, sector_name) as etf_sector) =
  Option.iter (_analyze ~config ~bar_reader ~as_of ~index_bars etf_sector)
    ~f:(fun result ->
      let ctx = Sector.sector_context_of result in
      List.iter (Hashtbl.find_multi by_sector sector_name) ~f:(fun ticker ->
          Hashtbl.set sector_map ~key:ticker ~data:ctx))

let sector_map ~(config : Weinstein_strategy.config) ~bar_reader ~as_of
    ~ticker_sectors ~index_bars =
  let sector_map = Hashtbl.create (module String) in
  let by_sector = String.Table.create () in
  List.iter ticker_sectors ~f:(fun (ticker, sector) ->
      Hashtbl.add_multi by_sector ~key:sector ~data:ticker);
  List.iter config.sector_etfs
    ~f:
      (_set_for_etf ~config ~bar_reader ~as_of ~index_bars ~by_sector
         ~sector_map);
  sector_map

let _missing_fund_warning ~config ~bar_reader ~as_of (etf, sector_name) =
  let has_bars =
    _weekly_bars ~config ~bar_reader ~as_of etf |> List.is_empty |> not
  in
  Option.some_if (not has_bars)
    (Printf.sprintf
       "%s: no bars as of %s, so the %s sector is unrated and its stocks are \
        screened as Neutral (issue #3941)"
       etf (Date.to_string as_of) sector_name)

let missing_fund_warnings ~(config : Weinstein_strategy.config) ~bar_reader
    ~as_of =
  List.filter_map config.sector_etfs
    ~f:(_missing_fund_warning ~config ~bar_reader ~as_of)

(* [sector_name] if its ETF analyses to [wanted], else [None]. *)
let _name_if_rated ~config ~bar_reader ~as_of ~index_bars ~wanted
    ((_etf, sector_name) as etf_sector) =
  match _analyze ~config ~bar_reader ~as_of ~index_bars etf_sector with
  | Some (result : Sector.result)
    when Screener.equal_sector_rating result.rating wanted ->
      Some sector_name
  | Some _ | None -> None

let names_rated ~(config : Weinstein_strategy.config) ~bar_reader ~as_of
    ~index_bars wanted =
  List.filter_map config.sector_etfs
    ~f:(_name_if_rated ~config ~bar_reader ~as_of ~index_bars ~wanted)
  |> List.dedup_and_sort ~compare:String.compare
