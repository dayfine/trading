open Core

module Config = struct
  type t = {
    min_placeholder_rows : int; [@sexp.default 10]
    moving_day_threshold : float; [@sexp.default 0.01]
    return_tolerance : float; [@sexp.default 0.0025]
    min_moving_days : int; [@sexp.default 10]
    min_match : float; [@sexp.default 0.50]
    min_successor_traded : float; [@sexp.default 0.50]
    min_later_match : float; [@sexp.default 0.50]
    min_cover : float; [@sexp.default 0.98]
    close_tolerance : float; [@sexp.default 0.01]
  }
  [@@deriving sexp, equal]

  (* The [@sexp.default]s above are the only copy of the values. *)
  let default = t_of_sexp (Sexp.List [])
end

type series = { symbol : string; bars : Types.Daily_price.t array }

type change = {
  symbol : string;
  history_from : Date.t;
  change_date : Date.t;
  last_placeholder_date : Date.t;
  placeholder_rows : int;
}
[@@deriving sexp_of, equal]

type classification =
  | Substitute
  | Partial_cover
  | Short_history
  | No_match
  | Same_company_two_lines
  | Successor_not_trading
[@@deriving sexp, equal]

type agreement = { moving_days : int; match_fraction : float }
[@@deriving sexp_of, equal]

type finding = {
  change : change;
  successor : string;
  classification : classification;
  successor_traded : float;
  before : agreement;
  later : agreement;
  cover : float;
  successor_last_traded : Date.t option;
}
[@@deriving sexp_of, equal]

(* Keeps the inclusive limits inclusive: 3.00 -> 2.97 is a 1 % move although
   the float quotient lands a hair below 0.01. *)
let _float_slack = 1e-9
let _at_least x limit = Float.( >= ) x (limit -. _float_slack)
let _at_most x limit = Float.( <= ) x (limit +. _float_slack)
let _has_price (b : Types.Daily_price.t) = Float.( > ) b.close_price 0.0
let is_traded (b : Types.Daily_price.t) = _has_price b && b.volume > 0

let _share ~part ~whole =
  if whole = 0 then 0.0 else Float.of_int part /. Float.of_int whole

(* ---- placeholder runs --------------------------------------------------- *)

type _run = { close : float; dates : Date.t list  (** Newest first. *) }

type _scan = {
  history_from : Date.t option;
      (** First traded row after the last qualifying run that a traded row
          follows. *)
  frozen : bool;  (** A qualifying run has ended since the last traded row. *)
  run : _run option;  (** The run being read, of any length. *)
  changes : change list;  (** Newest first. *)
}

let _qualifies_as_change (config : Config.t) run =
  List.length run.dates >= config.min_placeholder_rows

let _end_run config symbol scan =
  match (scan.run, scan.history_from) with
  | Some run, Some history_from when _qualifies_as_change config run ->
      let change =
        {
          symbol;
          history_from;
          change_date = List.last_exn run.dates;
          last_placeholder_date = List.hd_exn run.dates;
          placeholder_rows = List.length run.dates;
        }
      in
      { scan with run = None; frozen = true; changes = change :: scan.changes }
  | _ -> { scan with run = None }

let _scan_traded config symbol scan (b : Types.Daily_price.t) =
  let scan = _end_run config symbol scan in
  let starts_history = scan.frozen || Option.is_none scan.history_from in
  {
    scan with
    frozen = false;
    history_from = (if starts_history then Some b.date else scan.history_from);
  }

let _scan_quiet config symbol scan (b : Types.Daily_price.t) =
  match scan.run with
  | Some run when Float.equal run.close b.close_price ->
      { scan with run = Some { run with dates = b.date :: run.dates } }
  | _ ->
      let scan = _end_run config symbol scan in
      { scan with run = Some { close = b.close_price; dates = [ b.date ] } }

let find_changes config (s : series) =
  let start =
    { history_from = None; frozen = false; run = None; changes = [] }
  in
  let scan_bar scan b =
    if is_traded b then _scan_traded config s.symbol scan b
    else _scan_quiet config s.symbol scan b
  in
  let scan =
    Array.filter s.bars ~f:_has_price
    |> Array.fold ~init:start ~f:scan_bar
    |> _end_run config s.symbol
  in
  List.rev scan.changes

(* ---- judging one candidate ---------------------------------------------- *)

let _by_date bars =
  Array.to_list bars |> List.filter ~f:_has_price
  |> List.map ~f:(fun (b : Types.Daily_price.t) -> (b.date, b))
  |> Hashtbl.of_alist_exn (module Date)

(* Raw closes (old, candidate) on the days both traded, in date order. *)
let _shared_closes old_bars candidate_by_date =
  List.filter_map old_bars ~f:(fun (b : Types.Daily_price.t) ->
      match Hashtbl.find candidate_by_date b.date with
      | Some c when is_traded b && is_traded c ->
          Some (b.close_price, c.close_price)
      | _ -> None)

let _returns closes =
  match closes with
  | [] -> []
  | _ :: next ->
      List.map2_exn (List.drop_last_exn closes) next
        ~f:(fun (old0, cand0) (old1, cand1) ->
          ((old1 /. old0) -. 1.0, (cand1 /. cand0) -. 1.0))

