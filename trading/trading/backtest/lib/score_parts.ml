(** Score parts for the logs. See [score_parts.mli]. *)

let of_config (screening_config : Screener.config option) :
    Candidate_log.score_parts =
 fun ~side ~sector analysis ->
  match (screening_config, side) with
  | None, _ -> []
  | Some sc, Trading_base.Types.Long ->
      Screener.long_score_components
        ~early_stage2_max_weeks:sc.early_stage2_max_weeks ~weights:sc.weights
        ~sector analysis
  | Some sc, Trading_base.Types.Short ->
      Screener.short_score_components ~weights:sc.weights ~sector analysis

let of_candidate (parts : Candidate_log.score_parts)
    (c : Screener.scored_candidate) =
  parts ~side:c.side ~sector:c.sector c.analysis
