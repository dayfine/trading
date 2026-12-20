(** Candidate-lifecycle summary and CSV rendering — see
    [candidate_lifecycle_report.mli]. *)

open Core
module TA = Backtest.Trade_audit
open Candidate_lifecycle

let _side_rank : Trading_base.Types.position_side -> int = function
  | Long -> 0
  | Short -> 1

type counts = {
  n : int;
  triggered : int;
  invalidated : int;
  dropped : int;
  still_listed : int;
}
[@@deriving sexp]

type summary_row = {
  side : Trading_base.Types.position_side;
  reason : string;
  counts : counts;
  median_weeks_to_trigger : float option;
  median_forward_from_listing : float option list;
  median_forward_from_trigger : float option list;
}
[@@deriving sexp]

let outcome_label : TA.weekly_outcome -> string = function
  | Placed -> "placed"
  | Skipped r -> Sexp.to_string (TA.sexp_of_skip_reason r)

let _median values =
  let sorted = List.sort values ~compare:Float.compare |> Array.of_list in
  let n = Array.length sorted in
  if n = 0 then None
  else if n % 2 = 1 then Some sorted.(n / 2)
  else Some ((sorted.((n / 2) - 1) +. sorted.(n / 2)) /. 2.0)

let _counts rows =
  let count f = List.count rows ~f:(fun (r : row) -> f r.status) in
  {
    n = List.length rows;
    triggered = count (function Triggered _ -> true | _ -> false);
    invalidated = count (function Invalidated _ -> true | _ -> false);
    dropped = count (function Dropped _ -> true | _ -> false);
    still_listed = count (function Still_listed -> true | _ -> false);
  }

(* Per-horizon medians of [select row], one per horizon position. *)
let _horizon_medians rows ~select =
  match rows with
  | [] -> []
  | first :: _ ->
      List.mapi (select first) ~f:(fun i _ ->
          _median (List.filter_map rows ~f:(fun r -> List.nth_exn (select r) i)))

let _trigger_weeks_float r = Option.map (weeks_to_trigger r) ~f:Float.of_int

let _median_weeks_to_trigger rows =
  _median (List.filter_map rows ~f:_trigger_weeks_float)

let _summary_of_group rows =
  let (first : row) = List.hd_exn rows in
  {
    side = first.episode.side;
    reason = outcome_label first.episode.first_outcome;
    counts = _counts rows;
    median_weeks_to_trigger = _median_weeks_to_trigger rows;
    median_forward_from_listing =
      _horizon_medians rows ~select:(fun r -> r.forward_from_listing);
    median_forward_from_trigger =
      _horizon_medians rows ~select:(fun r -> r.forward_from_trigger);
  }

let summarize rows =
  let key (r : row) =
    (_side_rank r.episode.side, outcome_label r.episode.first_outcome)
  in
  List.stable_sort rows ~compare:(fun a b ->
      [%compare: int * string] (key a) (key b))
  |> List.group ~break:(fun a b -> not ([%equal: int * string] (key a) (key b)))
  |> List.map ~f:_summary_of_group

(* --- CSV rendering ------------------------------------------------------- *)

let _side_label : Trading_base.Types.position_side -> string = function
  | Long -> "long"
  | Short -> "short"

let _fmt_float = sprintf "%.4f"
let _opt f = Option.value_map ~default:"" ~f

let _horizon_cols prefix hs =
  List.map hs ~f:(fun h -> sprintf "%s_%dw" prefix h)

let _status_cells = function
  | Triggered d -> [ "triggered"; Date.to_string d ]
  | Invalidated d -> [ "invalidated"; Date.to_string d ]
  | Dropped d -> [ "dropped"; Date.to_string d ]
  | Still_listed -> [ "still_listed"; "" ]

let _csv lines =
  String.concat ~sep:"\n" (List.map lines ~f:(String.concat ~sep:",")) ^ "\n"

let _row_cells (r : row) =
  let e = r.episode in
  [
    e.symbol;
    _side_label e.side;
    Int.to_string e.episode_index;
    outcome_label e.first_outcome;
    Bool.to_string e.ever_placed;
    Date.to_string e.first_listed;
    Date.to_string e.last_listed;
    Int.to_string e.weeks_listed;
    _opt (fun l -> _fmt_float l.trigger) r.levels;
    _opt (fun l -> _fmt_float l.invalidation) r.levels;
  ]
  @ _status_cells r.status
  @ [
      _opt Int.to_string (weeks_to_trigger r); _opt Date.to_string r.actual_fill;
    ]
  @ List.map r.forward_from_listing ~f:(_opt _fmt_float)
  @ List.map r.forward_from_trigger ~f:(_opt _fmt_float)

let rows_to_csv ~horizons_weeks rows =
  let header =
    [
      "symbol";
      "side";
      "episode_index";
      "first_outcome";
      "ever_placed";
      "first_listed";
      "last_listed";
      "weeks_listed";
      "trigger_level";
      "invalidation_level";
      "status";
      "event_date";
      "weeks_to_trigger";
      "actual_fill";
    ]
    @ _horizon_cols "fwd_listing" horizons_weeks
    @ _horizon_cols "fwd_trigger" horizons_weeks
  in
  _csv (header :: List.map rows ~f:_row_cells)

let _summary_cells (s : summary_row) =
  let c = s.counts in
  [
    _side_label s.side;
    s.reason;
    Int.to_string c.n;
    Int.to_string c.triggered;
    Int.to_string c.invalidated;
    Int.to_string c.dropped;
    Int.to_string c.still_listed;
    _opt _fmt_float s.median_weeks_to_trigger;
  ]
  @ List.map s.median_forward_from_listing ~f:(_opt _fmt_float)
  @ List.map s.median_forward_from_trigger ~f:(_opt _fmt_float)

let summary_to_csv ~horizons_weeks summary =
  let header =
    [
      "side";
      "first_outcome";
      "n";
      "triggered";
      "invalidated";
      "dropped";
      "still_listed";
      "median_weeks_to_trigger";
    ]
    @ _horizon_cols "median_fwd_listing" horizons_weeks
    @ _horizon_cols "median_fwd_trigger" horizons_weeks
  in
  _csv (header :: List.map summary ~f:_summary_cells)
