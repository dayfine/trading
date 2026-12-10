(** Cell and index loaders. See .mli. *)

open Core
module T = Profile_types

let _fields line = String.split (String.rstrip line) ~on:','

let _equity_row line =
  match _fields line with
  | date :: value :: _ -> (Date.of_string date, Float.of_string value)
  | _ -> failwithf "malformed equity_curve.csv row: %s" line ()

let parse_equity_csv lines =
  match lines with
  | [] -> []
  | _header :: rows ->
      List.filter rows ~f:(fun l -> not (String.is_empty (String.strip l)))
      |> List.map ~f:_equity_row

(* Column lookup by header name, so the parser survives added columns. *)
let _column_index header name =
  List.findi header ~f:(fun _ h -> String.equal h name) |> Option.map ~f:fst

let _required header name =
  match _column_index header name with
  | Some i -> i
  | None -> failwithf "trades.csv: missing column %s" name ()

let _stop_of_field = function
  | None -> None
  | Some s when String.is_empty (String.strip s) -> None
  | Some s -> Some (Float.of_string s)

let _trade_parser header =
  let col = _required header in
  let i_sym = col "symbol" and i_entry = col "entry_date" in
  let i_exit = col "exit_date" and i_days = col "days_held" in
  let i_price = col "entry_price" and i_qty = col "quantity" in
  let i_pnl = col "pnl_dollars" and i_pct = col "pnl_percent" in
  let i_stop = _column_index header "entry_stop" in
  fun line ->
    let a = Array.of_list (_fields line) in
    let get i =
      if i < Array.length a then a.(i)
      else failwithf "trades.csv: short row: %s" line ()
    in
    let num i = Float.of_string (get i) in
    ({
       symbol = get i_sym;
       entry_date = Date.of_string (get i_entry);
       exit_date = Date.of_string (get i_exit);
       days_held = Int.of_string (get i_days);
       entry_price = num i_price;
       quantity = num i_qty;
       pnl_dollars = num i_pnl;
       pnl_percent = num i_pct;
       entry_stop = _stop_of_field (Option.map i_stop ~f:get);
     }
      : T.trade)

let parse_trades_csv lines =
  match lines with
  | [] -> []
  | header :: rows ->
      let parse = _trade_parser (_fields header) in
      List.filter rows ~f:(fun l -> not (String.is_empty (String.strip l)))
      |> List.map ~f:parse

(* A macro row is an association list; read [date] and [trend] only. *)
let _assoc_atom fields key =
  List.find_map fields ~f:(function
    | Sexp.List [ Sexp.Atom k; Sexp.Atom v ] when String.equal k key -> Some v
    | _ -> None)

let _macro_row sexp : T.macro_week option =
  match sexp with
  | Sexp.List fields -> (
      match (_assoc_atom fields "date", _assoc_atom fields "trend") with
      | Some d, Some t ->
          Some { date = Date.of_string d; trend = T.trend_of_sexp (Atom t) }
      | _ -> None)
  | Sexp.Atom _ -> None

let parse_macro_sexp sexp =
  match sexp with
  | Sexp.List rows ->
      List.filter_map rows ~f:_macro_row
      |> List.sort ~compare:(fun (a : T.macro_week) b ->
          Date.compare a.date b.date)
  | Sexp.Atom _ -> []

let _metric_key key =
  String.lowercase key |> String.split ~on:'.' |> List.last
  |> Option.value ~default:""

let _metrics_list sexp =
  match sexp with
  | Sexp.List fields ->
      List.find_map fields ~f:(function
        | Sexp.List [ Sexp.Atom "metrics"; Sexp.List ms ] -> Some ms
        | _ -> None)
      |> Option.value ~default:[]
  | Sexp.Atom _ -> []

let parse_summary_sexp sexp : T.pain =
  let metrics =
    List.filter_map (_metrics_list sexp) ~f:(function
      | Sexp.List [ Sexp.Atom k; Sexp.Atom v ] ->
          Option.map (Float.of_string_opt v) ~f:(fun x -> (_metric_key k, x))
      | _ -> None)
  in
  let find name = List.Assoc.find metrics name ~equal:String.equal in
  {
    max_drawdown_pct = find "maxdrawdown";
    ulcer_index = find "ulcerindex";
    time_in_drawdown_pct = find "timeindrawdownpct";
    max_drawdown_duration_days = find "maxdrawdowndurationdays";
  }

let _no_pain : T.pain =
  {
    max_drawdown_pct = None;
    ulcer_index = None;
    time_in_drawdown_pct = None;
    max_drawdown_duration_days = None;
  }

let _if_exists path ~default ~f =
  match Sys_unix.file_exists path with
  | `Yes -> f path
  | `No | `Unknown -> default

let load_cell_exn ~arm ~seed ~prefix : T.cell =
  let file suffix = prefix ^ "-" ^ suffix in
  let equity =
    parse_equity_csv (In_channel.read_lines (file "equity_curve.csv"))
  in
  let trades = parse_trades_csv (In_channel.read_lines (file "trades.csv")) in
  let macro =
    _if_exists (file "macro_trend.sexp") ~default:[] ~f:(fun p ->
        parse_macro_sexp (Sexp.load_sexp p))
  in
  let pain =
    _if_exists (file "summary.sexp") ~default:_no_pain ~f:(fun p ->
        parse_summary_sexp (Sexp.load_sexp p))
  in
  { arm; seed; equity; trades; macro; pain }

let load_index_exn ~data_dir ~symbol =
  let bars =
    let open Result.Let_syntax in
    let%bind storage =
      Csv.Csv_storage.create ~data_dir:(Fpath.v data_dir) symbol
    in
    Csv.Csv_storage.get storage ()
  in
  match bars with
  | Error err -> failwithf "index %s: %s" symbol (Status.show err) ()
  | Ok bars ->
      List.map bars ~f:(fun (b : Types.Daily_price.t) ->
          (b.date, b.adjusted_close))
      |> List.sort ~compare:(fun (a, _) (b, _) -> Date.compare a b)

(* [Csv_storage.create] makes the symbol directory, so check the file first: a
   missing symbol must not leave an empty directory in the bar store. *)
let _has_bar_file ~data_dir symbol =
  let dir =
    Csv.Csv_storage.symbol_data_dir ~data_dir:(Fpath.v data_dir) symbol
  in
  Stdlib.Sys.file_exists Fpath.(to_string (dir / "data.csv"))

let bars_lookup ~data_dir =
  let cache = Hashtbl.create (module String) in
  fun symbol ->
    Hashtbl.find_or_add cache symbol ~default:(fun () ->
        if _has_bar_file ~data_dir symbol then
          Option.try_with (fun () -> load_index_exn ~data_dir ~symbol)
        else None)
