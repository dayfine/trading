open Core
open Result.Let_syntax

type stock = {
  symbol : string;
  opens : float array;
  highs : float array;
  lows : float array;
  closes : float array;
  volumes : float array;
}

type market = { index_closes : float array; stocks : stock list }

type breadth_day = {
  counted : int;
  above_average : int;
  new_highs : int;
  new_lows : int;
  advances : int;
  declines : int;
}
[@@deriving show, eq]

(* Same shape as the backtest's [Universe_file.t], which [analysis/] code may
   not import. *)
type universe_entry = { symbol : string; sector : string } [@@deriving sexp]
type universe = Pinned of universe_entry list [@@deriving sexp]

type provenance = { seed : int; config : Fair_market_config.t }
[@@deriving sexp]

let _universe_file = "universe.sexp"
let _warehouse_file = "warehouse_universe.sexp"
let _config_file = "market_config.sexp"
let _truth_file = "planted.csv"
let _source_tag = "fair_market"

(* --- Breadth -------------------------------------------------------------- *)

let _average_days = 150
let _year_days = 252

let _breadth_of_stock ~day closes =
  let close = closes.(day) in
  let window days = Array.sub closes ~pos:(day - days + 1) ~len:days in
  let year = window (Int.min _year_days (day + 1)) in
  let average =
    Array.sum (module Float) (window _average_days) ~f:Fn.id
    /. Float.of_int _average_days
  in
  {
    counted = 1;
    above_average = Bool.to_int Float.(close > average);
    new_highs = Bool.to_int (Array.for_all year ~f:Float.(fun c -> c <= close));
    new_lows = Bool.to_int (Array.for_all year ~f:Float.(fun c -> c >= close));
    advances = 0;
    declines = 0;
  }

let _no_breadth =
  {
    counted = 0;
    above_average = 0;
    new_highs = 0;
    new_lows = 0;
    advances = 0;
    declines = 0;
  }

let _add_levels total one =
  {
    total with
    counted = total.counted + one.counted;
    above_average = total.above_average + one.above_average;
    new_highs = total.new_highs + one.new_highs;
    new_lows = total.new_lows + one.new_lows;
  }

let breadth ~closes ~day =
  let changes compare =
    if day = 0 then 0
    else List.count closes ~f:(fun c -> compare c.(day) c.(day - 1))
  in
  let levels =
    if day + 1 < _average_days then _no_breadth
    else
      List.map closes ~f:(_breadth_of_stock ~day)
      |> List.fold ~init:_no_breadth ~f:_add_levels
  in
  { levels with advances = changes Float.( > ); declines = changes Float.( < ) }

let _count_line get (date, day) =
  sprintf "%s, %d" (Date.to_string_iso8601_basic date) (get day)

let _level_line (date, d) =
  sprintf "%s,%d,%d,%d,%d,%d,%d" (Date.to_string date) d.counted d.above_average
    d.new_highs d.new_lows d.advances d.declines

let _level_header = "date,n,n_above150,nh52,nl52,advances,declines"

let _write_breadth ~dir ~dates ~closes =
  let days =
    List.mapi dates ~f:(fun day date -> (date, breadth ~closes ~day))
  in
  let write name lines =
    Out_channel.write_lines (Filename.concat dir ("breadth/" ^ name)) lines
  in
  let counts get = List.map (List.drop days 1) ~f:(_count_line get) in
  let levels = List.filter days ~f:(fun (_, d) -> d.counted > 0) in
  write "synthetic_advn.csv" (counts (fun day -> day.advances));
  write "synthetic_decln.csv" (counts (fun day -> day.declines));
  write "synthetic_breadth_daily.csv"
    (_level_header :: List.map levels ~f:_level_line)

(* --- Writing -------------------------------------------------------------- *)

let _write_bars ~dir (series : Fair_market.series) =
  let%bind store =
    Csv.Csv_storage.create ~data_dir:(Fpath.v dir) series.symbol
  in
  Csv.Csv_storage.save store ~override:true ~source:_source_tag series.bars

let _write_sexp ~dir name sexp = Sexp.save_hum (Filename.concat dir name) sexp

(* Sector of a series; the index and foreign indices have none. *)
let _sector (role : Fair_market.role) =
  match role with
  | Stock { sector } | Sector_etf { sector } -> sector
  | Index | Global_index -> ""

let _placeholder_share_classes = Sexp.of_string "((NO-CLASS-A NO-CLASS-B))"

let _write_lists ~dir ~stocks ~all =
  let sectors =
    List.map stocks ~f:(fun e -> sprintf "%s,%s" e.symbol e.sector)
  in
  Out_channel.write_lines
    (Filename.concat dir "sectors.csv")
    ("symbol,sector" :: sectors);
  _write_sexp ~dir _universe_file (sexp_of_universe (Pinned stocks));
  _write_sexp ~dir _warehouse_file (sexp_of_universe (Pinned all));
  _write_sexp ~dir "share_classes.sexp" _placeholder_share_classes

