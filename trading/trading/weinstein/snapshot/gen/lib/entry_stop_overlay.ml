open Weinstein_snapshot

let _is_structural (kind : Weinstein_strategy.Audit_recorder.stop_floor_kind) =
  match kind with Support_floor -> true | Buffer_fallback -> false

(* The live ticket is a buy-stop resting at the candidate's entry E, so the
   check runs as for the backtest's E-anchored ticket. See the .mli. *)
let _e_anchored (config : Weinstein_strategy.config) =
  {
    config with
    sim_entry_trigger_at_suggested = true;
    enable_sim_entry_stoplimit = true;
  }

let check ~config ~macro ~bar_reader ~as_of (scored : Screener.scored_candidate)
    =
  Weinstein_strategy.entry_stop_check ~config:(_e_anchored config)
    ~macro:(Some macro) ~bar_reader ~current_date:as_of scored

let apply_check (check : Weinstein_strategy.Entry_stop_check.t)
    (candidate : Weekly_snapshot.candidate) : Weekly_snapshot.candidate =
  match check.decision_bar with
  | None -> candidate
  | Some _ ->
      {
        candidate with
        stop = Weinstein_stops.get_stop_level check.stops.placed;
        stop_is_structural = _is_structural check.stops.placed_kind;
      }

let apply ~config ~macro ~bar_reader ~as_of scored candidate =
  apply_check (check ~config ~macro ~bar_reader ~as_of scored) candidate
