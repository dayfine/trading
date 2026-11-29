open Core
open Weinstein_snapshot
module Entry_stop_check = Weinstein_strategy.Entry_stop_check

type walk_verdict = {
  decision : Entry_stop_check.decision;
  distance_pct : float;
}

let verdict_of_check (c : Entry_stop_check.t) =
  match c.decision_bar with
  | None -> None
  | Some _ ->
      let distance_pct =
        match c.decision with
        | Lacks_structural_stop -> c.stops.placed_distance_pct
        | Width _ -> c.stops.gate_distance_pct
      in
      Some { decision = c.decision; distance_pct }

let drop_threshold (config : Weinstein_strategy.config) =
  Weinstein_strategy.Stop_width_mode.drop_threshold
    ~policy:
      {
        mode = config.stop_width_mode;
        size_down_max_pct = config.stop_width_size_down_max_pct;
      }
    ~max_stop_distance_pct:config.stops_config.max_stop_distance_pct

let _wrong_side ~side (c : Weekly_snapshot.candidate) =
  match side with
  | `Long -> Float.( >= ) c.stop c.entry
  | `Short -> Float.( <= ) c.stop c.entry

let _distance (c : Weekly_snapshot.candidate) =
  if Float.equal c.entry 0.0 then 0.0
  else Float.abs (c.stop -. c.entry) /. c.entry

let _side_label = function `Long -> "long" | `Short -> "short"

let _width_reason drop_threshold =
  Printf.sprintf "stop > %g%% from entry" (drop_threshold *. 100.0)

(* The walk-verdict reasons, after the wrong-side check: no bar, then the
   walk's two gates. *)
let _verdict_reason ~drop_threshold (c : Weekly_snapshot.candidate) = function
  | None -> Some ("no daily bar", _distance c)
  | Some { decision = Lacks_structural_stop; distance_pct } ->
      Some ("fallback stop", distance_pct)
  | Some { decision = Width Drop; distance_pct } ->
      Some (_width_reason drop_threshold, distance_pct)
  | Some { decision = Width (Admit | Admit_sized_down); _ } -> None

(* [(reason, distance)] for a skip, in the .mli's precedence order. *)
let _reason ~drop_threshold ~side verdict (c : Weekly_snapshot.candidate) =
  if _wrong_side ~side c then Some ("stop on wrong side of entry", _distance c)
  else _verdict_reason ~drop_threshold c verdict

let _to_skip ~side (c : Weekly_snapshot.candidate) (reason, stop_distance_pct) :
    Weekly_snapshot.screened_skip =
  {
    symbol = c.symbol;
    side = _side_label side;
    entry = c.entry;
    stop = c.stop;
    stop_distance_pct;
    reason;
  }

let skip_of ~drop_threshold ~side verdict (c : Weekly_snapshot.candidate) =
  _reason ~drop_threshold ~side verdict c |> Option.map ~f:(_to_skip ~side c)

let partition ~drop_threshold ~side rows =
  List.partition_map rows ~f:(fun (verdict, c) ->
      match skip_of ~drop_threshold ~side verdict c with
      | None -> First c
      | Some skip -> Second skip)

let screen ~config ~macro ~bar_reader ~as_of ~to_candidate ~side scored =
  List.map scored ~f:(fun s ->
      let check =
        Entry_stop_overlay.check ~config ~macro ~bar_reader ~as_of s
      in
      ( verdict_of_check check,
        Entry_stop_overlay.apply_check check (to_candidate s) ))
  |> partition ~drop_threshold:(drop_threshold config) ~side
