(** Tests for {!Weekly_snapshot_generator.generate}.

    Drives the generator on synthetic bars (a [Breakout] AAPL + [Trending]
    index) so the assertions are deterministic and depend on no cached corpus.
    The breakout pattern is the same shape [test_weinstein_strategy_smoke]'s
    Slice-3 test uses to exercise the screener cascade end-to-end, so a Stage-2
    long candidate is produced. *)

open Core
open OUnit2
open Matchers
open Status_matchers
open Weinstein_snapshot
module Bar_reader = Weinstein_strategy.Bar_reader
module Generator = Weinstein_snapshot_gen.Weekly_snapshot_generator

let run_deferred d = Async.Thread_safe.block_on_async_exn (fun () -> d)
let _index_symbol = "GSPCX"

(* A Friday soon after the 40-week-base breakout (from a 2022-01-01 start), so
   AAPL is a GENUINELY-EARLY Stage-2 long candidate (weeks_advancing <= 4). The
   generator now chains the stage classifier (see the prior_stage fix in
   [weekly_snapshot_generator._chained_prior_stage] +
   [dev/notes/live-generator-prior-stage-bug-2026-07-01.md]); before that fix it
   passed prior_stage:None, which reset weeks_advancing to ~1 and admitted the
   breakout at ANY later Friday (this date used to be 2022-10-07, ~6 weeks post
   breakout = Stage2 w6, which the corrected <=4-week early-breakout gate rightly
   rejects). Later Fridays now correctly age the candidate out of admission. *)
let _as_of = Date.of_string "2022-09-16"
let _system_version = "test-sha-1234"

