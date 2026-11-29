open Weinstein_snapshot

let _is_structural (kind : Weinstein_strategy.Audit_recorder.stop_floor_kind) =
  match kind with Support_floor -> true | Buffer_fallback -> false

let apply ~config ~macro ~bar_reader ~as_of (scored : Screener.scored_candidate)
    (candidate : Weekly_snapshot.candidate) : Weekly_snapshot.candidate =
  let check =
    Weinstein_strategy.entry_stop_check ~config ~macro:(Some macro) ~bar_reader
      ~current_date:as_of scored
  in
  match check.decision_bar with
  | None -> candidate
  | Some _ ->
      {
        candidate with
        stop = Weinstein_stops.get_stop_level check.stops.placed;
        stop_is_structural = _is_structural check.stops.placed_kind;
      }
