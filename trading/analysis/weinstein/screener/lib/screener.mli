(** Weinstein cascade screener.

    Applies a three-level filter (macro → sector → stock) and returns ranked
    buy/short candidates with grades and suggested entry/stop.

    Cascade rules (from design doc): 1. MACRO GATE: Bearish market → no new
    buys. Bullish market → no new shorts (except A+ setups). Neutral → both
    active. 2. SECTOR FILTER: Stock in a Weak sector → excluded from buys. Stock
    in a Strong sector → excluded from shorts. 3. SCORING: Additive weighted
    score from config weights. 4. FILTER + SORT: Remove below min_grade. Remove
    already-held tickers. Sort by score descending.

    All functions are pure. *)

(** {b Why [struct include ... end] rather than a bare [module type of].} A bare
    [include module type of M] copies [M]'s type {e definitions} without
    recording that they {e are} [M]'s types, so [Screener.scoring_weights] and
    [Screener_scoring.scoring_weights] end up nominally distinct. That makes the
    re-export a half-truth: a caller can name [Screener.config.weights] and can
    name [Screener.long_outcomes], but cannot pass the first to the second,
    because the latter's signature was copied verbatim and still mentions
    [Screener_scoring.scoring_weights]. Wrapping in [struct include M end] adds
    the type equalities, which is what the re-export claims to provide. It only
    widens the signature, so no existing caller can be broken by it. *)

(** Scoring types, signal functions, and price utilities — re-exported from
    {!Screener_scoring} so callers can use [Screener.sector_rating],
    [Screener.scoring_weights], etc. without importing the sub-module directly.
*)
include module type of struct
  include Screener_scoring
end

(** Per-candidate admission predicates, cascade-phase counters, the
    {!Screener_admission.breakout_gate} drop sub-reason, and the
    {!Screener_admission.volume_ratio_band} type — re-exported from
    {!Screener_admission} so callers continue to reference them as
    [Screener.volume_ratio_band], [Screener.passes_score_floor], etc. *)
include module type of struct
  include Screener_admission
end

(** The named per-candidate cascade trace
    ({!Screener_candidate_trace.long_outcomes} / [short_outcomes]) and its
    {!Screener_candidate_trace.cascade_phase} /
    {!Screener_candidate_trace.candidate_outcome} types — re-exported so callers
    continue to reference them as [Screener.long_outcomes],
    [Screener.cascade_phase], etc. Split out of {!Screener_admission} on the
    counts-vs-names seam when that file hit the 300-line cap. *)
include module type of struct
  include Screener_candidate_trace
end

(** The {!Screener_ranking.candidate_ranking} mode and the
    {!Screener_ranking.compare_rankable} total order — re-exported so callers
    reference them as [Screener.candidate_ranking] / [Screener.Alphabetical] /
    [Screener.Quality]. *)
include module type of struct
  include Screener_ranking
end