let _closes (series : Fair_market.series) =
  Array.of_list_map series.bars ~f:(fun bar -> bar.close_price)

let _is_stock (role : Fair_market.role) =
  match role with
  | Stock _ -> true
  | Index | Sector_etf _ | Global_index -> false

(* Generates the market, writing bars as they come. Returns every series' list
   entry, the stocks' closes and the truth file's rows, in generation order. *)
let _generate_bars ~dir config ~seed =
  let entries = ref [] and closes = ref [] and failures = ref [] in
  let truth = ref [] in
  let keep (series : Fair_market.series) =
    let { Fair_market.symbol; role; bars; window } = series in
    entries := ({ symbol; sector = _sector role }, _is_stock role) :: !entries;
    if _is_stock role then closes := _closes series :: !closes;
    Option.iter window ~f:(fun window ->
        truth := Fair_winners.truth_row ~symbol window ~bars :: !truth);
    failures := _write_bars ~dir series :: !failures
  in
  let%bind () = Fair_market.generate config ~seed ~f:keep in
  let%map () = Status.combine_status_list !failures in
  (List.rev !entries, List.rev !closes, List.rev !truth)

let _write_truth ~dir rows =
  Out_channel.write_lines
    (Filename.concat dir _truth_file)
    (Fair_winners.truth_header :: rows)

let _require_new_market dir =
  if Sys_unix.file_exists_exn (Filename.concat dir _config_file) then
    Status.error_invalid_argument (dir ^ " already holds a generated market")
  else Ok ()

let write ~dir (config : Fair_market_config.t) ~seed =
  let%bind () = Fair_market_config.validate config in
  let%bind () = _require_new_market dir in
  Core_unix.mkdir_p (Filename.concat dir "breadth");
  let%map entries, closes, truth = _generate_bars ~dir config ~seed in
  let stocks = List.filter_map entries ~f:(fun (e, s) -> Option.some_if s e) in
  _write_lists ~dir ~stocks ~all:(List.map entries ~f:fst);
  _write_breadth ~dir ~dates:(Fair_market.weekdays config.calendar) ~closes;
  if config.winners.enabled then _write_truth ~dir truth;
  _write_sexp ~dir _config_file (sexp_of_provenance { seed; config })

(* --- Reading -------------------------------------------------------------- *)

let _stock_of_bars symbol bars =
  let column get = Array.of_list_map bars ~f:get in
  {
    symbol;
    opens = column (fun (bar : Types.Daily_price.t) -> bar.open_price);
    highs = column (fun bar -> bar.high_price);
    lows = column (fun bar -> bar.low_price);
    closes = column (fun bar -> bar.close_price);
    volumes = column (fun bar -> Float.of_int bar.volume);
  }

let of_series series =
  let of_role wanted =
    List.filter_map series ~f:(fun (s : Fair_market.series) ->
        Option.some_if (wanted s.role) (_stock_of_bars s.symbol s.bars))
  in
  let index = of_role (Fair_market.equal_role Index) in
  {
    index_closes =
      List.hd index |> Option.value_map ~default:[||] ~f:(fun s -> s.closes);
    stocks = of_role _is_stock;
  }

let _load_stock ~dir symbol =
  let%bind store = Csv.Csv_storage.create ~data_dir:(Fpath.v dir) symbol in
  let%map bars = Csv.Csv_storage.get store () in
  _stock_of_bars symbol bars

let _require_length ~days (stock : stock) =
  if Array.length stock.closes = days then Ok stock
  else
    Status.error_invalid_argument
      (sprintf "%s: %d bars, the index has %d" stock.symbol
         (Array.length stock.closes)
         days)

let _load_sexp ~dir name of_sexp =
  let path = Filename.concat dir name in
  Or_error.try_with (fun () -> Sexp.load_sexp_conv_exn path of_sexp)
  |> Result.map_error ~f:(fun e ->
      Status.invalid_argument_error
        (sprintf "cannot read %s: %s" path (Error.to_string_hum e)))

let load ~dir =
  let%bind { config; _ } = _load_sexp ~dir _config_file provenance_of_sexp in
  let%bind (Pinned entries) = _load_sexp ~dir _universe_file universe_of_sexp in
  let%bind index = _load_stock ~dir config.context.index_symbol in
  let days = Array.length index.closes in
  let load_entry entry =
    let%bind stock = _load_stock ~dir entry.symbol in
    _require_length ~days stock
  in
  let%map stocks = Result.all (List.map entries ~f:load_entry) in
  { index_closes = index.closes; stocks }
