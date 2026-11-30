(** The long top-N cap applied after the walk's stop gate
    ([Weinstein_strategy_config.cap_longs_after_stop_gate], which carries the
    full contract and its book authority).

    With the flag on, the screener hands the walk every admitted long uncapped;
    {!apply} then cuts the list where the screener's cap would have, except that
    only longs passing the initial-stop checks count toward
    [screening_config.max_buy_candidates]. *)

val passes_stop_gate : Entry_stop_check.t -> bool
(** [true] when the stop check admits the candidate to sizing: a [Width Admit]
    or [Width Admit_sized_down] decision. [false] on [Lacks_structural_stop] and
    [Width Drop]. *)

val screener_max_buy_candidates : Weinstein_strategy_config.config -> int
(** The long cap the screener applies: [Int.max_value] under the flag (the walk
    caps instead), else [screening_config.max_buy_candidates]. *)

val apply :
  config:Weinstein_strategy_config.config ->
  stop_check:(Screener.scored_candidate -> Entry_stop_check.t) ->
  Screener.scored_candidate list ->
  Screener.scored_candidate list * Core.String.Set.t
(** [apply ~config ~stop_check candidates] is [(walked, cut)].

    Flag off: [(candidates, empty)], without calling [stop_check].

    Flag on: walking [candidates] in order, every short is kept; a long is kept
    while fewer than [config.screening_config.max_buy_candidates] earlier longs
    have passed {!passes_stop_gate} on [stop_check], and dropped (its ticker
    added to [cut]) once that many have. A kept long that fails the stop gate
    stays in [walked], so the walk skips it with its usual reason. Order is
    preserved. Pure when [stop_check] is (the walk's is). *)
