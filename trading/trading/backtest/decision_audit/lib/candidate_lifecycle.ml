(** Candidate lifecycle — see [candidate_lifecycle.mli]. *)

open Core
module TA = Backtest.Trade_audit
module Bar_reader = Weinstein_strategy.Bar_reader
module Price = Types.Daily_price

let _days_per_week = 7

(* Extra weekly bars read before the first listing so the listing bar itself is
   inside the fetched window. *)
let _bar_buffer_weeks = 2

type listing = {
  screen_date : Date.t;
  symbol : string;
  side : Trading_base.Types.position_side;
  outcome : TA.weekly_outcome;
}
[@@deriving sexp]

let _listing_of_decision ~screen_date (d : TA.weekly_decision) =
  { screen_date; symbol = d.symbol; side = d.side; outcome = d.outcome }

let listings_of_summaries (summaries : TA.cascade_summary list) =
  List.concat_map summaries ~f:(fun (s : TA.cascade_summary) ->
      List.map s.decisions ~f:(_listing_of_decision ~screen_date:s.date))

type episode = {
  symbol : string;
  side : Trading_base.Types.position_side;
  episode_index : int;
  first_listed : Date.t;
  last_listed : Date.t;
  weeks_listed : int;
  first_outcome : TA.weekly_outcome;
  ever_placed : bool;
  dropped_on : Date.t option;
}
[@@deriving sexp]

let _side_rank : Trading_base.Types.position_side -> int = function
  | Long -> 0
  | Short -> 1

let _is_placed : TA.weekly_outcome -> bool = function
  | Placed -> true
  | Skipped _ -> false

