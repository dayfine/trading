(** Counter readers. See .mli. *)

open Core

type planted = {
  symbol : string;
  kind : string;
  window_kind : string;
  start_date : Date.t;
  half_date : Date.t;
  end_date : Date.t;
  eve_close : float;
  end_close : float;
}
[@@deriving sexp, equal]

type holding = {
  symbol : string;
  entry_date : Date.t;
  entry_price : float;
  exit : (Date.t * float) option;
}
[@@deriving sexp, equal]

let _cells line = String.split (String.strip line) ~on:','

(* Each row as a lookup from column name to cell. *)
let _rows ~file lines =
  let header = _cells (List.hd_exn lines) in
  let get line column =
    match List.Assoc.find ~equal:String.equal line column with
    | Some cell -> cell
    | None -> failwithf "%s: missing column %s" file column ()
  in
  List.tl_exn lines
  |> List.filter ~f:(fun line -> not (String.is_empty (String.strip line)))
  |> List.map ~f:(fun line -> get (List.zip_exn header (_cells line)))

let _planted get =
  let date column = Date.of_string (get column) in
  let p =
    {
      symbol = get "symbol";
      kind = get "kind";
      window_kind = get "window_kind";
      start_date = date "start_date";
      half_date = date "half_date";
      end_date = date "end_date";
      eve_close = Float.of_string (get "eve_close");
      end_close = Float.of_string (get "end_close");
    }
  in
  if Date.(p.start_date >= p.half_date || p.half_date > p.end_date) then
    failwithf "planted.csv: window dates out of order for %s" p.symbol ();
  p

let parse_planted lines =
  _rows ~file:"planted.csv" lines |> List.map ~f:_planted

let _long_holdings ~file ~exit lines =
  _rows ~file lines
  |> List.filter ~f:(fun get -> String.equal (get "side") "LONG")
  |> List.map ~f:(fun get ->
      {
        symbol = get "symbol";
        entry_date = Date.of_string (get "entry_date");
        entry_price = Float.of_string (get "entry_price");
        exit = exit get;
      })

let parse_trades =
  _long_holdings ~file:"trades.csv" ~exit:(fun get ->
      Some (Date.of_string (get "exit_date"), Float.of_string (get "exit_price")))

let parse_open_positions =
  _long_holdings ~file:"open_positions.csv" ~exit:(fun _ -> None)
