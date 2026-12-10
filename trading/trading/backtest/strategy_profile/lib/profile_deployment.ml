(** Aspect F. See .mli. *)

open Core
module T = Profile_types
module S = Profile_stats

let _cost (t : T.trade) = t.quantity *. t.entry_price

(* Entry adds the cost basis on its date, exit removes it on its date. *)
let _cost_events trades =
  List.concat_map trades ~f:(fun (t : T.trade) ->
      [ (t.entry_date, _cost t); (t.exit_date, -._cost t) ])
  |> List.sort ~compare:(fun (a, _) (b, _) -> Date.compare a b)

let rec _apply_events d events open_cost =
  match events with
  | (ed, delta) :: rest when Date.( <= ) ed d ->
      _apply_events d rest (open_cost +. delta)
  | _ -> (events, open_cost)

let invested_pct ~equity trades =
  let _, _, acc =
    List.fold equity
      ~init:(_cost_events trades, 0.0, [])
      ~f:(fun (events, open_cost, acc) (d, value) ->
        let events, open_cost = _apply_events d events open_cost in
        let pct =
          if Float.(value > 0.0) then open_cost /. value *. 100.0 else 0.0
        in
        (events, open_cost, (d, pct) :: acc))
  in
  List.rev acc

let rec _advance d (macro : T.macro_week list) current =
  match macro with
  | m :: rest when Date.( <= ) m.date d -> _advance d rest (Some m.trend)
  | _ -> (macro, current)

(* Tag each (date, value) with the trend of the last macro row on or before. *)
let _tag_states macro series =
  let _, _, acc =
    List.fold series ~init:(macro, None, [])
      ~f:(fun (macro, current, acc) (d, v) ->
        let macro, current = _advance d macro current in
        (macro, current, (v, current) :: acc))
  in
  List.rev acc

(* A week's return belongs to the state in force at its starting Friday. *)
let _week_log_returns ~equity ~macro =
  _tag_states macro (S.weekly_closes equity)
  |> S.consecutive_pairs
  |> List.filter_map ~f:(fun ((v0, state), (v1, _)) ->
      match state with
      | Some st when Float.(v0 > 0.0 && v1 > 0.0) ->
          Some (st, Float.log (v1 /. v0))
      | _ -> None)

let _in_state trend tagged =
  List.filter_map tagged ~f:(fun (state, x) ->
      match state with Some s when T.equal_trend s trend -> Some x | _ -> None)

let deployment ~equity ~macro trades : T.deployment =
  let invested = invested_pct ~equity trades in
  let days = List.map (_tag_states macro invested) ~f:(fun (v, s) -> (s, v)) in
  let weeks =
    List.map (_week_log_returns ~equity ~macro) ~f:(fun (s, r) -> (Some s, r))
  in
  let by_state =
    List.map T.all_trends ~f:(fun trend : T.state_deployment ->
        let rs = _in_state trend weeks in
        {
          trend;
          n_weeks = List.length rs;
          log_return = List.fold rs ~init:0.0 ~f:( +. );
          mean_invested_pct = S.mean (_in_state trend days);
        })
  in
  { mean_invested_pct = S.mean (List.map invested ~f:snd); by_state }
