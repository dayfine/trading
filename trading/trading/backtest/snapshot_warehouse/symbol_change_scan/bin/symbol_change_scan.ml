(* Writes the symbol-change table of a CSV price store (#3957) and prints a
   count per class. See [Symbol_change_store_scan]. *)

open Core
module Candidates = Symbol_change_candidates

let _read_symbols path =
  In_channel.read_lines path |> List.map ~f:String.strip
  |> List.filter ~f:(Fn.non String.is_empty)

let _read_config path = Candidates.Config.t_of_sexp (Sexp.load_sexp path)

let _main ~csv_data_dir ~output_path ~symbols_path ~config_path () =
  let data_dir = Fpath.v csv_data_dir in
  let config =
    Option.value_map config_path ~default:Candidates.Config.default
      ~f:_read_config
  in
  let symbols =
    match symbols_path with
    | Some path -> _read_symbols path
    | None -> Symbol_change_store_scan.store_symbols ~data_dir
  in
  let result = Symbol_change_store_scan.run config ~data_dir ~symbols in
  Out_channel.write_all output_path ~data:(Candidates.to_csv result.rows);
  print_string (Candidates.summary result.rows);
  printf "symbols_read,%d\nunreadable,%d\n" result.symbols_read
    (List.length result.unreadable)

let _command =
  Command.basic
    ~summary:"Find ticker changes and their successors in a CSV price store"
    [%map_open.Command
      let csv_data_dir =
        flag "-csv-data-dir" (required string)
          ~doc:"DIR price store (read only)"
      and output_path =
        flag "-output-path" (required string) ~doc:"FILE CSV table to write"
      and symbols_path =
        flag "-symbols" (optional string)
          ~doc:"FILE tickers to scan, one per line (default: whole store)"
      and config_path =
        flag "-config" (optional string)
          ~doc:"FILE config sexp; fields left out keep their default"
      in
      _main ~csv_data_dir ~output_path ~symbols_path ~config_path]

let () = Command_unix.run _command
