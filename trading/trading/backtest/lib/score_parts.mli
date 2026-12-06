(** A candidate's score broken into its parts, for the audit and candidate logs
    (scoring-axes plan, B1 / E0). Logging only: nothing here feeds a decision.
*)

val of_config : Screener.config option -> Candidate_log.score_parts
(** [of_config screening_config] computes the screener's own [(label, points)]
    decomposition of a candidate's score under [screening_config]'s weights and
    [early_stage2_max_weeks], routed by side: {!Screener.long_score_components}
    for longs, {!Screener.short_score_components} for shorts. These are the same
    signal lists the cascade summed, so the points sum to the score. Always [[]]
    when [screening_config] is [None]. *)

val of_candidate :
  Candidate_log.score_parts -> Screener.scored_candidate -> (string * int) list
(** [of_candidate parts c] applies [parts] to [c]'s side, sector and analysis.
*)