(* Synthetic config: an AAPL breakout (40-week base then a 3x-volume breakout)
   plus a trending index. Mirrors the smoke test's Slice-3 setup. *)
let _syn_config : Synthetic_source.config =
  {
    start_date = Date.of_string "2022-01-01";
    symbols =
      [
        ( "AAPL",
          Breakout
            {
              base_price = 150.0;
              base_weeks = 40;
              weekly_gain_pct = 0.02;
              breakout_volume_mult = 3.0;
              base_volume = 50_000_000;
            } );
        ( _index_symbol,
          Trending
            {
              start_price = 4500.0;
              weekly_gain_pct = 0.005;
              volume = 1_000_000_000;
            } );
      ];
  }

(* A bearish variant: the index declines steadily so the macro gate classifies
   the tape as [Bearish], which must block all long candidates regardless of
   the (still-breaking-out) AAPL. Only the index pattern differs from
   [_syn_config], isolating the macro-gate effect. *)
let _bearish_syn_config : Synthetic_source.config =
  {
    start_date = Date.of_string "2022-01-01";
    symbols =
      [
        ( "AAPL",
          Breakout
            {
              base_price = 150.0;
              base_weeks = 40;
              weekly_gain_pct = 0.02;
              breakout_volume_mult = 3.0;
              base_volume = 50_000_000;
            } );
        ( _index_symbol,
          Declining
            {
              start_price = 4500.0;
              weekly_loss_pct = 0.03;
              volume = 1_000_000_000;
            } );
      ];
  }

let _bars_for ~syn_config symbol : Types.Daily_price.t list =
  let ds = Synthetic_source.make syn_config in
  let module DS = (val ds : Data_source.DATA_SOURCE) in
  let query : Data_source.bar_query =
    {
      symbol;
      period = Types.Cadence.Daily;
      start_date = Some syn_config.start_date;
      end_date = None;
    }
  in
  match run_deferred (DS.get_bars ~query ()) with
  | Ok bars -> bars
  | Error e -> assert_failure ("get_bars failed: " ^ Status.show e)

(* A bar reader over the breakout AAPL + the (trending) index. *)
let _breakout_bar_reader () =
  Bar_reader.of_in_memory_bars
    [
      ("AAPL", _bars_for ~syn_config:_syn_config "AAPL");
      (_index_symbol, _bars_for ~syn_config:_syn_config _index_symbol);
    ]

(* A bar reader over the breakout AAPL + a declining index. *)
let _bearish_bar_reader () =
  Bar_reader.of_in_memory_bars
    [
      ("AAPL", _bars_for ~syn_config:_bearish_syn_config "AAPL");
      (_index_symbol, _bars_for ~syn_config:_bearish_syn_config _index_symbol);
    ]

(* Sparse-tail eligibility gate fixture helper (issue #2083 fix 1). Drops all
   but every [stride]-th bar within the trailing [window] bars ending at (and
   including) [as_of]'s bar, always keeping the very last (as_of) bar — whose
   close/high are bumped, mirroring the SNSE incident's anomalous spike bar on
   an otherwise-dead feed. The bars BEFORE the window are left fully dense, so
   this simulates a real "long healthy history, sparse recent zombie tail"
   series rather than a globally-thin one. Requires [as_of] to be present in
   [bars] (the synthetic generator emits one bar per weekday). *)
let _sparsify_tail bars ~as_of ~window ~stride : Types.Daily_price.t list =
  match
    List.findi bars ~f:(fun _ (b : Types.Daily_price.t) ->
        Date.equal b.date as_of)
  with
  | None -> bars
  | Some (idx, _) ->
      let window_start = max 0 (idx - window + 1) in
      let before = List.take bars window_start in
      let tail =
        List.sub bars ~pos:window_start ~len:(idx - window_start + 1)
      in
      let last_i = List.length tail - 1 in
      let kept =
        List.filteri tail ~f:(fun i _ -> i mod stride = 0 || i = last_i)
      in
      let spike (b : Types.Daily_price.t) =
        {
          b with
          close_price = b.close_price *. 1.3;
          adjusted_close = b.adjusted_close *. 1.3;
          high_price = b.high_price *. 1.35;
        }
      in
      let n_kept = List.length kept in
      let spiked =
        List.mapi kept ~f:(fun i b -> if i = n_kept - 1 then spike b else b)
      in
      before @ spiked

(* 15-trading-day sparse tail ending at [_as_of], stride 3 -> 6 bars present in
   the window (the "6 bars in ~15 trading days" SNSE shape), dense history
   before it. Only AAPL's tail is sparsified; the index stays fully dense
   (the macro gate is not this gate's concern). *)
let _sparse_tail_bar_reader () =
  Bar_reader.of_in_memory_bars
    [
      ( "AAPL",
        _sparsify_tail
          (_bars_for ~syn_config:_syn_config "AAPL")
          ~as_of:_as_of ~window:15 ~stride:3 );
      (_index_symbol, _bars_for ~syn_config:_syn_config _index_symbol);
    ]

let _inputs_at ~as_of ~bar_reader ~ticker_sectors : Generator.inputs =
  {
    config =
      Weinstein_strategy.default_config
        ~universe:(List.map ticker_sectors ~f:fst)
        ~index_symbol:_index_symbol;
    system_version = _system_version;
    as_of;
    bar_reader;
    ticker_sectors;
    live_portfolio =
      {
        Weinstein_snapshot_gen.Live_portfolio.cash = 100_000.0;
        as_of;
        positions = [];
      };
    portfolio_is_placeholder = true;
    breadth = Weinstein_snapshot_gen.Snapshot_macro.no_breadth;
  }

(* [_inputs_at] with the resistance-v2 overhead-supply score DISARMED
   ([overhead_supply = None]) — the explicit escape hatch that reverts the
   live display to the v1 binary grade after the 2026-07-23 bundle promotion
   armed it by default. *)
let _disarmed_inputs ~as_of ~bar_reader ~ticker_sectors : Generator.inputs =
  let base = _inputs_at ~as_of ~bar_reader ~ticker_sectors in
  { base with config = { base.config with overhead_supply = None } }

let _inputs ~bar_reader ~ticker_sectors : Generator.inputs =
  _inputs_at ~as_of:_as_of ~bar_reader ~ticker_sectors

let _generate ~bar_reader ~ticker_sectors =
  Generator.generate (_inputs ~bar_reader ~ticker_sectors)

(* The assembled snapshot stamps the requested metadata regardless of data. *)
let test_metadata_stamped _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that snap
    (all_of
       [
         field
           (fun (s : Weekly_snapshot.t) -> s.schema_version)
           (equal_to Weekly_snapshot.current_schema_version);
         field
           (fun (s : Weekly_snapshot.t) -> s.system_version)
           (equal_to _system_version);
         field (fun (s : Weekly_snapshot.t) -> s.date) (equal_to _as_of);
         field (fun (s : Weekly_snapshot.t) -> s.held_positions) (size_is 0);
       ])

(* With a live portfolio holding AAPL, the generator prices it into a held row
   (shares + current price + unrealized %) AND excludes it from the candidate
   output (held tickers are not re-recommended). *)
let test_live_portfolio_populates_held _ =
  let position : Weinstein_snapshot_gen.Live_portfolio.position =
    {
      symbol = "AAPL";
      shares = 10;
      entry_price = 150.0;
      entry_date = Date.of_string "2022-01-03";
      stop_price = 140.0;
      stop_state = None;
    }
  in
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let inputs =
    {
      base with
      live_portfolio =
        {
          Weinstein_snapshot_gen.Live_portfolio.cash = 50_000.0;
          as_of = _as_of;
          positions = [ position ];
        };
      portfolio_is_placeholder = false;
    }
  in
  let snap = Generator.generate inputs in
  assert_that snap
    (all_of
       [
         field
           (fun (s : Weekly_snapshot.t) -> s.held_positions)
           (elements_are
              [
                all_of
                  [
                    field
                      (fun (h : Weekly_snapshot.held_position) -> h.symbol)
                      (equal_to "AAPL");
                    field
                      (fun (h : Weekly_snapshot.held_position) -> h.shares)
                      (equal_to 10);
                    field
                      (fun (h : Weekly_snapshot.held_position) ->
                        h.current_price)
                      (gt (module Float_ord) 0.0);
                  ];
              ]);
         field
           (fun (s : Weekly_snapshot.t) ->
             List.count s.long_candidates ~f:(fun c ->
                 String.equal c.symbol "AAPL"))
           (equal_to 0);
       ])

(* No-resident-bars graceful degradation for a held position (CP4 pin): a held
   symbol ABSENT from the bar reader must fall back to its entry price (zero
   unrealized) and carry no recomputed stop, per the documented fallbacks in
   [_current_price] / [_unrealized_pct] / [_recommended_stop]. *)
let test_held_without_bars_degrades_gracefully _ =
  let position : Weinstein_snapshot_gen.Live_portfolio.position =
    {
      symbol = "GHOST";
      shares = 7;
      entry_price = 42.0;
      entry_date = Date.of_string "2022-01-03";
      stop_price = 40.0;
      stop_state = None;
    }
  in
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let inputs =
    {
      base with
      live_portfolio =
        {
          Weinstein_snapshot_gen.Live_portfolio.cash = 50_000.0;
          as_of = _as_of;
          positions = [ position ];
        };
      portfolio_is_placeholder = false;
    }
  in
  let snap = Generator.generate inputs in
  assert_that snap
    (field
       (fun (s : Weekly_snapshot.t) -> s.held_positions)
       (elements_are
          [
            all_of
              [
                field
                  (fun (h : Weekly_snapshot.held_position) -> h.symbol)
                  (equal_to "GHOST");
                field
                  (fun (h : Weekly_snapshot.held_position) -> h.current_price)
                  (float_equal 42.0);
                field
                  (fun (h : Weekly_snapshot.held_position) -> h.unrealized_pct)
                  (float_equal 0.0);
                field
                  (fun (h : Weekly_snapshot.held_position) ->
                    h.recommended_stop)
                  is_none;
              ];
          ]))

(* The breakout AAPL surfaces as a ranked long candidate with a populated
   entry / score / rationale (T4: domain outcome, not just "no error"). *)
let test_breakout_is_long_candidate _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let aapl =
    List.find (snap : Weekly_snapshot.t).long_candidates
      ~f:(fun (c : Weekly_snapshot.candidate) -> String.equal c.symbol "AAPL")
  in
  assert_that aapl
    (is_some_and
       (all_of
          [
            field
              (fun (c : Weekly_snapshot.candidate) -> c.symbol)
              (equal_to "AAPL");
            field
              (fun (c : Weekly_snapshot.candidate) -> c.entry)
              (gt (module Float_ord) 0.0);
            field
              (fun (c : Weekly_snapshot.candidate) -> c.score)
              (gt (module Float_ord) 0.0);
            field
              (fun (c : Weekly_snapshot.candidate) -> String.length c.rationale)
              (gt (module Int_ord) 0);
          ]))

(* The long stop sits below the entry (the Weinstein long-stop invariant).
   Asserted on the [entry - stop] projection so the relation is one matcher. *)
let test_breakout_stop_below_entry _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let entry_minus_stop =
    List.find (snap : Weekly_snapshot.t).long_candidates
      ~f:(fun (c : Weekly_snapshot.candidate) -> String.equal c.symbol "AAPL")
    |> Option.map ~f:(fun (c : Weekly_snapshot.candidate) -> c.entry -. c.stop)
  in
  assert_that entry_minus_stop (is_some_and (gt (module Float_ord) 0.0))

(* Issue #2084 Finding 2: on the default breakout fixture, AAPL's basing noise
   (+/-2%, [_breakout_basing_noise] in [Synthetic_source]) never reaches the
   8% [min_correction_pct] threshold, so no qualifying support floor exists in
   the daily lookback window -> the generator's overlay falls back. But that
   fallback value is NOT the screener's raw fixed-8% proxy
   ([entry * (1 - 0.08)] = [entry * 0.92]) -- it is
   [Weinstein_stops.compute_initial_stop_with_floor]'s OWN fallback formula
   ([entry * initial_stop_buffer], then the state machine's
   [min_correction_pct / 2] haircut and round-number nudge), using the SAME
   config the live strategy's real entry path applies. This pins that the
   generator's overlay actually ran, not a no-op pass-through of
   [Screener.scored_candidate.suggested_stop].

   Mutation check: removing the [_overlay_entry_stop] call from
   [generate] (or replacing it with [Fn.id]) makes [c.stop] equal exactly
   [c.entry *. 0.92] and [is_structural_and_stop_diverges] below goes red. *)
let test_fallback_stop_differs_from_screener_flat_proxy _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let aapl =
    List.find (snap : Weekly_snapshot.t).long_candidates
      ~f:(fun (c : Weekly_snapshot.candidate) -> String.equal c.symbol "AAPL")
  in
  assert_that aapl
    (is_some_and
       (all_of
          [
            field
              (fun (c : Weekly_snapshot.candidate) -> c.stop_is_structural)
              (equal_to false);
            field
              (fun (c : Weekly_snapshot.candidate) ->
                Float.abs ((c.stop -. (c.entry *. 0.92)) /. c.entry))
              (gt (module Float_ord) 0.01);
          ]))

(* Issue #2084 Finding 2 (sizing consequence): [sized_risk_amount] must be
   computed from the DISPLAYED (post-overlay) stop, not the screener's
   pre-overlay proxy. If a wiring-order bug applied sizing BEFORE the overlay
   (or overlaid AFTER sizing ran), [sized_risk_amount] would reflect a
   DIFFERENT stop distance than the one [c.stop] displays, and this equality
   would fail.

   Mutation check: swap the [|>] pipe order in [generate] so
   [_size_long] runs before [_overlay_entry_stop] -- [sized_risk_amount]
   is then computed from the screener's pre-overlay [suggested_stop], while
   [c.stop] displays the post-overlay value; the two diverge and this test
   goes red.

   [entry_extension_max_pct] is pinned to [0.0] so the property under test is
   the OVERLAY ORDER alone. Since the 2026-08-26 fill-model flip (#2405) the
   default is [2.0], which reconciles the candidate and re-anchors sizing on
   the capped entry rather than [c.entry] — a real and intended behaviour, but
   a second moving part this equality was never meant to measure. The armed-cap
   sizing contract is pinned separately by
   [test_long_candidate_reconciled_and_sized_on_the_cap]. *)
let test_sizing_uses_overlaid_stop_distance _ =
  let base =
    _inputs ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let snap =
    Generator.generate
      { base with config = { base.config with entry_extension_max_pct = 0.0 } }
  in
  let aapl =
    List.find (snap : Weekly_snapshot.t).long_candidates
      ~f:(fun (c : Weekly_snapshot.candidate) -> String.equal c.symbol "AAPL")
  in
  assert_that aapl
    (is_some_and
       (all_of
          [
            field
              (fun (c : Weekly_snapshot.candidate) -> c.sized_shares)
              (gt (module Int_ord) 0);
            field
              (fun (c : Weekly_snapshot.candidate) ->
                Float.abs
                  (c.sized_risk_amount
                  -. Float.of_int c.sized_shares
                     *. Float.abs (c.entry -. c.stop)))
              (float_equal ~epsilon:0.01 0.0);
          ]))

(* Regression for the prior_stage-chaining fix. The SAME breakout AAPL, screened
   ~6 weeks later (2022-10-07) is Stage2 w6 under the corrected chained
   classification, so the <=4-week early-breakout gate rightly rejects it — it is
   NOT a long candidate. Before the fix (prior_stage:None reset weeks_advancing
   to ~1) this stale advancer was wrongly surfaced as a fresh pick. See
   [dev/notes/live-generator-prior-stage-bug-2026-07-01.md].

   Pins the staleness gate alone, so virgin-crossing re-admission is off: the
   synthetic AAPL trends into new highs, and the record config (re-admission
   on) admits it through the virgin arm, in the report and the backtest alike
   (test_stale_breakout_readmitted_like_backtest). *)
let _stale_as_of = Date.of_string "2022-10-07"

let _stale_inputs ~virgin_crossing_readmission =
  let base =
    _inputs_at ~as_of:_stale_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  { base with config = { base.config with virgin_crossing_readmission } }

let test_stale_breakout_not_admitted _ =
  let snap =
    Generator.generate (_stale_inputs ~virgin_crossing_readmission:false)
  in
  let aapl =
    List.find (snap : Weekly_snapshot.t).long_candidates
      ~f:(fun (c : Weekly_snapshot.candidate) -> String.equal c.symbol "AAPL")
  in
  assert_that aapl is_none

(* The macro context carries a known regime label and a confidence in [0, 1].
   The regime is matched against the closed set of known labels via [matching]
   (rather than a boolean predicate), per .claude/rules/test-patterns.md. The
   trending index here screens [Bullish] or [Neutral]; the exact value is
   data-dependent, so this test only pins "a known label". The bearish test
   below pins the exact [Bearish] value. *)
let test_macro_context_present _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that (snap : Weekly_snapshot.t).macro
    (all_of
       [
         field
           (fun (m : Weekly_snapshot.macro_context) -> m.regime)
           (matching ~msg:"regime is one of Bullish / Bearish / Neutral"
              (fun r ->
                if
                  List.mem
                    [ "Bullish"; "Bearish"; "Neutral" ]
                    r ~equal:String.equal
                then Some ()
                else None)
              (equal_to ()));
         field
           (fun (m : Weekly_snapshot.macro_context) -> m.score)
           (is_between (module Float_ord) ~low:0.0 ~high:1.0);
       ])

(* C2 (macro gate): a bearish-macro tape blocks every long candidate, even when
   an individual symbol (AAPL) is still breaking out. The macro regime must read
   [Bearish]. weinstein-book-reference.md §Macro Analysis: a bearish tape blocks
   all buys (the macro gate is unconditional). *)
let test_bearish_macro_blocks_longs _ =
  let snap =
    _generate ~bar_reader:(_bearish_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that snap
    (all_of
       [
         field
           (fun (s : Weekly_snapshot.t) -> s.macro.regime)
           (equal_to "Bearish");
         field (fun (s : Weekly_snapshot.t) -> s.long_candidates) is_empty;
       ])

(* ---- Sparse-tail eligibility gate (issue #2083 fix 1) ---- *)

let _sparse_tail_inputs ~sparse_tail_min_bars ~sparse_tail_window_trading_days :
    Generator.inputs =
  let base =
    _inputs_at ~as_of:_as_of
      ~bar_reader:(_sparse_tail_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  {
    base with
    config =
      { base.config with sparse_tail_min_bars; sparse_tail_window_trading_days };
  }

let _is_aapl_long_candidate (snap : Weekly_snapshot.t) =
  List.count snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      String.equal c.symbol "AAPL")

(* R1 (experiment-flag-discipline): [Weinstein_strategy.default_config] itself
   — not just an explicit override — carries the gate disabled. This is the
   config every caller gets unless it opts into
   [dev/weekly-picks/live-config-overrides.sexp] or an equivalent overlay. *)
let test_default_config_has_gate_disabled _ =
  let inputs =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that inputs.config
    (all_of
       [
         field
           (fun (c : Weinstein_strategy.config) -> c.sparse_tail_min_bars)
           (equal_to 0);
         field
           (fun (c : Weinstein_strategy.config) ->
             c.sparse_tail_window_trading_days)
           (equal_to 0);
       ])

(* Default (disabled, [sparse_tail_min_bars = 0] / [..window_trading_days = 0])
   is an EXACT no-op (experiment-flag-discipline R1): on a fixture whose tail
   is sparse enough to be dropped if the gate were armed, AAPL still surfaces
   as a long candidate exactly as the un-sparsified breakout fixture does, and
   no warning is emitted. *)
let test_default_disabled_gate_is_bit_identical _ =
  let snap =
    Generator.generate
      (_sparse_tail_inputs ~sparse_tail_min_bars:0
         ~sparse_tail_window_trading_days:0)
  in
  assert_that snap
    (all_of
       [
         field _is_aapl_long_candidate (equal_to 1);
         field (fun (s : Weekly_snapshot.t) -> s.warnings) is_empty;
       ])

(* Armed + sparse tail: with the same fixture, arming the gate at (min_bars=10,
   window=15) — the exact values [dev/weekly-picks/live-config-overrides.sexp]
   uses — drops AAPL from candidate consideration and surfaces a warning
   naming it. This is the direct regression test for issue #2083: without this
   gate AAPL (standing in for SNSE) would have been picked off its sparse,
   spike-laden tail. *)
let test_armed_sparse_tail_drops_candidate_and_warns _ =
  let snap =
    Generator.generate
      (_sparse_tail_inputs ~sparse_tail_min_bars:10
         ~sparse_tail_window_trading_days:15)
  in
  assert_that snap
    (all_of
       [
         field _is_aapl_long_candidate (equal_to 0);
         field
           (fun (s : Weekly_snapshot.t) -> s.warnings)
           (elements_are
              [
                matching ~msg:"warning names AAPL"
                  (fun w ->
                    if String.is_substring w ~substring:"AAPL" then Some ()
                    else None)
                  (equal_to ());
              ]);
       ])

(* Armed + DENSE tail: the same (min_bars=10, window=15) arming, but on the
   unmodified (fully dense) breakout fixture, still retains AAPL as a long
   candidate — proving the gate is not just dropping everything once armed. *)
let test_armed_dense_tail_retains_candidate _ =
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let inputs =
    {
      base with
      config =
        {
          base.config with
          sparse_tail_min_bars = 10;
          sparse_tail_window_trading_days = 15;
        };
    }
  in
  let snap = Generator.generate inputs in
  assert_that snap
    (all_of
       [
         field _is_aapl_long_candidate (equal_to 1);
         field (fun (s : Weekly_snapshot.t) -> s.warnings) is_empty;
       ])

(* ---- ADV-participation cap (issue #3681) ---- *)

(* The breakout fixture generated with [max_entry_adv_participation = cap]
   against a live account holding [cash]. *)
let _participation_snap ~cash ~cap =
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let liquidity_config =
    { base.config.liquidity_config with max_entry_adv_participation = cap }
  in
  Generator.generate
    {
      base with
      config = { base.config with liquidity_config };
      live_portfolio = { base.live_portfolio with cash };
    }

(* AAPL's sized dollars at a $100k account, uncapped. *)
let _aapl_sized_at_100k () =
  (_participation_snap ~cash:100_000.0 ~cap:None).long_candidates
  |> List.find_map_exn ~f:(fun (c : Weekly_snapshot.candidate) ->
      Option.some_if (String.equal c.symbol "AAPL") c.sized_position_value)

(* Pinned at the [generate] seam: the cap is set at twice the share of ADV
   AAPL's position takes at a $100k account. The position is sized against the
   live account ([live_portfolio.cash], the [--portfolio] input), so at $100k
   AAPL is kept with no warning, and at $1M (a ~10x position, same stock and
   ADV) it is dropped with a warning naming it.

   Mutation checks: replacing the [Participation_gate.partition] call in
   [Candidate_gates.apply] with [(longs, [])] keeps AAPL at $1M with no
   warning; sizing the cap check off anything but the sized position (e.g. a
   fixed size) makes the two accounts agree. Either turns this test red. *)
let test_participation_cap_scales_with_live_account _ =
  let adv =
    Option.value_exn
      (Weinstein_strategy.Entry_liquidity_gate.dollar_adv_for
         ~config:Weinstein_strategy.Liquidity_config.default_config
         ~bar_reader:(_breakout_bar_reader ()) ~current_date:_as_of "AAPL")
  in
  let cap = Some (2.0 *. _aapl_sized_at_100k () /. adv) in
  let kept_and_warnings cash =
    let snap = _participation_snap ~cash ~cap in
    (_is_aapl_long_candidate snap, snap.warnings)
  in
  assert_that
    (kept_and_warnings 100_000.0, kept_and_warnings 1_000_000.0)
    (pair
       (equal_to (1, []))
       (pair (equal_to 0)
          (elements_are
             [
               matching ~msg:"warning names AAPL and the participation cap"
                 (fun w ->
                   Option.some_if
                     (String.is_substring w ~substring:"AAPL"
                     && String.is_substring w
                          ~substring:"max_entry_adv_participation")
                     ())
                 (equal_to ());
             ])))

(* ---- Spike-bar data-suspect flag (issue #2083 fix 3) ---- *)

(* The spike fixture is [_sparse_tail_bar_reader]'s series: its LAST bar's close
   is bumped 1.3x (see [_sparsify_tail]'s [spike]) relative to a prior bar three
   trading days earlier, so the last-bar move vs the prior RESIDENT bar is well
   above 30% — the SNSE shape. The sparse-tail gate stays DISABLED here (both
   its fields keep their [0] default), so nothing is dropped and this fixture
   isolates the spike flag: existing
   [test_default_disabled_gate_is_bit_identical] already pins that AAPL is a
   long candidate on it. *)
let _spike_inputs ~spike_bar_threshold_pct : Generator.inputs =
  let base =
    _inputs_at ~as_of:_as_of
      ~bar_reader:(_sparse_tail_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  { base with config = { base.config with spike_bar_threshold_pct } }

(* [(kept?, flagged?)] for AAPL in a generated snapshot: the count of AAPL long
   candidates (1 = kept, 0 = dropped) and whether it carries [data_suspect]. *)
let _aapl_data_suspect (snap : Weekly_snapshot.t) =
  List.find snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      String.equal c.symbol "AAPL")
  |> Option.value_map ~default:false ~f:(fun (c : Weekly_snapshot.candidate) ->
      c.data_suspect)

(* R1 (experiment-flag-discipline): [Weinstein_strategy.default_config] carries
   the spike flag disabled ([spike_bar_threshold_pct = 0.0]) — the config every
   caller gets unless it opts into an overlay. *)
let test_default_config_has_spike_flag_disabled _ =
  let inputs =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that inputs.config
    (field
       (fun (c : Weinstein_strategy.config) -> c.spike_bar_threshold_pct)
       (float_equal 0.0))

(* Default (disabled, [spike_bar_threshold_pct = 0.0]) is an EXACT no-op (R1):
   on a fixture whose last bar IS a 30% spike, AAPL surfaces as an unflagged
   long candidate and no warning is emitted. *)
let test_disabled_spike_flag_is_bit_identical _ =
  let snap = Generator.generate (_spike_inputs ~spike_bar_threshold_pct:0.0) in
  assert_that snap
    (all_of
       [
         field _is_aapl_long_candidate (equal_to 1);
         field _aapl_data_suspect (equal_to false);
         field (fun (s : Weekly_snapshot.t) -> s.warnings) is_empty;
       ])

(* Armed + spiked last bar, pinned at the [generate] SEAM (not at the
   {!Spike_bar_gate.check} primitive): arming the flag at 8% on the spike
   fixture FLAGS AAPL — it is still a ranked long candidate (flag, do not drop:
   count stays 1, unlike the sparse-tail gate) but carries
   [data_suspect = true], and a warning line naming it is surfaced.

   Mutation checks (each turns THIS test red and no other):
   - Deleting the LONG [flag_spikes] call from [_build_candidates] (i.e.
     [let longs, long_warnings = (longs, [])]): [data_suspect] stays [false] and
     [warnings] is empty. (The SHORT call is pinned separately by
     [test_armed_spike_flags_short_candidate_and_warns].)
   - Passing [~threshold_pct:0.0] (the disabled value) instead of
     [inputs.config.spike_bar_threshold_pct] to [Spike_bar_gate.flag_candidates]
     in [_build_candidates]: same two failures.
   - Dropping instead of flagging (filtering out suspects): the count matcher
     goes from 1 to 0. *)
let test_armed_spike_flags_candidate_and_warns _ =
  let snap = Generator.generate (_spike_inputs ~spike_bar_threshold_pct:8.0) in
  assert_that snap
    (all_of
       [
         field _is_aapl_long_candidate (equal_to 1);
         field _aapl_data_suspect (equal_to true);
         field
           (fun (s : Weekly_snapshot.t) -> s.warnings)
           (elements_are
              [
                matching ~msg:"warning names AAPL and says it was kept"
                  (fun w ->
                    if
                      String.is_substring w ~substring:"AAPL"
                      && String.is_substring w ~substring:"kept"
                    then Some ()
                    else None)
                  (equal_to ());
              ]);
       ])

(* Armed + NO spike: the same 8% arming on the unmodified (dense, smoothly
   advancing) breakout fixture leaves AAPL unflagged with no warning — proving
   the flag is not marking every candidate once armed. *)
let test_armed_quiet_series_leaves_candidate_clean _ =
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let snap =
    Generator.generate
      { base with config = { base.config with spike_bar_threshold_pct = 8.0 } }
  in
  assert_that snap
    (all_of
       [
         field _is_aapl_long_candidate (equal_to 1);
         field _aapl_data_suspect (equal_to false);
         field (fun (s : Weekly_snapshot.t) -> s.warnings) is_empty;
       ])

(* A second breakout name with the SAME pattern as AAPL's, whose series is left
   untouched (dense, no spike bar). Pairing it with the spiked AAPL gives the
   flagging pass a TWO-candidate list — the shape needed to pin
   {!Spike_bar_gate.flag_candidates}'s "same length and order ... rank, entry,
   stop and sizing untouched" contract, which a single-candidate list satisfies
   trivially. *)
let _quiet_long_symbol = "MSFT"

let _quiet_long_syn_config : Synthetic_source.config =
  {
    _syn_config with
    symbols =
      [
        ( _quiet_long_symbol,
          Breakout
            {
              base_price = 150.0;
              base_weeks = 40;
              weekly_gain_pct = 0.02;
              breakout_volume_mult = 3.0;
              base_volume = 50_000_000;
            } );
      ];
  }

(* The spike fixture's AAPL (sparsified tail, spiked last bar) plus the quiet
   MSFT and the trending index. *)
let _two_long_bar_reader () =
  Bar_reader.of_in_memory_bars
    [
      ( "AAPL",
        _sparsify_tail
          (_bars_for ~syn_config:_syn_config "AAPL")
          ~as_of:_as_of ~window:15 ~stride:3 );
      ( _quiet_long_symbol,
        _bars_for ~syn_config:_quiet_long_syn_config _quiet_long_symbol );
      (_index_symbol, _bars_for ~syn_config:_syn_config _index_symbol);
    ]

let _two_long_inputs ~spike_bar_threshold_pct : Generator.inputs =
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_two_long_bar_reader ())
      ~ticker_sectors:
        [
          ("AAPL", "Information Technology");
          (_quiet_long_symbol, "Information Technology");
        ]
  in
  { base with config = { base.config with spike_bar_threshold_pct } }

let _long_symbols (snap : Weekly_snapshot.t) =
  List.map snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      c.symbol)

let _quiet_long_row (snap : Weekly_snapshot.t) =
  List.find snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      String.equal c.symbol _quiet_long_symbol)

(* The quiet row, or a hard test failure — so a fixture regression that stopped
   admitting MSFT surfaces as a failure rather than silently making the
   two-candidate assertions vacuous. *)
let _quiet_long_row_exn snap =
  match _quiet_long_row snap with
  | Some c -> c
  | None -> assert_failure "fixture regression: MSFT is not a long candidate"

(* CP4: the flagging pass is "flag, do not drop" for the WHOLE list, not just
   for the one suspect row. On a two-candidate list where only AAPL spikes,
   arming the flag at 8% leaves the candidate list the same LENGTH and ORDER as
   the disabled run, marks exactly ONE row suspect, and leaves the non-spiking
   MSFT row byte-identical to its disabled-run self (rank position, entry, stop,
   sizing and all). A pass that dropped, reordered or re-decorated rows — or one
   that flagged indiscriminately — fails one of the three matchers. *)
let test_armed_spike_leaves_other_candidates_untouched _ =
  let disabled =
    Generator.generate (_two_long_inputs ~spike_bar_threshold_pct:0.0)
  in
  let armed =
    Generator.generate (_two_long_inputs ~spike_bar_threshold_pct:8.0)
  in
  let quiet_before = _quiet_long_row_exn disabled in
  assert_that armed
    (all_of
       [
         field (fun (s : Weekly_snapshot.t) -> s.long_candidates) (size_is 2);
         field _long_symbols (equal_to (_long_symbols disabled));
         field
           (fun (s : Weekly_snapshot.t) ->
             List.count s.long_candidates
               ~f:(fun (c : Weekly_snapshot.candidate) -> c.data_suspect))
           (equal_to 1);
         field _quiet_long_row (is_some_and (equal_to quiet_before));
       ])

(* Five names on the same bars, so they score the same and only the tie draw
   orders them. *)
let _tied_symbols = [ "TIEA"; "TIEB"; "TIEC"; "TIED"; "TIEE" ]

let _tied_inputs ~as_of : Generator.inputs =
  let tied_bars =
    _bars_for ~syn_config:_quiet_long_syn_config _quiet_long_symbol
  in
  _inputs_at ~as_of
    ~bar_reader:
      (Bar_reader.of_in_memory_bars
         ((_index_symbol, _bars_for ~syn_config:_syn_config _index_symbol)
         :: List.map _tied_symbols ~f:(fun s -> (s, tied_bars))))
    ~ticker_sectors:
      (List.map _tied_symbols ~f:(fun s -> (s, "Information Technology")))

let _tied_by_draw ?as_of ~tiebreak_seed () =
  List.sort _tied_symbols
    ~compare:
      (Comparable.lift Int.compare
         ~f:(Screener.seeded_tiebreak_key ~tiebreak_seed ?as_of))

(* The strategy draws ties from seed, screen date and ticker. The list must make
   the same draw, or its top-N cut keeps different names from the backtest's. *)
let test_ties_are_drawn_with_the_screen_date _ =
  let inputs = _tied_inputs ~as_of:_as_of in
  let tiebreak_seed = inputs.config.screening_config.tiebreak_seed in
  let dated = _tied_by_draw ~as_of:_as_of ~tiebreak_seed () in
  assert_that (_tied_by_draw ~tiebreak_seed ()) (not_ (equal_to dated));
  assert_that (_long_symbols (Generator.generate inputs)) (equal_to dated)

(* A configured sector fund with no bars is named in the list the user reads,
   not only skipped (issue #3941). *)
let test_missing_sector_fund_reaches_warnings _ =
  let base =
    _inputs ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let inputs =
    {
      base with
      config = { base.config with sector_etfs = [ ("XLE", "Energy") ] };
    }
  in
  assert_that (Generator.generate inputs).warnings
    (elements_are
       [
         matching ~msg:"warning names XLE and Energy"
           (fun w ->
             Option.some_if
               (String.is_prefix w ~prefix:"XLE: no bars"
               && String.is_substring w ~substring:"Energy sector")
               ())
           (equal_to ());
       ])

(* AAPL's [resistance_grade] display string from a generated snapshot. *)
let _aapl_resistance_grade (snap : Weekly_snapshot.t) : string option =
  List.find snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      String.equal c.symbol "AAPL")
  |> Option.bind ~f:(fun (c : Weekly_snapshot.candidate) -> c.resistance_grade)

(* Default (overhead_supply armed by the 2026-07-23 bundle promotion): the
   live generator computes a real sketch from the bar history, so the resistance
   grade renders the v2 sketch-derived form "<quality> (<score>)" — the
   continuous score alongside the letter grade (score/display split, §D5). This
   is the user-visible live-review change the promotion intends. *)
let test_default_resistance_grade_is_v2 _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that
    (_aapl_resistance_grade snap)
    (is_some_and
       (matching ~msg:"v2 grade renders a parenthesized continuous score"
          (fun grade ->
            if String.is_substring grade ~substring:" (" then Some () else None)
          (equal_to ())))

(* Disarmed escape hatch ([overhead_supply = None]): the resistance grade
   degrades to the v1 binary quality label (e.g. "Virgin_territory") — no
   continuous score suffix. The "(" of the v2 "Grade (0.NN)" form is absent, so
   the display is byte-identical to the pre-promotion v1 grade. Pins the
   graceful-degradation fallback (consequence 2b of the bundle promotion). *)
let test_disarmed_resistance_grade_is_v1 _ =
  let snap =
    Generator.generate
      (_disarmed_inputs ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
         ~ticker_sectors:[ ("AAPL", "Information Technology") ])
  in
  assert_that
    (_aapl_resistance_grade snap)
    (is_some_and
       (matching ~msg:"v1 grade carries no continuous score suffix"
          (fun grade ->
            if String.is_substring grade ~substring:"(" then None else Some ())
          (equal_to ())))

(* The displayed grade carries no module-qualified prefix. The derived
   [@@deriving show] printer emits "Weinstein_types.<Constructor>"; the display
   path strips it so the reader sees the bare quality label (P1 #2050
   follow-up). Applies to both v2 and v1 grade strings — both route through
   [_overhead_quality_label]. *)
let test_resistance_grade_has_no_module_prefix _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that
    (_aapl_resistance_grade snap)
    (is_some_and
       (matching ~msg:"grade must not carry a module-qualified prefix"
          (fun grade ->
            if String.is_substring grade ~substring:"Weinstein_types." then None
            else Some ())
          (equal_to ())))

(* The snapshot survives a writer -> reader round-trip unchanged. *)
let test_round_trips _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let parsed = Snapshot_reader.parse (Snapshot_writer.serialize snap) in
  assert_that parsed (is_ok_and_holds (equal_to snap))

(* An empty bar reader yields a well-formed snapshot with no candidates — the
   fail-soft "no data" surface (mirrors the strategy's degrade behaviour). *)
let test_empty_universe_no_candidates _ =
  let snap =
    _generate ~bar_reader:(Bar_reader.empty ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that snap
    (all_of
       [
         field (fun (s : Weekly_snapshot.t) -> s.long_candidates) (size_is 0);
         field (fun (s : Weekly_snapshot.t) -> s.short_candidates) (size_is 0);
         field
           (fun (s : Weekly_snapshot.t) -> s.system_version)
           (equal_to _system_version);
       ])

(* ------------------------------------------------------------------ *)
(* Short-side candidate fixture (generate-seam overlay wiring)          *)
(* ------------------------------------------------------------------ *)

let _short_symbol = "SHRT"

(* SHRT starts LATER than the index (which runs from 2022-01-01) so that at
   [_as_of] only ~33 weekly bars exist: its 30-week MA has just become
   computable and has only just turned down, leaving the stock in EARLY Stage 4
   ([weeks_declining = 3]) — the window
   [Stock_analysis.is_breakdown_candidate] admits as a breakdown setup. Starting
   4 weeks earlier ages it past the <=4-week window and no short candidate is
   produced; starting 4 weeks later leaves no MA at all. *)
let _short_start_date = Date.of_string "2022-02-01"

let _short_syn_config : Synthetic_source.config =
  {
    start_date = _short_start_date;
    symbols =
      [
        ( _short_symbol,
          Declining
            { start_price = 300.0; weekly_loss_pct = 0.04; volume = 20_000_000 }
        );
      ];
  }

(* Counter-rally spliced onto SHRT's final bars: 9 bars at +3%/bar is a ~30%
   rally off the trough, comfortably clearing the 8% [min_correction_pct] the
   short-side support-floor primitive requires. It is also tall enough that the
   stop placed above the rally high sits ABOVE the breakdown entry E (~$90),
   while the last close stays below E: a smaller rally (the +1.5%/bar this
   fixture used before #3747) put the stop ~$81, below a short's entry, which
   [Record_skip_gate] rightly skips as "stop on wrong side of entry". *)
let _rally_bars = 9
let _rally_daily_gain = 0.03

(* Volume expansion on the breakdown leg (the 15 bars ending at the trough), so
   the weekly volume ratio reads [Strong] and the short candidate clears the
   default grade-C score floor. Weinstein does not require volume on a
   breakdown, but it is the strongest confirmation when present. *)
let _breakdown_volume_bars = 15
let _breakdown_volume_mult = 3

let _reprice (b : Types.Daily_price.t) price =
  {
    b with
    open_price = price *. 0.995;
    high_price = price *. 1.01;
    low_price = price *. 0.99;
    close_price = price;
    adjusted_close = price;
  }

(* SHRT's daily bars: the synthetic decline truncated at [_as_of], with a volume
   spike on the final breakdown leg and its last [_rally_bars] bars re-priced
   into a counter-rally off the trough. The trough (the last bar of the pure
   decline) is then the lowest low of the 90-bar support-floor window, and the
   rally that follows it clears [min_correction_pct] — so
   [Support_floor.find_recent_level ~side:Short] finds a REAL resistance ceiling
   and the overlay reports [stop_is_structural = true]. *)
let _short_bars () =
  let bars =
    _bars_for ~syn_config:_short_syn_config _short_symbol
    |> List.filter ~f:(fun (b : Types.Daily_price.t) -> Date.(b.date <= _as_of))
  in
  let first_rally = List.length bars - _rally_bars in
  let trough =
    List.nth bars (first_rally - 1)
    |> Option.value_map ~default:0.0 ~f:(fun (b : Types.Daily_price.t) ->
        b.close_price)
  in
  List.mapi bars ~f:(fun i b ->
      if i < first_rally - _breakdown_volume_bars then b
      else if i < first_rally then
        { b with volume = b.volume * _breakdown_volume_mult }
      else
        _reprice b
          (trough
          *. ((1.0 +. _rally_daily_gain) ** Float.of_int (i - first_rally + 1))
          ))

(* The counter-rally high: the [as_of] bar's high, which is the maximum high
   after the trough and therefore the resistance ceiling the short-side
   support-floor primitive returns. *)
let _short_rally_high () =
  List.last (_short_bars ())
  |> Option.value_map ~default:0.0 ~f:(fun (b : Types.Daily_price.t) ->
      b.high_price)

(* SHRT plus the declining index, so the macro tape reads [Bearish] — the regime
   that unconditionally admits shorts. *)
let _short_bar_reader () =
  Bar_reader.of_in_memory_bars
    [
      (_short_symbol, _short_bars ());
      (_index_symbol, _bars_for ~syn_config:_bearish_syn_config _index_symbol);
    ]

(* Issue #2084 Finding 2, SHORT side, pinned at the [generate] SEAM (not at the
   [Entry_stop_overlay] primitive): a real short candidate produced by the
   screener cascade must carry the structural stop the short-side overlay
   computes, not the screener's flat [entry * (1 + short_stop_pct)] proxy.

   The two assertions are chosen so that BOTH mutations of the overlay turn this
   test red:

   - Dropping [_overlay_entry_stop] (bare
     [List.map result.short_candidates ~f:Snapshot_display.candidate_of_scored]):
     [stop_is_structural] stays [false] and [stop] becomes [entry * 1.08]
     (~$97 here, on the edge of the asserted band) — the first matcher fails.
   - Reading the candidate as [Long] instead of its own [side]: the long branch still finds
     a qualifying counter-move (so [stop_is_structural] stays [true]), but it
     returns the CORRECTION LOW rather than the rally high, placing the stop
     ~4% BELOW the trough instead of ~4% above the rally high — the band
     matcher fails.

   Weinstein §6.3: a short's initial stop sits above the prior counter-rally
   high. The band is [rally_high, rally_high * 1.10]: the primitive returns the
   rally high, [compute_initial_stop] adds [min_correction_pct / 2] (4%), and
   the round-number nudge moves it at most $0.125 further. *)
let test_short_candidate_overlay_applied_at_generate_seam _ =
  let rally_high = _short_rally_high () in
  let snap =
    _generate ~bar_reader:(_short_bar_reader ())
      ~ticker_sectors:[ (_short_symbol, "Information Technology") ]
  in
  let shrt =
    List.find (snap : Weekly_snapshot.t).short_candidates
      ~f:(fun (c : Weekly_snapshot.candidate) ->
        String.equal c.symbol _short_symbol)
  in
  assert_that shrt
    (is_some_and
       (all_of
          [
            field
              (fun (c : Weekly_snapshot.candidate) -> c.stop_is_structural)
              (equal_to true);
            field
              (fun (c : Weekly_snapshot.candidate) -> c.stop)
              (is_between
                 (module Float_ord)
                 ~low:rally_high ~high:(rally_high *. 1.10));
          ]))

(* ---- Record-would-skip section (issue #3726, PR 2) ---- *)

let _aapl_symbols (cands : Weekly_snapshot.candidate list) =
  List.filter_map cands ~f:(fun (c : Weekly_snapshot.candidate) ->
      Option.some_if (String.equal c.symbol "AAPL") c.symbol)

(* On the default config the breakout AAPL's walk-placed stop passes every
   gate: it stays in the sized list and the skip section is empty. *)
let test_default_config_skips_nothing _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that snap
    (all_of
       [
         field
           (fun (s : Weekly_snapshot.t) -> _aapl_symbols s.long_candidates)
           (elements_are [ equal_to "AAPL" ]);
         field (fun (s : Weekly_snapshot.t) -> s.record_would_skip) is_empty;
       ])

(* Wired through [generate] on the profile's config: with the width gate's
   threshold tightened to 0.1 % the same AAPL is a [Width Drop], so it leaves
   the sized list for the skip section, unsized, with the threshold quoted from
   the config. *)
let test_width_drop_moves_long_to_skip_section _ =
  let base =
    _inputs ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let config =
    {
      base.config with
      stops_config =
        { base.config.stops_config with max_stop_distance_pct = 0.001 };
    }
  in
  let snap = Generator.generate { base with config } in
  assert_that snap
    (all_of
       [
         field
           (fun (s : Weekly_snapshot.t) -> _aapl_symbols s.long_candidates)
           is_empty;
         field
           (fun (s : Weekly_snapshot.t) -> s.record_would_skip)
           (elements_are
              [
                all_of
                  [
                    field
                      (fun (k : Weekly_snapshot.screened_skip) -> k.symbol)
                      (equal_to "AAPL");
                    field
                      (fun (k : Weekly_snapshot.screened_skip) -> k.side)
                      (equal_to "long");
                    field
                      (fun (k : Weekly_snapshot.screened_skip) -> k.reason)
                      (equal_to "stop > 0.1% from entry");
                    field
                      (fun (k : Weekly_snapshot.screened_skip) ->
                        k.stop_distance_pct)
                      (gt (module Float_ord) 0.001);
                  ];
              ]);
       ])

(* The breakout AAPL's walk-placed stop is the fallback (see
   [test_fallback_stop_differs_from_screener_flat_proxy]), so under a profile
   that sets [require_structural_stop] the walk's [Lacks_structural_stop]
   moves it to the skip section with the fallback reason. *)
let test_fallback_stop_moves_long_to_skip_section _ =
  let base =
    _inputs ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let snap =
    Generator.generate
      { base with config = { base.config with require_structural_stop = true } }
  in
  assert_that snap
    (all_of
       [
         field
           (fun (s : Weekly_snapshot.t) -> _aapl_symbols s.long_candidates)
           is_empty;
         field
           (fun (s : Weekly_snapshot.t) ->
             List.map s.record_would_skip
               ~f:(fun (k : Weekly_snapshot.screened_skip) ->
                 (k.symbol, k.side, k.reason)))
           (elements_are [ equal_to ("AAPL", "long", "fallback stop") ]);
       ])

(* ---- Spike-bar flag, SHORT side (issue #2083 fix 3) ---- *)

(* SHRT's series with its LAST bar's close cut to 0.7x, so the last-bar move vs
   the prior bar is ~-30% — well above the 8% (absolute) arming below. The spike
   is DOWNWARD and leaves the bar's high alone so the counter-rally ceiling, and
   with it the short's stop, stay where [_short_bars] puts them (above entry,
   inside the width gate). An upward 1.3x bump (this fixture before #3747)
   lifted the high, and the stop above it landed ~39% from entry: a [Width Drop]
   the record would skip. The cut keeps SHRT below its falling 30-week MA, so it
   remains the early-Stage-4 breakdown candidate [_short_bars] was built to
   produce; only the spike flag's input changes. *)
let _short_spike_bars () =
  match List.rev (_short_bars ()) with
  | [] -> []
  | (last : Types.Daily_price.t) :: rest ->
      List.rev
        ({
           last with
           close_price = last.close_price *. 0.7;
           adjusted_close = last.adjusted_close *. 0.7;
           low_price = last.low_price *. 0.65;
         }
        :: rest)

let _short_spike_bar_reader () =
  Bar_reader.of_in_memory_bars
    [
      (_short_symbol, _short_spike_bars ());
      (_index_symbol, _bars_for ~syn_config:_bearish_syn_config _index_symbol);
    ]

let _short_spike_inputs ~spike_bar_threshold_pct : Generator.inputs =
  let base =
    _inputs_at ~as_of:_as_of
      ~bar_reader:(_short_spike_bar_reader ())
      ~ticker_sectors:[ (_short_symbol, "Information Technology") ]
  in
  { base with config = { base.config with spike_bar_threshold_pct } }

(* Number of SHRT rows among the snapshot's short candidates (1 = kept,
   0 = dropped) and the SHRT row itself, for the flag / immutability matchers. *)
let _shrt_short_count (snap : Weekly_snapshot.t) =
  List.count snap.short_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      String.equal c.symbol _short_symbol)

let _shrt_short_row (snap : Weekly_snapshot.t) =
  List.find snap.short_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      String.equal c.symbol _short_symbol)

(* CP1 / CP4, SHORT side, pinned at the [generate] SEAM: the .mli's "Applied to
   long and short candidates alike" claim. Arming the flag at 8% on a SHRT
   series whose last bar spikes ~30% FLAGS the short candidate — it is still a
   ranked short candidate (flag, do not drop: the count stays 1) but carries
   [data_suspect = true], and a warning naming SHRT and stating it was kept is
   surfaced.

   Mutation check (turns THIS test red and no other): replacing
   [let shorts, short_warnings = flag_spikes shorts] with [(shorts, [])] in
   [_build_candidates] — [data_suspect] stays [false] and the warning
   disappears. The long-side seam test cannot see that mutation, which is why
   this test exists. *)
let test_armed_spike_flags_short_candidate_and_warns _ =
  let snap =
    Generator.generate (_short_spike_inputs ~spike_bar_threshold_pct:8.0)
  in
  assert_that snap
    (all_of
       [
         field _shrt_short_count (equal_to 1);
         field _shrt_short_row
           (is_some_and
              (field
                 (fun (c : Weekly_snapshot.candidate) -> c.data_suspect)
                 (equal_to true)));
         field
           (fun (s : Weekly_snapshot.t) -> s.warnings)
           (elements_are
              [
                matching ~msg:"warning names SHRT and says it was kept"
                  (fun w ->
                    if
                      String.is_substring w ~substring:_short_symbol
                      && String.is_substring w ~substring:"kept"
                    then Some ()
                    else None)
                  (equal_to ());
              ]);
       ])

(* ---- Live rename detection (issue #2083 fix 2) ---- *)

(* Thin the trailing [window] bars to every [stride]-th (the last always kept).
   Unlike [_sparsify_tail] this applies NO spike: a rename fixture needs the
   predecessor's surviving prints to still track the successor's returns
   exactly, which a bumped last bar would destroy. *)
let _thin_tail bars ~as_of ~window ~stride : Types.Daily_price.t list =
  match
    List.findi bars ~f:(fun _ (b : Types.Daily_price.t) ->
        Date.equal b.date as_of)
  with
  | None -> bars
  | Some (idx, _) ->
      let window_start = max 0 (idx - window + 1) in
      let tail =
        List.sub bars ~pos:window_start ~len:(idx - window_start + 1)
      in
      let last_i = List.length tail - 1 in
      List.take bars window_start
      @ List.filteri tail ~f:(fun i _ -> i mod stride = 0 || i = last_i)

(* The successor's leg: the last [window] bars at or before [as_of], on a 1.37x
   adjustment basis. Different LEVELS, identical RETURNS — the signature the
   detector scores. The [as_of] truncation matters: the synthetic source emits
   bars well past the as-of date, so taking the tail of the raw list would place
   the whole leg in the future. *)
let _successor_leg bars ~as_of ~window : Types.Daily_price.t list =
  let upto =
    List.filter bars ~f:(fun (b : Types.Daily_price.t) ->
        Date.( <= ) b.date as_of)
  in
  List.drop upto (max 0 (List.length upto - window))
  |> List.map ~f:(fun (b : Types.Daily_price.t) ->
      { b with adjusted_close = b.adjusted_close *. 1.37 })

let _rename_window = 15

(* AAPL (dense, unrelated control) + ZOMB (AAPL's series with a 22-day zombie
   tail) + ZOMBN (ZOMB's successor) + the index. ZOMB -> ZOMBN is the only
   succession present: AAPL and the index are dense, so neither can be a
   predecessor, and ZOMB/AAPL start on the same day, so neither can succeed the
   other. *)
let _rename_bar_reader () =
  let aapl = _bars_for ~syn_config:_syn_config "AAPL" in
  Bar_reader.of_in_memory_bars
    [
      ("AAPL", aapl);
      ("ZOMB", _thin_tail aapl ~as_of:_as_of ~window:_rename_window ~stride:3);
      ("ZOMBN", _successor_leg aapl ~as_of:_as_of ~window:_rename_window);
      (_index_symbol, _bars_for ~syn_config:_syn_config _index_symbol);
    ]

let _rename_inputs ~rename_detect_min_overlap_days ~rename_detect_match_fraction
    : Generator.inputs =
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_rename_bar_reader ())
      ~ticker_sectors:
        [
          ("AAPL", "Information Technology");
          ("ZOMB", "Information Technology");
          ("ZOMBN", "Information Technology");
        ]
  in
  {
    base with
    config =
      {
        base.config with
        rename_detect_min_overlap_days;
        rename_detect_match_fraction;
      };
  }

let _long_symbols (snap : Weekly_snapshot.t) =
  List.map snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      c.symbol)

(* R1 (experiment-flag-discipline): [Weinstein_strategy.default_config] carries
   rename detection disabled — the config every caller gets unless it opts into
   an overlay. Both knobs must sit at their no-op value. *)
let test_default_config_has_rename_detect_disabled _ =
  let inputs =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  assert_that inputs.config
    (all_of
       [
         field
           (fun (c : Weinstein_strategy.config) ->
             c.rename_detect_min_overlap_days)
           (equal_to 0);
         field
           (fun (c : Weinstein_strategy.config) ->
             c.rename_detect_match_fraction)
           (float_equal 0.0);
       ])

(* Disabled (the default) is an EXACT no-op on a fixture that WOULD be caught if
   armed: the superseded ZOMB still surfaces as a long candidate beside AAPL,
   and no warning is emitted. *)
let test_disabled_rename_detect_is_bit_identical _ =
  let snap =
    Generator.generate
      (_rename_inputs ~rename_detect_min_overlap_days:0
         ~rename_detect_match_fraction:0.0)
  in
  assert_that snap
    (all_of
       [
         field _long_symbols (elements_are [ equal_to "AAPL"; equal_to "ZOMB" ]);
         field (fun (s : Weekly_snapshot.t) -> s.warnings) is_empty;
       ])

(* Armed: the SAME fixture now drops the superseded ZOMB, KEEPS the unrelated
   AAPL, and emits one warning naming both the dead ticker and its successor.
   Both halves are pinned — asserting the exact candidate list fails if the
   wrong symbol is dropped or if nothing is. This is the direct regression test
   for issue #2083 Finding 2. *)
let test_armed_rename_detect_drops_predecessor_and_warns _ =
  let snap =
    Generator.generate
      (_rename_inputs ~rename_detect_min_overlap_days:5
         ~rename_detect_match_fraction:0.95)
  in
  assert_that snap
    (all_of
       [
         field _long_symbols (elements_are [ equal_to "AAPL" ]);
         field
           (fun (s : Weekly_snapshot.t) -> s.warnings)
           (elements_are
              [
                matching ~msg:"warning naming ZOMB and its successor ZOMBN"
                  (fun w ->
                    if
                      String.is_substring w ~substring:"ZOMB"
                      && String.is_substring w ~substring:"ZOMBN"
                    then Some ()
                    else None)
                  (equal_to ());
              ]);
       ])

(* Pins the [rename_detect_match_fraction] thread into [Rename_gate]: every
   other armed test uses 0.95, which equals the detector default, so a generator
   that ignored the config value and used the default would pass them all. The
   fixture's ZOMB/ZOMBN returns match on every pair (fraction 1.0), so a
   threshold of 1.01 is unreachable: the SAME fixture that drops ZOMB at 0.95
   must now keep it and emit no warning. *)
let test_rename_detect_match_fraction_is_threaded_from_config _ =
  let snap =
    Generator.generate
      (_rename_inputs ~rename_detect_min_overlap_days:5
         ~rename_detect_match_fraction:1.01)
  in
  assert_that snap
    (all_of
       [
         field _long_symbols (elements_are [ equal_to "AAPL"; equal_to "ZOMB" ]);
         field (fun (s : Weekly_snapshot.t) -> s.warnings) is_empty;
       ])

(* ORDER: rename detection must run BEFORE the sparse-tail gate. The zombie tail
   that identifies a superseded ticker is exactly what the sparse-tail gate
   removes, so running second would erase the evidence.

   With both armed on the rename fixture, ZOMB is sparse enough for either stage
   to drop it, but only one of them names the successor. Rename-first ->
   exactly one warning, naming ZOMBN. Sparse-first -> a sparse-tail warning that
   never mentions ZOMBN, because by then ZOMB is no longer in the list to be
   matched against it. *)
let test_rename_detect_runs_before_the_sparse_tail_gate _ =
  let base =
    _rename_inputs ~rename_detect_min_overlap_days:5
      ~rename_detect_match_fraction:0.95
  in
  let snap =
    Generator.generate
      {
        base with
        config =
          {
            base.config with
            sparse_tail_min_bars = 10;
            sparse_tail_window_trading_days = 15;
          };
      }
  in
  assert_that snap.warnings
    (elements_are
       [
         matching ~msg:"the surviving warning is the rename one (names ZOMBN)"
           (fun w ->
             if String.is_substring w ~substring:"ZOMBN" then Some () else None)
           (equal_to ());
       ])

(* Armed on a universe with nothing renamed leaves the run untouched — the
   detector is not simply dropping whatever it is pointed at once enabled. *)
let test_armed_rename_detect_on_clean_universe_is_a_no_op _ =
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let snap =
    Generator.generate
      {
        base with
        config =
          {
            base.config with
            rename_detect_min_overlap_days = 5;
            rename_detect_match_fraction = 0.95;
          };
      }
  in
  assert_that snap
    (all_of
       [
         field _long_symbols (elements_are [ equal_to "AAPL" ]);
         field (fun (s : Weekly_snapshot.t) -> s.warnings) is_empty;
       ])

(* ------------------------------------------------------------------ *)
(* Entry reconciliation at the generate seam (issue #2103)              *)
(* ------------------------------------------------------------------ *)

let _armed_inputs ~bar_reader ~ticker_sectors ~through_band_pct
    ~extension_max_pct : Generator.inputs =
  let base = _inputs ~bar_reader ~ticker_sectors in
  {
    base with
    config =
      {
        base.config with
        entry_through_band_pct = through_band_pct;
        entry_extension_max_pct = extension_max_pct;
      };
  }

(* The close the reconciliation must pick up, read through the SAME reader the
   generator uses (so this is data, not a re-implementation). *)
let _reader_close bar_reader symbol =
  Bar_reader.daily_bars_for bar_reader ~symbol ~as_of:_as_of
  |> List.last
  |> Option.value_map ~default:0.0 ~f:(fun (b : Types.Daily_price.t) ->
      b.close_price)

let _find_candidate candidates symbol =
  List.find candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
      String.equal c.symbol symbol)

let _class_label (c : Weekly_snapshot.candidate) =
  Entry_reconciliation.label c.reconciliation

let _overshoot (c : Weekly_snapshot.candidate) =
  Option.map (Entry_reconciliation.levels_of c.reconciliation)
    ~f:(fun (l : Entry_reconciliation.levels) -> l.overshoot_pct)

(* Thresholds wide enough to force [Through_entry] whichever side of its entry
   the synthetic fixture's close happens to sit on: a band below any achievable
   overshoot and a cap above one. The exact close of a [Synthetic_source]
   breakout is a property of that generator, not of this feature, so forcing the
   class keeps the assertion about the WIRING rather than about the fixture. *)
let _wide_band = -1000.0
let _wide_cap = 1000.0

(* LONG arm at the generate seam. Two independent claims:

   1. the pass ran at all — the candidate carries a real class, where a
      no-op wiring would leave [Not_reconciled] and no levels;
   2. {b sizing is anchored to the reconciled fill}, which is the actual #2103
      defect: [sized_position_value] equals [sized_shares * close]. Under the
      pre-fix code it equalled [sized_shares * entry], and the guard matcher
      below asserts those two are genuinely different for this fixture, so the
      test cannot pass by coincidence. *)
let test_long_candidate_reconciled_and_sized_on_the_cap _ =
  let bar_reader = _breakout_bar_reader () in
  let close = _reader_close bar_reader "AAPL" in
  (* Realistic armed thresholds (band 1pt, chase cap 15pt) so the do-not-chase
     cap is a modest premium over the breakout — not the [_wide_cap] used by the
     short classification test, which would blow the risk/share up and zero the
     size under the size-on-cap basis. *)
  let snap =
    Generator.generate
      (_armed_inputs ~bar_reader
         ~ticker_sectors:[ ("AAPL", "Information Technology") ]
         ~through_band_pct:1.0 ~extension_max_pct:15.0)
  in
  assert_that
    (_find_candidate (snap : Weekly_snapshot.t).long_candidates "AAPL")
    (is_some_and
       (all_of
          [
            field _class_label (is_some_and (equal_to "through-entry"));
            (* Issue #2158: sizing is anchored to the do-not-chase CAP (the worst
               admissible fill), so [sized_position_value = shares * cap]. Under
               the pre-#2158 code it equalled [shares * close]; the guard below
               pins that cap and close genuinely differ here, so the two bases
               are distinguishable and the test cannot pass by coincidence. *)
            field
              (fun (c : Weekly_snapshot.candidate) -> c.sized_shares)
              (gt (module Int_ord) 0);
            field
              (fun (c : Weekly_snapshot.candidate) ->
                c.sized_position_value
                -. Float.of_int c.sized_shares
                   *. Weekly_snapshot.sizing_basis_price c)
              (float_equal 0.0);
            field
              (fun (c : Weekly_snapshot.candidate) ->
                Float.abs (Weekly_snapshot.sizing_basis_price c -. close))
              (gt (module Float_ord) 0.01);
          ]))

(* Issue #2404 at the generate seam: a candidate whose close has run PAST the
   fill cap is neither dropped nor stripped of its ticket. The same fixture that
   classifies [through-entry] at a 15-point cap classifies [EXTENDED] at a
   half-point one, and at that classification it still appears in
   [long_candidates], still carries a positive size (on the cap, like every
   other class), and its instruction carries the will-not-fill clause naming the
   band it is waiting to re-enter.

   Before #2404 the same inputs produced [sized_shares = 0] and a
   "NO ORDER — do not chase" instruction, so all three matchers below flip. *)
let test_past_cap_candidate_keeps_its_ticket_at_the_generate_seam _ =
  let snap =
    Generator.generate
      (_armed_inputs ~bar_reader:(_breakout_bar_reader ())
         ~ticker_sectors:[ ("AAPL", "Information Technology") ]
         ~through_band_pct:0.1 ~extension_max_pct:0.5)
  in
  assert_that
    (_find_candidate (snap : Weekly_snapshot.t).long_candidates "AAPL")
    (is_some_and
       (all_of
          [
            field _class_label (is_some_and (equal_to "EXTENDED"));
            field
              (fun (c : Weekly_snapshot.candidate) -> c.sized_shares)
              (gt (module Int_ord) 0);
            field
              (fun (c : Weekly_snapshot.candidate) ->
                Report_shared.instruction c)
              (matching ~msg:"instruction must carry the will-not-fill clause"
                 (fun s ->
                   if
                     String.is_substring s
                       ~substring:"WILL NOT FILL AT CURRENT PRICE"
                     && String.is_substring s ~substring:"BUY STOPLIMIT"
                   then Some ()
                   else None)
                 (equal_to ()));
          ]))

(* R1 no-op: with both thresholds at [0.0] the same fixture produces an
   UNRECONCILED candidate sized on its entry level — bit-identical to pre-#2103
   behaviour.

   The [0.0] cap is set EXPLICITLY rather than inherited from the default
   config: since the 2026-08-26 fill-model flip (#2405)
   [entry_extension_max_pct] defaults to [2.0], so reading this contract off
   [default_config] would pin the armed path instead of the no-op it is named
   for. The no-op is still reachable and still the pre-#2103 behaviour; only
   the route to it moved. *)
let test_zero_cap_leaves_candidates_unreconciled _ =
  let base =
    _inputs ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let snap =
    Generator.generate
      {
        base with
        config =
          {
            base.config with
            entry_through_band_pct = 0.0;
            entry_extension_max_pct = 0.0;
          };
      }
  in
  assert_that
    (_find_candidate (snap : Weekly_snapshot.t).long_candidates "AAPL")
    (is_some_and
       (all_of
          [
            field
              (fun (c : Weekly_snapshot.candidate) -> c.reconciliation)
              (equal_to Entry_reconciliation.Not_reconciled);
            field _class_label is_none;
            field
              (fun (c : Weekly_snapshot.candidate) ->
                c.sized_position_value
                -. (Float.of_int c.sized_shares *. c.entry))
              (float_equal 0.0);
          ]))

(* SHORT arm at the generate seam — the mirror.

   Mutation checks, both of which this single test catches:

   - dropping [_reconcile_entry] from the short pipeline in
     [weekly_snapshot_generator._build_candidates] leaves [Not_reconciled], so
     the class matcher and the overshoot matcher both fail;
   - passing [~side:`Long] instead of [~side:`Short] flips the SIGN of the
     overshoot (the long form is [(close - entry) / entry], the short form its
     mirror), so the overshoot matcher fails. The guard matcher pins that entry
     and close differ here, which is what makes the two signs distinguishable. *)
let test_short_candidate_reconciled_at_generate_seam _ =
  let bar_reader = _short_bar_reader () in
  let close = _reader_close bar_reader _short_symbol in
  let snap =
    Generator.generate
      (_armed_inputs ~bar_reader
         ~ticker_sectors:[ (_short_symbol, "Information Technology") ]
         ~through_band_pct:_wide_band ~extension_max_pct:_wide_cap)
  in
  assert_that
    (_find_candidate (snap : Weekly_snapshot.t).short_candidates _short_symbol)
    (is_some_and
       (all_of
          [
            field _class_label (is_some_and (equal_to "through-entry"));
            field
              (fun (c : Weekly_snapshot.candidate) ->
                Option.value (_overshoot c) ~default:0.0
                -. ((c.entry -. close) /. c.entry *. 100.0))
              (float_equal 0.0);
            field
              (fun (c : Weekly_snapshot.candidate) ->
                Float.abs (c.entry -. close))
              (gt (module Float_ord) 0.01);
          ]))

(* --- threaded trailing stop at the generate seam (item 4c.b) ------------- *)

(* A held AAPL carrying a stop track last advanced several weeks before the run
   date, so [generate] has real weeks to replay. *)
let _held_with_track ~level =
  let track : Weinstein_snapshot_gen.Stop_track.t =
    {
      state = Initial { stop_level = level; reference_level = level +. 5.0 };
      updated = Date.of_string "2022-08-05";
      raises = 0;
    }
  in
  {
    Weinstein_snapshot_gen.Live_portfolio.symbol = "AAPL";
    shares = 10;
    entry_price = 150.0;
    entry_date = Date.of_string "2022-01-03";
    stop_price = 140.0;
    stop_state = Some track;
  }

let _generate_holding position =
  let base =
    _inputs_at ~as_of:_as_of ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  Generator.generate
    {
      base with
      live_portfolio =
        {
          Weinstein_snapshot_gen.Live_portfolio.cash = 50_000.0;
          as_of = _as_of;
          positions = [ position ];
        };
      portfolio_is_placeholder = false;
    }

let _held_row (s : Weekly_snapshot.t) = s.held_positions
let _status (h : Weekly_snapshot.held_position) = h.status
let _recommended (h : Weekly_snapshot.held_position) = h.recommended_stop

(* A holding WITHOUT a track keeps the pre-4c.b status line, so every
   portfolio.sexp on disk today renders exactly as it did before. *)
let test_held_without_track_keeps_the_recomputed_view _ =
  assert_that
    (_generate_holding
       { (_held_with_track ~level:50.0) with stop_state = None })
    (field _held_row (elements_are [ field _status (equal_to "Holding") ]))

(* WITH a track, the status line is the state machine's own description — which
   arm and how many ratchets — and the recommended stop is the level in force,
   not a fresh recomputation. *)
let test_held_with_track_reports_the_threaded_stop _ =
  assert_that
    (_generate_holding (_held_with_track ~level:50.0))
    (field _held_row
       (elements_are
          [
            all_of
              [
                field _status (contains_substring "raises, through");
                field _recommended (is_some_and (ge (module Float_ord) 50.0));
              ];
          ]))

(* A track whose stop sits above the market exits on the first replayed weekly
   close, and the report says so instead of quietly recommending a stop. *)
let test_held_with_triggered_stop_reports_the_exit _ =
  assert_that
    (_generate_holding (_held_with_track ~level:10_000.0))
    (field _held_row
       (elements_are [ field _status (contains_substring "STOP HIT") ]))

(* Issue #2122 slice c.3: the practical stand-in for the full universe+warehouse
   regeneration golden — which needs the (deliberately uncommitted) weekly-review
   warehouse — is that [generate] is deterministic on a fixed in-repo bar
   fixture: two runs off the same inputs produce byte-identical snapshots. The
   07-27 v3 live regen demonstrated the full property; this pins the pure-core
   half of it without committing a warehouse. *)
let test_generate_is_deterministic _ =
  let inputs =
    _inputs ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let first = Snapshot_writer.serialize (Generator.generate inputs) in
  let second = Snapshot_writer.serialize (Generator.generate inputs) in
  assert_that first (equal_to second)

(* A bar reader over several breakout tickers (all reusing the AAPL breakout
   series) plus the trending index, so more than one long candidate clears the
   cascade. *)
let _multi_breakout_bar_reader tickers =
  Bar_reader.of_in_memory_bars
    ((_index_symbol, _bars_for ~syn_config:_syn_config _index_symbol)
    :: List.map tickers ~f:(fun t ->
        (t, _bars_for ~syn_config:_syn_config "AAPL")))

(* Deliverable 2 wiring: the generator populates [score_components] from the
   screener's own scoring — a non-empty decomposition whose points sum to the
   candidate's total score. *)
let test_long_candidate_carries_score_components _ =
  let snap =
    _generate ~bar_reader:(_breakout_bar_reader ())
      ~ticker_sectors:[ ("AAPL", "Information Technology") ]
  in
  let aapl =
    match
      List.find snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
          String.equal c.symbol "AAPL")
    with
    | Some c -> c
    | None -> assert_failure "expected an AAPL long candidate"
  in
  assert_that (List.length aapl.score_components) (gt (module Int_ord) 0);
  (* The decomposition is faithful: its points sum to the candidate's score. *)
  assert_that
    (Float.of_int (List.sum (module Int) aapl.score_components ~f:snd))
    (float_equal aapl.score)

(* QC follow-up (#2182 slice d): [long_eligible_beyond_cap] is populated from the
   screener diagnostics, [grade_admitted - top_n_admitted] floored at 0. With
   three identical breakout candidates and the buy cap lowered to 1, two eligible
   names are cut by the cap — so the count is > 0 (the existing generator tests
   only ever hit the 0 case). *)
let test_eligible_beyond_cap_positive_when_cap_bites _ =
  let tickers = [ "AAA"; "BBB"; "CCC" ] in
  let base =
    _inputs_at ~as_of:_as_of
      ~bar_reader:(_multi_breakout_bar_reader tickers)
      ~ticker_sectors:
        (List.map tickers ~f:(fun t -> (t, "Information Technology")))
  in
  let inputs =
    {
      base with
      config =
        {
          base.config with
          screening_config =
            { base.config.screening_config with max_buy_candidates = 1 };
        };
    }
  in
  let snap = Generator.generate inputs in
  assert_that snap
    (all_of
       [
         field
           (fun (s : Weekly_snapshot.t) -> List.length s.long_candidates)
           (equal_to 1);
         field
           (fun (s : Weekly_snapshot.t) -> s.long_eligible_beyond_cap)
           (gt (module Int_ord) 0);
       ])

(* Weekly-report seam for the ticket-level entry knobs: the generator screens
   with [Generator.stock_analysis_config], which must thread the stale-entry cap
   (H2′, #3594) and the replace anchor from the strategy config, exactly as the
   simulator's [Weinstein_strategy.stock_analysis_config_for] does. *)
let _report_config () =
  Weinstein_strategy.default_config ~universe:[ "AAPL" ]
    ~index_symbol:_index_symbol

(* R1: at the strategy default both knobs are off, so the report is
   bit-identical to the pre-cap generator. *)
let test_report_entry_anchors_default_off _ =
  let built = Generator.stock_analysis_config (_report_config ()) in
  assert_that
    (built.entry_cap_local_range_weeks, built.entry_anchor_local_range_weeks)
    (pair (equal_to 0) (equal_to 0))

(* EFFECTIVENESS-PIN: entry_cap_local_range_weeks -- weekly-report path: arms
   the cap (and the replace anchor) away from [0]; a severed copy in
   [stock_analysis_config] would leave the built value at [0]. *)
let test_report_threads_entry_anchors _ =
  let config =
    {
      (_report_config ()) with
      Weinstein_strategy.entry_cap_local_range_weeks = 4;
      entry_anchor_local_range_weeks = 26;
    }
  in
  let built = Generator.stock_analysis_config config in
  assert_that
    (built.entry_cap_local_range_weeks, built.entry_anchor_local_range_weeks)
    (pair (equal_to 4) (equal_to 26))

(* Weekly-report seam for [virgin_supply_basis] (#3664): the price basis of the
   overhead-supply grade. The fixture is the record path's later-split tape
   (strategy test_virgin_supply_basis.ml): raw 10-year high 150 (100 to 109
   weeks back), raw base top / breakout 100 (30 weeks back), raw as-of close 98,
   and a 2-for-1 split after the as-of date, so every adjusted price is half the
   raw one. [Legacy_mixed] compares the raw breakout 100 with the adjusted
   520-week high 75 and grades it [Virgin_territory]; [One_basis] (the default)
   puts the breakout on the sketch's basis (50) and finds the ten weeks at the
   old high above it: [Heavy_resistance]. *)
let _tape_symbol = "SPLITS"
let _tape_first_friday = Date.of_string "2015-01-02"
let _tape_n_weeks = 110

(* Raw (high, low, close) by offset back from the as-of week (0 = newest): ten
   weeks at [old_high] (100 to 109 weeks back, outside the 56-week weekly view
   but inside the sketch), a decline, a base whose top (100, 30 weeks back) is
   the breakout, then a recent advance that stays under it. *)
let _tape_raw_at ~old_high off =
  if off >= 100 then (old_high, old_high -. 10.0, old_high -. 5.0)
  else if off >= 52 then (90.0, 80.0, 85.0)
  else if off = 30 then (100.0, 88.0, 94.0)
  else if off >= 8 then (96.0, 88.0, 94.0)
  else if off > 0 then (98.0, 92.0, 96.0)
  else (98.0, 92.0, 98.0)

(* One bar per week, each on a Friday: raw OHLC as traded, [adjusted_close] the
   raw close times [factor] (a split after the as-of date when [factor < 1]). *)
let _tape_bars ~old_high ~factor =
  List.init _tape_n_weeks ~f:(fun i ->
      let high, low, close = _tape_raw_at ~old_high (_tape_n_weeks - 1 - i) in
      Types.Daily_price.make
        ~date:(Date.add_days _tape_first_friday (7 * i))
        ~open_price:close ~high_price:high ~low_price:low ~close_price:close
        ~volume:1_000_000 ~adjusted_close:(close *. factor) ())

(* The record path's later-split tape (strategy test_virgin_supply_basis.ml):
   old high 150, adjusted at half. *)
let _split_bars = _tape_bars ~old_high:150.0 ~factor:0.5

(* A split-free tape whose old high (95) sits under the breakout (100): the
   breakout is into new high ground on either basis. *)
let _virgin_bars = _tape_bars ~old_high:95.0 ~factor:1.0
let _tape_as_of = (List.last_exn _split_bars).date

let _tape_reader bars =
  Bar_reader.of_in_memory_bars [ (_tape_symbol, bars); (_index_symbol, bars) ]

(* The record config (the strategy default), on [basis]. *)
let _basis_config basis =
  {
    (Weinstein_strategy.default_config ~universe:[ _tape_symbol ]
       ~index_symbol:_index_symbol)
    with
    Weinstein_strategy.virgin_supply_basis = basis;
  }

(* The report's verdict: the generator's own per-ticker analysis. *)
let _report_analysis ~bars config =
  let base =
    _inputs_at ~as_of:_tape_as_of ~bar_reader:(_tape_reader bars)
      ~ticker_sectors:[ (_tape_symbol, "Industrials") ]
  in
  Generator.analyze_ticker { base with config } _tape_symbol

(* The backtest's verdict on the same config and tape: the simulator's config
   builder ([Weinstein_strategy.stock_analysis_config_for]) and its panel
   callbacks over an adjusted-basis side-table, as an adjusted-basis warehouse
   run reads them. *)
let _backtest_analysis_on ~reader ~symbol ~bars ~as_of ~prior_stage
    (strategy_config : Weinstein_strategy.config) =
  let config =
    Weinstein_strategy.stock_analysis_config_for ~config:strategy_config
  in
  let view symbol =
    Bar_reader.weekly_view_for reader ~symbol ~n:strategy_config.lookback_bars
      ~as_of
  in
  let callbacks =
    Weinstein_strategy.Panel_callbacks.stock_analysis_callbacks_of_weekly_views
      ~snapshot_cb:(Bar_reader.snapshot_callbacks reader)
      ~stock_symbol:symbol
      ~weekly_sidetable:
        (Snapshot_pipeline.Weekly_sidetable_builder.of_bars ~deep_bars:[] ~bars)
      ~sketch_warehouse:true
      ~sidetable_basis:Weinstein_strategy.Weekly_sidetable_reader.Adjusted
      ~config ~stock:(view symbol) ~benchmark:(view _index_symbol) ()
  in
  Stock_analysis.analyze_with_callbacks ~config ~ticker:symbol ~callbacks
    ~prior_stage ~as_of_date:as_of

let _backtest_analysis ~bars config =
  _backtest_analysis_on ~reader:(_tape_reader bars) ~symbol:_tape_symbol ~bars
    ~as_of:_tape_as_of ~prior_stage:None config

let _supply_grade (a : Stock_analysis.t) =
  Option.map a.supply ~f:(fun (r : Resistance_supply.result) -> r.quality)

(* R1: the report screens on the strategy config's basis, as the backtest does,
   for both settings. A severed copy in [stock_analysis_config] would leave the
   report on [Stock_analysis.default_config]'s basis whatever the config says. *)
let test_report_threads_virgin_supply_basis _ =
  let bases basis =
    ( (Generator.stock_analysis_config (_basis_config basis)).virgin_supply_basis,
      (Weinstein_strategy.stock_analysis_config_for
         ~config:(_basis_config basis))
        .virgin_supply_basis )
  in
  assert_that
    ( bases Stock_analysis_supply.Legacy_mixed,
      bases Stock_analysis_supply.One_basis )
    (pair
       (pair
          (equal_to Stock_analysis_supply.Legacy_mixed)
          (equal_to Stock_analysis_supply.Legacy_mixed))
       (pair
          (equal_to Stock_analysis_supply.One_basis)
          (equal_to Stock_analysis_supply.One_basis)))

(* EFFECTIVENESS-PIN: virgin_supply_basis -- weekly-report path: on the
   later-split tape the non-default [Legacy_mixed] moves the report's supply
   grade off the default's [Heavy_resistance] to [Virgin_territory], and on each
   basis the report's grade equals the backtest path's. Red when the generator
   drops the basis (both report grades would read [Heavy_resistance]). *)
let test_report_supply_grade_follows_basis_like_backtest _ =
  let legacy = Stock_analysis_supply.Legacy_mixed in
  let one = Stock_analysis_supply.One_basis in
  let report basis =
    Option.bind
      (_report_analysis ~bars:_split_bars (_basis_config basis))
      ~f:_supply_grade
  in
  let backtest basis =
    _supply_grade (_backtest_analysis ~bars:_split_bars (_basis_config basis))
  in
  assert_that
    ((report legacy, backtest legacy), (report one, backtest one))
    (pair
       (pair
          (is_some_and (equal_to Weinstein_types.Virgin_territory))
          (is_some_and (equal_to Weinstein_types.Virgin_territory)))
       (pair
          (is_some_and (equal_to Weinstein_types.Heavy_resistance))
          (is_some_and (equal_to Weinstein_types.Heavy_resistance))))

(* R1: the report arms [virgin_crossing_readmission] from the strategy config,
   as the backtest does: on at the record default, off when the config turns it
   off. A severed copy in [stock_analysis_config] would leave the report on
   [Stock_analysis.default_config]'s [false] whatever the config says. *)
let test_report_threads_virgin_crossing_readmission _ =
  let record = _basis_config Stock_analysis_supply.One_basis in
  let flags (config : Weinstein_strategy.config) =
    ( (Generator.stock_analysis_config config).virgin_crossing_readmission,
      (Weinstein_strategy.stock_analysis_config_for ~config)
        .virgin_crossing_readmission )
  in
  assert_that
    ( flags record,
      flags
        { record with Weinstein_strategy.virgin_crossing_readmission = false }
    )
    (pair
       (pair (equal_to true) (equal_to true))
       (pair (equal_to false) (equal_to false)))

(* EFFECTIVENESS-PIN: virgin_crossing_readmission -- weekly-report path: on a
   tape whose breakout (100) clears every prior high in the sketch (old high
   95), the record config re-admits the name as a virgin crossing through the
   generator exactly as through the backtest path. Red when the generator drops
   the flag (the report would read [false] while the backtest reads [true]). *)
let test_report_record_config_readmits_like_backtest _ =
  let record = _basis_config Stock_analysis_supply.One_basis in
  assert_that
    ( Option.map (_report_analysis ~bars:_virgin_bars record)
        ~f:(fun (a : Stock_analysis.t) -> a.virgin_readmission),
      (_backtest_analysis ~bars:_virgin_bars record).virgin_readmission )
    (pair (is_some_and (equal_to true)) (equal_to true))

(* EFFECTIVENESS-PIN: resistance_min_history_bars -- weekly-report path (#3726):
   on the virgin tape the default (floor off) grades the breakout's overhead
   off its history, and a floor far above any view's length degrades it to
   [Insufficient_history]; on each setting the report's grade equals the
   backtest path's. Red when the generator drops the floor (the armed report
   would keep the default's grade). *)
let test_report_resistance_floor_like_backtest _ =
  let record = _basis_config Stock_analysis_supply.One_basis in
  let floored =
    { record with Weinstein_strategy.resistance_min_history_bars = 10_000 }
  in
  let grade (a : Stock_analysis.t) =
    Option.map a.resistance ~f:(fun (r : Resistance.result) -> r.quality)
  in
  let both config =
    ( Option.bind (_report_analysis ~bars:_virgin_bars config) ~f:grade,
      grade (_backtest_analysis ~bars:_virgin_bars config) )
  in
  let insufficient = Weinstein_types.Insufficient_history in
  assert_that
    (both record, both floored)
    (pair
       (pair
          (is_some_and (not_ (equal_to insufficient)))
          (is_some_and (not_ (equal_to insufficient))))
       (pair
          (is_some_and (equal_to insufficient))
          (is_some_and (equal_to insufficient))))

(* The backtest's analysis of the stale AAPL fixture: its bars up to the as-of
   date, with the prior stage the report chained ([Stock_analysis.t.prior_stage],
   the value the simulator carries from the previous Friday). *)
let _stale_backtest_analysis ~prior_stage (config : Weinstein_strategy.config) =
  let bars =
    List.filter (_bars_for ~syn_config:_syn_config "AAPL")
      ~f:(fun (b : Types.Daily_price.t) -> Date.( <= ) b.date _stale_as_of)
  in
  _backtest_analysis_on ~reader:(_breakout_bar_reader ()) ~symbol:"AAPL" ~bars
    ~as_of:_stale_as_of ~prior_stage config

(* The stale (w>4) AAPL breakout trends into new highs, so the record config
   (virgin-crossing re-admission on) admits it through the virgin arm: in the
   report's snapshot, and in the backtest path's breakout test on the same
   prior stage. With re-admission off, the backtest rejects it as the report
   does (test_stale_breakout_not_admitted): the virgin arm is what admits it on
   both paths. *)
let test_stale_breakout_readmitted_like_backtest _ =
  let record = _stale_inputs ~virgin_crossing_readmission:true in
  let report = Generator.analyze_ticker record "AAPL" in
  let prior_stage =
    Option.bind report ~f:(fun (a : Stock_analysis.t) -> a.prior_stage)
  in
  let backtest config =
    Stock_analysis.is_breakout_candidate
      (_stale_backtest_analysis ~prior_stage config)
  in
  let admitted (snap : Weekly_snapshot.t) =
    List.exists snap.long_candidates ~f:(fun (c : Weekly_snapshot.candidate) ->
        String.equal c.symbol "AAPL")
  in
  assert_that
    ( ( admitted (Generator.generate record),
        Option.map report ~f:(fun (a : Stock_analysis.t) ->
            a.virgin_readmission) ),
      ( backtest record.config,
        backtest
          {
            record.config with
            Weinstein_strategy.virgin_crossing_readmission = false;
          } ) )
    (pair
       (pair (equal_to true) (is_some_and (equal_to true)))
       (pair (equal_to true) (equal_to false)))

let suite =
  "weekly_snapshot_generator"
  >::: [
         "stale breakout re-admitted by the record config like the backtest"
         >:: test_stale_breakout_readmitted_like_backtest;
         "report threads virgin_crossing_readmission like the backtest"
         >:: test_report_threads_virgin_crossing_readmission;
         "record config re-admits through the report like the backtest"
         >:: test_report_record_config_readmits_like_backtest;
         "report threads virgin_supply_basis like the backtest"
         >:: test_report_threads_virgin_supply_basis;
         "report supply grade follows the basis like the backtest"
         >:: test_report_supply_grade_follows_basis_like_backtest;
         "report resistance floor grades like the backtest"
         >:: test_report_resistance_floor_like_backtest;
         "long candidate carries score components"
         >:: test_long_candidate_carries_score_components;
         "eligible beyond cap positive when cap bites"
         >:: test_eligible_beyond_cap_positive_when_cap_bites;
         "generate is deterministic" >:: test_generate_is_deterministic;
         "held without track keeps the recomputed view"
         >:: test_held_without_track_keeps_the_recomputed_view;
         "held with track reports the threaded stop"
         >:: test_held_with_track_reports_the_threaded_stop;
         "held with triggered stop reports the exit"
         >:: test_held_with_triggered_stop_reports_the_exit;
         "long candidate reconciled and sized on the cap"
         >:: test_long_candidate_reconciled_and_sized_on_the_cap;
         "past-cap candidate keeps its ticket at the generate seam"
         >:: test_past_cap_candidate_keeps_its_ticket_at_the_generate_seam;
         "zero cap leaves candidates unreconciled"
         >:: test_zero_cap_leaves_candidates_unreconciled;
         "short candidate reconciled at the generate seam"
         >:: test_short_candidate_reconciled_at_generate_seam;
         "short candidate overlay applied at the generate seam"
         >:: test_short_candidate_overlay_applied_at_generate_seam;
         "default config skips nothing" >:: test_default_config_skips_nothing;
         "width drop moves long to the skip section"
         >:: test_width_drop_moves_long_to_skip_section;
         "fallback stop moves long to the skip section"
         >:: test_fallback_stop_moves_long_to_skip_section;
         "metadata stamped onto the snapshot" >:: test_metadata_stamped;
         "live portfolio populates held positions"
         >:: test_live_portfolio_populates_held;
         "held symbol without bars degrades gracefully"
         >:: test_held_without_bars_degrades_gracefully;
         "breakout AAPL is a long candidate" >:: test_breakout_is_long_candidate;
         "breakout long stop sits below entry"
         >:: test_breakout_stop_below_entry;
         "fallback stop differs from the screener's flat 8% proxy"
         >:: test_fallback_stop_differs_from_screener_flat_proxy;
         "sizing uses the overlaid (post-structural-stop) distance"
         >:: test_sizing_uses_overlaid_stop_distance;
         "stale (w>4) breakout is not admitted"
         >:: test_stale_breakout_not_admitted;
         "macro context is present and well-formed"
         >:: test_macro_context_present;
         "bearish macro blocks all long candidates"
         >:: test_bearish_macro_blocks_longs;
         "default_config has the sparse-tail gate disabled"
         >:: test_default_config_has_gate_disabled;
         "default (disabled) sparse-tail gate is bit-identical"
         >:: test_default_disabled_gate_is_bit_identical;
         "armed sparse tail drops candidate and warns"
         >:: test_armed_sparse_tail_drops_candidate_and_warns;
         "armed dense tail retains candidate"
         >:: test_armed_dense_tail_retains_candidate;
         "default_config has rename detection disabled"
         >:: test_default_config_has_rename_detect_disabled;
         "default (disabled) rename detection is bit-identical"
         >:: test_disabled_rename_detect_is_bit_identical;
         "armed rename detection drops the predecessor and warns"
         >:: test_armed_rename_detect_drops_predecessor_and_warns;
         "rename_detect_match_fraction is threaded from config"
         >:: test_rename_detect_match_fraction_is_threaded_from_config;
         "rename detection runs before the sparse-tail gate"
         >:: test_rename_detect_runs_before_the_sparse_tail_gate;
         "armed rename detection on a clean universe is a no-op"
         >:: test_armed_rename_detect_on_clean_universe_is_a_no_op;
         "default_config has the spike-bar flag disabled"
         >:: test_default_config_has_spike_flag_disabled;
         "default (disabled) spike flag is bit-identical"
         >:: test_disabled_spike_flag_is_bit_identical;
         "armed spike flags candidate (kept) and warns"
         >:: test_armed_spike_flags_candidate_and_warns;
         "armed quiet series leaves candidate clean"
         >:: test_armed_quiet_series_leaves_candidate_clean;
         "armed spike leaves the other candidate untouched \
          (length/order/fields)"
         >:: test_armed_spike_leaves_other_candidates_untouched;
         "a missing sector fund reaches the list's warnings"
         >:: test_missing_sector_fund_reaches_warnings;
         "ties are drawn with the screen date"
         >:: test_ties_are_drawn_with_the_screen_date;
         "armed spike flags SHORT candidate (kept) and warns"
         >:: test_armed_spike_flags_short_candidate_and_warns;
         "participation cap scales with the live account"
         >:: test_participation_cap_scales_with_live_account;
         "default resistance grade shows the v2 score (armed by default)"
         >:: test_default_resistance_grade_is_v2;
         "disarmed resistance grade degrades to the v1 label"
         >:: test_disarmed_resistance_grade_is_v1;
         "resistance grade carries no module-qualified prefix"
         >:: test_resistance_grade_has_no_module_prefix;
         "snapshot round-trips through writer/reader" >:: test_round_trips;
         "empty universe yields no candidates"
         >:: test_empty_universe_no_candidates;
         "report entry anchors default off"
         >:: test_report_entry_anchors_default_off;
         "report threads the stale-entry cap and replace anchor"
         >:: test_report_threads_entry_anchors;
       ]

let () = run_test_tt_main suite