(** The cascade's macro gate — {!Screener_macro_gate.longs_admitted_by_macro},
    {!Screener_macro_gate.longs_admitted_by_breadth},
    {!Screener_macro_gate.longs_admitted_by_index_stage},
    {!Screener_macro_gate.shorts_admitted_by_macro}, and
    {!Screener_macro_gate.breadth_state_or_projection} — re-exported so callers
    keep writing [Screener.longs_admitted_by_macro]. Exposed (rather than kept
    private to [screen]) so consumers that must re-ask the same question outside
    a full {!screen} call cannot drift from it: the first such consumer is the
    F2 resting-ticket re-screen cancel ({!Weinstein_strategy.Entry_ticket_ttl}),
    whose symbol is held and therefore absent from [screen]'s candidate list. *)
include module type of struct
  include Screener_macro_gate
end

type candidate_params = {
  entry_buffer_pct : float;
      (** Fraction above breakout price for the suggested entry. Default: 0.005.
      *)
  initial_stop_pct : float;
      (** Fraction below entry for the screener's {b advisory} long initial
          stop. Default: 0.08.

          Feeds {!scored_candidate.suggested_stop} and
          {!scored_candidate.risk_pct} only — does not drive the installed stop
          in the trade-execution path (the G15 refactor severed that coupling;
          see [entry_audit_capture.ml] §"G15 step 3"). To widen the installed
          stop, use {!installed_stop_min_pct} instead. *)
  short_stop_pct : float;
      (** Fraction above entry for the short initial stop. Default: 0.08. *)
  base_low_proxy_pct : float;
      (** Fraction below MA used as proxy for the prior base low. Default: 0.15.
      *)
  breakout_fallback_pct : float;
      (** Fraction above MA used as breakout price when none is detected.
          Default: 0.05. *)
  installed_stop_min_pct : float;
      (** Floor on the installed-stop distance from entry. Default: 0.0 (no
          floor — the standard support-floor / fallback-buffer logic decides the
          stop unmodified).

          When set to a positive fraction, the strategy plumbs this through to
          {!Weinstein_stops.widen_initial_to_min_distance}, so the [Initial]
          stop is widened (if necessary) to sit at least
          [installed_stop_min_pct] away from entry. A support-floor-derived stop
          that already sits at least that far is preserved.

          Use-case: entry-caps-style sweeps that want to test wider stops (e.g.
          arm C of the 2026-05-12 entry-caps experiment intended to set this to
          0.10 but inadvertently set the advisory {!initial_stop_pct} instead —
          that field was severed from the installed-stop path by the G15
          refactor). Restores the original "screener-set fraction drives the
          installed stop" intent without shifting the default-config goldens.

          Opt-in semantics: the field is [[\@sexp.default 0.0]] so an overlay
          sexp that omits the field deserialises to [0.0] (no widening). *)
}
[@@deriving sexp]
(** Per-candidate price computation parameters. All configurable. *)

val default_candidate_params : candidate_params
(** [default_candidate_params] provides the reference parameters. *)

type config = {
  weights : scoring_weights;
  grade_thresholds : grade_thresholds;
      (** Score cutoffs for each grade. Default: [default_grade_thresholds]. *)
  candidate_params : candidate_params;
      (** Per-candidate price parameters. Default: [default_candidate_params].
      *)
  min_grade : Weinstein_types.grade;
      (** Minimum grade to include in output. Default: C. Used unless
          [min_score_override] is [Some _] — in that case the numeric override
          takes precedence and the grade ladder is bypassed. *)
  candidate_ranking : candidate_ranking; [@sexp.default Seeded]
      (** Tiebreak ordering among equal-score candidates. Default: [Seeded]
          (with {!tiebreak_seed} [0]) since issue #3404 — a seeded draw among
          ties, keyed on [(tiebreak_seed, screen date, ticker)]. The
          path-stability experiment
          ([dev/experiments/path-stability-2026-10-23/README.md] §Results)
          measured seeded tie-order noise at 12.6x the alphabetical yardstick
          and an A-ticker over-selection under [Alphabetical]; the user approved
          [Seeded] as the default on 2026-10-25 as a correctness fix (ledger
          [2026-10-24-path-stability]).

          [Alphabetical] (the historical ticker-only tiebreak, the default
          before #3404) stays selectable via
          [((screening_config ((candidate_ranking Alphabetical))))]. [Quality]
          breaks ties by RS magnitude / earliness / volume instead (see
          {!candidate_ranking}); it remains a default-off ranking axis (issue
          #1782). Every mode is reachable through
          [Weinstein_strategy.config.screening_config], so it routes through
          [Overlay_validator.apply_overrides] and is a [Variant_matrix] [Key]
          axis. *)
  tiebreak_seed : int; [@sexp.default 0]
      (** Seed for the [Seeded] tiebreak (issue #3404,
          [dev/plans/path-stability-fixes-2026-10-23.md] §"Step 1"). Read only
          when [candidate_ranking = Seeded] (the default): ties are then ordered
          by a pure hash of [(tiebreak_seed, screen date, ticker)], then by
          ticker. Inert under every other ranking mode. A different seed is a
          different draw of the tie order, so noise is measured over several
          seeds (K >= 5) rather than one. Reachable per salt via
          [((screening_config ((candidate_ranking Seeded) (tiebreak_seed N))))]
          through [Overlay_validator.apply_overrides]. *)
  ranking_price_band_edges : float list;
      [@sexp.default default_price_band_edges]
      (** Price-band edges for the [Price_band_seeded] tiebreak: a tied
          candidate's band is the number of edges at or below its raw ticket
          price ([suggested_entry]), and the cheaper band sorts first (see
          {!candidate_ranking}). Default: {!default_price_band_edges}
          ([[8.0; 14.0; 33.0]]). Read only when
          [candidate_ranking = Price_band_seeded]; inert under every other mode,
          so the default config's behaviour does not depend on it. Reachable as
          [((screening_config ((candidate_ranking Price_band_seeded)
           (ranking_price_band_edges (5 10 20)))))] through
          [Overlay_validator.apply_overrides], so both the mode and the edges
          are [Variant_matrix] [Key] axes. *)
  score_tier_edges : int list; [@sexp.default []]
      (** Coarse score tiers as the ranking key (plan
          [dev/plans/scoring-axes-2026-12-06.md] B4, experiment E2). When
          non-empty, candidates sort by {!score_tier} (the number of edges at or
          below the score) descending instead of the raw score, and the
          [candidate_ranking] tiebreak decides inside a tier. Applies to the
          long and short caps alike; the candidate set, gates and caps are
          unchanged. Edges must be strictly ascending: the screen raises
          [Invalid_argument] otherwise ({!check_score_tier_edges}). Default:
          [[]], the raw score, so the default order is unchanged. Reachable as
          [((screening_config ((score_tier_edges (85 95 105)))))] through
          [Overlay_validator.apply_overrides]. *)
  min_score_override : int option; [@sexp.default None]
      (** Optional numeric score floor that, when [Some n], replaces the
          {!min_grade} filter with a strict [score >= n] gate on the cascade
          output. The numeric form is the natural tuning knob — sweepers can
          vary a single integer (e.g. 38..50) without having to also adjust the
          grade ladder ordering implied by {!grade_thresholds}.

          Default: [None] — preserves the {!min_grade} grade-based filter
          bit-equally. The grade label on each surviving candidate is still
          computed from {!grade_thresholds} regardless.

          Authority: GitHub issue #888 — "expose threshold as a config
          parameter; add to the M5.5 grid_search sweep parameter list". The
          design intent is to make the cascade score gate a single tunable
          dimension. *)
  max_score_override : int option; [@sexp.default None]
      (** Optional numeric score ceiling. When [Some n], candidates with
          [score >= n] are rejected from the cascade output. Composes with
          {!min_score_override}: a candidate survives only if [low <= score < n]
          where [low] is whichever floor is in effect.

          Default: [None] — no ceiling.

          Motivation: per-quintile entry-feature analysis on rolling 5y Cell E
          trades (dev/notes/entry-signal-quintiles-2026-05-11.md) showed the top
          score quintile (≥80) has 28.6% win rate (worst of all buckets) and ≈
          $0 average P&L per trade — the screener's highest-confidence
          candidates produce no edge. Capping at 79 or 80 lets the cascade fall
          through to the next-best candidates from the still-abundant pool (avg
          12.5 admitted per Friday vs ~1.3 entered).

          The cap is applied at the same gate as {!min_score_override} so the
          cascade-diagnostics phase counters stay consistent. *)
  volume_ratio_exclude_range : volume_ratio_band option; [@sexp.default None]
      (** Optional half-open exclusion band on the candidate's
          [volume.volume_ratio] (event-volume / avg-volume). When
          [Some {low; high}], a candidate is rejected if its volume ratio falls
          in the half-open interval from [low] (inclusive) to [high]
          (exclusive). Composes with the score gates: a candidate survives only
          if both the score is in band and the volume ratio is not in the
          excluded band.

          Default: [None] — no exclusion.

          Motivation: per-quintile entry-feature analysis on rolling 5y Cell E
          trades (dev/notes/entry-signal-quintiles-2026-05-11.md) showed the
          volume_ratio bucket between 2.5 and 3.0 is the only negative-$/trade
          bucket and second-worst on win rate. Extreme volume (3.0 and above)
          recovers on $/trade despite lower WR (fat-tail bull setups), so the
          right cap is "exclude 2.5 to 3.0", not "exclude everything above 2.5".
          This knob exposes the band as a single tunable so sweepers can move
          the boundaries without code edits.

          Candidates with no [volume] result (e.g. insufficient bars to compute
          the ratio) are admitted unconditionally — the gate is only a filter
          when the ratio is computable. The cascade-diagnostics phase counters
          treat exclusion as part of the breakout phase (no new counter is
          added; the candidate is simply absent from the downstream phases). *)
  max_buy_candidates : int;
      (** Maximum number of buy candidates returned. Default: 20. *)
  max_short_candidates : int;
      (** Maximum number of short candidates returned. Default: 10. *)
  cascade_post_stop_cooldown_weeks : int; [@sexp.default 0]
      (** Per-symbol post-stop-out cooldown, in weeks. After a position stops
          out, the symbol is excluded from the cascade for this many weeks.
          Default: [0] (disabled — preserves prior behaviour bit-equally). When
          [> 0], callers must pass [~as_of] and [~last_stop_out_dates] to
          {!screen}; otherwise the gate is a no-op (no map → no exclusion).

          Authority: weinstein-book-reference.md §Buy-Side Rules implies a
          stopped-out trade signals the breakout was false. The book does not
          prescribe a specific cooldown, so this lever is configurable. Surfaced
          in response to the same-week re-fire pattern documented in
          dev/notes/sp500-trade-quality-findings-2026-04-30.md §"Cascade
          re-firing within days of stop-out". *)
  neutral_blocks_longs : bool; [@sexp.default false]
      (** When [true], a macro-[Neutral] tape blocks new long candidates exactly
          as a [Bearish] tape does — only [Bullish] admits longs. Default
          [false] preserves the historical gate bit-equally: longs are admitted
          under both [Bullish] and [Neutral], blocked only under [Bearish].

          This is a *tightening* of Weinstein's unconditional macro gate
          (weinstein-book-reference.md §Macro Analysis: "don't buy in a
          non-confirmed tape"): it removes the bear-rally [Neutral] blips that
          admit longs during a predominantly-bearish year. The short-side gate
          ([Bullish] blocks; [Bearish]/[Neutral] admit) is unaffected by this
          flag.

          Default-off entry-gate axis (lever #2 of the Cell E 2020-2026 stall
          diagnosis). Mirrored from the top-level
          [Weinstein_strategy.config.neutral_blocks_longs] field so the flag is
          a [Variant_matrix] axis. *)
  deteriorating_blocks_longs : bool; [@sexp.default false]
      (** When [true], a [Weinstein_types.Deteriorating] breadth state blocks
          new long candidates. It is a pure extra conjunct on the existing
          three-state gate, so the default [false] is the historical gate
          bit-equally — unconditionally, whatever [macro_trend] /
          [breadth_state] / [neutral_blocks_longs] the caller supplies.

          [Deteriorating] projects to [Neutral], so nothing blocks it today;
          this flag is the narrower instrument that rejects only that one state,
          leaving [Recovering] — the other [Neutral]-projecting refinement —
          admitted. [neutral_blocks_longs] would block both.

          {b Inert unless the caller supplies a refined breadth state.} Both
          {!screen} and {!screen_with_cooldown} default [breadth_state] to
          [Weinstein_types.breadth_state_of_market_trend macro_trend], which
          never yields [Deteriorating] — so with no breadth-direction read the
          flag can never fire. Mirrored from the top-level
          [Weinstein_strategy.config.deteriorating_blocks_longs] field so the
          flag is a [Variant_matrix] axis. Issue #2755. *)
  index_stage_veto_blocks_longs : bool; [@sexp.default false]
      (** When [true], a primary index classified [Weinstein_types.Stage4 _]
          blocks new long candidates outright. A pure extra conjunct on the
          existing macro gate (see {!longs_admitted_by_index_stage}), so the
          default [false] is the historical gate bit-equally — unconditionally,
          whatever [macro_trend] / [breadth_state] / [index_stage] the caller
          supplies.

          {b Inert unless the caller supplies [?index_stage].} {!screen} passes
          [None], and so does any {!screen_with_cooldown} caller that omits the
          argument; [None] always admits, so with no index read wired the flag
          cannot fire.

          Authority: weinstein-book-reference.md §2.1 "Resolved 2026-09-16 —
          veto or vote?" (Ch. 8: "Suspend buying even if you see a few stocks
          breaking out on their charts"). Mirrored from the top-level
          [Weinstein_strategy.config.index_stage_veto_blocks_longs] field so the
          flag is a [Variant_matrix] axis. *)
  neutral_blocks_shorts : bool; [@sexp.default false]
      (** Short-side mirror of [neutral_blocks_longs]. When [true], a
          macro-[Neutral] tape blocks new short candidates exactly as a
          [Bullish] tape does — only [Bearish] admits shorts. Default [false]
          preserves the historical gate bit-equally: shorts are admitted under
          both [Bearish] and [Neutral], blocked only under [Bullish].

          This *tightens* the short side to Weinstein's confirmed-bear rule
          (weinstein-book-reference.md §Short-Selling Rules — "only short in a
          confirmed bear market"): it removes the [Neutral] chop tape where
          shorts are most likely to be squeezed (the 2020 V). The long-side gate
          is unaffected by this flag.

          Default-off short-side entry-gate axis. Mirrored from the top-level
          [Weinstein_strategy.config.neutral_blocks_shorts] field so the flag is
          a [Variant_matrix] axis. *)
  enable_slow_grind_short_gate : bool; [@sexp.default false]
      (** When [true], shorts are admitted only when the current index decline
          is a slow grind — i.e. the caller-supplied [~decline_is_slow_grind]
          (see {!screen_with_cooldown}) is [true]. When [false] (default) the
          gate is a no-op and [~decline_is_slow_grind] is ignored entirely,
          bit-identical to the prior behaviour.

          Faithful short tightening (weinstein-book-reference.md §Short-Selling
          Rules): Weinstein shorts a sustained distribution bear, not a fast
          V-crash that snaps back. The slow-grind classification is computed by
          the strategy lib (which owns the macro / decline-character analysis)
          and passed in as a plain bool so this lib stays macro-agnostic — the
          screener only [&&]s it into short admission. Default-off short-side
          axis mirrored from
          [Weinstein_strategy.config.enable_slow_grind_short_gate]. *)
  min_price : float; [@sexp.default 0.0]
      (** Minimum candidate price to admit — a liquidity floor. [0.0] (default)
          = no floor, bit-identical to pre-floor behaviour. A positive value
          excludes candidates whose setup price ([breakout_price] for longs,
          [breakdown_price] for shorts) is below it, or whose setup price is
          unknown (liquidity can't be verified). Applies symmetrically to long
          and short candidates.

          Faithful screener filter: Weinstein trades liquid leaders, not penny /
          thin names (weinstein-book-reference.md §4.2 Volume Confirmation —
          "never trust a breakout that isn't accompanied by a significant
          increase in volume"). The intent is to keep broad-universe backtests
          honest by excluding un-fillable sub-$1 names; typical settings are 1.0
          / 5.0 / 10.0.

          Default-off liquidity dial reachable from the scenario/strategy
          override path via [((screening_config ((min_price 5.0))))] — see
          [Weinstein_strategy.config.screening_config]. Not wired into any
          default config or the automated tuner sweep surface. *)
  failed_breakout_tolerance_pct : float; [@sexp.default 0.0]
      (** Failed-breakout invalidation tolerance [k], as a fraction. [0.0]
          (default) disables the gate — screener output is bit-identical to
          pre-feature behaviour on every input, so merging this moves no goldens
          and changes no backtest result.

          When [k > 0.0], a long candidate whose current close has fallen back
          below [breakout_price *. (1. -. k)], both on the raw basis
          ([Stock_analysis.t.current_raw_close], #3659), is dropped from
          [buy_candidates] and {b demoted to the watchlist} carrying the drop
          reason from {!Screener_admission.failed_breakout_reason}. A candidate
          with an unknown breakout price or an unknown current close is never
          invalidated — absence of data is not evidence of failure.

          {b Engineering adaptation, not a book-quoted rule.} The reference doc
          states no "close back below the breakout level invalidates the
          candidate" rule. This gate enforces spine item 3 against {b current}
          data: §4.1 requirement 1 (breakout above resistance and above the
          30-week MA) read as a condition that must still hold at evaluation
          time, not only on the breakout bar; §4.6 "greater risk of false
          breakout"; §5.2 "IF whipsaw ... acceptable to re-buy" (an invalidated
          candidate is dropped, never barred from re-entry). Without this
          re-validation the early-Stage2 admission window keeps a collapsed
          breakout eligible for weeks, emitting an entry far above the market
          (issue #2084, Finding 1).

          [k] must not be set small: §Stage 2 (Ch. 2) treats a pullback "close
          to the breakout point" as a {b second chance to buy}, and [k] is
          exactly what separates that healthy pullback from a genuine failure.
          Typical settings are 0.03-0.05.

          Long side only: the short-side breakdown mirror is not implemented.

          Default-off dial reachable from the scenario/strategy override path
          via [((screening_config ((failed_breakout_tolerance_pct 0.05))))] —
          see [Weinstein_strategy.config.screening_config]. Not wired into any
          default config; awaits a surface-sweep ACCEPT per the experiment-flag
          discipline. *)
  early_stage2_max_weeks : int; [@sexp.default 4]
      (** Early-Stage2 admission / scoring window, in weeks. A fresh Stage2
          candidate (no observed Stage1→Stage2 breakout) is admitted as a
          breakout candidate — and earns the "Early Stage2" scoring bonus — only
          while [weeks_advancing <= early_stage2_max_weeks]. Default [4] is
          bit-identical to the historical hardcoded window, so the default
          config (and every golden) is unchanged.

          One knob feeds both use sites: the admission gate
          ({!Stock_analysis.is_breakout_candidate}, which drives
          [is_breakout_candidate] in the cascade) and the scoring bonus
          ({!Screener_scoring.score_long}'s early-Stage2 signal). They encode
          the same "early-Stage2 window" concept — a single field keeps them
          from drifting.

          Default-off tuning axis (P2, deferred from PR #1818): the
          breakout-*event* lookback is 8 weeks while this admission window is 4,
          and now that the live gate bites (post-#1818 prior_stage fix) whether
          [<= 4] is right is a tuning question. Reachable from the
          scenario/strategy override path via
          [((screening_config ((early_stage2_max_weeks N))))] — see
          [Weinstein_strategy.config.screening_config] — so it routes through
          [Overlay_validator.apply_overrides] and is a [Variant_matrix] [Key]
          axis.

          {b Why [@sexp.default 4] (not [@sexp.option]):} [Overlay_validator]
          derives valid override key-paths from the {e serialized} base config,
          so a field must stay PRESENT in [sexp_of_config] for the axis to
          resolve (same rationale as [weights.w_early_stage2]).
          [@sexp.default 4] keeps the field present in the serialized form while
          parsing a missing field back to [4] (older config sexps round-trip).
          Not wired into any non-default config until it earns an ACCEPT in the
          experiment ledger ([dev/rules/experiment-flag-discipline.md]). *)
  min_rs_normalized : float; [@sexp.default 0.0]
      (** W1 long-side relative-strength admission floor — book §4.4 rule 2,
          {i "negative RS in negative territory → NEVER buy, no matter how good
             the other factors"} (issue #2381).

          A long candidate is rejected outright when its
          [Rs.result.current_normalized] is strictly below this value. That
          field is the Mansfield zero-line position — RS divided by its own
          long-term average — so {b 1.0 is the zero line}: above is positive
          territory, below is negative. [1.0] is therefore the book-faithful
          setting.

          {b Default [0.0] = off (R1)}, and exactly off rather than nearly so:
          on real data [current_normalized] is a ratio of two positive price
          series (and {!Relative_strength} substitutes [1.0] when the moving
          average is zero), so it is always positive, and the comparison is
          strict. Every golden is bit-identical at the default. A hand-built
          test fixture {i can} carry a negative [current_normalized] — some
          short-side tests do — and such a value would be blocked even at [0.0];
          that is out of the production domain, not a leak in the no-op claim.

          {b The gap it closes.} RS previously entered the long path {i only} as
          score points ({!Screener_scoring} [_rs_long_signal]) — a soft
          preference, not the book's prohibition. The short side has had its
          hard RS gate ({!Screener_admission.rs_blocks_short}, book rule 4)
          since the beginning; this is its long-side mirror.
          [.claude/rules/weinstein-faithful-core.md] lists relative strength for
          selection as {b spine item 7}, so the absence was a spine gap rather
          than a missing dial.

          {b Not a breadth cost.} Measured on ladder-v4 cell 00: ~45% of
          admitted candidates sit below 1.0, but the system rejects 15.2
          candidates per ticket actually placed (~16.4/week considered vs ~1.08
          placed). Gating 45% still leaves ~8× more candidates than there is
          cash to fund, so this changes {i which} candidates get funded, not how
          many. {b Do not expect a return improvement}: on the same data
          [pnl% ~ rs_value] has R² = 0.00000 and the sign is mildly against the
          gate. That sample is range-restricted to admitted-and-filled tickets —
          the wrong sample for judging an admission rule — so it cannot settle
          the question either way. This lands as a faithfulness fix, and needs a
          ledger ACCEPT plus the confirmation grid before any default moves.

          Reachable as [((screening_config ((min_rs_normalized 1.0))))], so it
          routes through [Overlay_validator.apply_overrides] and is a
          [Variant_matrix] axis (R2). *)
}
[@@deriving sexp]
(** Main screener configuration. *)

val default_config : config
(** [default_config] returns recommended defaults. *)

(** Which level a candidate's buy/sell-stop ticket was anchored at — the arm of
    the first-match-wins rule documented on {!scored_candidate.suggested_entry}
    that fired (#3074). Audit-only: no strategy code reads it. *)
type entry_anchor_kind = Screener_entry_anchor.kind =
  | Continuation
      (** Longs only: the continuation detector's [consolidation_high]. *)
  | Local_range_top  (** Longs only: [analysis.local_range_top]. *)
  | Breakout  (** Longs only: [analysis.breakout_price]. *)
  | Breakdown  (** Shorts only: [analysis.breakdown_price] (#3131). *)
  | Ma_fallback
      (** No base level: the MA-based fallback
          ([ma_value *. (1 + breakout_fallback_pct)] for a long,
          [ma_value *. (1 - breakout_fallback_pct)] for a short). *)
[@@deriving sexp, show, eq]

type scored_candidate = {
  ticker : string;
  analysis : Stock_analysis.t;
  sector : sector_context;
  side : Trading_base.Types.position_side;
      (** Which side this candidate is for — [Long] for buy candidates, [Short]
          for short candidates. Long candidates come from the buy-cascade path;
          short candidates from the short-cascade path. *)
  grade : Weinstein_types.grade;
  score : int;
  suggested_entry : float;
      (** Suggested buy-stop entry price: the ticket anchor plus
          [entry_buffer_pct]. The anchor is chosen first-match-wins:
          + {b continuation} (#3056, longs only): when
            [analysis.continuation = Some { is_continuation = true;
             consolidation_high = Some h; _ }], the anchor is [h] — the top of
            the consolidation the stock is breaking out of. Book authority:
            [weinstein-book-reference.md] §4.6 (Ch. 3 continuation buy: the
            stock "drops back close to its MA and consolidates. It then breaks
            out anew above the top of its resistance zone"). The graded
            [breakout_price] is the {i old} base top, which sits below a
            continuation name's close, so anchoring there yields a ticket the
            next open gaps past. Reachable only when the strategy arms the
            detector ([Weinstein_strategy_config.enable_continuation_buys]);
            otherwise [analysis.continuation = None] and this arm never fires.
            It outranks [local_range_top] because it is the pattern's own
            breakout level, whereas [local_range_top] includes the current
            (breakout) bar and so sits above the close.
          + {b local range}: [analysis.local_range_top] when [Some]. That is the
            replace anchor, or the stale-entry cap's level when the cap bound
            ({!Stale_entry_cap}, which lowers a graded top sitting above the
            current trading range).
          + {b default}: [breakout_price] (or the MA-based fallback).

          A {b short} candidate (#3131) anchors at [analysis.breakdown_price]
          (the support floor), else the MA fallback mirrored below the MA, and
          its buffer goes {i downward}: a sell-stop a little under the breakdown
          (book Ch. 7), never at the top of the range.

          Only entry / [suggested_stop] / [risk_pct] follow the anchor;
          [swing_target], admission and grading still read [breakout_price]. *)
  suggested_stop : float;
      (** Suggested initial stop-loss. For longs, below the prior base low; for
          shorts, above the prior rally high. *)
  risk_pct : float;
      (** |suggested_entry - suggested_stop| / suggested_entry. *)
  swing_target : float option;
      (** Estimated swing target using Weinstein's swing rule, if computable. *)
  rationale : string list;
      (** Human-readable list of signals that contributed to this grade. *)
}
(** A scored and graded candidate ready for the weekly report. *)

val entry_anchor_kind : scored_candidate -> entry_anchor_kind
(** [entry_anchor_kind c] is the arm that anchored [c.suggested_entry]. For a
    candidate as {!screen} returns it, the kind and the level come from the same
    first-match function over [c.analysis] and [c.side], so they cannot
    disagree. A short candidate never reports [Continuation].

    A caller that rewrites [suggested_entry] after {!screen} carries the kind
    with the level: under
    [Weinstein_strategy_config.freeze_entry_at_first_breakout] [Entry_freeze]
    pins this kind together with the frozen [E], and the trade audit records the
    pinned kind, so the recorded arm is always the arm of the level the ticket
    rests at (#3089). *)

type cascade_diagnostics = {
  total_stocks : int;
      (** Number of stocks input to {!screen} this run (post strategy-side phase
          1
          + sector pre-filter; pre held-ticker exclusion). *)
  candidates_after_held : int;
      (** [total_stocks] minus tickers in [held_tickers]. *)
  macro_trend : Weinstein_types.market_trend;
      (** The macro trend that gated this cascade — same value as
          [result.macro_trend]. Carried in the diagnostics record so consumers
          can read the regime without cross-referencing the parent {!result}. *)
  long_macro_admitted : int;
      (** [candidates_after_held] when [macro_trend <> Bearish], else [0]. The
          macro gate is binary across all candidates per side. *)
  long_breakout_admitted : int;
      (** Of [long_macro_admitted], how many satisfied
          [Stock_analysis.is_breakout_candidate] and survived the
          failed-breakout re-validation. *)
  long_failed_breakout_dropped : int;
      (** How many otherwise-valid breakout candidates the failed-breakout gate
          invalidated (see {!config.failed_breakout_tolerance_pct}). Always [0]
          when the gate is disabled (the default) or when the macro gate closed
          the long side. Not part of the monotone admitted chain — it counts
          drops, not survivors. *)
  long_sector_admitted : int;
      (** Of [long_breakout_admitted], how many sat in a sector that was not
          [Weak]. *)
  long_grade_admitted : int;
      (** Of [long_sector_admitted], how many scored at or above [min_grade]. *)
  long_top_n_admitted : int;
      (** [List.length buy_candidates] — survivors after the
          [max_buy_candidates] cap. *)
  short_macro_admitted : int;
      (** [candidates_after_held] when [macro_trend <> Bullish], else [0]. *)
  short_breakdown_admitted : int;
      (** Of [short_macro_admitted], how many satisfied
          [Stock_analysis.is_breakdown_candidate]. *)
  short_sector_admitted : int;
      (** Of [short_breakdown_admitted], how many sat in a sector that was not
          [Strong]. *)
  short_rs_hard_gate_admitted : int;
      (** Of [short_sector_admitted], how many were not blocked by the RS hard
          gate (Weinstein Ch. 11 — never short a stock with strong relative
          strength). *)
  short_grade_admitted : int;
      (** Of [short_rs_hard_gate_admitted], how many scored at or above
          [min_grade]. *)
  short_top_n_admitted : int;
      (** [List.length short_candidates] — survivors after the
          [max_short_candidates] cap. *)
}
[@@deriving sexp]
(** Per-cascade-phase admission counts for one {!screen} call.

    Captured pure-functionally — same input → same diagnostics. Pairs with the
    backtest-side per-Friday cascade-summary record so analyses can answer "how
    often did the macro gate filter everything" / "did the RS hard gate ever
    block shorts" without re-running the strategy. *)

type result = {
  buy_candidates : scored_candidate list;  (** Ranked by score descending. *)
  short_candidates : scored_candidate list;  (** Ranked by score descending. *)
  watchlist : (string * string) list;
      (** [(ticker, reason)] rows for names worth watching but not buying:
          grade-C/D near-misses, plus failed-breakout demotions when
          {!config.failed_breakout_tolerance_pct} is armed. See
          {!Screener_watchlist}. *)
  macro_trend : Weinstein_types.market_trend;
      (** The macro trend used by the cascade gate. *)
  cascade_diagnostics : cascade_diagnostics;
      (** Per-phase admission counts. Populated unconditionally — has zero cost
          when ignored, and unblocks per-Friday cascade-rejection tracking on
          the backtest side without requiring a parallel pass. *)
}
(** Screener output. *)

val compare_for_ranking :
  ?tiebreak_seed:int ->
  ?as_of:Core.Date.t ->
  ?price_band_edges:float list ->
  ?score_tier_edges:int list ->
  candidate_ranking ->
  scored_candidate ->
  scored_candidate ->
  int
(** [compare_for_ranking ?tiebreak_seed ?as_of ?price_band_edges
     ?score_tier_edges ranking a b] is the total order the cascade uses to sort
    and cap candidates: primary key [score] descending, then the [ranking]
    tiebreak among equal scores. [Alphabetical] tiebreaks by [ticker]
    (historical behaviour); [Quality] tiebreaks by RS magnitude (descending),
    then [weeks_advancing] (ascending = earlier), then volume ratio
    (descending), then [ticker] (ascending); [Seeded] tiebreaks by a hash of
    [(tiebreak_seed, as_of, ticker)], then [ticker] (issue #3404);
    [Price_band_seeded] tiebreaks by the price band of [suggested_entry]
    (ascending), then as [Seeded]. [tiebreak_seed] (default [0]) and [as_of] are
    read only by [Seeded] and [Price_band_seeded]; [price_band_edges] (default
    {!default_price_band_edges}) only by [Price_band_seeded]. [score_tier_edges]
    (default [[]]) replaces the score by its {!score_tier} as the primary key
    when non-empty (see {!config.score_tier_edges}). The cascade passes
    [config.tiebreak_seed], [config.ranking_price_band_edges],
    [config.score_tier_edges] and, in {!screen_with_cooldown}, its [~as_of];
    {!screen} has no date and hashes it as empty. Exposed so the ordering
    contract is unit-testable in isolation of the cascade pipeline. Pure. *)

val rank_survivors :
  config:config ->
  as_of:Core.Date.t ->
  candidates:(Stock_analysis.t * sector_context) list ->
  scored_candidate list * scored_candidate list
(** [rank_survivors ~config ~as_of ~candidates] is [(longs, shorts)]: every
    candidate that clears each side's per-candidate cascade (price floor,
    sector, breakout / breakdown, RS, volume band, score floor), sorted by the
    cap's own comparator but {b not capped}. The macro, breadth, index-stage and
    slow-grind gates are not applied.

    [candidates] is the list {!screen_with_cooldown} hands its [?on_candidates]
    callback. For the same list and [as_of], the first
    [config.max_buy_candidates] longs are exactly that call's [buy_candidates]
    whenever its macro gate admitted longs (likewise [max_short_candidates] and
    [short_candidates]): both come from one filter, one sort and one total
    order, and the cap only truncates. A candidate's 1-based position here is
    therefore the rank the top-N cap cut on.

    Observability only (the [candidates.sexp] top-N view): the strategy calls it
    only when candidate capture is on. Pure. *)

val screen :
  config:config ->
  macro_trend:Weinstein_types.market_trend ->
  sector_map:(string, sector_context) Core.Hashtbl.t ->
  stocks:Stock_analysis.t list ->
  held_tickers:string list ->
  result
(** [screen ~config ~macro_trend ~sector_map ~stocks ~held_tickers] runs the
    cascade filter and returns ranked candidates.

    @param config Screener parameters.
    @param macro_trend Overall market trend from Macro analyzer.
    @param sector_map Map from ticker to sector context.
    @param stocks Per-stock analysis results.
    @param held_tickers Tickers already in portfolio — excluded from output.

    Pure function. Equivalent to {!screen_with_cooldown} with no [membership_at]
    callback and [last_stop_out_dates = []] — i.e. the post-stop-out cooldown
    gate and the point-in-time membership gate are both no-ops — except that no
    date reaches the [Seeded] tiebreak: ties are drawn from the seed and ticker
    alone, so the same tickers win on every date. A caller that must rank as the
    strategy does on a given date uses {!screen_with_cooldown}. *)

val screen_with_cooldown :
  ?membership_at:(string -> Core.Date.t -> bool) ->
  ?decline_is_slow_grind:bool ->
  ?on_candidates:((Stock_analysis.t * sector_context) list -> unit) ->
  ?breadth_state:Weinstein_types.breadth_state ->
  ?index_stage:Weinstein_types.stage ->
  config:config ->
  macro_trend:Weinstein_types.market_trend ->
  sector_map:(string, sector_context) Core.Hashtbl.t ->
  stocks:Stock_analysis.t list ->
  held_tickers:string list ->
  as_of:Core.Date.t ->
  last_stop_out_dates:(string * Core.Date.t) list ->
  unit ->
  result
(** [screen_with_cooldown] is {!screen} with the per-symbol post-stop-out
    cooldown gate active and an optional point-in-time (PI) membership gate.

    @param decline_is_slow_grind
      Whether the current index decline is a slow grind (vs a fast V-crash or no
      decline). Only consulted when [config.enable_slow_grind_short_gate] is
      [true], in which case shorts are admitted only when this is [true].
      Defaults to [true] so that when the gate is off — or the caller has no
      decline-character information — short admission is bit-identical to the
      pre-gate behaviour. The caller (the strategy lib) computes this via its
      decline-character classifier; passing a plain bool keeps this lib
      macro-agnostic.

    @param breadth_state
      The same tape [macro_trend] describes, at {!Weinstein_types.breadth_state}
      resolution — the caller's [Macro.result.breadth_state]. Read {b only} as
      the extra [Deteriorating] conjunct of {!longs_admitted_by_breadth}, i.e.
      only when [config.deteriorating_blocks_longs] is [true]; the three-state
      gate always reads [macro_trend] itself, so the two arguments need not
      agree and a refinement of a [Bullish] tape can never tighten the
      three-state answer. Defaults to
      [Weinstein_types.breadth_state_of_market_trend macro_trend], which never
      yields [Deteriorating] — so an absent argument is bit-identical to the
      three-state gate no matter how the flag is set.

    @param index_stage
      The {b primary index}'s own stage classification — the caller's
      [Macro.result.index_stage.stage]. Read {b only} by
      {!longs_admitted_by_index_stage}, i.e. only when
      [config.index_stage_veto_blocks_longs] is [true], in which case a
      [Weinstein_types.Stage4 _] index blocks every long candidate whatever
      [macro_trend] says. Omitted (the default) it is [None], which always
      admits — so an absent argument is bit-identical to the pre-veto cascade no
      matter how the flag is set. The short side never reads it.

    @param on_candidates
      Issue #2490 gap G2. Called once, before evaluation, with the candidate
      list as it stands {b after} the held / cooldown / membership filters — the
      cascade's actual input, which is otherwise private to this function.
      Paired with {!long_outcomes} / {!short_outcomes} it yields the named
      per-phase trace the count-only {!cascade_diagnostics} cannot give.

    Absent (the default) it is a provable no-op: no shape change, no allocation,
    no behaviour change. It is a callback rather than a {!result} field
    precisely so the default path does not pay for a trace nobody asked for.

    @param membership_at
      Optional point-in-time universe-membership predicate. When supplied, the
      cascade rejects any symbol for which [membership_at ticker as_of] returns
      [false] before stage classification, sector resolution, or scoring runs.
      The intent is to model "this symbol was not in the eligible universe on
      [as_of]" — e.g. a delisted symbol whose bars are stale, a stock added to
      the index after [as_of], or any other source of survivorship-bias drift in
      the loaded universe.

    Default behaviour ([None]): every symbol is treated as a member — bit-equal
    to the pre-PI-filter cascade. The default preserves every existing baseline
    so wiring this gate at a single call site is a no-op until the caller opts
    in.

    Authority: [dev/notes/historical-universe-membership-2026-04-30.md] §P5 —
    "screener point-in-time filter";
    [dev/notes/historical-universe-status-2026-05-13.md] §1 phase 3 action item
    #2.
    @param as_of Cascade evaluation date.
    @param last_stop_out_dates
      Per-symbol last stop-out date. Each entry [(ticker, date)] excludes
      [ticker] from the cascade if
      [(as_of - date) < config.cascade_post_stop_cooldown_weeks * 7] days. When
      [config.cascade_post_stop_cooldown_weeks = 0] the gate is a no-op, so this
      function equals {!screen} on the same inputs, apart from the PI filter and
      the order of score ties: a [Seeded] draw here uses [as_of], while
      {!screen} has no date to give it.

    Authority: weinstein-book-reference.md §Buy-Side Rules — a stopped-out trade
    signals the breakout was false; book does not prescribe a specific cooldown
    so it is configurable.

    Pure function. *)
