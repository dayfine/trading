(** Planted-winner capture. See .mli. *)

open Core
module CL = Backtest.Candidate_log
module TL = Backtest.Ticket_lifecycle
module P = Planted_inputs
module T = Strategy_profile.Profile_types

(* Declared shallowest first: [compare] is the plan's order. *)
type step =
  | Not_in_log
  | Market_filter
  | Breakout_check
  | Sector
  | Grade
  | Top_n_cut
  | Not_reached
  | Stop_check
  | Cash_or_limits
  | Order_placed
[@@deriving sexp, compare, equal]

let _step_of_skip : Backtest.Trade_audit.skip_reason -> step = function
  | Below_min_grade -> Grade
  | Top_n_cutoff -> Top_n_cut
  | Stop_too_wide | No_structural_stop -> Stop_check
  | Insufficient_cash | Already_held | Sized_to_zero | Sector_concentration
  | Short_notional_cap | Sector_exposure_cap | Long_exposure_cap
  | Share_class_held | Adv_participation_cap ->
      Cash_or_limits

let step_of_candidate (c : CL.candidate) =
  match (c.outcome, c.walk) with
  | Dropped_at_macro, _ -> Market_filter
  | Dropped_at_breakout, _ -> Breakout_check
  | Dropped_at_sector, _ -> Sector
  | Dropped_at_grade, _ -> Grade
  | Dropped_at_top_n, _ -> Top_n_cut
  | Admitted, Some { result = Not_reached; _ } -> Not_reached
  | Admitted, Some { result = Skipped reason; _ } -> _step_of_skip reason
  | Admitted, Some { result = Funded; _ } -> Order_placed
  | Admitted, None | Dropped_at_rs, _ ->
      failwithf "candidates.sexp: unexpected long row for %s" c.symbol ()

type outcome =
  | Caught of Date.t
  | Held_at_start of Date.t
  | Missed of step * CL.breakout_gate option
[@@deriving sexp, equal]

type row = {
  planted : P.planted;
  outcome : outcome;
  log_move : float;
  kept_share : float option;
  weeks : int;
  weeks_bearish : int;
  order_pending_at_start : bool option;
}

let _long_ticket (r : Backtest.Trade_audit.audit_record) =
  let entry = r.entry in
  match (entry.side, entry.ticket_lifecycle) with
  | Short, _ -> None
  | Long, Some ticket -> Some (entry.symbol, ticket)
  | Long, None ->
      failwithf "trade_audit.sexp: no ticket_lifecycle for %s" entry.symbol ()

let long_tickets (blob : Backtest.Trade_audit.audit_blob) =
  List.filter_map blob.audit_records ~f:_long_ticket

let _before_half (p : P.planted) date =
  Date.(p.start_date <= date && date < p.half_date)

(* Position in the order the breakout check evaluates its gates. *)
let _gate_depth : CL.breakout_gate -> int = function
  | Price_floor -> 0
  | Stage_setup -> 1
  | Breakout_volume -> 2
  | Rs_declining -> 3
  | Failed_breakout -> 4
  | Volume_band -> 5

(* [events]: the stock's logged weeks as (date, (step, gate)). *)
let _furthest p events =
  let depth (step, gate) = (step, Option.map gate ~f:_gate_depth) in
  List.filter_map events ~f:(fun (date, reached) ->
      Option.some_if (_before_half p date) reached)
  |> List.max_elt
       ~compare:(Comparable.lift [%compare: step * int option] ~f:depth)
  |> Option.value ~default:(Not_in_log, None)

let _first_entry holdings ~f =
  List.filter holdings ~f
  |> List.map ~f:(fun (h : P.holding) -> h.entry_date)
  |> List.min_elt ~compare:Date.compare

let _held_at_start (p : P.planted) (h : P.holding) =
  Date.(h.entry_date < p.start_date)
  && Option.for_all h.exit ~f:(fun (date, _) -> Date.(date >= p.start_date))

let _outcome p holdings events =
  let held = _first_entry holdings ~f:(_held_at_start p) in
  let bought =
    _first_entry holdings ~f:(fun h -> _before_half p h.entry_date)
  in
  match (held, bought) with
  | Some date, _ -> Held_at_start date
  | None, Some date -> Caught date
  | None, None ->
      let step, gate = _furthest p events in
      Missed (step, gate)

(* Log gain of one position inside the window, 0 when entered outside it. *)
let _kept (p : P.planted) (h : P.holding) =
  let last =
    match h.exit with
    | Some (date, price) when Date.(date <= p.end_date) -> price
    | Some _ | None -> p.end_close
  in
  if Date.between h.entry_date ~low:p.start_date ~high:p.end_date then
    Float.log (last /. h.entry_price)
  else 0.0

let _kept_share p holdings ~log_move = function
  | Held_at_start _ -> None
  | Missed _ -> Some 0.0
  | Caught _ ->
      let kept = List.sum (module Float) holdings ~f:(_kept p) in
      Option.some_if Float.(log_move > 0.0) (kept /. log_move)

let _days_per_week = 7

(* Whether [ticket] was unresolved when the start day began; [None] when the
   week its cancel fell in spans the start. *)
let _pending (p : P.planted) holdings (ticket : TL.t) =
  let placed = ticket.placement_date in
  match TL.ticket_age_weeks_at_cancel ticket with
  | _ when Date.(placed >= p.start_date) -> Some false
  | Some weeks ->
      let first = Date.add_days placed (weeks * _days_per_week) in
      let last = Date.add_days first (_days_per_week - 1) in
      if Date.(first >= p.start_date) then Some true
      else Option.some_if Date.(last < p.start_date) false
  | None ->
      _first_entry holdings ~f:(fun h -> Date.(h.entry_date > placed))
      |> Option.for_all ~f:(fun filled -> Date.(filled >= p.start_date))
      |> Option.some

let _order_pending p holdings tickets =
  let answers = List.map tickets ~f:(_pending p holdings) in
  let has = List.mem answers ~equal:[%equal: bool option] in
  if has (Some true) then Some true else Option.some_if (not (has None)) false

let _row ~(macro : T.macro_week list) (p : P.planted) ~holdings ~tickets ~events
    =
  let outcome = _outcome p holdings events in
  let log_move = Float.log (p.end_close /. p.eve_close) in
  let weeks = List.filter macro ~f:(fun w -> _before_half p w.date) in
  {
    planted = p;
    outcome;
    log_move;
    kept_share = _kept_share p holdings ~log_move outcome;
    weeks = List.length weeks;
    weeks_bearish = List.count weeks ~f:(fun w -> T.equal_trend w.trend Bearish);
    order_pending_at_start = _order_pending p holdings tickets;
  }

let _long_event (week : CL.week) (c : CL.candidate) =
  match c.side with
  | Short -> None
  | Long -> Some (c.symbol, (week.date, (step_of_candidate c, c.breakout_gate)))

let rows ~planted ~holdings ~tickets ~(log : CL.t) ~macro =
  let events =
    List.concat_map log ~f:(fun w ->
        List.filter_map w.candidates ~f:(_long_event w))
    |> String.Table.of_alist_multi
  in
  let holdings =
    List.map holdings ~f:(fun (h : P.holding) -> (h.symbol, h))
    |> String.Table.of_alist_multi
  in
  let tickets = String.Table.of_alist_multi tickets in
  List.map planted ~f:(fun (p : P.planted) ->
      _row ~macro p
        ~holdings:(Hashtbl.find_multi holdings p.symbol)
        ~tickets:(Hashtbl.find_multi tickets p.symbol)
        ~events:(Hashtbl.find_multi events p.symbol))

let _name sexp = String.lowercase (Sexp.to_string sexp)

(* caught, held_at_start, entry_date, furthest_step, breakout_gate *)
let _outcome_cells = function
  | Caught date -> [ "1"; "0"; Date.to_string date; ""; "" ]
  | Held_at_start date -> [ "0"; "1"; Date.to_string date; ""; "" ]
  | Missed (step, gate) ->
      let gate = Option.map gate ~f:CL.sexp_of_breakout_gate in
      let gate = Option.value_map gate ~default:"" ~f:_name in
      [ "0"; "0"; ""; _name (sexp_of_step step); gate ]

let _line ~market r =
  let p = r.planted in
  [ market; p.symbol; p.kind; p.window_kind ]
  @ _outcome_cells r.outcome
  @ [
      Option.value_map r.kept_share ~default:"" ~f:(sprintf "%.6f");
      sprintf "%.6f" r.log_move;
      Int.to_string r.weeks;
      Int.to_string r.weeks_bearish;
      Option.value_map r.order_pending_at_start ~default:"" ~f:(fun pending ->
          Int.to_string (Bool.to_int pending));
    ]
  |> String.concat ~sep:","

let to_csv ~market rows =
  "market,symbol,kind,window_kind,caught,held_at_start,entry_date,furthest_step,breakout_gate,kept_share,log_move,weeks,weeks_bearish,order_pending_at_start"
  :: List.map rows ~f:(_line ~market)
