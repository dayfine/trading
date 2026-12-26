open Core
open Weinstein_types

(* Classify the week [week] offsets back, by shifting the callbacks. *)
let _classify_at ~config ~(callbacks : Stage.callbacks) ~week ~prior_stage =
  let shift get ~week_offset = get ~week_offset:(week + week_offset) in
  (Stage.classify_with_callbacks ~config ~get_ma:(shift callbacks.get_ma)
     ~get_close:(shift callbacks.get_close)
     ~prior_stage)
    .stage

(* One representative of every previous stage, and no previous stage. *)
let _possible_priors =
  [
    None;
    Some (Stage1 { weeks_in_base = 1 });
    Some (Stage2 { weeks_advancing = 1; late = false });
    Some (Stage2 { weeks_advancing = 1; late = true });
    Some (Stage3 { weeks_topping = 1 });
    Some (Stage4 { weeks_declining = 1 });
  ]

(* Equality of everything the bars can decide: all but the weeks counter. *)
let _same_reading a b =
  match (a, b) with
  | Stage2 { late = a; _ }, Stage2 { late = b; _ } -> Bool.equal a b
  | Stage1 _, Stage1 _ | Stage3 _, Stage3 _ | Stage4 _, Stage4 _ -> true
  | (Stage1 _ | Stage2 _ | Stage3 _ | Stage4 _), _ -> false

(* The deepest average offset the classifier reads for one week. *)
let _signal_depth (config : Stage.config) =
  Int.max config.confirm_weeks (2 * config.slope_lookback)

let _has_full_depth ~config ~(callbacks : Stage.callbacks) ~week =
  List.for_all
    (List.range 0 (_signal_depth config))
    ~f:(fun off -> Option.is_some (callbacks.get_ma ~week_offset:(week + off)))

let _is_anchor ~config ~callbacks ~week =
  _has_full_depth ~config ~callbacks ~week
  &&
  let read prior_stage = _classify_at ~config ~callbacks ~week ~prior_stage in
  let unseeded = read None in
  List.for_all _possible_priors ~f:(fun prior ->
      _same_reading unseeded (read prior))

let of_callbacks ~config ~callbacks ~max_weeks =
  List.range 1 max_weeks ~stop:`inclusive
  |> List.find ~f:(fun week -> _is_anchor ~config ~callbacks ~week)
  |> Option.bind ~f:(fun anchor ->
      List.range anchor 1 ~stride:(-1) ~stop:`inclusive
      |> List.fold ~init:None ~f:(fun prior_stage week ->
          Some (_classify_at ~config ~callbacks ~week ~prior_stage)))
