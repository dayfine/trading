(** Weekly-snapshot generator (M6.6 / Initiative A).

    The missing producer in the M6 weekly-snapshot subsystem. M6.1–M6.5 built
    the {!Weekly_snapshot.t} type, the writer/reader, the forward-trace, the
    cross-version diff, and the report renderer — but every consumer
    ([trace_picks] / [diff_picks] / [render_weekly_report]) {b reads} an
    existing pick file; nothing {b produced} one from data. This module closes
    that gap.

    {1 What it does}

    {!generate} runs the {b existing} Weinstein screener cascade on cached bars
    for one as-of date and assembles a {!Weekly_snapshot.t}:

    - macro context — the strategy's own macro step on the primary index, the
      global indices and the A-D / participation breadth ({!Snapshot_macro},
      issue #3753),
    - sector strength — {!Sector.analyze} per sector ETF, expanded to its
      tickers,
    - ranked long / short candidates — {!Screener.screen_with_cooldown} (score /
      grade / suggested entry / suggested stop / sector / rationale / RS /
      resistance),
    - held positions — passed in by the caller (empty for a fresh generate; the
      live cycle threads real trading state here later),
    - record-would-skip rows — each candidate's stop comes from the backtest
      entry walk's own check ({!Entry_stop_overlay}); a candidate whose stop is
      on the wrong side of entry, that has no daily bar for the walk to decide
      on, or that the walk's stop gates would turn away, is moved out of the
      candidate lists into {!Weekly_snapshot.t.record_would_skip}, unsized
      ({!Record_skip_gate}, issue #3726). Both sides, every threshold from
      [config].

    {b This module reimplements no strategy logic.} Every analysis step
    ({!Snapshot_macro.analyze}, {!Sector.analyze}, {!Stock_analysis.analyze},
    {!Screener.screen_with_cooldown}) is an existing pure primitive; the
    generator only wires them in the documented cascade order, exactly as the
    live strategy does.

    {1 Degraded inputs}

    The generator fails {b soft} the same way the strategy does:

    - A symbol with too few weekly bars to analyse is dropped from candidate
      consideration (it cannot satisfy the screener's breakout / breakdown
      rules).
    - A sector ETF with no bars (or too few) is skipped; its tickers default to
      a {!Screener.Neutral} sector rating (the screener's own fallback for
      unknown tickers). A configured ETF with no bars at the screen date also
      adds a line to {!Weekly_snapshot.t.warnings}.
    - An empty / too-short primary index degrades the macro gate to
      {!Weinstein_types.Neutral} (both long and short candidates remain
      eligible), matching {!Weinstein_strategy.make}'s no-index behaviour.
    - {b Live rename detection} (issue #2083 fix 2, data hygiene, not a
      Weinstein rule): a symbol whose price series has been {e superseded} — it
      goes sparse at the right-hand edge while a younger symbol in the same run
      takes over with matching daily returns — is dropped from candidate
      consideration, and a line naming the successor ticker is added to
      {!Weekly_snapshot.t.warnings}. This attacks the root cause of the
      2026-07-17 SNSE/FTH incident (nothing in the pipeline knew the rename had
      happened) rather than its symptoms. It runs {b before} the sparse-tail
      gate below, on the full ticker list, because the zombie tail that
      identifies a superseded ticker is exactly what that gate removes. Default
      ([rename_detect_min_overlap_days = 0]) disables detection, and the
      disabled branch short-circuits before any series is loaded: bit-identical
      to pre-#2083-fix2 behaviour, at no extra cost. Detection only sees symbols
      present in this run, so a successor absent from the universe and bar store
      cannot be found — see {!Rename_detector} §"Known coverage limit". See
      {!Rename_detector}.
    - {b Sparse-tail eligibility gate} (issue #2083 fix 1, data hygiene, not a
      Weinstein rule): a symbol whose {i current} bars are sparse — fewer than
      [config.sparse_tail_min_bars] present among the trailing
      [config.sparse_tail_window_trading_days] trading days ending at [as_of] —
      is dropped from candidate consideration even though it has {e some} bars
      (so it would otherwise pass the "too few weekly bars" check above). This
      closes the "zombie feed" hole where a delisted/renamed ticker's data
      source keeps serving stale bars under the dead symbol, reading current at
      the right-hand edge while the middle is nearly empty (the 2026-07-17
      SNSE/FTH incident). Each drop is recorded as a line in
      {!Weekly_snapshot.t.warnings} via {!Sparse_tail_gate.warning} — the
      candidate does not just silently vanish. Default
      ([sparse_tail_window_trading_days = 0]) disables the gate: bit-identical
      to pre-#2083-fix1 behaviour. See {!Sparse_tail_gate}.
    - {b Spike-bar data-suspect flag} (issue #2083 fix 3, report hygiene, not a
      Weinstein rule): a candidate whose last daily bar moved at least
      [config.spike_bar_threshold_pct] percentage points (absolute) vs the prior
      bar's close is {e flagged, not dropped} — it keeps its rank, entry, stop
      and size, gains {!Weekly_snapshot.candidate.data_suspect}[ = true], and
      contributes a line to {!Weekly_snapshot.t.warnings} via
      {!Spike_bar_gate.warning} so the rendered report marks the row and
      explains the marker. Applied to long and short candidates alike. Default
      ([spike_bar_threshold_pct = 0.0]) disables the flag: bit-identical to
      pre-#2083-fix3 behaviour. See {!Spike_bar_gate}.

    All bar reads route through a {!Weinstein_strategy.Bar_reader.t} so the
    weekly-aggregation + as-of slicing is bit-identical to the strategy's own.
*)

open Core
open Weinstein_snapshot

type inputs = {
  config : Weinstein_strategy.config;
      (** Full strategy config — drives the screener cascade
          ([config.screening_config]), stage / macro analysers, sector ETF list
          ([config.sector_etfs]), primary index ([config.indices.primary]), and
          [config.lookback_bars]. All thresholds come from here, never
          hardcoded. *)
  system_version : string;
      (** System-version tag written into the snapshot (typically a git SHA).
          Recorded verbatim and used in the on-disk path. *)
  as_of : Date.t;  (** The (Friday-close) date the snapshot represents. *)
  bar_reader : Weinstein_strategy.Bar_reader.t;
      (** Snapshot-backed bar source covering the universe symbols, the sector
          ETFs, and the primary index. Built by the caller via
          {!Weinstein_strategy.Bar_reader.of_in_memory_bars} (CLI path) or any
          other constructor. *)
  ticker_sectors : (string * string) list;
      (** [(ticker, sector_name)] pairs — the universe with each symbol's GICS
          sector. Used to (a) drive screening over [config.universe] and (b)
          expand sector-ETF ratings to individual tickers. The screened universe
          is the list of tickers here (it overrides [config.universe] so the
          caller need not keep the two in sync). *)
  live_portfolio : Live_portfolio.t;
      (** The trader's live holdings + cash. {!generate} prices each position
          (via [bar_reader] at [as_of]), recomputes its Weinstein stop, records
          the enriched rows as the snapshot's [held_positions], excludes the
          held tickers from candidate output, and sizes each long candidate
          against [cash + long market value] (mirroring the backtest's
          fixed-risk sizing). For a fresh generate with no live book, pass a
          template portfolio (empty positions, placeholder cash) with
          [portfolio_is_placeholder = true]. *)
  portfolio_is_placeholder : bool;
      (** [true] when [live_portfolio] is the template default (no [--portfolio]
          file was supplied): each sized long candidate is stamped with the
          ["UNSIZED — set portfolio.sexp"] note so the reader knows the size is
          a placeholder. [false] for a real live book. *)
  breadth : Snapshot_macro.breadth;
      (** The A-D and participation-breadth rows the macro reads, as the
          backtest loads them ({!Snapshot_macro.load_breadth}). Pass
          {!Snapshot_macro.no_breadth} to run the macro on the indices alone. *)
}
(** Everything {!generate} needs to assemble one snapshot. *)

val stock_analysis_config : Weinstein_strategy.config -> Stock_analysis.config
(** [stock_analysis_config config] is the per-stock analysis config {!generate}
    screens with: {!Report_analysis_config.of_strategy_config}, which lists the
    strategy knobs it threads. Exposed so the threading is testable. *)

val analyze_ticker : inputs -> string -> Stock_analysis.t option
(** [analyze_ticker inputs ticker] is the per-stock analysis {!generate} screens
    [ticker] on: its weekly bars from [inputs.bar_reader] as of [inputs.as_of],
    benchmarked on the primary index, with the live resistance sketch from its
    daily history, on {!stock_analysis_config}. [None] when the ticker has no
    bars. Exposed so tests can compare the report's verdicts (e.g. the
    overhead-supply grade) with the backtest path's. *)

val generate : inputs -> Weekly_snapshot.t
(** [generate inputs] runs the cascade and returns the assembled snapshot.

    Pure with respect to its inputs (the [bar_reader] is read-only). The
    returned snapshot carries {!Weekly_snapshot.current_schema_version} and the
    given [system_version] / [as_of]. Candidate lists are score-descending (the
    screener's order).

    {b Standing tickets} (issue #3825). When the config rests its entries
    ({!Standing_tickets.armed}), the generator first replays the
    [entry_order_max_rest_weeks] earlier Fridays on the same inputs (each a
    review day: the primary index traded that day), oldest first: each one fills
    and cancels the resting tickets under the simulator's rules
    ({!Standing_tickets}), screens with every ticket symbol held (as the
    strategy excludes held symbols from its cascade), and places its actionable
    longs. The [as_of] review then runs the same way, and the tickets still
    resting fill [standing_tickets]; the [as_of] screen also holds the ticket
    symbols out, so a name resting an earlier ticket is not listed again at a
    fresh entry. The replay costs one screen per earlier Friday. With the clock
    unbounded ([entry_order_max_rest_weeks <= 0]) nothing is replayed and a
    warning line says so; under the Market fill model nothing rests and the
    output is as before. *)
