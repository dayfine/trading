open Core

let passes_stop_gate (c : Entry_stop_check.t) =
  match c.decision with
  | Width (Admit | Admit_sized_down) -> true
  | Width Drop | Lacks_structural_stop -> false

let screener_max_buy_candidates (config : Weinstein_strategy_config.config) =
  if config.cap_longs_after_stop_gate then Int.max_value
  else config.screening_config.max_buy_candidates

let _is_long (c : Screener.scored_candidate) =
  Trading_base.Types.equal_position_side c.side Trading_base.Types.Long

(* One step of the walk: [passed] counts the longs that cleared the stop gate
   so far; the accumulators are reversed. *)
let _step ~max_longs ~stop_check (kept, cut, passed) cand =
  if not (_is_long cand) then (cand :: kept, cut, passed)
  else if passed >= max_longs then
    (kept, Set.add cut cand.Screener.ticker, passed)
  else if passes_stop_gate (stop_check cand) then (cand :: kept, cut, passed + 1)
  else (cand :: kept, cut, passed)

let apply ~(config : Weinstein_strategy_config.config) ~stop_check candidates =
  if not config.cap_longs_after_stop_gate then (candidates, String.Set.empty)
  else
    let max_longs = config.screening_config.max_buy_candidates in
    let kept, cut, _ =
      List.fold candidates ~init:([], String.Set.empty, 0)
        ~f:(_step ~max_longs ~stop_check)
    in
    (List.rev kept, cut)
