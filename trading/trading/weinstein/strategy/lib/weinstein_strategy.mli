(** Weinstein stage-analysis strategy.

    Implements Stan Weinstein's Stage 2 entry / Stage 3-4 exit methodology as a
    [STRATEGY] module that the existing simulator can run.

    {1 Cadence}

    This strategy runs on daily cadence. Pair it with
    [Simulator.create_deps ~strategy_cadence:Daily].

    Stop adjustments happen every day — trailing stops follow the MA, which
    moves daily. Macro analysis and screening for new entries happen only on
    Fridays (weekly review), detected from the date of the index bar.

    {1 State}

    The STRATEGY interface is stateless (positions are passed in every call).
    Weinstein-specific state (stop states, prior stage classifications, last
    macro result) lives in a closure created by [make]. In simulation the state
    evolves across daily calls. In live mode it should be saved/loaded via
    [Weinstein_trading_state].

    {1 on_market_close behaviour}

    On each daily call the strategy: 1. Updates trailing stops for all held
    positions; emits [UpdateRiskParams] for adjusted stops, [TriggerExit] for
    stops hit. 2. On Fridays only: runs macro analysis using the index bars
    provided via [get_price]; runs stock screener over all symbols; emits
    [CreateEntering] for top-ranked buy candidates that pass portfolio-risk
    limits (no new entries if macro is Bearish). *)

open Core

(** {1 Sub-modules} *)

