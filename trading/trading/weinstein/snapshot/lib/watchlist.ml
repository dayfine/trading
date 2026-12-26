open Core

type config = { weeks : int } [@@deriving sexp, eq, show]

let default_config = { weeks = 8 }

type market = {
  bars_for : symbol:string -> Types.Daily_price.t list;
  stage_of : string -> int option;
}

let _days_per_week = 7
let _long = "long"
let _short = "short"

(* One name on one Friday's list, on one side, with that Friday's levels.
   [breach] is the stop when its breach marks a failed setup, else [None]. *)
type _listing = {
  symbol : string;
  side : string;
  date : Date.t;
  entry : float;
  stop : float;
  breach : float option;
}

let _of_candidates ~date ~side cs =
  List.map cs ~f:(fun (c : Weekly_snapshot.candidate) ->
      {
        symbol = c.symbol;
        side;
        date;
        entry = c.entry;
        stop = c.stop;
        breach = Some c.stop;
      })

let _of_skip ~date (s : Weekly_snapshot.screened_skip) =
  let breach =
    Option.some_if (Skip_reason.stop_marks_failure s.reason) s.stop
  in
  {
    symbol = s.symbol;
    side = s.side;
    date;
    entry = s.entry;
    stop = s.stop;
    breach;
  }

(* Every name a record listed long or short, or screened and skipped. *)
let _listings (t : Weekly_snapshot.t) =
  _of_candidates ~date:t.date ~side:_long t.long_candidates
  @ _of_candidates ~date:t.date ~side:_short t.short_candidates
  @ List.map t.record_would_skip ~f:(_of_skip ~date:t.date)

let _same_key (a : _listing) (b : _listing) =
  String.equal a.symbol b.symbol && String.equal a.side b.side

let _compare_key (a : _listing) (b : _listing) =
  match String.compare a.symbol b.symbol with
  | 0 -> String.compare a.side b.side
  | c -> c

(* The earlier records inside the window, one per date (the later in the input
   list wins), oldest first. *)
let _window ~config ~(current : Weekly_snapshot.t) prior =
  List.filter prior ~f:(fun (r : Weekly_snapshot.t) ->
      let age = Date.diff current.date r.date in
      age > 0 && age <= config.weeks * _days_per_week)
  |> List.fold ~init:Date.Map.empty ~f:(fun acc (r : Weekly_snapshot.t) ->
      Map.set acc ~key:r.date ~data:r)
  |> Map.data

(* The listings of the window grouped by (symbol, side), each group oldest
   first. *)
let _groups records =
  List.concat_map records ~f:_listings
  |> List.stable_sort ~compare:(fun a b ->
      match _compare_key a b with 0 -> Date.compare a.date b.date | c -> c)
  |> List.group ~break:(fun a b -> not (_same_key a b))

let _touches_from_below level (b : Types.Daily_price.t) =
  Float.(b.high_price >= level)

let _touches_from_above level (b : Types.Daily_price.t) =
  Float.(b.low_price <= level)

(* What one daily bar does to a waiting setup. A bar touching both levels is a
   breach: the order within the bar is unknown. *)
let _bar_event (l : _listing) (b : Types.Daily_price.t) =
  let reaches, breaches =
    if String.equal l.side _short then (_touches_from_above, _touches_from_below)
    else (_touches_from_below, _touches_from_above)
  in
  let reached = reaches l.entry b in
  let breached = Option.exists l.breach ~f:(fun stop -> breaches stop b) in
  if breached then Some (Weekly_snapshot.Invalidated b.date)
  else if reached then Some (Weekly_snapshot.Triggered b.date)
  else None

let _expected_stage side = if String.equal side _short then 4 else 2

let _drop_reason ~(latest : _listing) ~bars stage =
  let expected = _expected_stage latest.side in
  match (bars, stage) with
  | [], _ -> "no current bars"
  | _, Some s when s <> expected ->
      sprintf "left Stage %d (now Stage %d)" expected s
  | _ -> "not in this week's screen"

let _status ~(latest : _listing) ~listed_now ~bars ~stage =
  let after =
    List.filter bars ~f:(fun (b : Types.Daily_price.t) ->
        Date.(b.date > latest.date))
  in
  match List.find_map after ~f:(_bar_event latest) with
  | Some event -> event
  | None when listed_now -> Waiting
  | None -> Dropped (_drop_reason ~latest ~bars stage)

let _row ~market ~now (group : _listing list) : Weekly_snapshot.watch_row =
  let first = List.hd_exn group and latest = List.last_exn group in
  let listed_now = List.exists now ~f:(_same_key latest) in
  let bars = market.bars_for ~symbol:latest.symbol in
  let stage = market.stage_of latest.symbol in
  let dates = List.map group ~f:(fun l -> l.date) in
  {
    symbol = latest.symbol;
    side = latest.side;
    first_listed = first.date;
    weeks_listed =
      List.length (List.dedup_and_sort dates ~compare:Date.compare)
      + Bool.to_int listed_now;
    trigger = latest.entry;
    stop = latest.stop;
    close =
      Option.map (List.last bars) ~f:(fun (b : Types.Daily_price.t) ->
          b.close_price);
    stage;
    status = _status ~latest ~listed_now ~bars ~stage;
  }

let _compare_rows (a : Weekly_snapshot.watch_row)
    (b : Weekly_snapshot.watch_row) =
  match Date.compare a.first_listed b.first_listed with
  | 0 -> (
      match String.compare a.symbol b.symbol with
      | 0 -> String.compare a.side b.side
      | c -> c)
  | c -> c

let build ~config ~market ~(current : Weekly_snapshot.t) prior =
  let now = _listings current in
  _window ~config ~current prior
  |> _groups
  |> List.map ~f:(_row ~market ~now)
  |> List.sort ~compare:_compare_rows

let title = "Watchlist from earlier weeks"

let columns =
  [
    "Symbol";
    "Side";
    "First listed";
    "Weeks listed";
    "Trigger";
    "Close";
    "Distance";
    "Stage";
    "Status";
  ]

let _distance ~trigger = function
  | Some close when Float.(trigger > 0.0) ->
      sprintf "%+.1f%%" ((close -. trigger) /. trigger *. 100.0)
  | _ -> "-"

let _status_cell : Weekly_snapshot.watch_status -> string = function
  | Waiting -> "waiting"
  | Triggered d -> "triggered " ^ Date.to_string d
  | Invalidated d -> "invalidated " ^ Date.to_string d
  | Dropped reason -> "dropped: " ^ reason

let cells (r : Weekly_snapshot.watch_row) =
  [
    r.symbol;
    r.side;
    Date.to_string r.first_listed;
    Int.to_string r.weeks_listed;
    sprintf "$%.2f" r.trigger;
    Option.value_map r.close ~default:"-" ~f:(sprintf "$%.2f");
    _distance ~trigger:r.trigger r.close;
    Option.value_map r.stage ~default:"-" ~f:(sprintf "Stage %d");
    _status_cell r.status;
  ]
