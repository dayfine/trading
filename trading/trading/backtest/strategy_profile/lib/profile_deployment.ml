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

(* ---- Marked to market ---- *)

(* Number of leading elements of [arr] satisfying the monotone [f]. *)
let _partition_point arr ~f =
  let lo = ref 0 and hi = ref (Array.length arr) in
  while !lo < !hi do
    let mid = (!lo + !hi) / 2 in
    if f arr.(mid) then lo := mid + 1 else hi := mid
  done;
  !lo

(* Index of the last bar on or before the entry date, when it exists and has a
   positive price. *)
let _anchor bars (t : T.trade) =
  let j =
    _partition_point bars ~f:(fun (d, _) -> Date.(d <= t.entry_date)) - 1
  in
  if j >= 0 && Float.(snd bars.(j) > 0.0) then Some j else None

(* Add the trade's value to [acc] over equity indices [first, last). *)
let _add_cost ~acc ~first ~last (t : T.trade) =
  for i = first to last - 1 do
    acc.(i) <- acc.(i) +. _cost t
  done

let _add_marked ~dates ~acc ~first ~last ~bars ~anchor (t : T.trade) =
  let base = snd bars.(anchor) in
  let j = ref anchor in
  for i = first to last - 1 do
    while !j + 1 < Array.length bars && Date.(fst bars.(!j + 1) <= dates.(i)) do
      incr j
    done;
    acc.(i) <- acc.(i) +. (_cost t *. snd bars.(!j) /. base)
  done

(* Returns [true] when the trade was marked, [false] when valued at cost. *)
let _add_trade ~dates ~acc ~bars_of (t : T.trade) =
  let first = _partition_point dates ~f:(fun d -> Date.(d < t.entry_date)) in
  let last = _partition_point dates ~f:(fun d -> Date.(d < t.exit_date)) in
  let marked =
    Option.bind (bars_of t.symbol) ~f:(fun bars ->
        Option.map (_anchor bars t) ~f:(fun anchor -> (bars, anchor)))
  in
  match marked with
  | Some (bars, anchor) ->
      _add_marked ~dates ~acc ~first ~last ~bars ~anchor t;
      true
  | None ->
      _add_cost ~acc ~first ~last t;
      false

let _bars_cache bars =
  let cache = Hashtbl.create (module String) in
  fun symbol ->
    Hashtbl.find_or_add cache symbol ~default:(fun () ->
        Option.map (bars symbol) ~f:Array.of_list)

let marked_invested_pct ~equity ~bars trades =
  let dates = Array.of_list_map equity ~f:fst in
  let acc = Array.create ~len:(Array.length dates) 0.0 in
  let bars_of = _bars_cache bars in
  let n_fallback =
    List.count trades ~f:(fun t -> not (_add_trade ~dates ~acc ~bars_of t))
  in
  let series =
    List.mapi equity ~f:(fun i (d, value) ->
        (d, if Float.(value > 0.0) then acc.(i) /. value *. 100.0 else 0.0))
  in
  (series, n_fallback)

let _days macro series =
  List.map (_tag_states macro series) ~f:(fun (v, s) -> (s, v))

let _state_deployment ~days ~marked_days ~weeks trend : T.state_deployment =
  let rs = _in_state trend weeks in
  {
    trend;
    n_weeks = List.length rs;
    log_return = List.fold rs ~init:0.0 ~f:( +. );
    mean_invested_pct = S.mean (_in_state trend days);
    mean_invested_marked_pct =
      Option.bind marked_days ~f:(fun md -> S.mean (_in_state trend md));
  }

let deployment ?bars ~equity ~macro trades : T.deployment =
  let invested = invested_pct ~equity trades in
  let marked =
    Option.map bars ~f:(fun bars -> marked_invested_pct ~equity ~bars trades)
  in
  let marked_days = Option.map marked ~f:(fun (s, _) -> _days macro s) in
  let days = _days macro invested in
  let weeks =
    List.map (_week_log_returns ~equity ~macro) ~f:(fun (s, r) -> (Some s, r))
  in
  {
    mean_invested_pct = S.mean (List.map invested ~f:snd);
    mean_invested_marked_pct =
      Option.bind marked ~f:(fun (s, _) -> S.mean (List.map s ~f:snd));
    n_cost_fallback_trades =
      Option.value_map marked ~default:0 ~f:(fun (_, n) -> n);
    by_state =
      List.map T.all_trends ~f:(_state_deployment ~days ~marked_days ~weeks);
  }