(* [(screen index, listing)] pairs ordered by symbol, side, then index. *)
let _indexed_listings ~index listings =
  List.filter_map listings ~f:(fun (l : listing) ->
      Map.find index l.screen_date |> Option.map ~f:(fun i -> (i, l)))
  |> List.stable_sort ~compare:(fun (i, (a : listing)) (j, (b : listing)) ->
      [%compare: string * int * int]
        (a.symbol, _side_rank a.side, i)
        (b.symbol, _side_rank b.side, j))
  |> List.remove_consecutive_duplicates ~which_to_keep:`First
       ~equal:(fun (i, (a : listing)) (j, (b : listing)) ->
         i = j
         && String.equal a.symbol b.symbol
         && Trading_base.Types.equal_position_side a.side b.side)

let _episode_of_run ~dates ~episode_index run =
  let first_i, (first : listing) = List.hd_exn run in
  let last_i, _ = List.last_exn run in
  let next_i = last_i + 1 in
  {
    symbol = first.symbol;
    side = first.side;
    episode_index;
    first_listed = dates.(first_i);
    last_listed = dates.(last_i);
    weeks_listed = List.length run;
    first_outcome = first.outcome;
    ever_placed =
      List.exists run ~f:(fun (_, (l : listing)) -> _is_placed l.outcome);
    dropped_on =
      (if next_i < Array.length dates then Some dates.(next_i) else None);
  }

(* Split one candidate's ordered listings into runs of consecutive indices. *)
let _episodes_of_candidate ~dates group =
  List.group group ~break:(fun (i, _) (j, _) -> j <> i + 1)
  |> List.mapi ~f:(fun k run ->
      _episode_of_run ~dates ~episode_index:(k + 1) run)

let episodes ~screen_dates listings =
  let dates =
    List.dedup_and_sort screen_dates ~compare:Date.compare |> Array.of_list
  in
  let index =
    Array.to_list dates
    |> List.mapi ~f:(fun i d -> (d, i))
    |> Date.Map.of_alist_exn
  in
  _indexed_listings ~index listings
  |> List.group ~break:(fun (_, (a : listing)) (_, (b : listing)) ->
      not
        (String.equal a.symbol b.symbol
        && Trading_base.Types.equal_position_side a.side b.side))
  |> List.concat_map ~f:(_episodes_of_candidate ~dates)
  |> List.stable_sort ~compare:(fun (a : episode) (b : episode) ->
      [%compare: Date.t * string * int]
        (a.first_listed, a.symbol, _side_rank a.side)
        (b.first_listed, b.symbol, _side_rank b.side))

type levels = { trigger : float; invalidation : float } [@@deriving sexp]

let levels_of_listing_bar (side : Trading_base.Types.position_side)
    (bar : Price.t) =
  match side with
  | Long -> { trigger = bar.high_price; invalidation = bar.low_price }
  | Short -> { trigger = bar.low_price; invalidation = bar.high_price }

type status =
  | Triggered of Date.t
  | Invalidated of Date.t
  | Dropped of Date.t
  | Still_listed
[@@deriving sexp, eq]

let _window_end (e : episode) =
  match e.dropped_on with
  | Some d -> d
  | None -> Date.add_days e.last_listed _days_per_week

let _hits_trigger (side : Trading_base.Types.position_side) l (b : Price.t) =
  match side with
  | Long -> Float.( >= ) b.high_price l.trigger
  | Short -> Float.( <= ) b.low_price l.trigger

let _invalidates (side : Trading_base.Types.position_side) l (b : Price.t) =
  match side with
  | Long -> Float.( < ) b.close_price l.invalidation
  | Short -> Float.( > ) b.close_price l.invalidation

let _no_event_status (e : episode) =
  match e.dropped_on with Some d -> Dropped d | None -> Still_listed

let resolve (e : episode) levels ~bars =
  let window_end = _window_end e in
  bars
  |> List.filter ~f:(fun (b : Price.t) ->
      Date.( > ) b.date e.first_listed && Date.( <= ) b.date window_end)
  |> List.sort ~compare:(fun (a : Price.t) (b : Price.t) ->
      Date.compare a.date b.date)
  |> List.find_map ~f:(fun (b : Price.t) ->
      if _hits_trigger e.side levels b then Some (Triggered b.date)
      else if _invalidates e.side levels b then Some (Invalidated b.date)
      else None)
  |> Option.value ~default:(_no_event_status e)

type fill = {
  symbol : string;
  side : Trading_base.Types.position_side;
  placement_date : Date.t;
  fill_date : Date.t;
}
[@@deriving sexp]

let _fill_of_entry (entry : TA.entry_decision)
    (tl : Backtest.Ticket_lifecycle.t) weeks =
  {
    symbol = entry.symbol;
    side = entry.side;
    placement_date = tl.placement_date;
    fill_date = Date.add_days tl.placement_date (weeks * _days_per_week);
  }

let _fill_of_record (r : TA.audit_record) : fill option =
  match r.entry.ticket_lifecycle with
  | None -> None
  | Some tl ->
      Option.map tl.ticket_age_weeks_at_fill ~f:(_fill_of_entry r.entry tl)

let fills_of_audit_records records = List.filter_map records ~f:_fill_of_record

type row = {
  episode : episode;
  levels : levels option;
  status : status;
  actual_fill : Date.t option;
  forward_from_listing : float option list;
  forward_from_trigger : float option list;
}
[@@deriving sexp]

let _fill_in_episode (e : episode) (f : fill) =
  String.equal f.symbol e.symbol
  && Trading_base.Types.equal_position_side f.side e.side
  && Date.between f.placement_date ~low:e.first_listed ~high:e.last_listed

let _actual_fill (e : episode) fills =
  List.find fills ~f:(_fill_in_episode e)
  |> Option.map ~f:(fun (f : fill) -> f.fill_date)

let _bars_for ~bar_reader (e : episode) =
  let window_end = _window_end e in
  let weeks = Date.diff window_end e.first_listed / _days_per_week in
  Bar_reader.weekly_bars_for bar_reader ~symbol:e.symbol
    ~n:(weeks + _bar_buffer_weeks)
    ~as_of:window_end

(* The weekly bar the first-listing screen read: the last one dated at or before
   [first_listed]. *)
let _listing_bar (e : episode) bars =
  List.filter bars ~f:(fun (b : Price.t) -> Date.( <= ) b.date e.first_listed)
  |> List.max_elt ~compare:(fun (a : Price.t) (b : Price.t) ->
      Date.compare a.date b.date)

let _build_row ~bar_reader ~horizons_weeks ~fills (e : episode) =
  let bars = _bars_for ~bar_reader e in
  let levels =
    Option.map (_listing_bar e bars) ~f:(levels_of_listing_bar e.side)
  in
  let status =
    match levels with Some l -> resolve e l ~bars | None -> _no_event_status e
  in
  let forward from_date =
    List.map horizons_weeks ~f:(fun horizon_weeks ->
        Counterfactual.signed_forward_return ~bar_reader ~symbol:e.symbol
          ~side:e.side ~from_date ~horizon_weeks)
  in
  {
    episode = e;
    levels;
    status;
    actual_fill = _actual_fill e fills;
    forward_from_listing = forward e.first_listed;
    forward_from_trigger =
      (match status with
      | Triggered d -> forward d
      | Invalidated _ | Dropped _ | Still_listed ->
          List.map horizons_weeks ~f:(fun _ -> None));
  }

let build_rows ~bar_reader ~horizons_weeks ~fills episodes =
  List.map episodes ~f:(_build_row ~bar_reader ~horizons_weeks ~fills)

let weeks_to_trigger (r : row) =
  match r.status with
  | Triggered d -> Some (Date.diff d r.episode.first_listed / _days_per_week)
  | Invalidated _ | Dropped _ | Still_listed -> None

let of_audit_blob (blob : TA.audit_blob) ~bar_reader ~horizons_weeks =
  let screen_dates =
    List.map blob.cascade_summaries ~f:(fun (s : TA.cascade_summary) -> s.date)
  in
  listings_of_summaries blob.cascade_summaries
  |> episodes ~screen_dates
  |> build_rows ~bar_reader ~horizons_weeks
       ~fills:(fills_of_audit_records blob.audit_records)