let _agreement (c : Config.t) closes =
  let moved r = _at_least (Float.abs r) c.moving_day_threshold in
  let moving =
    List.filter (_returns closes) ~f:(fun (a, b) -> moved a || moved b)
  in
  let agreeing =
    List.count moving ~f:(fun (a, b) ->
        _at_most (Float.abs (a -. b)) c.return_tolerance)
  in
  let moving_days = List.length moving in
  { moving_days; match_fraction = _share ~part:agreeing ~whole:moving_days }

let same_close (c : Config.t) ~old other =
  _at_most (Float.abs (other -. old) /. old) c.close_tolerance

let _cover (c : Config.t) before candidate_by_date =
  let traded = List.filter before ~f:is_traded in
  let covered (b : Types.Daily_price.t) =
    Hashtbl.find candidate_by_date b.date
    |> Option.exists ~f:(fun (other : Types.Daily_price.t) ->
        same_close c ~old:b.close_price other.close_price)
  in
  _share ~part:(List.count traded ~f:covered) ~whole:(List.length traded)

let _successor_traded run candidate_by_date =
  let traded (b : Types.Daily_price.t) =
    Hashtbl.find candidate_by_date b.date |> Option.exists ~f:is_traded
  in
  _share ~part:(List.count run ~f:traded) ~whole:(List.length run)

let _classify (c : Config.t) ~successor_traded ~before ~later ~cover =
  if not (_at_least successor_traded c.min_successor_traded) then
    Successor_not_trading
  else if before.moving_days < c.min_moving_days then Short_history
  else if not (_at_least before.match_fraction c.min_match) then No_match
  else if
    later.moving_days > 0 && _at_least later.match_fraction c.min_later_match
  then Same_company_two_lines
  else if not (_at_least cover c.min_cover) then Partial_cover
  else Substitute

let _last_traded bars =
  Array.to_list bars |> List.filter ~f:is_traded |> List.last
  |> Option.map ~f:(fun (b : Types.Daily_price.t) -> b.date)

(* The old ticker's priced rows in the change's history, inside the placeholder
   run and after it. *)
let _split_at_run change bars =
  let priced = Array.to_list bars |> List.filter ~f:_has_price in
  let before, rest =
    List.split_while priced ~f:(fun (b : Types.Daily_price.t) ->
        Date.( < ) b.date change.change_date)
  in
  let run, later =
    List.split_while rest ~f:(fun (b : Types.Daily_price.t) ->
        Date.( <= ) b.date change.last_placeholder_date)
  in
  let in_history (b : Types.Daily_price.t) =
    Date.( >= ) b.date change.history_from
  in
  (List.filter before ~f:in_history, run, later)

let judge config ~(old : series) ~change ~(candidate : series) =
  let by_date = _by_date candidate.bars in
  let before_bars, run, later_bars = _split_at_run change old.bars in
  let successor_traded = _successor_traded run by_date in
  let before = _agreement config (_shared_closes before_bars by_date) in
  let later = _agreement config (_shared_closes later_bars by_date) in
  let cover = _cover config before_bars by_date in
  {
    change;
    successor = candidate.symbol;
    classification = _classify config ~successor_traded ~before ~later ~cover;
    successor_traded;
    before;
    later;
    cover;
    successor_last_traded = _last_traded candidate.bars;
  }

(* ---- choosing and rendering --------------------------------------------- *)

let _qualifies f =
  match f.classification with
  | Substitute | Partial_cover -> true
  | Short_history | No_match | Same_company_two_lines | Successor_not_trading ->
      false

(* Best first. *)
let compare_preference =
  Comparable.lexicographic
    [
      (fun a b -> Float.compare b.before.match_fraction a.before.match_fraction);
      (fun a b ->
        Option.compare Date.compare b.successor_last_traded
          a.successor_last_traded);
      (fun a b -> String.compare a.successor b.successor);
    ]

let choose findings =
  List.filter findings ~f:_qualifies |> List.min_elt ~compare:compare_preference

let csv_header =
  "old_symbol,history_from,change_date,last_placeholder_date,placeholder_rows,successor,class,successor_traded,moving_days,match,later_moving_days,later_match,cover,successor_last_traded"

let _class_name c =
  sexp_of_classification c |> Sexp.to_string |> String.lowercase

let csv_row f =
  sprintf "%s,%s,%s,%s,%d,%s,%s,%.4f,%d,%.4f,%d,%.4f,%.4f,%s" f.change.symbol
    (Date.to_string f.change.history_from)
    (Date.to_string f.change.change_date)
    (Date.to_string f.change.last_placeholder_date)
    f.change.placeholder_rows f.successor
    (_class_name f.classification)
    f.successor_traded f.before.moving_days f.before.match_fraction
    f.later.moving_days f.later.match_fraction f.cover
    (Option.value_map f.successor_last_traded ~default:"" ~f:Date.to_string)

let to_csv findings =
  String.concat ~sep:"\n" (csv_header :: List.map findings ~f:csv_row) ^ "\n"
