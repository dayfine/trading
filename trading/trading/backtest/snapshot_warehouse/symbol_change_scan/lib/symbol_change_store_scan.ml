open Core
module Sc = Symbol_change_detector
module Candidates = Symbol_change_candidates

type result = {
  rows : Candidates.row list;
  symbols_read : int;
  unreadable : string list;
}

(* ---- reading the store -------------------------------------------------- *)

let _csv_path ~data_dir symbol =
  Fpath.(Csv.Csv_storage.symbol_data_dir ~data_dir symbol / "data.csv")
  |> Fpath.to_string

let _file_exists path =
  match Sys_unix.file_exists path with `Yes -> true | `No | `Unknown -> false

let _is_directory path =
  match Sys_unix.is_directory path with `Yes -> true | `No | `Unknown -> false

let _subdirs dir =
  Sys_unix.readdir dir |> Array.to_list
  |> List.filter ~f:(fun name -> _is_directory (Filename.concat dir name))

let store_symbols ~data_dir =
  let root = Fpath.to_string data_dir in
  let below dir = List.map (_subdirs dir) ~f:(Filename.concat dir) in
  below root |> List.concat_map ~f:below
  |> List.concat_map ~f:_subdirs
  |> List.dedup_and_sort ~compare:String.compare
  |> List.filter ~f:(fun symbol -> _file_exists (_csv_path ~data_dir symbol))

let _check_order bars =
  let in_order =
    Array.is_sorted_strictly bars
      ~compare:(fun (a : Types.Daily_price.t) (b : Types.Daily_price.t) ->
        Date.compare a.date b.date)
  in
  if in_order then Ok bars
  else Status.error_invalid_argument "dates are not strictly ascending"

(* [Csv_storage.create] makes the ticker's directory when it is missing, so the
   file is checked first to keep the scan read-only. *)
let _read_bars ~data_dir symbol =
  let open Result.Let_syntax in
  let%bind () =
    if _file_exists (_csv_path ~data_dir symbol) then Ok ()
    else Status.error_not_found "no data.csv"
  in
  let%bind storage = Csv.Csv_storage.create ~data_dir symbol in
  let%bind bars = Csv.Csv_storage.get storage () in
  _check_order (Array.of_list bars)

let _load ~data_dir symbol : Sc.series option =
  let warn message =
    eprintf "WARN: skipping %s: %s\n%!" symbol message;
    None
  in
  match Or_error.try_with (fun () -> _read_bars ~data_dir symbol) with
  | Ok (Ok bars) -> Some { symbol; bars }
  | Ok (Error status) -> warn (Status.show status)
  | Error error -> warn (Error.to_string_hum error)

(* ---- the passes --------------------------------------------------------- *)

type _first_pass = {
  changes : Candidates.keyed_change list;
  readable : string list;
  unreadable : string list;
}

let _find_changes config ~data_dir symbols =
  let step pass symbol =
    match _load ~data_dir symbol with
    | None -> { pass with unreadable = symbol :: pass.unreadable }
    | Some series ->
        let found = Candidates.keyed_changes config series in
        {
          pass with
          changes = List.rev_append found pass.changes;
          readable = symbol :: pass.readable;
        }
  in
  let pass =
    List.fold symbols ~f:step
      ~init:{ changes = []; readable = []; unreadable = [] }
  in
  {
    changes = List.rev pass.changes;
    readable = List.rev pass.readable;
    unreadable = List.rev pass.unreadable;
  }

(* Each candidate ticker with the changes it may continue. *)
let _find_candidates config ~data_dir { changes; readable; _ } =
  let index = Candidates.index changes in
  List.filter_map readable ~f:(fun symbol ->
      let%bind.Option series = _load ~data_dir symbol in
      match Candidates.matches config index series with
      | [] -> None
      | matched -> Some (symbol, matched))

(* Old tickers held in memory together while their candidates are judged. *)
let _olds_per_batch = 200

let _load_batch ~data_dir symbols =
  List.filter_map symbols ~f:(fun symbol ->
      _load ~data_dir symbol |> Option.map ~f:(fun series -> (symbol, series)))
  |> Map.of_alist_exn (module String)

(* Judges one candidate against those of its changes whose old ticker is in
   [olds]. The candidate's file is read only when there is one. *)
let _judge_candidate (config : Candidates.Config.t) ~data_dir olds
    (symbol, changes) =
  let with_old (change : Sc.change) =
    Map.find olds change.symbol |> Option.map ~f:(fun old -> (old, change))
  in
  let judge candidate (old, change) =
    Sc.judge config.detector ~old ~change ~candidate
  in
  match List.filter_map changes ~f:with_old with
  | [] -> []
  | pairs ->
      let candidate = _load ~data_dir symbol |> Option.to_list in
      List.concat_map candidate ~f:(fun c -> List.map pairs ~f:(judge c))

(* Judges every pair whose old ticker is in [olds]. *)
let _judge_batch config ~data_dir candidates olds =
  let olds = _load_batch ~data_dir olds in
  List.concat_map candidates ~f:(_judge_candidate config ~data_dir olds)

let _judge_all config ~data_dir candidates =
  List.concat_map candidates ~f:snd
  |> List.map ~f:(fun (change : Sc.change) -> change.symbol)
  |> List.dedup_and_sort ~compare:String.compare
  |> List.chunks_of ~length:_olds_per_batch
  |> List.concat_map ~f:(_judge_batch config ~data_dir candidates)

let run config ~data_dir ~symbols =
  let symbols = List.dedup_and_sort symbols ~compare:String.compare in
  let pass = _find_changes config ~data_dir symbols in
  let findings =
    _find_candidates config ~data_dir pass |> _judge_all config ~data_dir
  in
  {
    rows = Candidates.select_all pass.changes findings;
    symbols_read = List.length pass.readable;
    unreadable = pass.unreadable;
  }