module Weinstein_strategy_state = Weinstein_strategy_state
(** Per-run mutable state record with sexp capture / restore (#3477); the
    argument of {!make_with_state}. *)

module Ad_bars = Ad_bars
(** NYSE advance/decline breadth data loader. See {!Ad_bars}. *)

module Ad_series_cache = Ad_series_cache
(** Precomputed cumulative-A-D + momentum series for the per-tick macro path.
    See {!Ad_series_cache}. *)

module Breadth_bars = Breadth_bars
(** Daily universe-breadth loader (percent-above-MA, new 52-week highs/lows).
    See {!Breadth_bars}. *)

module Breadth_series_cache = Breadth_series_cache
(** Point-in-time index over the daily breadth series, read by the per-tick
    macro path. See {!Breadth_series_cache}. *)

module Bar_reader = Bar_reader
(** Panel-backed bar source. See {!Bar_reader}. *)

module Spy_only_weinstein_strategy = Spy_only_weinstein_strategy
(** Single-instrument long/flat Weinstein stage-timing reference strategy. See
    {!Spy_only_weinstein_strategy}. *)

module Sector_rotation_weinstein_strategy = Sector_rotation_weinstein_strategy
(** Multi-symbol long/flat Weinstein stage-timing reference strategy that holds
    the top-[k] strongest Stage-2 sector ETFs by RS vs SPY. See
    {!Sector_rotation_weinstein_strategy}. *)

module Breaker_spy_strategy = Breaker_spy_strategy
(** Long-only, default-in-market SPY floor sleeve that defers sell/re-buy to the
    pure {!Index_circuit_breaker} state machine (P1b floor-quality program). See
    {!Breaker_spy_strategy}. *)

module Stops_runner = Stops_runner
(** Trailing-stop state machine loop over held positions. See {!Stops_runner}.
*)

module Stops_split_runner = Stops_split_runner
(** Per-tick split-event detector and stop-state rescaler. Invoked at the top of
    [on_market_close] (before {!Stops_runner.update}) so absolute stop prices
    stay in lockstep with the broker-side share-count rescale on a
    corporate-action split. See {!Stops_split_runner}. *)

module Stops_dividend_runner = Stops_dividend_runner
(** Per-tick ex-dividend reduction of held longs' stop levels (#3174), run right
    after {!Stops_split_runner}. See {!Stops_dividend_runner}. *)

module Stop_ma_basis = Stop_ma_basis
(** Adjusted-to-raw MA basis restatement for the stop machine and the Stage-3
    margin gate (issue #2982). See {!Stop_ma_basis}. *)

module Stop_ma_stage = Stop_ma_stage
(** Stage classification + the MA the trailing stop reads (optionally a shorter
    [trailing_stop_ma_period] MA, issue #3038). See {!Stop_ma_stage}. *)

module Force_liquidation_runner = Force_liquidation_runner
(** Force-liquidation policy runner. Invoked at the bottom of [on_market_close]
    after {!Stops_runner.update} — defense in depth beyond stops. Closes G4 from
    [dev/notes/short-side-gaps-2026-04-29.md]. See {!Force_liquidation_runner}.
*)

module Stage3_force_exit_runner = Stage3_force_exit_runner
(** Stage-3 force-exit runner — capital recycling on the long side (issue #872).
    Invoked AFTER {!Stops_runner.update} and BEFORE
    {!Force_liquidation_runner.update} on Friday ticks when
    [config.enable_stage3_force_exit = true]. See {!Stage3_force_exit_runner}.
*)

module Stage3_force_exit = Stage3_force_exit
(** Pure Stage-3 force-exit detector (issue #872). Re-exposed from
    [analysis/weinstein/stage3_force_exit] so callers building a
    {!Weinstein_strategy.config} can reference {!Stage3_force_exit.config} and
    {!Stage3_force_exit.default_config} without a separate library import. *)

module Late_stage2_stop_runner = Late_stage2_stop_runner
(** Late-Stage-2 trailing-stop tightening runner (P1 stage-accuracy dial).
    Invoked on Friday ticks when
    [config.enable_late_stage2_stop_tighten = true]: raises the trailing stop of
    every held [Stage2 { late = true }] long. Emits [UpdateRiskParams] adjust
    transitions (never exits). Default-off preserves all baselines. See
    {!Late_stage2_stop_runner}. *)

module Macro_bearish_trim_runner = Macro_bearish_trim_runner
(** Macro-bearish held-exposure trim runner (default-off). Invoked AFTER the
    special-exit passes on Friday ticks when
    [config.enable_macro_bearish_exposure_trim = true] AND the macro trend is
    Bearish: caps held long exposure at
    [config.macro_bearish_max_long_exposure_pct] of portfolio value, trimming
    the excess weakest-RS-first. Default-off preserves all baselines. See
    {!Macro_bearish_trim_runner}. *)

module Laggard_rotation_runner = Laggard_rotation_runner
(** Laggard-rotation runner — capital recycling on the long side (issue #887).
    Invoked AFTER {!Stops_runner.update}, {!Force_liquidation_runner.update} and
    {!Stage3_force_exit_runner.update} on Friday ticks when
    [config.enable_laggard_rotation = true]. See {!Laggard_rotation_runner}. *)

module Laggard_rotation = Laggard_rotation
(** Pure laggard-rotation detector (issue #887). Re-exposed from
    [analysis/weinstein/laggard_rotation] so callers building a
    {!Weinstein_strategy.config} can reference {!Laggard_rotation.config} and
    {!Laggard_rotation.default_config} without a separate library import. *)

module Special_exits = Special_exits
(** Post-stops special-exit channels (force-liquidation, Stage-3 force-exit,
    laggard-rotation, liquidity-degradation). Re-exposed so tests can drive the
    full {!Special_exits.run} pipeline directly. See {!Special_exits}. *)

module Liquidity_config = Liquidity_config
(** Liquidity-realism overlay config ({!Liquidity_config.t}). Re-exposed so
    callers building a {!Weinstein_strategy.config} can reference
    {!Liquidity_config.default_config} without a separate library import. *)

module Liquidity_metric = Liquidity_metric
(** Pure trailing dollar-ADV metric. See {!Liquidity_metric}. *)

module Entry_liquidity_gate = Entry_liquidity_gate
(** Strategy-side adapter for the entry arm of the liquidity-realism overlay:
    builds the dollar-ADV lookup from a {!Bar_reader} on the basis carried by
    {!Liquidity_config}, then delegates to [Liquidity_gate.filter]. Exposed so
    tests can pin the adapter's measurement basis end-to-end. See
    {!Entry_liquidity_gate}. *)

module Entry_recency_gate = Entry_recency_gate
(** The [entry_max_bar_age_days] entry-recency gate (issue #2672, guard 1 of 3):
    drops entry candidates whose most recent daily bar is older than the
    configured allowance, so the strategy never opens a position on a stale
    ghost price. Default-off. Exposed so tests can pin both the pure filter and
    the {!Bar_reader}-backed adapter. See {!Entry_recency_gate}. *)

module Delisted_entry_gate = Delisted_entry_gate
(** Unconditional post-[active_through] entry exclusion (issue #2693): drops
    entry candidates whose warehouse delisting marker has already passed, so the
    strategy never opens a position in a security that no longer exists.
    Data-driven, so there is no config flag — a no-op on any warehouse that
    carries no marker. Exposed so tests can pin both the pure filter and the
    {!Bar_reader}-backed adapter. See {!Delisted_entry_gate}. *)

module Entry_assembly = Entry_assembly
(** The entry-candidate assembly seam: where the per-candidate entry gates
    compose before the entry walk. Exposed so tests can pin the composed
    pipeline end-to-end (which gate order actually ships), not just each gate in
    isolation. See {!Entry_assembly}. *)

module Liquidity_exit_runner = Liquidity_exit_runner
(** Held-position liquidity-degradation exit runner. Invoked among the special
    exits (alongside {!Stage3_force_exit_runner} / {!Laggard_rotation_runner})
    on Friday ticks when [config.liquidity_config.min_hold_dollar_adv > 0.0].
    See {!Liquidity_exit_runner}. *)

module Extension_stop_runner = Extension_stop_runner
(** Extension-stop exit runner — the strategy-side arm of the extension
    tail-insurance stop. Invoked among the special exits on Friday ticks when
    [config.extension_stop_config] is enabled; LONG-only, weekly-close,
    tighten-only. See {!Extension_stop_runner}. *)

module Volume_eject_runner = Volume_eject_runner
(** F5 at-fill volume-confirmation eject runner. Invoked among the special exits
    on Friday ticks when
    [Weinstein_strategy_config.volume_confirm_at_fill_armed config] holds; emits
    a [volume_eject] [TriggerExit] for any freshly-filled long whose fill-week
    volume fails both §4.2 branches. Returns [[]] at the default config. See
    {!Volume_eject_runner}. *)

module Macro_inputs = Macro_inputs
(** Sector map + global index assembly from accumulated bar history. Exposes the
    canonical {!Macro_inputs.spdr_sector_etfs} and
    {!Macro_inputs.default_global_indices} constants for use in {!config}. *)

module Panel_callbacks = Panel_callbacks
(** Panel-shaped callback bundle constructors for the strategy's callees. See
    {!Panel_callbacks}. *)

module Resistance_sketch_reader = Resistance_sketch_reader
(** Reads a resistance-v2 {!Resistance_supply.sketch} out of the warehouse
    snapshot columns for the overhead-supply score. See
    {!Resistance_sketch_reader}. *)

module Weekly_sidetable_reader = Weekly_sidetable_reader
(** Sketch-v5 read path: derive the resistance sketch from the per-symbol weekly
    side-table by score-time bucketing (+ the manifest-gated loader). See
    {!Weekly_sidetable_reader}. *)

module Weekly_ma_cache = Weekly_ma_cache
(** Per-symbol weekly MA cache (Stage 4 PR-D). Memoises Stage / Macro / Sector /
    Stops MA reads keyed by [(symbol, ma_type, period)]. *)

module Audit_recorder = Audit_recorder
(** Decision-trail recorder bundle invoked at entry / exit decision sites. The
    strategy emits raw events; backtest layers wrap a {!Backtest.Trade_audit.t}
    collector. See {!Audit_recorder}. *)

module Stop_move_capture = Stop_move_capture
(** Reports stop moves the stops pass makes without a transition (the
    [Entered_tightening] install) to {!Audit_recorder.t.record_stop_move}.
    Observability only (issue #2974). *)

module Cascade_trace = Cascade_trace
(** Per-Friday candidate-capture handle for the [candidates.sexp] artefact
    (#2490). Re-exposed alongside {!Audit_recorder} so tests can drive the
    handle directly and pin both arms — the inert default and the capturing one
    — without running a whole backtest. See {!Cascade_trace}. *)

module Stop_width_mode = Stop_width_mode
(** F3 wide-stop admission policy ([Drop_over_max] vs [Size_down]). Re-exposed
    so callers driving {!Entry_audit_capture.make_entry_transition} out-of-band
    (and tests pinning the config-gated behaviour) can build the policy. See
    {!Stop_width_mode} for the honest-citation framing. *)

module Stop_buffer_by_state = Stop_buffer_by_state
(** Per-macro-state fallback initial-stop width, the type behind
    {!config.initial_stop_buffer_by_macro_state}. Re-exposed so specs, sweeps
    and tests can build a map without reaching into the private module. See
    {!Stop_buffer_by_state}. *)

module Entry_audit_capture = Entry_audit_capture
(** Per-candidate entry construction + the entry gate chain. Factored out of the
    main strategy file to keep it under the file-length cap. See
    {!Entry_audit_capture}. *)

module Entry_stop_check = Entry_stop_check
(** The pure initial-stop half of the entry decision, shared by the entry walk
    and the [candidates.sexp] top-N shadow. See {!Entry_stop_check}. *)

module Entry_audit_emit = Entry_audit_emit
(** Projection of the entry walk's decisions into audit rows (alternatives,
    entry events). See {!Entry_audit_emit}. *)

module Entry_ticket_tags = Entry_ticket_tags
(** Placement-time ticket audit tags — the F1 freshness basis and the F6 book
    §4.5 triple-confirmation measurements, projected off the candidate's
    analysis. Capture only; nothing gates on them. Re-exposed so the backtest
    recorder and tests can read the same projections the capture site uses. See
    {!Entry_ticket_tags}. *)

module Entry_freshness = Entry_freshness
(** F1 admission-clock basis ([Ma_cross] vs [Range_top_breakout]). Re-exposed
    alongside {!Entry_ticket_tags} so downstream consumers of the audit surface
    (the backtest recorder, tests) can name the basis without depending on
    [weinstein.stock_analysis] directly. See {!Entry_freshness}. *)

module Entry_walk = Entry_walk
(** The screener-candidate → [CreateEntering] entry walk. Re-exposed so callers
    running custom screening out-of-band (and tests pinning the config-gated
    entry-trigger behaviour) can drive the same pipeline. See
    {!Entry_walk.entries_from_candidates}. *)

module Entry_freeze = Entry_freeze
(** Fix #2 no-chase entry-[E] freeze (default-off, gated by
    [config.freeze_entry_at_first_breakout]). Re-exposed so the entry walk and
    tests can construct / drive the per-run pin table. See {!Entry_freeze}. *)

module Entry_stop_width_order = Entry_stop_width_order
(** Defect B: the {!Stop_width_mode.Demote_over_max} ordering pass, which puts
    narrow-stop candidates ahead of wide-stop ones so §5.1's "prefer other
    candidates" costs priority rather than existence. Identity under the other
    two modes. Re-exposed so tests can pin the ordering independently of a full
    entry walk. See {!Entry_stop_width_order}. *)

module Entry_long_cap = Entry_long_cap
(** The long top-N cap after the walk's stop gate
    ([config.cap_longs_after_stop_gate], default-off). *)

module Entry_cap_stop_gate = Entry_cap_stop_gate
(** The stop gate on the uncapped trigger
    ([config.entry_cap_stop_gate_on_uncapped], default-off): an attribution
    control for the stale-entry cap. Re-exposed so tests can pin the gate entry
    and the config validation. See {!Entry_cap_stop_gate}. *)

module Entry_ticket_ttl = Entry_ticket_ttl
(** F2 resting-entry-ticket lifecycle: re-screen cancel (primary) + clock TTL
    (backstop), armed independently by [config.enable_entry_ticket_rescreen] and
    [config.entry_order_max_rest_weeks] (defaults [false] / [52] — the clock
    half is default-on since the 2026-08-27 promotion). Re-exposed so tests can
    pin the cancel decision independently of a full screening tick. See
    {!Entry_ticket_ttl}. *)

module Entry_ticket_requalify = Entry_ticket_requalify
(** The F2 re-screen predicate as one exported question (#3825), shared by the
    strategy and the weekly picks generator. See {!Entry_ticket_requalify}. *)

module Short_ticket_policy = Short_ticket_policy
(** #3218: short-only resting-ticket policy. See {!Short_ticket_policy}. *)

module Split_ticket_cancel = Split_ticket_cancel
(** #3075: cancel a resting entry ticket whose symbol splits while it rests,
    armed by the default-off [config.cancel_resting_entry_on_split]. Re-exposed
    so tests can pin the cancel decision directly. See {!Split_ticket_cancel}.
*)

module Exchange_calendar = Exchange_calendar
(** #3139: exchange full-day closure calendar behind the default-off
    [config.screen_holiday_friday_weeks]. Re-exposed so tests can pin it. See
    {!Exchange_calendar}. *)

module Entry_ticket_suspend_mode = Entry_ticket_suspend_mode
(** The [config.entry_ticket_macro_suspend] variant (#2976). Re-exposed so
    specs, overlays and tests can name its constructors. *)

module Entry_ticket_suspend = Entry_ticket_suspend
(** #2976 resting-ticket macro suspension (default [Off]): withdraw resting long
    tickets while the macro gate rejects new longs, re-issue them unchanged when
    it admits. Re-exposed so tests can drive a store directly. See
    {!Entry_ticket_suspend}. *)

module Screening_notional = Screening_notional
(** Per-Friday entry-walk notional / sector-exposure accumulator seeds. Exposed
    so tests can pin the accumulator-seeding primitives
    ([initial_short_notional] / [initial_long_notional]) directly. See
    {!Screening_notional}. *)

module Long_buying_power = Long_buying_power
(** Long-side buying-power model (M1a): the buying-power ceiling that
    generalizes [max_long_exposure_pct_entry] and the priced margin-interest
    primitives. Exposed so tests can pin the pure ceiling / interest math
    directly. See {!Long_buying_power}. *)

module Leverage_dawn = Leverage_dawn
(** Regime-conditional long-leverage "dawn" signal (P1b, default-off): lowers
    the effective long-side initial-margin requirement in young post-bear
    uptrends (weekly-MA-flip-age label). Exposed so tests can pin the pure
    flip-age / dawn logic. See {!Leverage_dawn}. *)

module Short_borrow_gate = Short_borrow_gate
(** Short-side borrow-availability entry gate (margin M3a): drops short
    candidates whose trailing dollar-ADV is below the borrow-supply floor.
    Exposed so tests can pin the pure {!Short_borrow_gate.filter} directly. *)

module Share_class_map = Share_class_map
(** #3015 ticker → issuer-group lookup (GOOG / GOOGL, ...) loaded from the
    committed [share_classes.sexp]. See {!Share_class_map}. *)

module Share_class_gate = Share_class_gate
(** #3015 one-share-class-per-issuer long entry rule (default off). Exposed so
    tests can pin the rule (the runner resolves the map via
    {!resolve_share_class_map}). See {!Share_class_gate}. *)

module Exit_audit_capture = Exit_audit_capture
(** Exit-side trade-audit capture. Bridges [TriggerExit] transitions to
    {!Audit_recorder.exit_event}. See {!Exit_audit_capture}. *)

module Weinstein_strategy_macro = Weinstein_strategy_macro
(** Macro computation and screen-dispatch helpers. Re-exposed for tests that
    drive {!Weinstein_strategy_macro.Internal_for_test} (the PI membership
    predicate and the flag-driven callback factory consumed by
    {!Screener.screen_with_cooldown}'s [?membership_at] argument). *)

module Weinstein_strategy_config = Weinstein_strategy_config
(** Strategy configuration record + {!Weinstein_strategy_config.default_config}
    factory. Re-exposed so tests can construct configs without depending on the
    included-into-this-module re-export below (which is read-only at the type
    level). *)

(** {1 Configuration} *)

type index_config = {
  primary : string;
      (** The US benchmark symbol (e.g. ["GSPCX"]). Dual-use: passed to
          {!Macro.analyze} as [~index_bars], and used by
          {!Stock_analysis.analyze} as [~benchmark_bars] when computing relative
          strength. *)
  global : (string * string) list;
      (** [(symbol, label)] pairs for non-US indices used by the macro
          global-consensus indicator. Default: empty. Use
          {!Macro_inputs.default_global_indices} for the canonical (GDAXI, N225,
          ISF.LSE) triple. [primary] is intentionally excluded from this list —
          it is already passed via [~index_bars]. *)
}
[@@deriving sexp]
(** Indices consumed by the macro analyser. The primary index is the US
    benchmark; globals are additional markets used only for the global consensus
    indicator. *)

type config = {
  universe : string list;  (** All ticker symbols to consider for screening. *)
  indices : index_config;
      (** Market indices consumed by the macro analyser. See {!index_config}. *)
  sector_etfs : (string * string) list;
      (** [(etf_symbol, sector_name)] pairs — one per sector tracked by the
          screener. When non-empty, the strategy accumulates bars for each ETF
          via [get_price] and builds a sector context map on screening days.
          Default: empty (sector gate degrades to Neutral). Use
          {!Macro_inputs.spdr_sector_etfs} for the canonical 11-sector list. *)
  stage_config : Stage.config;  (** Stage classifier parameters. *)
  macro_config : Macro.config;  (** Macro analyser parameters. *)
  screening_config : Screener.config;  (** Screener cascade parameters. *)
  portfolio_config : Portfolio_risk.config;
      (** Position sizing and risk limits. *)
  stops_config : Weinstein_stops.config;
      (** Trailing stop state machine parameters. *)
  initial_stop_buffer : float;
      (** Multiplier applied to [suggested_stop] when computing the initial stop
          level for a new entry. Default: 1.02 (2% buffer above the screener
          stop). *)
  initial_stop_buffer_by_macro_state : Stop_buffer_by_state.t;
      [@sexp.default Stop_buffer_by_state.default]
      (** Per-macro-state override of {!config.initial_stop_buffer} for the
          {b entry} fallback stop. Default [Stop_buffer_by_state.default] —
          every slot unset, so the resolved buffer is [initial_stop_buffer] for
          every state (R1). See {!Stop_buffer_by_state} and
          {!Weinstein_strategy_config.config.initial_stop_buffer_by_macro_state}.
      *)
  lookback_bars : int;
      (** Number of weekly bars to pass to stage / RS / volume / breakout
          analysers (default: [56] since issue #2380 — was [52], which left
          {!Rs} with a 1-entry history and pinned every trend to
          [Positive_flat]). Must be >= 30 (one MA period) for the stage
          classifier and >= 56 for a live RS trend. Full derivation:
          {!Weinstein_strategy_config.config.lookback_bars}. *)
  bar_history_max_lookback_days : int option;
      (** Hypothesis-testing field (perf workstream C1). Vestigial after the
          Stage 3 PR 3.2 deletion of [Bar_history] — the parallel cache no
          longer exists, so trimming has no behavioural effect. The field is
          kept on [config] so existing override sexps and CLI flags continue to
          parse; setting it is a no-op. Will be removed once backtest_runner CLI
          surface drops the corresponding flag. *)
  skip_ad_breadth : bool;
      (** Hypothesis-testing field (perf workstream C1). When [true], the runner
          does NOT call [Weinstein_strategy.Ad_bars.load]; macro indicators that
          depend on AD-breadth fall through to a degraded mode (treat AD-breadth
          as constant). Default [false] — current behaviour. Used for hypothesis
          tests like H3 (does AD-breadth load dominate RSS at 10K-symbol
          scale?). NOT safe to flip on in production. *)
  skip_sector_etf_load : bool;
      (** Hypothesis-testing field (perf workstream C1). When [true], the runner
          clears [sector_etfs] before strategy construction so sector-ETF bars
          are not loaded. Sector classification falls back to whatever
          [Sector_map] alone provides. Default [false] — current behaviour. Used
          for hypothesis tests like H4 (are sector ETF + index loads bounded?).
          NOT safe to flip on in production. *)
  universe_cap : int option;
      (** Hypothesis-testing field (perf workstream C1). When [Some n], the
          runner truncates the loaded universe to the first [n] symbols (after
          the existing [String.compare] sort) before strategy construction.
          [None] (default) uses the full universe. Used for hypothesis tests
          like H5 (how does RSS scale with universe size?). NOT safe to flip on
          in production. *)
  full_compute_tail_days : int option;
      (** Hypothesis-testing field (perf workstream H2). Vestigial after Stage 3
          PR 3.3 deleted the Tiered runner + [Bar_loader] subsystem; the
          original target ([Bar_loader.Full_compute.tail_days]) no longer
          exists, so setting this is a no-op. The field is kept on [config] so
          existing override sexps and CLI flags continue to parse. Will be
          removed in a follow-up cleanup. *)
  enable_short_side : bool; [@sexp.default true]
      (** When [false], the strategy drops [Screener.short_candidates] before
          generating entry transitions — only long-side breakouts are
          considered. Default [true] (preserves prior behaviour). Turning this
          off is a temporary mitigation while the short-side gaps documented in
          [dev/notes/short-side-gaps-2026-04-29.md] are open: stops on shorts do
          not fire correctly, [Metrics.extract_round_trips] does not pair
          Sell→Buy round-trips so shorts are invisible in [trades.csv], and the
          cash floor only triggers on Buy so unbounded short losses cannot
          force-liquidate. *)
  short_min_price : float; [@sexp.default 0.0]
      (** Minimum entry price for short candidates. Short candidates whose
          {!Screener.scored_candidate.suggested_entry} is strictly below this
          value are dropped before they join the entry candidate list. Default
          [0.0] = no gating (no-op, preserves prior behaviour). Encodes the
          researched sub-$17 economic-margin floor on shorts
          ([dev/notes/long-short-margin-mechanics-2026-06-12.md]) as a
          default-off, searchable {!Walk_forward.Variant_matrix} axis. Not wired
          into any default config or preset. *)
  short_min_price_on_order_price : bool; [@sexp.default false]
      (** #3131: gate {!short_min_price} on the short ticket's order price (the
          decision close, or [suggested_entry] when the E-anchored ticket is
          armed) instead of [suggested_entry]. Default [false] = bit-identical
          (R1). See [Weinstein_strategy_config.short_min_price_on_order_price].
      *)
  short_borrow_min_dollar_adv : float; [@sexp.default 0.0]
      (** Borrow-availability floor for short candidates (margin M3a): shorts
          whose trailing dollar-ADV (no-lookahead, over {!liquidity_config}'s
          lookback) is below this value are dropped as "no borrow available"
          before the entry walk; longs are never affected. Default [0.0] = no-op
          (bit-identical). A default-off, searchable
          {!Walk_forward.Variant_matrix} axis; see
          {!Weinstein_strategy_config.short_borrow_min_dollar_adv} and
          {!Short_borrow_gate}. *)
  suppress_warmup_trading : bool; [@sexp.default true]
      (** When [true] (the default), the backtest runner suppresses all new
          position entries (long and short) before the measurement [start_date],
          so the warmup window builds indicators/data only and the measurement
          window opens with an all-cash portfolio. Default [true] =
          measurement-correctness invariant (user directive 2026-06-13:
          "measured window = window only"); warmup forms indicators only.
          [false] = legacy "running start" (the strategy trades during warmup),
          kept as an escape hatch / searchable axis. No-op in live/forward mode.
          Motivated by PR #1549's A2 warmup-leak root cause; implemented
          runner-side by {!Backtest.Warmup_trade_gate}. Remains a searchable
          {!Walk_forward.Variant_matrix} axis. *)
  stop_update_cadence : Stops_runner.stop_update_cadence;
      [@sexp.default Stops_runner.Daily]
      (** Cadence at which the trailing-stop state machine advances (G11).

          - [Daily] (default) — preserves all existing baselines: the trail can
            tighten on every daily bar.
          - [Weekly] — only advances the state machine on Friday ticks. Mirrors
            Weinstein Ch. 6 §Stop-Loss Rules: "the trail moves only when a
            weekly bar confirms a new pivot above the prior pivot." Trigger
            logic stays continuous — a stop can still fire on any daily bar.

          Lever introduced to test whether the daily-cadence default explains
          the very-short-hold cluster observed in
          [dev/notes/sp500-trade-quality-findings-2026-04-30.md] §G11. The
          comparison run is a follow-up; this field exists so the experiment
          becomes a config flip rather than a code change. *)
  stage3_force_exit_config : Stage3_force_exit.config;
      [@sexp.default Stage3_force_exit.default_config]
      (** Stage-3 force-exit detector parameters (issue #872). Default
          [{ hysteresis_weeks = 2 }] — fires on the second consecutive Friday
          Stage-3 classification of a held long position. *)
  enable_stage3_force_exit : bool; [@sexp.default false]
      (** Master switch for the Stage-3 force-exit runner (issue #872). Default
          [false] preserves all existing baselines: the runner is a no-op and
          the strategy emits no [StrategySignal "stage3_force_exit"]
          transitions. Flipping to [true] activates
          {!Stage3_force_exit_runner.update} on every Friday tick.

          The opt-in default is intentional: enabling the mechanism produces new
          exits and shifts every existing fixture's pinned numbers (trade count,
          return, MaxDD). Re-pinning every goldens-sp500-historical scenario is
          a separate post-merge step per the framing note's "Recommended
          sequencing" (§3) in
          [dev/notes/capital-recycling-framing-2026-05-06.md]. *)
  stage3_reentry_cooldown_weeks : int; [@sexp.default 0]
      (** Suppresses cascade re-admission of a symbol force-exited under Stage 3
          for [N] weeks beyond the existing stop-out cooldown surface (#718).
          Default [0] = no cooldown applied (preserves baselines). The strategy
          records Stage-3 force-exit events into [last_stop_out_dates] when this
          knob is [> 0], so the existing cascade gate applies regardless of
          which exit path fired. *)
  stage3_exit_margin_pct : float; [@sexp.default 0.0]
      (** Minimum margin (fraction) by which the current bar's close must sit
          below the 30-week MA before {!Stage3_force_exit_runner.update} emits a
          force-exit transition. Layered on top of
          {!Stage3_force_exit.config.hysteresis_weeks}: both conditions must be
          satisfied for an exit to fire.

          Default [0.0] preserves prior behaviour. Recommended panel values per
          [dev/notes/next-session-priorities-2026-05-29-PM.md] §P0:
          [stage3_exit_margin_pct] in [0.02..0.05] paired with
          [stage3_force_exit_config.hysteresis_weeks >= 2]. See
          {!Weinstein_strategy_config} for full semantics. *)
  laggard_rotation_config : Laggard_rotation.config;
      [@sexp.default Laggard_rotation.default_config]
      (** Laggard-rotation detector parameters (issue #887). Default
          [{ hysteresis_weeks = 4; rs_window_weeks = 13 }] — fires on the fourth
          consecutive Friday observation of negative
          relative-strength-vs-benchmark over a rolling 13-week window. *)
  enable_laggard_rotation : bool; [@sexp.default false]
      (** Master switch for the laggard-rotation runner (issue #887). Default
          [false] preserves all existing baselines: the runner is a no-op and
          the strategy emits no [StrategySignal "laggard_rotation"] transitions.
          Flipping to [true] activates {!Laggard_rotation_runner.update} on
          every Friday tick.

          The opt-in default is intentional: enabling the mechanism produces new
          exits and shifts every existing fixture's pinned numbers (trade count,
          return, MaxDD). Re-pinning every goldens-sp500-historical scenario is
          a separate post-merge step per the framing note's "Recommended
          sequencing" in [dev/notes/capital-recycling-framing-2026-05-06.md]. *)
  laggard_reentry_cooldown_weeks : int; [@sexp.default 0]
      (** Suppresses cascade re-admission of a symbol exited by the laggard-
          rotation runner for [N] weeks beyond the existing stop-out cooldown
          surface (#718). Default [0] = no cooldown applied (preserves
          baselines). The strategy records laggard-rotation exits into
          [last_stop_out_dates] when this knob is [> 0], so the existing cascade
          gate applies regardless of which exit path fired. *)
  enable_continuation_buys : bool; [@sexp.default false]
      (** Master switch for Weinstein Ch. 3 continuation-buy detection
          (Interpretation B of issue #889). Default [false] preserves all
          existing baselines: the {!Continuation} detector does not run and
          {!Stock_analysis.is_breakout_candidate} retains its
          initial-breakout-only behaviour. Flipping to [true] populates
          [Stock_analysis.continuation] via the detector and admits continuation
          candidates through the OR-arm of the cascade.

          Interpretation A (pyramid adds to existing holdings) is deferred
          behind a core-module decision and is NOT enabled by this flag. *)
  continuation_config : Continuation.config;
      [@sexp.default Continuation.default_config]
      (** Detector parameters for continuation-buy detection. Only consulted
          when [enable_continuation_buys = true]. Defaults to
          [Continuation.default_config], preserving bit-equality with prior
          behaviour when omitted from a scenario sexp. Exposed so parameter
          sweeps can tune [ma_slope_min], [pullback_band],
          [consolidation_weeks], and [consolidation_range_pct] via the standard
          config-override mechanism (issue #889 follow-up). *)
  enable_pi_filter : bool; [@sexp.default false]
      (** Master switch for the screener point-in-time (PI) universe-membership
          filter. Default [false] preserves all existing baselines: the
          [Screener.screen_with_cooldown] [?membership_at] callback is left
          unsupplied and every loaded symbol participates in the cascade.

          When [true], the strategy builds a callback from per-symbol bar reads
          — a symbol is treated as a member on [as_of] iff its most recent
          observed bar's [Daily_price.active_through] is either [None] (still
          trading / unknown delisting status) or [Some d] with [as_of <= d].
          Symbols delisted before [as_of] are excluded from stage
          classification, sector resolution, and scoring before the cascade's
          downstream phases run.

          Authority: [dev/notes/historical-universe-membership-2026-04-30.md]
          §P5; [dev/notes/historical-universe-status-2026-05-13.md] §1 phase 3
          action item #2.

          The opt-in default is intentional: enabling the filter changes which
          symbols the cascade considers and shifts every existing fixture's
          pinned numbers as the underlying [active_through] column propagates
          through the snapshot pipeline. Re-pinning goldens is a separate
          post-merge step. *)
  margin_config : Trading_portfolio.Margin_config.t;
      [@sexp.default Trading_portfolio.Margin_config.default_config]
      (** Phase-2 margin-accounting parameters (issue #859 / Phase 2). When
          [enabled = true], the runner threads the value into the simulator's
          per-tick margin mechanics. Default
          {!Trading_portfolio.Margin_config.default_config} (disabled) preserves
          bit-equality with prior baselines. See [Weinstein_strategy_config] for
          full semantics. *)
  neutral_blocks_longs : bool; [@sexp.default false]
      (** Entry-gate axis (default-off): when [true], a macro-[Neutral] tape
          blocks new long entries (only [Bullish] admits longs). Default [false]
          preserves the historical macro gate where both [Bullish] and [Neutral]
          admit longs. Tightens the macro gate only; the Stage-2-only entry,
          stops, and short-side gate are unaffected. Threaded into
          [screening_config.neutral_blocks_longs] at screen time so it is a
          [Variant_matrix] flag axis. See [Weinstein_strategy_config] for full
          semantics. *)
  deteriorating_blocks_longs : bool; [@sexp.default false]
      (** Entry-gate axis (default-off, issue #2755): when [true], a
          [Weinstein_types.Deteriorating] breadth state blocks new long entries
          — the narrow instrument {!neutral_blocks_longs} is not, since that one
          also blocks [Recovering]. A pure extra conjunct on the existing macro
          gate, so the default [false] leaves that gate bit-identical
          unconditionally. Inert unless
          [macro_config.breadth_direction.enabled], because without the
          breadth-direction read the state is only ever the three-state
          projection. Threaded into
          [screening_config.deteriorating_blocks_longs] at screen time and into
          the F2 resting-ticket re-screen, so it is a [Variant_matrix] flag
          axis. Tightens the macro gate only; Stage-2 entry, stops, and the
          short-side gate are unaffected. See [Weinstein_strategy_config] for
          full semantics. *)
  index_stage_veto_blocks_longs : bool; [@sexp.default false]
      (** Entry-gate axis (default-off): when [true], a primary index classified
          [Weinstein_types.Stage4 _] blocks new long entries outright, whatever
          the macro composite's [trend] says. A pure extra conjunct on the
          existing macro gate, so the default [false] leaves that gate
          bit-identical unconditionally. Faithful to Ch. 8's unconditional
          "suspend buying" on the index's Stage-4 breakdown
          ([docs/design/weinstein-book-reference.md] §2.1, "Resolved
          2026-09-16"); a Stage-3 index top is caution only and is not vetoed.
          Threaded into [screening_config.index_stage_veto_blocks_longs] plus
          [?index_stage] at screen time and into the F2 resting-ticket
          re-screen, so it is a [Variant_matrix] flag axis. Long admission only:
          [trend], the halts, [breadth_state], and the short side are
          unaffected. See [Weinstein_strategy_config] for full semantics. *)
  neutral_blocks_shorts : bool; [@sexp.default true]
      (** Short-side mirror of {!neutral_blocks_longs}: when [true] (the
          default), a macro-[Neutral] tape blocks new short entries (only
          [Bearish] admits shorts). Setting [false] restores the historical gate
          where both [Bearish] and [Neutral] admit shorts. Tightens the short
          side to Weinstein's confirmed-bear rule; the Stage-4 breakdown
          criteria and the macro gate are unaffected. Default flipped [false] ->
          [true] on 2026-07-09 (user mandate) as a faithfulness flip; ledger
          ACCEPT [2026-06-22-neutral-blocks-shorts-wfcv]. Threaded into
          [screening_config.neutral_blocks_shorts] at screen time so it is a
          [Variant_matrix] flag axis. See [Weinstein_strategy_config] for full
          semantics. *)
  enable_slow_grind_short_gate : bool; [@sexp.default false]
      (** Faithful-short decline-character gate (default-off): when [true],
          shorts are admitted only when the current primary-index decline is a
          [Decline_character.Slow_grind] (fast-V crashes and non-declines are
          excluded). Default [false] is a no-op. The slow-grind bool is
          classified at screen time from the current macro result + index bars
          and threaded into
          [Screener.screen_with_cooldown ~decline_is_slow_grind] (the screener
          lib stays macro-agnostic). [Variant_matrix] flag axis. See
          [Weinstein_strategy_config] for full semantics. *)
  fast_v_arm_on_rate_alone : bool; [@sexp.default false]
      (** Arming-speed dial for the fast-crash absolute stop (default-off): when
          [true], the primary-index [Decline_character.Fast_v] classification
          may arm on the rate of decline alone, without waiting for the weekly
          MA to roll over (the 2020 arming-latency fix — the binding constraint
          is when the stop arms, not its width). Default [false] is a no-op
          (bit-identical; the classifier is unchanged). Threaded into
          [Decline_character.fast_v_ignores_ma_filter] at both classify sites.
          The {b spine} is untouched — it changes no buy/sell rule, only when
          the tail-RISK-insurance absolute stop arms. [Variant_matrix] flag
          axis. See [Weinstein_strategy_config] for full semantics. *)
  fast_v_min_rate_pct : float; [@sexp.default 0.08]
      (** Fast-V arming rate threshold (whipsaw-suppression dial): the minimum
          trailing rate-of-decline drawdown at which the primary index is
          classified [Decline_character.Fast_v]. Default [0.08] equals
          [Decline_character.default_config.fast_v_min_rate_pct] — a no-op
          (bit-identical classification). Raising it (e.g. to 0.16) requires a
          steeper drawdown before [Fast_v] arms, suppressing the rate-alone
          re-arm whipsaw in choppy corrections. Threaded into
          [Decline_character.fast_v_min_rate_pct] at both classify sites. The
          {b spine} is untouched — it changes only when the tail-RISK-insurance
          absolute stop arms. [Variant_matrix] float axis. See
          [Weinstein_strategy_config] for full semantics. *)
  reject_declining_ma_long_entry : bool; [@sexp.default false]
      (** Long-entry faithfulness gate (default-off): drop long candidates whose
          stage-classification MA direction is [Declining] at entry (a
          misclassified Stage-2 / counter-trend bounce). [Variant_matrix] flag
          axis. See [Weinstein_strategy_config] for full semantics. *)
  enable_late_stage2_stop_tighten : bool; [@sexp.default false]
      (** Held-position risk dial (default-off): when [true], the
          {!Late_stage2_stop_runner} tightens the trailing stop of every held
          long whose current stage is [Stage2 { late = true }] on Friday ticks.
          Default [false] preserves all baselines (the runner is never invoked).
          The {b spine} is untouched — only an existing held long's trailing
          stop moves, and only ever upward. [Variant_matrix] flag axis. See
          [Weinstein_strategy_config] / {!Late_stage2_stop_runner} for full
          semantics. *)
  late_stage2_stop_buffer_pct : float; [@sexp.default 0.0]
      (** Buffer (fraction) below the current close at which the late-Stage-2
          tighten runner raises the trailing stop; the candidate stop is
          [close *. (1.0 -. late_stage2_stop_buffer_pct)]. Only consulted when
          [enable_late_stage2_stop_tighten = true]; default [0.0] is the no-op
          buffer. See [Weinstein_strategy_config]. *)
  enable_macro_bearish_exposure_trim : bool; [@sexp.default false]
      (** Held-exposure risk dial (default-off): when [true] and the macro tape
          is Bearish on a Friday tick, the {!Macro_bearish_trim_runner} caps
          total held long exposure (see [macro_bearish_max_long_exposure_pct])
          and trims the excess weakest-RS-first. Default [false] preserves all
          baselines (the runner is never invoked). The {b spine} is untouched —
          this is the macro gate (spine item #6) extended from "block buys" to
          "raise cash on a bear tape", a faithful exit-aggressiveness dial; it
          never force-buys. [Variant_matrix] flag axis. See
          [Weinstein_strategy_config] / {!Macro_bearish_trim_runner} for full
          semantics. *)
  macro_bearish_max_long_exposure_pct : float; [@sexp.default 0.70]
      (** Fraction of portfolio value at which held long exposure is capped when
          the macro-bearish trim fires. [0.0] = full flat; [1.0] (or higher) =
          no-op. Only consulted when
          [enable_macro_bearish_exposure_trim = true]; default [0.70] mirrors
          the normal long-exposure cap (a no-op cap). See
          [Weinstein_strategy_config]. *)
  stale_exit_after_days : int option;
      [@sexp.default Some default_stale_exit_days]
      (** [Some n] force-sells a stale/delisted held position at its last close
          after an [n]-day bar gap, as a realised trade — instead of carrying it
          open at a stale mark indefinitely (issue #1484). [None] is the
          pre-#1484 no-op (detector-only).
          {b Default flipped [None] -> [Some 5] on 2026-07-10}
          (realism/faithfulness basis change, see [Weinstein_strategy_config]
          for the full rationale and ledger citation) — this re-export
          previously still said [None], which was stale documentation only
          (issue #2388); the shipped default has been [Some 5] since the
          2026-07-10 flip. Threaded into the simulator's
          [Trading_simulation.Stale_hold.config]. Searchable as a
          [Variant_matrix] flag axis. See [Weinstein_strategy_config]. *)
  short_sleeve_fraction : float; [@sexp.default 0.0]
      (** Fraction of portfolio value reserved as a dedicated short-only cash
          budget in the per-Friday entry walk; default [0.0] is a no-op
          (bit-identical single combined walk). Reserves capital for shorts so
          they are not crowded out by longs at the entry walk. See
          [Weinstein_strategy_config]. *)
  extension_stop_config : Weinstein_stops.Extension_stop.config;
      [@sexp.default Weinstein_stops.Extension_stop.default_config]
      (** Extension-stop tail-INSURANCE trail for a held long far above its
          WMA30; default {!Weinstein_stops.Extension_stop.default_config}
          ([trigger_ratio = 0.0] / [trail_pct = 0.0]) DISABLES it (bit-identical
          to baseline). Wired via [Extension_stop_runner] as a special-exit
          channel (weekly-close, tighten-only). See [Weinstein_strategy_config].
      *)
  liquidity_config : Liquidity_config.t;
      [@sexp.default Liquidity_config.default_config]
      (** Liquidity-realism overlay parameters (held-position degradation exit +
          entry liquidity gate). Default [Liquidity_config.default_config] is a
          no-op (both thresholds [0.0]) — bit-identical to baseline. See
          [Weinstein_strategy_config]. *)
  max_long_exposure_pct_entry : float; [@sexp.default 0.0]
      (** Cap on aggregate NEW long-entry (entry-price-denominated) notional as
          a fraction of current portfolio value, applied at the Friday entry
          walk; default [0.0] => [Float.infinity] cap => exact no-op. The
          working replacement for the dead
          [Portfolio_risk.max_long_exposure_pct] — it bounds how far the long
          book may lever on short proceeds at entry time. Scoped to NEW long
          entries only — exits/covers/stops are never blocked. See
          [Weinstein_strategy_config.max_long_exposure_pct_entry]. *)
  initial_long_margin_req : float; [@sexp.default 1.0]
      (** Long-side initial-margin requirement — the leverage dial that
          generalizes [max_long_exposure_pct_entry] into a buying-power ceiling
          ([min exposure_term (equity / req)], via
          [Long_buying_power.long_notional_ceiling]). [1.0] (default) = cash
          account = no explicit equity ceiling => exact no-op (R1); [0.5] =
          Reg-T 2x buying power. See
          [Weinstein_strategy_config.initial_long_margin_req]. *)
  long_margin_rate_annual_pct : float; [@sexp.default 0.0]
      (** Annualized interest on a long-margin debit balance, priced per trading
          day as [debit * annual / 252]. Default [0.0] => no charge => exact
          no-op (R1). See
          [Weinstein_strategy_config.long_margin_rate_annual_pct]. *)
  maintenance_long_pct : float; [@sexp.default 0.0]
      (** Long-side maintenance-margin requirement (margin M2). When
          [equity /. marked_long_exposure < maintenance_long_pct] on a weekly
          (Friday) close, {!Trading_simulation.Long_maintenance} force-reduces
          held longs weakest-first until the ratio is restored. Default [0.0]
          (cash account, no requirement) => exact no-op (R1); an unlevered book
          never fires. See [Weinstein_strategy_config.maintenance_long_pct]. *)
  cash_yield : Trading_simulation_cash_yield.Cash_yield.source;
      [@sexp.default Trading_simulation_cash_yield.Cash_yield.default_source]
      (** Interest on positive cash (#3137). Default [Cash_yield.default_source]
          (3-month T-bill series, on since the #3137 flip); [No_yield] => exact
          pre-#3137 no-op. See [Weinstein_strategy_config.cash_yield]. *)
  cash_yield_fee_bp : float;
      [@sexp.default Trading_simulation_cash_yield.Cash_yield.default_fee_bp]
      (** Fee in bp off the [cash_yield] rate, net floored at 0. See
          [Weinstein_strategy_config.cash_yield_fee_bp]. *)
  dividend_crediting : bool; [@sexp.default true]
      (** Cash dividends on held positions (#3137). Default [true] (on since the
          rebaseline-v12 flip); [false] => exact pre-#3137 no-op. See
          [Weinstein_strategy_config.dividend_crediting]. *)
  dividend_max_price_fraction : float; [@sexp.default default_div_price_cap]
      (** Skip a dividend above this fraction of the mark (#3790). Default
          [0.5]; [0.0] => pre-#3790 basis. See
          [Weinstein_strategy_config.dividend_max_price_fraction]. *)
  split_dividend_guard : bool; [@sexp.default true]
      (** Drop a detected split that the vendor files show is a cash dividend
          (#3173). Default [true] (on since the rebaseline-v12 flip); [false] =>
          exact pre-#3173 no-op. See
          [Weinstein_strategy_config.split_dividend_guard]. *)
  ex_dividend_stop_adjust : bool; [@sexp.default false]
      (** Reduce a held long's stop level by the cash dividend on its ex-date
          (#3174). Default [false] => exact no-op (R1). See
          [Weinstein_strategy_config.ex_dividend_stop_adjust]. *)
  resistance_min_history_bars : int; [@sexp.default 0]
      (** Overhead-resistance history floor threaded into the per-screen
          [Stock_analysis.config.resistance.min_history_bars] (and, via the
          shared [Resistance.config] record, the short-side support mirror).
          Default [0] disables the check (bit-identical to baseline); [> 0]
          (typically [520]) grades starved windows as [Insufficient_history]
          instead of a false resistance label (PR #1941). R2-searchable int
          axis. See [Weinstein_strategy_config] and
          {!stock_analysis_config_for}. *)
  resistance_lookback_bars : int; [@sexp.default 0]
      (** Resistance-history feed: when [> 0] (typically [520]), the Phase-2
          screen fetches a second, deeper weekly view of this many bars for the
          resistance/support callbacks only — the real fix for the false-virgin
          defect (feeding history rather than suppressing output via the
          [resistance_min_history_bars] label floor, which Run C showed deletes
          the signal wholesale). Default [0] = resistance reads the standard
          [lookback_bars] view, bit-identical to baseline. R2-searchable int
          axis. See [Weinstein_strategy_config.resistance_lookback_bars]. *)
  overhead_supply : Resistance_supply.config option; [@sexp.default None]
      (** Continuous overhead-supply score (resistance-v2). When [Some cfg], the
          strategy copies [cfg] into the per-screen [Stock_analysis.config] and
          the panel adapter reads the warehouse sketch columns, populating
          [Stock_analysis.t.supply] for the screener's [w_overhead_supply]
          scoring weight. {b Armed by default}
          ([Some Resistance_supply.default_config]) as of the 2026-07-23 bundle
          promotion (user-approved, R3). The [[@sexp.default None]]
          deserialization fallback keeps a pre-promotion config sexp (omitting
          the field) disarmed and is the explicit disarm escape hatch; when
          disarmed [supply] is always [None] (binary grade fallback, no sketch
          reads, bit-identical to baseline). Pairs with the screener weight;
          live CSV path degrades to v1. See
          [Weinstein_strategy_config.overhead_supply]. *)
  virgin_crossing_readmission : bool; [@sexp.default false]
      (** resistance-v2 lever (a): virgin-crossing re-admission. When [true], a
          stale Stage-2 survivor that has crossed into virgin territory (above
          its 520-week max high) on volume is re-admitted by
          [Stock_analysis.is_breakout_candidate] despite being past the
          [early_stage2_max_weeks] early-Stage-2 window (the book's "new high
          ground" breakout). {b Default [true]} as of the 2026-07-23 bundle
          promotion (user-approved, R3). The [[@sexp.default false]]
          deserialization fallback keeps a pre-lever config sexp disarmed
          (bit-identical to baseline) and is the disarm escape hatch; needs a
          warehouse sketch (absent → no re-admission). Independent of
          [overhead_supply]. See
          [Weinstein_strategy_config.virgin_crossing_readmission]. *)
  virgin_supply_basis : Stock_analysis_supply.basis;
      [@sexp.default Stock_analysis_supply.One_basis]
      (** Price basis of the virgin test and the overhead-supply grade (#3664).
          [One_basis] (default since 2026-11-17) puts the breakout on the
          sketch's basis first, so a name below its 10-year high is not virgin
          because it later splits; [Legacy_mixed] compares the raw breakout with
          the sketch as stored, which since #2145 is back-adjusted (the pre-flip
          path, still selectable). See
          [Weinstein_strategy_config.virgin_supply_basis]. *)
  dawn_leverage_enabled : bool; [@sexp.default false]
      (** Master switch for the regime-conditional long-leverage "dawn"
          mechanism ({!Leverage_dawn}). When [true] and the primary index is in
          a young post-bear "dawn" (weekly MA rising, most recent neg->pos slope
          flip no more than [dawn_max_ma_flip_age_weeks] weeks ago), that
          Friday's entry walk {b sizes} against [dawn_initial_long_margin_req]
          in place of [initial_long_margin_req]; a non-dawn week raises the
          entry walk to a cash account. {b Two functional readers} of
          [initial_long_margin_req] — this entry-walk sizing ceiling AND the
          simulator's fill-funding path, fixed at the {e base}
          [initial_long_margin_req] for the whole run — so an armed cell must
          set the base [<=] [dawn_initial_long_margin_req] or the simulator
          floor-rejects the levered dawn entry instead of funding it into
          [long_margin_debit]; {!Leverage_dawn.validate} enforces this.
          {b Default [false] = EXACT no-op} (experiment-flag-discipline R1). A
          deployment-intensity dial off a trailing (lagging, never
          forward-looking) regime label; the spine is untouched. See
          [Weinstein_strategy_config.dawn_leverage_enabled] and
          {!Leverage_dawn.dawn_effective_config} for the full permissive-funding
          / gated-sizing design. *)
  dawn_initial_long_margin_req : float; [@sexp.default 1.0]
      (** Long-side initial-margin requirement the entry walk {b sizes} against
          on a "dawn" week when [dawn_leverage_enabled = true] ([1.0] cash /
          [0.75] 1.33x / [0.5] 2x). Default [1.0] is a no-op even with the
          mechanism enabled. Constrained to the interval 0.0 < req <= 1.0, and
          to [initial_long_margin_req <= dawn_initial_long_margin_req] (base
          must be at least as permissive as the dawn rung — see
          {!dawn_leverage_enabled}), by [Leverage_dawn.validate]. See
          [Weinstein_strategy_config.dawn_initial_long_margin_req]. *)
  dawn_max_ma_flip_age_weeks : int; [@sexp.default 78]
      (** Max age (weeks) of the primary index's most recent neg->pos weekly-MA
          slope flip for the "dawn" label to be active. Default [78] (~1.5y).
          Inert while [dawn_leverage_enabled = false]. See
          [Weinstein_strategy_config.dawn_max_ma_flip_age_weeks]. *)
  sparse_tail_min_bars : int; [@sexp.default 0]
      (** Sparse-tail eligibility gate (issue #2083 fix 1) — data hygiene, not a
          strategy rule. Default [0] = disabled, no-op. Consumed only by
          [Weekly_snapshot_generator.generate]. See
          [Weinstein_strategy_config.sparse_tail_min_bars]. *)
  sparse_tail_window_trading_days : int; [@sexp.default 0]
      (** Trailing window (trading days) [sparse_tail_min_bars] is checked
          against. Default [0] = disabled. See
          [Weinstein_strategy_config.sparse_tail_window_trading_days]. *)
  spike_bar_threshold_pct : float; [@sexp.default 0.0]
      (** Spike-bar "data-suspect" report-hygiene flag (issue #2083 fix 3) —
          data hygiene, not a strategy rule; it flags a candidate rather than
          dropping it, and moves no entry / stop / size. Default [0.0] =
          disabled, no-op. Consumed only by
          [Weekly_snapshot_generator.generate]. See
          [Weinstein_strategy_config.spike_bar_threshold_pct]. *)
  rename_detect_min_overlap_days : int; [@sexp.default 0]
      (** Live ticker-rename detection (issue #2083 fix 2) — data hygiene, not a
          strategy rule; it drops a ticker whose price series has been
          superseded by a renamed successor, and moves no entry / stop / size.
          Default [0] = disabled, no-op. Consumed only by
          [Weekly_snapshot_generator.generate]. See
          [Weinstein_strategy_config.rename_detect_min_overlap_days]. *)
  rename_detect_match_fraction : float; [@sexp.default 0.0]
      (** Returns-match threshold the rename detector requires. Default [0.0] =
          disabled. See
          [Weinstein_strategy_config.rename_detect_match_fraction]. *)
  entry_through_band_pct : float; [@sexp.default 0.0]
      (** Entry reconciliation (issue #2103) — de-minimis overshoot band, in
          percentage points of the entry level, inside which a candidate keeps
          today's resting stop ticket. Execution correctness for the weekly
          report, not a strategy rule; it moves no admission decision. Inert
          unless [entry_extension_max_pct > 0.0]. Consumed only by
          [Weekly_snapshot_generator.generate]. See
          [Weinstein_strategy_config.entry_through_band_pct]. *)
  entry_extension_max_pct : float; [@sexp.default 2.0]
      (** Entry reconciliation (issue #2103) — the do-not-chase cap: the
          furthest past the breakout entry, in percentage points, that an entry
          order may fill. It is the limit leg of the
          [StopLimit (E, E * (1 +/- pct/100))] ticket. Default [2.0] = the
          #2404-unified live value (flipped from the [0.0] no-op on 2026-08-26
          as a pair with [enable_sim_entry_stoplimit]). Consumed by
          [Weekly_snapshot_generator.generate], and (with
          [enable_sim_entry_stoplimit]) as the simulator entry-fill cap. See
          [Weinstein_strategy_config.entry_extension_max_pct]. *)
  enable_sim_entry_stoplimit : bool; [@sexp.default true]
      (** Simulator entry fill model (#2158 Phase 2): when [true] AND
          [entry_extension_max_pct > 0], backtest entries fill as
          [StopLimit (entry, cap)] with the do-not-chase cap instead of Market
          orders. {b Default [true] since 2026-08-26} — flipped as a pair with
          [entry_extension_max_pct] so simulated entries use the live ticket
          FAMILY, [StopLimit (trigger, cap)]. Not yet byte-faithful: the sim
          anchors at [effective_entry_price] while live anchors at the screen's
          [E] -- the three-layer anchor divergence recorded in
          weinstein-book-reference.md S4.7 remains open. User-directed fidelity
          decision (issue #2405), overriding the 2026-08-04 ledger REJECT, which
          measured returns on a sim-vs-sim surface; no return improvement is
          claimed. See [Weinstein_strategy_config.enable_sim_entry_stoplimit].
      *)
  sim_entry_trigger_at_suggested : bool; [@sexp.default false]
      (** Book-faithful E-anchored entry trigger (user decision 2026-08-05):
          when [true] AND [enable_sim_entry_stoplimit] is on,
          [CreateEntering.entry_price] = the candidate's [suggested_entry]
          (breakout level [E]) instead of the current close, so the emitted
          order rests as
          [StopLimit (E, E * (1 +/- entry_extension_max_pct/100))] at the
          breakout and sizes at [E]. Default [false] = current-close trigger,
          bit-identical baselines (R1). Since [enable_sim_entry_stoplimit]
          became default-[true] (2026-08-26) arming this field alone DOES move a
          backtest number. See
          [Weinstein_strategy_config.sim_entry_trigger_at_suggested]. *)
  entry_anchor_local_range_weeks : int; [@sexp.default 0]
      (** Book-faithful local-range entry anchor (2026-08-05 user decision):
          when [> 0], the screener anchors each candidate's [suggested_entry] at
          the split-safe max high over the last [entry_anchor_local_range_weeks]
          bars (the current trading-range top) instead of the 520-week graded
          top — a nearer, earlier-triggering buy-stop. Strictly ticket-level
          (admission / grading / stage classification unchanged); default [0] =
          off, bit-identical baselines (R1). See
          [Weinstein_strategy_config.entry_anchor_local_range_weeks]. *)
  entry_cap_local_range_weeks : int; [@sexp.default 0]
      (** Stale-entry cap (H2′, #3594): when [> 0], a long ticket anchored
          {i above} the split-safe max high over the last
          [entry_cap_local_range_weeks] bars is lowered to it; any other anchor
          is unchanged. A cap, not a replace. Strictly ticket-level; default [0]
          = off, bit-identical baselines (R1). See
          [Weinstein_strategy_config.entry_cap_local_range_weeks]. *)
  entry_cap_stop_gate_on_uncapped : bool; [@sexp.default false]
      (** Attribution control for the stale-entry cap: when the cap lowered a
          long's trigger, the entry walk's stop-width decisions read the trigger
          the ticket would have had with the cap off, while the price, the
          installed stop and the size follow the capped trigger. Does nothing
          without the cap. Default [false] = off, bit-identical baselines (R1).
          See [Weinstein_strategy_config.entry_cap_stop_gate_on_uncapped]. *)
  entry_freshness_basis : Entry_freshness.basis;
      [@sexp.default Entry_freshness.Ma_cross]
      (** F1 — which event starts the Stage-2 admission clock. [Ma_cross]
          (default) counts [weeks_advancing] from the MA cross, exactly as today
          (R1, bit-identical baselines). [Range_top_breakout] measures freshness
          from the breakout above the ticket anchor instead — the book's own
          Stage-2 start event (§1) with §4.1's MA conditions kept explicit —
          replacing, not widening, the [early_stage2_max_weeks] window. See
          [Weinstein_strategy_config.entry_freshness_basis]. *)
  stop_anchor_at_entry_base : bool; [@sexp.default false]
      (** Book-faithful initial-stop re-anchoring for E-anchored entries (user
          go 2026-08-06). When [true] AND the entry is E-anchored (effective
          [trigger_at_suggested], i.e.
          [sim_entry_trigger_at_suggested && enable_sim_entry_stoplimit] on), a
          support-floor initial stop farther from [E] than
          [stops_config.max_stop_distance_pct] is re-anchored to the
          buffer-below-breakout stop ([E *. initial_stop_buffer] fallback)
          instead of the deep crash floor, so risk pairs faithfully with the E
          entry (book §5.1) and the ticket clears the 15% [Stop_too_wide] gate.
          Structural floors already within 15% are kept; INITIAL stop only
          (trailing untouched); admission / grading / [breakout_price]
          unchanged. Default [false] = off, bit-identical baselines (R1); also
          gated on the E-family, so arming alone is a no-op. See
          [Weinstein_strategy_config.stop_anchor_at_entry_base]. *)
  continuation_stop_at_pullback_low : bool; [@sexp.default false]
      (** #3069: a long continuation buy's initial stop goes below its
          [pullback_low] (book §4.6 / Ch. 6). Default [false] = off,
          bit-identical (R1). See
          [Weinstein_strategy_config.continuation_stop_at_pullback_low]. *)
  require_structural_stop : bool; [@sexp.default false]
      (** Investor-preset initial-stop rule (book Ch. 6: "investors should never
          use automatic percentages"). When [true], a candidate whose initial
          stop is the [Buffer_fallback] automatic percentage is skipped as
          [Audit_recorder.No_structural_stop]; [Support_floor] stops are
          unaffected. Both sides. Default [false] = off, bit-identical (R1). See
          [Weinstein_strategy_config.require_structural_stop]. *)
  cap_longs_after_stop_gate : bool; [@sexp.default false]
      (** Apply the long top-N cap ([max_buy_candidates]) after the entry walk's
          stop gate instead of in the screener: only longs that pass the
          initial-stop checks count toward it. Default [false] = off,
          bit-identical (R1). See
          [Weinstein_strategy_config.cap_longs_after_stop_gate]. *)
  sim_entry_fill_next_open : bool; [@sexp.default false]
      (** Next-bar-open fill realism for Market entries (Fix #1, plan
          [dev/plans/fill-model-faithfulness-2026-08-07.md] Workstream C). When
          [true], a Market entry order routing to an [Entering] position is not
          filled against a stale (weekend/holiday) bar; it waits for the next
          fresh trading bar and fills at that bar's open — the earliest
          tradeable price after the signal-close decision. Scope: Market ENTRY
          orders only (exits / stops / [StopLimit] entries untouched);
          decision-time [entry_price] for sizing/stops is unchanged. Default
          [false] = current stale-bar fill, bit-identical baselines (R1);
          fill-model basis change when armed — own WF-CV surface, never bundled.
          See [Weinstein_strategy_config.sim_entry_fill_next_open]. *)
  sim_exit_fill_next_open : bool; [@sexp.default true]
      (** Next-bar-open fill realism for Market EXITS (Fix #1b, plan
          [dev/plans/fill-model-faithfulness-2026-08-07.md] Workstream C). The
          simulator steps one calendar day and the engine retains the previous
          session's bar on non-trading steps, so a Market exit created from a
          Friday-close decision fills on the Saturday step at the stale Friday
          bar's OPEN — a price that predates the decision — and is stamped
          Saturday. When [true], a Market order closing an [Exiting] position
          waits for the next fresh trading bar and fills at that bar's open.
          Scope: Market EXIT orders only (entries are governed separately by
          [sim_entry_fill_next_open]; stops / [StopLimit] untouched);
          decision-time [exit_price] is unchanged. Default [true] since
          2026-09-03 (user-directed D1 correctness flip, goldens re-pinned
          paired); [false] reproduces the pre-flip stale-bar fill basis. See
          [Weinstein_strategy_config.sim_exit_fill_next_open]. *)
  sim_entry_stoplimit_fresh_bar_only : bool; [@sexp.default false]
      (** Fresh-bar-only fills for StopLimit ENTRY tickets. A ticket created
          from a Friday-close screen is otherwise first checked on the Saturday
          step against the retained Friday bar and fills inside a range that
          traded before it existed (99 of 100 Saturday-dated entries on the 26y
          PIT record). When [true], such a ticket rests until the next fresh
          bar. Default [false] = bit-identical baselines (R1). See
          [Weinstein_strategy_config.sim_entry_stoplimit_fresh_bar_only]. *)
  sim_stop_exit_fill_on_trigger_bar : bool; [@sexp.default false]
      (** Protective-stop ([StopLoss]) exits fill on the step whose bar traded
          the stop, via a [Stop] engine order (the open on a gap through the
          stop, else the first intraday-path price through it), instead of at
          the next open (issue #2961, book §5.7). Default [false] =
          bit-identical baselines (R1). See
          [Weinstein_strategy_config.sim_stop_exit_fill_on_trigger_bar]. *)
  sim_stop_beats_margin_cover : bool; [@sexp.default false]
      (** A stop that traded on the bar beats a same-day margin cover (issue
          #3206). Inert unless [sim_stop_exit_fill_on_trigger_bar]. Default
          [false] = bit-identical baselines (R1). See
          [Weinstein_strategy_config.sim_stop_beats_margin_cover]. *)
  freeze_entry_at_first_breakout : bool; [@sexp.default false]
      (** No-chase entry-[E] freeze (Fix #2, plan
          [dev/plans/fill-model-faithfulness-2026-08-07.md] Workstream D). The
          screener recomputes each candidate's [suggested_entry] (breakout level
          [E]) every Friday, so for a stock making new highs [E] floats up week
          over week and the resting entry ticket chases the extension — "buying
          an extended stock," which Weinstein's breakout rule warns against
          ([docs/design/weinstein-book-reference.md] §4.1 / §3). When [true],
          the first-qualifying [E] is pinned while the setup stays live
          (released when the symbol stops qualifying and is not held, or the
          position closes), so the ticket rests at the price the stock first
          needed to break out. INCREASES faithfulness (W2); strictly
          ticket-level (spine / admission / grading / stops unchanged). Default
          [false] = off, bit-identical baselines (R1). See
          [Weinstein_strategy_config.freeze_entry_at_first_breakout]. *)
  enable_entry_ticket_rescreen : bool; [@sexp.default false]
      (** F2 {b primary}: re-validate every unfilled entry ticket on each weekly
          review and cancel the ones whose setup no longer exists (stage /
          sector / macro). Today an unfilled StopLimit entry order rests forever
          (pinned by [trading/simulation/test/test_gtc_entry_persistence.ml]) —
          GTC with no cancel authority, so only half of the book's §4.7 contract
          ("until you either cancel the orders or they are actually executed")
          exists. BOOK-SUPPORTED (§4.7 + §7); carries no invented number.
          Default [false] = off, bit-identical baselines (R1). See
          [Weinstein_strategy_config.enable_entry_ticket_rescreen]. *)
  entry_order_max_rest_weeks : int; [@sexp.default 52]
      (** F2 {b backstop}: cancel an unfilled ticket that has rested more than
          this many whole weeks regardless of whether it still qualifies. [0] =
          unbounded, which is genuinely wrong at the extreme ([FUL-wein-64]
          rested {b 21.7 years}).
          {b Default history: 0 -> 26 (2026-08-18, outside the gate) -> 0
             (2026-08-19 revert) -> 52 (2026-08-27 promotion WITH ledger ACCEPT
             \+ 3-cell grid)}. The full record — including why 26 was reverted
          and why 52 is the measured robust value — lives on
          [Weinstein_strategy_config.entry_order_max_rest_weeks]; read that
          before treating this default as settled. BOOK-NEUTRAL dial: the book
          grants the authority and names no number. Split from the re-screen
          above on 2026-08-16 (defect C) — one knob used to arm both. See also
          {!Entry_ticket_ttl}. *)
  short_cancel_on_non_bearish : bool; [@sexp.default false]
      (** #3218: cancel resting short tickets when macro is not Bearish. Default
          [false] = bit-identical (R1). See
          [Weinstein_strategy_config.short_cancel_on_non_bearish]. *)
  short_entry_order_max_rest_weeks : int option; [@sexp.default None]
      (** #3218: short-only override of [entry_order_max_rest_weeks]. Default
          [None] = inherit (R1). See
          [Weinstein_strategy_config.short_entry_order_max_rest_weeks]. *)
  cancel_resting_entry_on_split : bool; [@sexp.default false]
      (** #3075: cancel a resting entry ticket on the day its symbol splits, so
          a pre-split trigger never fills on post-split prices. [false]
          (default) is off and bit-identical. See
          [Weinstein_strategy_config.cancel_resting_entry_on_split] and
          {!Split_ticket_cancel}. *)
  screen_holiday_friday_weeks : bool; [@sexp.default false]
      (** #3139: when a week's Friday is an exchange holiday, screen on its last
          trading day instead of skipping the week. [false] (default) is off and
          bit-identical. See
          [Weinstein_strategy_config.screen_holiday_friday_weeks] and
          {!Exchange_calendar}. *)
  reserve_cash_for_resting_tickets : bool; [@sexp.default false]
      (** G3: hold back the unfilled cost of still-resting entry tickets from
          the cash the entry walk may commit this tick. [false] (default) leaves
          [spendable] at [portfolio.cash], bit-identical to prior behaviour. See
          [Weinstein_strategy_config.reserve_cash_for_resting_tickets] for the
          leak it closes and the measured cohort that motivates it. *)
  entry_fill_reject_retries : int; [@sexp.default 0]
      (** G2a: how many further attempts a triggered entry ticket gets after the
          portfolio refuses to fund its fill. [0] (default) is today's behaviour
          — one refusal cancels the ticket outright and its already-[Filled]
          order is gone with it, so a 0.3% shortfall destroys a setup that
          rested for months. [n > 0] leaves the [Entering] position alone and
          re-submits a copy of the refused order, up to [n] times. See
          [Weinstein_strategy_config.entry_fill_reject_retries] for the measured
          cohort, the timing tax that may sink it, and why it is an alternative
          to G3 rather than a complement. *)
  entry_fill_size_to_available : bool; [@sexp.default false]
      (** G2b: when [true], an entry fill the portfolio refuses for want of cash
          is re-offered at the largest quantity the book can fund — at the price
          the ticket triggered at, so unlike G2a it pays no timing tax — instead
          of the ticket being destroyed. [false] (default) is today's behaviour.
          Offered {e before} {!entry_fill_reject_retries} on each refusal. See
          [Weinstein_strategy_config.entry_fill_size_to_available]. *)
  entry_fill_min_size_fraction : float; [@sexp.default 0.5]
      (** G2b's guard: the smallest fraction of a ticket's designed quantity a
          clamped fill may be; below it the ticket takes the unchanged destroy
          path. Inert unless {!entry_fill_size_to_available} is [true]. See
          [Weinstein_strategy_config.entry_fill_min_size_fraction]. *)
  stop_width_mode : Stop_width_mode.t;
      [@sexp.default Stop_width_mode.Drop_over_max]
      (** F3 wide-stop admission policy (plan
          [dev/plans/entry-ticket-async-v2-2026-08-10.md] §3-F3).
          [Drop_over_max] (default) is today's G15 step-3 drop of any candidate
          whose structural initial stop sits further than
          [stops_config.max_stop_distance_pct] from entry; [Size_down] admits it
          (up to {!stop_width_size_down_max_pct}) and lets fixed-risk sizing
          shrink the share count instead. Explicitly a tolerated-participation
          READING of §5.1, not a documented book mechanism — the faithful
          alternative is [stops_config.support_floor_anchor_scope = Nearest].
          Default [Drop_over_max] = bit-identical baselines (R1). See
          [Weinstein_strategy_config.stop_width_mode] and {!Stop_width_mode}. *)
  stop_width_size_down_max_pct : float; [@sexp.default 0.0]
      (** Sanity ceiling for [stop_width_mode = Size_down]; distances above it
          are still dropped. [0.0] (default) falls back to
          [stops_config.max_stop_distance_pct], so an unconfigured [Size_down]
          admits the same population [Drop_over_max] does. Unread under
          [Drop_over_max]; default is an exact no-op (R1). See
          [Weinstein_strategy_config.stop_width_size_down_max_pct]. *)
  volume_confirm_at_fill : bool; [@sexp.default false]
      (** F5 volume-judged-at-the-fill (plan
          [dev/plans/entry-ticket-async-v2-2026-08-10.md] §3-F5;
          [docs/design/weinstein-book-reference.md] §4.2 + §4.7). A §4.7 GTC
          buy-stop is written before the breakout, so breakout-week volume
          cannot be known at placement; §4.2's confirmation belongs to the week
          the ticket {b fills}. When armed (this flag AND the StopLimit family —
          see {!Weinstein_strategy_config.volume_confirm_at_fill_armed}), the
          screen-week volume signal is no longer required to place a ticket, and
          {!Volume_eject_runner} confirms the fill week's volume against both
          §4.2 branches on the first screening tick at which that week is
          complete — unconfirmed ⇒ eject (audit tag [Volume_eject]), confirmed ⇒
          hold. The eject is inseparable from the flag: holding a
          volume-unconfirmed breakout is a W1 spine item-3 violation. Default
          [false] = today's screen-time volume requirement, bit-identical
          baselines (R1). See
          [Weinstein_strategy_config.volume_confirm_at_fill]. *)
  enable_rs_positive_declining : bool; [@sexp.default false]
      (** Arms {!Weinstein_types.Positive_declining} — RS above the Mansfield
          zero line but falling — as a distinct classifier state (issue #2556),
          threaded into [Rs.config.enable_positive_declining]. Armed, the cohort
          is rejected from long admission as [Stock_analysis.Rs_declining] (book
          §4.4, "don't ever buy that stock") and scores zero; it does {b not}
          block shorts (Ch. 7 criterion 4 permits shorting RS that has "clearly
          topped out and started trending lower"). Default [false] folds it back
          into [Positive_flat], so baselines are bit-identical (R1). The thread
          through {!stock_analysis_config_for} is pinned by
          [test_rs_trend_live.positive_declining_needs_the_flag], which sets
          {i this} field rather than [Rs.config]'s. See
          [Weinstein_strategy_config.enable_rs_positive_declining]. *)
  rs_trend_lookback : int option; [@sexp.default None]
      (** B3: the RS trend lookback in weekly RS-history entries. [None] keeps
          {!Rs.default_config}'s [4] (bit-identical, R1); [Some n] threads [n]
          into [Rs.config.trend_lookback] and, when [rs_ma_period + n] exceeds
          [lookback_bars], reads deeper stock and benchmark views for RS only
          ({!Rs_trend_depth}). See
          [Weinstein_strategy_config.rs_trend_lookback]. *)
  entry_max_bar_age_days : int; [@sexp.default 0]
      (** #2672 guard 1 of 3: when [> 0], drops an entry candidate whose most
          recent daily bar is more than this many calendar days before the
          decision date, so the strategy never opens a position on a stale ghost
          price (measured case: DTV entered 2020-03-28 off its 2019-09-30 bar).
          Default [0] = off, bit-identical (R1). See
          [Weinstein_strategy_config.entry_max_bar_age_days]. *)
  stale_exit_without_prior_bar : bool; [@sexp.default false]
      (** #2672 guard 2 of 3: with [stale_exit_after_days = Some n], also
          force-exits a held position whose symbol has NO prior bar within the
          adapter's 60-day lookback — [n] days after the position opened, at its
          last known price. Closes the zombie the bar-dated path cannot see (DTV
          carried to the window end at a 0.00 mark despite the 5-day force-exit
          being armed). Default [false] = off, bit-identical (R1). Threaded into
          [Trading_simulation.Stale_hold.config.exit_without_prior_bar]. See
          [Weinstein_strategy_config.stale_exit_without_prior_bar]. *)
  entry_ticket_macro_suspend : Entry_ticket_suspend_mode.t;
      [@sexp.default Entry_ticket_suspend_mode.Off]
      (** #2976: suspend (withdraw, keep, re-issue unchanged) resting long entry
          tickets while the macro gate rejects new longs — Ch. 8 "Suspend buying
          even if you see a few stocks breaking out". Default [Off] =
          bit-identical (R1). See {!Entry_ticket_suspend} and
          [Weinstein_strategy_config.entry_ticket_macro_suspend]. *)
  max_one_share_class_per_issuer : bool; [@sexp.default false]
      (** #3015: skip a long candidate while another share class of its issuer
          (GOOG / GOOGL, ...) has an open or pending long. Default [false] =
          bit-identical (R1). See {!Share_class_gate} and
          [Weinstein_strategy_config.max_one_share_class_per_issuer]. *)
  share_class_gate_covers_shorts : bool; [@sexp.default false]
      (** #3146: apply the share-class rule to shorts too (either side held →
          skip). Default [false] = bit-identical (R1). See
          [Weinstein_strategy_config.share_class_gate_covers_shorts]. *)
  share_class_groups : Share_class_map.t; [@sexp.default Share_class_map.empty]
      (** #3015: the issuer groups the rule above consults; filled by the
          backtest runner from the committed [share_classes.sexp]. See
          [Weinstein_strategy_config.share_class_groups]. *)
  trailing_stop_ma_period : int option; [@sexp.default None]
      (** #3038: period (weeks) of the MA the trailing stop trails against;
          stage classification stays on [stage_config.ma_period]. Default [None]
          = the stage MA, bit-identical (R1). An adaptation, not a book rule.
          See {!Stop_ma_stage} and
          [Weinstein_strategy_config.trailing_stop_ma_period]. *)
  ad_splice_rescale : Ad_bars.rescale; [@sexp.default Ad_bars.no_rescale]
      (** #3834: rescale the Synthetic A-D fills to the NYSE scale with one
          factor fitted over the last [calibration_days] overlapping days before
          the join. Default off = bit-identical (R1). Data hygiene, not a
          strategy dial. See {!Ad_bars.rescale} and
          [Weinstein_strategy_config.ad_splice_rescale]. *)
  index_prior_stage_from_bars : bool; [@sexp.default true]
      (** #3883: give the macro check the primary index's previous stage, worked
          out from its weekly bars. Default [true] since 2026-12-27; [false] =
          no previous stage, the earlier behaviour. See
          [Weinstein_strategy_config.index_prior_stage_from_bars]. *)
}
[@@deriving sexp]
(** Complete Weinstein strategy configuration. All parameters configurable for
    backtesting.

    The five hypothesis-testing fields ([bar_history_max_lookback_days],
    [skip_ad_breadth], [skip_sector_etf_load], [universe_cap],
    [full_compute_tail_days]) all default to behaviour-preserving values.
    Setting any of them changes runner / strategy behaviour and is intended for
    perf measurement A/Bs only — see the H-series in
    [dev/plans/backtest-perf-2026-04-24.md]. *)

val default_config : universe:string list -> index_symbol:string -> config
(** Build a default config with Weinstein book values. The resulting config has
    [indices.primary = index_symbol] and [indices.global = []]; callers can set
    [indices.global] and [sector_etfs] via record update to opt into the full
    macro pipeline.

    @param universe Ticker symbols to screen.
    @param index_symbol US benchmark index (becomes [indices.primary]). *)

val load_ad_bars : config:config -> data_dir:string -> Macro.ad_bar list
(** The A-D bars with [config.ad_splice_rescale] applied; the shared loader of
    the backtest runner and the weekly-picks macro. See {!Ad_bars_loader.load}.
*)

(** {1 Factory} *)

val name : string
(** Strategy name, always ["Weinstein"]. *)

val held_symbols : Trading_strategy.Portfolio_view.t -> string list
(** Ticker symbols of positions the strategy is still holding (or still trying
    to enter/exit). Closed positions are excluded — the strategy has no stake in
    them and must be free to re-enter the symbol.

    Used internally to (a) filter screener candidates and (b) populate
    [held_tickers] passed to [Screener.screen]. Public because the result is a
    natural query on strategy state and the behaviour (exclude [Closed]) is
    worth pinning by direct unit test. *)

val prune_universe_by_active_through :
  universe:string list ->
  active_through_for:(string -> Date.t option) ->
  fold_start_date:Date.t ->
  string list
(** Win #4 pure helper: drop symbols from [universe] whose [active_through_for]
    returns [Some d] with [Core.Date.(d < fold_start_date)]. [None] symbols (no
    delisting marker — still trading or unknown) pass through unchanged.

    Point-in-time framing: filters on the fold's START date (a date in the past
    relative to the present), so symbols delisted later during the fold are
    KEPT. This is NOT survivor bias — filtering on the current date would be,
    but that cut is not performed here. Authority:
    [dev/plans/v7-sweep-speedup-2026-05-26.md] §Win #4. *)

val survivors_for_screening :
  ?active_through_for:(string -> Date.t option) ->
  ?fold_start_date:Date.t ->
  ?sector_map:(string, Screener.sector_context) Core.Hashtbl.t ->
  config:config ->
  bar_reader:Bar_reader.t ->
  prior_stages:Weinstein_types.stage Core.Hashtbl.M(String).t ->
  current_date:Date.t ->
  unit ->
  (string * Snapshot_runtime.Snapshot_bar_views.weekly_view * Stage.result) list
(** Stage 4-5 PR-A / PR-B: cheap-cascade survivors of the lazy screener. For
    every ticker in [config.universe], reads a panel weekly view and classifies
    the current stage via the cheap stage-only callback bundle (cache-aware via
    PR-D {!Weekly_ma_cache}). Returns survivors — symbols whose stage could in
    principle yield a screener candidate ([Stage2 _] for longs; [Stage4 _] for
    shorts) — paired with their weekly view (reused by Phase 2) and
    {!Stage.result}.

    When [?sector_map] is supplied, also applies the sector pre-filter (PR-B): a
    Stage 2 candidate in a [Weak]-rated sector and a Stage 4 candidate in a
    [Strong]-rated sector are dropped, mirroring {!Screener._long_candidate} /
    {!Screener._short_candidate}'s downstream rejection rules. Tickers not
    present in [sector_map] default to PASS (matches
    {!Screener._resolve_sector}'s [Neutral] fallback for unknown tickers). When
    [?sector_map] is omitted, returns stage-only survivors — the PR-A behaviour,
    retained for tests that exercise the stage filter in isolation.

    [prior_stages] is updated for every classified symbol, including
    non-survivors, so the next Friday's classification has accurate prior-stage
    context.

    Public for testability — lets unit tests assert that the universe filter
    correctly drops Stage1 / Stage3 symbols (PR-A) and weak-/strong-sector
    symbols (PR-B) without instrumenting the screener loop. The filter
    predicates are intentionally narrow (stage-only and sector-only); the
    screener's full eligibility rules (volume / RS / prior_stage / quality)
    still run inside Phase 2's [Stock_analysis] for the surviving symbols.

    @param active_through_for
      Win #4: optional per-symbol [active_through] lookup. When both this and
      [?fold_start_date] are [Some _], [config.universe] is pre-pruned before
      Phase 1: symbols whose [active_through_for s = Some d] with
      [Date.(d < fold_start_date)] are dropped. Symbols with
      [active_through_for s = None] (no delisting marker — still trading or
      unknown) pass through. Default [None] preserves baselines (no
      pre-pruning). Point-in-time, NOT survivor bias: the filter uses the fold's
      start date, a past date relative to the present, so symbols delisted later
      during the fold are kept and participate normally.
    @param fold_start_date
      Win #4: companion to [?active_through_for]. The fold's first day. When
      omitted, no pre-pruning happens (matches default behaviour). *)

val stock_analysis_config_for : config:config -> Stock_analysis.config
(** Build the per-screen-pass [Stock_analysis.config] the screener consumes for
    the given strategy [config]. Applies two strategy-config-driven overrides on
    top of {!Stock_analysis.default_config}:

    - [enable_continuation_buys] toggles the continuation detector (threading
      [continuation_config]);
    - [resistance_min_history_bars], when non-zero, sets
      [resistance.min_history_bars] — and because [Stock_analysis] reuses the
      same [Resistance.config] record for the short-side support mirror, the
      floor applies to both the resistance and support cascades automatically.

    When both overrides are at their no-op defaults
    ([enable_continuation_buys = false] and [resistance_min_history_bars = 0])
    the result is byte-identical to {!Stock_analysis.default_config}
    (experiment-flag-discipline R1).

    Public for testability — lets unit tests pin the R2-searchability threading
    (default-off bit-identity + the [520] override landing on
    [resistance.min_history_bars]) without instrumenting the screener loop. *)

module Rs_trend_depth = Rs_trend_depth
(** RS trend lookback and its RS-only deeper views (B3). Typed at
    {!Weinstein_strategy_config.config}: build its [config] with
    {!Weinstein_strategy_config.default_config}. See {!Rs_trend_depth}. *)

module Survivor_analysis = Survivor_analysis
(** The screen's Phase-2 analysis of one survivor, typed at
    {!Weinstein_strategy_config.config}. See {!Survivor_analysis}. *)

val entry_stop_check : config Entry_stop_check.check_fn
(** The entry walk's own initial-stop check for one candidate, typed at this
    module's re-declared {!config}: {!Entry_walk.stop_check} with the fallback
    buffer {!Entry_walk.initial_stop_buffer_for} resolves from [macro] -- the
    same two functions {!entries_from_candidates} composes per tick. Lets the
    live weekly-picks generator place the stop the backtest would install
    (#3726). Pure. *)

val resolve_share_class_map : data_dir:string -> config -> config
(** #3015: fill [config.share_class_groups] from the committed
    [data_dir / share_classes.sexp] when [max_one_share_class_per_issuer] is on
    and the groups are empty; otherwise [config] unchanged (the default-off path
    never reads the file). Fails loudly on a missing or malformed map. Same
    function as {!Share_class_gate.resolve_config}, typed at this module's
    re-declared {!config}. Called once per run by the backtest runner. *)

val entries_from_candidates : config Entry_walk.entries_fn
(** Generate [CreateEntering] transitions for a list of screener candidates.

    For each candidate:
    - Applies the Weinstein position sizer
      ({!Weinstein.Portfolio_risk.compute_position_size}). Candidates whose
      per-trade risk rounds to zero shares are dropped.
    - Computes the initial stop via
      {!Weinstein_stops.compute_initial_stop_with_floor}, threading [cand.side]:
      longs get a stop below the prior correction low; shorts get a stop above
      the prior rally high. Falls back to [config.initial_stop_buffer] when no
      qualifying counter-move is in the lookback window.
    - Emits a [CreateEntering] with [side = cand.side].

    Side effect: seeds [stop_states] with the computed initial stop for each new
    entry.

    Cash tracking: each entry's [target_quantity * entry_price] is deducted from
    [portfolio.cash]; candidates whose cost exceeds the remaining cash are
    skipped. For short candidates this is conservative (shorts generate proceeds
    rather than consume cash) but safe.

    Public because it's a useful primitive for callers that want to run
    screening out-of-band (e.g. custom universe loops) and feed candidates into
    the strategy's entry pipeline.

    @param audit_recorder
      Optional decision-trail recorder. When passed, every entered candidate
      yields a {!Audit_recorder.entry_event} populated with the chosen
      candidate, the macro snapshot ([macro]), the alternatives considered, and
      the audit-relevant intermediates ([installed_stop], [stop_floor_kind],
      sizing). Defaults to {!Audit_recorder.noop}.
    @param macro
      Macro snapshot consumed by [audit_recorder]'s entry event. Required only
      when [audit_recorder] is passed; ignored otherwise. Tests that don't
      record audit events can omit it.
    @param sector_lookup
      P1 2026-05-15. Resolves a held symbol to its sector name; used to seed the
      per-sector exposure accumulator that drives
      [Portfolio_risk.config.max_sector_exposure_pct]. When omitted, the
      accumulator is empty — held positions don't contribute to any sector
      bucket. Default-off path
      ([config.portfolio_config.max_sector_exposure_pct = None]) is bit-equal to
      pre-P1 behaviour regardless of whether [sector_lookup] is passed.

    [?on_candidates_considered] and [?on_walk_report] are the walk's
    observational sinks; see {!Entry_walk.entries_from_candidates}. *)

val make :
  ?initial_stop_states:Weinstein_stops.stop_state String.Map.t ->
  ?ad_bars:Macro.ad_bar list ->
  ?breadth_bars:Macro.breadth_bar list ->
  ?ticker_sectors:(string, string) Hashtbl.t ->
  ?bar_reader:Bar_reader.t ->
  ?audit_recorder:Audit_recorder.t ->
  ?fold_start_date:Date.t ->
  ?universe_membership_at:(string -> Date.t -> bool) ->
  config ->
  (module Trading_strategy.Strategy_interface.STRATEGY)
(** Create a Weinstein strategy module with fresh internal state.

    Calling [make] twice creates two independent instances with their own stop
    states. Re-use the same instance across weekly calls to accumulate stop
    history.

    @param initial_stop_states
      Seed the stop state map — useful for tests and for restoring live state
      from persistence. Default: empty map.
    @param ad_bars
      NYSE advance/decline daily bars, passed through to {!Macro.analyze} on
      every screening day. Load once via {!Ad_bars.load} before calling [make] —
      the list lives in the closure for the lifetime of the strategy instance.
      Default: empty list (macro breadth indicators degrade to zero weight).
    @param breadth_bars
      Daily universe-participation breadth rows, loaded once via
      {!Breadth_bars.load}. Indexed into a {!Breadth_series_cache.t} here and
      read point-in-time on every screening day. Default: empty list — the
      breadth callbacks answer [None] and {!Breadth_direction} falls back to
      projecting the three-state macro trend, i.e. the pre-breadth behaviour.
    @param ticker_sectors
      Stock ticker → GICS sector name hashtable, typically loaded via
      {!Sector_map.load}. Used to expand the ETF-level sector analysis to
      individual stock tickers in the screener. Default: empty table (sector
      gate degrades to Neutral for all tickers).
    @param bar_reader
      Optional pre-built {!Bar_reader.t}. When omitted defaults to
      {!Bar_reader.empty} — every read returns the empty list, sufficient for
      tests that exercise control paths where no bar is ever consumed (empty
      universe, no held positions, etc.). Production callers always supply one —
      built via {!Bar_reader.of_snapshot_views} for snapshot-mode runs or
      {!Bar_reader.of_in_memory_bars} for tests with in-memory fixtures.

    Phase F.3.a-4 (2026-05-04) retired the legacy [?bar_panels] parameter + its
    underlying [Bar_reader.of_panels] constructor; all bar reads now route
    through the snapshot path.
    @param audit_recorder
      Optional callback bundle invoked at entry / exit decision sites
      ({!Audit_recorder.entry_event} / [exit_event]). When omitted defaults to
      {!Audit_recorder.noop} — no observation is emitted and the strategy runs
      unchanged. Backtest callers wire a recorder backed by a
      [Backtest.Trade_audit.t] collector.
    @param fold_start_date
      Win #4: the fold's first day. When [Some d] together with [bar_reader]
      exposing a snapshot-backed [active_through_for], the screener pre-prunes
      [config.universe] before Phase 1 (stage classification), dropping symbols
      whose last active day is strictly before [d]. Default [None] preserves
      baselines — no pre-pruning. Point-in-time, NOT survivor bias: see
      {!survivors_for_screening}'s [?active_through_for] / [?fold_start_date]
      doc and the Win #4 spec in [dev/plans/v7-sweep-speedup-2026-05-26.md].
    @param universe_membership_at
      Dated point-in-time universe membership: [f symbol as_of] answers whether
      [symbol] is a member of the run's universe on the screening date [as_of].
      When supplied, the screener cascade rejects non-members before stage
      classification, AND-composed with the [config.enable_pi_filter] delisting
      gate (see {!Screener.screen_with_cooldown}'s [?membership_at]). It gates
      CANDIDATES only: a position already held in a symbol that later stops
      being a member is held to its normal exit, because no exit or stop surface
      consults this predicate. Default [None] preserves baselines — every
      universe symbol is eligible on every date. Supplied by the scenario runner
      from a spec's [universe_schedule] field; see
      {!Scenario_lib.Universe_schedule}.

    Raises [Failure] on an inconsistent config: an invalid dawn-leverage setup
    ({!Leverage_dawn.validate}), or [max_one_share_class_per_issuer = true] with
    an empty [share_class_groups] ({!Share_class_gate.validate}, #3015). *)

val make_with_state :
  ?ad_bars:Macro.ad_bar list ->
  ?breadth_bars:Macro.breadth_bar list ->
  ?ticker_sectors:(string, string) Hashtbl.t ->
  ?bar_reader:Bar_reader.t ->
  ?audit_recorder:Audit_recorder.t ->
  ?fold_start_date:Date.t ->
  ?universe_membership_at:(string -> Date.t -> bool) ->
  state:Weinstein_strategy_state.t ->
  config ->
  (module Trading_strategy.Strategy_interface.STRATEGY)
(** {!make} over an explicit, caller-supplied per-run state instead of a fresh
    one (#3477, resumable backtests). [make] is [make_with_state] over
    {!Weinstein_strategy_state.init}, so the two behave identically from an
    empty state.

    To resume mid-run, {!Weinstein_strategy_state.capture} the state of a
    running strategy (keep the [t] you passed in), save the sexp, and later pass
    {!Weinstein_strategy_state.restore} of it here. The returned strategy
    mutates [state] in place. The other arguments are run inputs, not state:
    pass the same values the original run used. Restoring also sets the
    process-global position-id counter. *)

(** {1 Internal — testing only}

    Direct seams into the strategy's [_on_market_close] used by behavioural
    regression tests. These bypass {!make}'s closure so a test can drive a
    [Peak_tracker] in a known [Halted] state and assert that the next Friday
    tick resets the halt to [Active] when macro flips off Bearish (PR #695,
    review item B1). Not for production use. *)

module Internal_for_test : sig
  val on_market_close :
    fold_start_date:Date.t option ->
    config:config ->
    ad_bars:Macro.ad_bar list ->
    stop_states:Weinstein_stops.stop_state String.Map.t ref ->
    last_stop_out_dates:Date.t Hashtbl.M(String).t ->
    prior_macro:Weinstein_types.market_trend ref ->
    prior_macro_result:Macro.result option ref ->
    prior_decline_character:Decline_character.t ref ->
    peak_tracker:Portfolio_risk.Force_liquidation.Peak_tracker.t ->
    bar_reader:Bar_reader.t ->
    prior_stages:Weinstein_types.stage Hashtbl.M(String).t ->
    prior_stage_ma_values:float Hashtbl.M(String).t ->
    sector_prior_stages:Weinstein_types.stage Hashtbl.M(String).t ->
    ticker_sectors:(string, string) Hashtbl.t ->
    stage3_streaks:int Hashtbl.M(String).t ->
    laggard_streaks:int Hashtbl.M(String).t ->
    audit_recorder:Audit_recorder.t ->
    get_price:Trading_strategy.Strategy_interface.get_price_fn ->
    get_indicator:Trading_strategy.Strategy_interface.get_indicator_fn ->
    portfolio:Trading_strategy.Portfolio_view.t ->
    Trading_strategy.Strategy_interface.output Status.status_or
  (** Drives [_on_market_close] with all closure-scoped state passed in
      explicitly. Mutates [stop_states] / [last_stop_out_dates] / [prior_macro]
      / [prior_macro_result] / [peak_tracker] / [prior_stages] /
      [prior_stage_ma_values] / [sector_prior_stages] / [stage3_streaks] /
      [laggard_streaks] in place, mirroring the closure semantics in {!make}.

      [~fold_start_date] is a required parameter here (not optional) — pass
      [None] to preserve baselines; pass [Some d] to enable Win #4 universe
      pre-pruning at the per-Friday screener. The [make] entry point hides this
      behind [?fold_start_date] (default [None]); the internal hook surfaces it
      explicitly so tests pin the semantics directly. *)

  val record_force_exit :
    last_stop_out_dates:Date.t Hashtbl.M(String).t ->
    positions:Trading_strategy.Position.t Map.M(String).t ->
    current_date:Date.t ->
    cooldown_weeks:int ->
    label:string ->
    Trading_strategy.Position.transition ->
    unit
  (** Records a strategy-signal exit into [last_stop_out_dates] when
      [cooldown_weeks > 0] AND the transition is a [TriggerExit] whose
      [StrategySignal.label] equals [label]. Otherwise a no-op.

      Used to plumb stage-3 force-exit and laggard-rotation exits through the
      existing screener cooldown gate (issue #889 §F1). Exposed for tests; not
      part of the public strategy API. *)

  val handle_stop_out_transition :
    last_stop_out_dates:Date.t Hashtbl.M(String).t ->
    positions:Trading_strategy.Position.t Map.M(String).t ->
    current_date:Date.t ->
    Trading_strategy.Position.transition ->
    unit
  (** The stops pass's post-stop cooldown stamp: records
      [(symbol, current_date)] in [last_stop_out_dates] for a [TriggerExit] that
      is a stop-out. That is a structural [StopLoss], or the fast-crash
      catastrophic stop's [StrategySignal] labelled
      {!Stop_transitions.catastrophic_exit_label} (#3101). Any other exit, and a
      position id not in [positions], is a no-op. Exposed for tests; not part of
      the public strategy API. *)

  val maybe_reset_halt :
    peak_tracker:Portfolio_risk.Force_liquidation.Peak_tracker.t ->
    prior_macro:Weinstein_types.market_trend ->
    current_macro:Weinstein_types.market_trend ->
    unit
  (** Resets [peak_tracker]'s halt state to [Active] only on the TRANSITION from
      [Bearish] to [Bullish]/[Neutral] (i.e. [prior_macro = Bearish] and
      [current_macro <> Bearish]). All other [(prior, current)] pairs are no-ops
      — in particular [(Bullish, Bullish)] does NOT reset, which breaks the
      Portfolio_floor death loop in the 2026-05-12 long-short 16y backtest. The
      strategy invokes this on every Friday after refreshing macro. *)

  val positions_minus_exited :
    positions:Trading_strategy.Position.t String.Map.t ->
    stop_exit_transitions:Trading_strategy.Position.transition list ->
    Trading_strategy.Position.t String.Map.t
  (** Filters [positions] down to those whose [position_id] is NOT among the
      [TriggerExit] transitions in [stop_exit_transitions]. Used to ensure
      force-liquidation does not double-exit a position [Stops_runner] already
      closed on this tick. *)
end
