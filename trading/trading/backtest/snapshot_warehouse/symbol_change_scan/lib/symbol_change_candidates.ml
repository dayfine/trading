open Core
module Sc = Symbol_change_detector

let _default_key_days = 12
let _default_min_key_matches = 6

module Config = struct
  type t = {
    detector : Sc.Config.t; [@sexp.default Sc.Config.default]
    key_days : int; [@sexp.default _default_key_days]
    min_key_matches : int; [@sexp.default _default_min_key_matches]
  }
  [@@deriving sexp, equal]

  let default = t_of_sexp (Sexp.List [])
end

type keyed_change = {
  change : Sc.change;
  key_closes : (Date.t * float) list;
  is_later_change : bool;
}
[@@deriving sexp_of, equal]

let _key_closes (config : Config.t) traded (change : Sc.change) =
  let history =
    List.filter traded ~f:(fun (date, _) ->
        Date.( >= ) date change.history_from
        && Date.( < ) date change.change_date)
  in
  List.drop history (List.length history - config.key_days)

let _traded_closes (series : Sc.series) =
  let date_and_close (b : Types.Daily_price.t) = (b.date, b.close_price) in
  Array.to_list series.bars
  |> List.filter ~f:Sc.is_traded
  |> List.map ~f:date_and_close

let keyed_changes (config : Config.t) (series : Sc.series) =
  let traded = lazy (_traded_closes series) in
  let keyed i change =
    let key_closes = _key_closes config (force traded) change in
    { change; key_closes; is_later_change = i > 0 }
  in
  Sc.find_changes config.detector series |> List.mapi ~f:keyed

(* ---- candidates --------------------------------------------------------- *)

(* Under each date: the changes keyed on it, as positions in [changes], with
   the old ticker's close. *)
type index = {
  changes : Sc.change array;
  by_date : (int * float) list Hashtbl.M(Date).t;
}

let index keyed =
  let by_date = Hashtbl.create (module Date) in
  List.iteri keyed ~f:(fun i k ->
      List.iter k.key_closes ~f:(fun (key, close) ->
          Hashtbl.add_multi by_date ~key ~data:(i, close)));
  { changes = Array.of_list_map keyed ~f:(fun k -> k.change); by_date }

let _count_matches (config : Config.t) index (series : Sc.series) =
  let counts = Hashtbl.create (module Int) in
  let count_match close (i, old) =
    if Sc.same_close config.detector ~old close then Hashtbl.incr counts i
  in
  let count_bar (b : Types.Daily_price.t) =
    Hashtbl.find_multi index.by_date b.date
    |> List.iter ~f:(count_match b.close_price)
  in
  Array.iter series.bars ~f:count_bar;
  counts

let matches (config : Config.t) index (series : Sc.series) =
  _count_matches config index series
  |> Hashtbl.filter ~f:(fun n -> n >= config.min_key_matches)
  |> Hashtbl.keys
  |> List.sort ~compare:Int.compare
  |> List.map ~f:(fun i -> index.changes.(i))
  |> List.filter ~f:(fun (c : Sc.change) ->
      not (String.equal c.symbol series.symbol))

(* ---- selection and output ----------------------------------------------- *)

module Change_key = struct
  type t = string * Date.t [@@deriving compare, sexp_of]

  include (val Comparator.make ~compare ~sexp_of_t)
end

type row = {
  change : Sc.change;
  is_later_change : bool;
  finding : Sc.finding option;
}
[@@deriving sexp_of, equal]

let select ({ change; is_later_change; _ } : keyed_change) findings =
  let finding =
    match Sc.choose findings with
    | Some _ as winner -> winner
    | None -> List.min_elt findings ~compare:Sc.compare_preference
  in
  { change; is_later_change; finding }

let _key (c : Sc.change) = (c.symbol, c.change_date)

let select_all keyed findings =
  let by_change =
    List.map findings ~f:(fun (f : Sc.finding) -> (_key f.change, f))
    |> Map.of_alist_multi (module Change_key)
  in
  List.map keyed ~f:(fun (k : keyed_change) ->
      select k (Map.find_multi by_change (_key k.change)))
  |> List.sort ~compare:(fun a b ->
      Change_key.compare (_key a.change) (_key b.change))

let _csv_row row =
  match row.finding with
  | Some finding -> Sc.csv_row finding
  | None ->
      sprintf "%s,%s,%s,%s,%d,,no_candidate,,,,,,," row.change.symbol
        (Date.to_string row.change.history_from)
        (Date.to_string row.change.change_date)
        (Date.to_string row.change.last_placeholder_date)
        row.change.placeholder_rows

let to_csv rows =
  String.concat_lines (Sc.csv_header :: List.map rows ~f:_csv_row)

let _is_class expected row =
  Option.exists row.finding ~f:(fun f ->
      Sc.equal_classification f.classification expected)

let summary rows =
  let count name keep = sprintf "%s,%d" name (List.count rows ~f:keep) in
  let later_no_match row = row.is_later_change && _is_class No_match row in
  String.concat_lines
    [
      count "substitute" (_is_class Substitute);
      count "partial_cover" (_is_class Partial_cover);
      count "same_company_two_lines" (_is_class Same_company_two_lines);
      count "short_history" (_is_class Short_history);
      count "no_match" (_is_class No_match);
      count "successor_not_trading" (_is_class Successor_not_trading);
      count "no_candidate" (fun row -> Option.is_none row.finding);
      count "later_changes" (fun row -> row.is_later_change);
      count "later_changes_no_match" later_no_match;
    ]
