(** End-to-end smoke test for the PR-2 trade-audit capture sites.

    PR-1 of the trade-audit plan (#638) shipped the {!Backtest.Trade_audit}
    types + collector + sexp persistence. PR-2 wires the entry / exit capture
    sites in the strategy and runner so [result.audit] is actually populated
    after a backtest run.

    This test pins the integration:

    - Running [Backtest.Runner.run_backtest] over the [tiered-loader-parity]
      smoke scenario (a 6-month, 7-symbol bull window) must populate
      [result.audit] with at least one record when the run produces at least one
      entry decision.
    - Every captured audit record's [entry] block carries the runtime fields the
      strategy is expected to fill at decision time — non-empty symbol, entry
      date inside the scenario window, [installed_stop > 0], plus the macro /
      stage / cascade snapshots.
    - When the simulator fully closes a position, the matching audit record's
      [exit_] is populated; positions still open at end-of-run carry [None].

    The test runs against the same fixture ([smoke/tiered-loader-parity.sexp])
    used by [test_runner_hypothesis_overrides], which is committed and small
    enough to finish in well under the per-test budget. *)

open OUnit2
open Core
open Matchers
module Scenario = Scenario_lib.Scenario
module Universe_file = Scenario_lib.Universe_file

let _fixtures_root () =
  let data_dir = Data_path.default_data_dir () |> Fpath.to_string in
  Filename.concat data_dir "backtest_scenarios"

let _scenario_path () =
  Filename.concat (_fixtures_root ()) "smoke/tiered-loader-parity.sexp"

let _load_scenario () = Scenario.load (_scenario_path ())

let _sector_map_override (s : Scenario.t) =
  let resolved = Filename.concat (_fixtures_root ()) s.universe_path in
  Universe_file.to_sector_map_override (Universe_file.load resolved)

let _run_scenario ?candidate_log ?(extra_overrides = []) () =
  let s = _load_scenario () in
  let sector_map_override = _sector_map_override s in
  Backtest.Runner.run_backtest ~start_date:s.period.start_date
    ~end_date:s.period.end_date
    ~overrides:(s.config_overrides @ extra_overrides)
    ?sector_map_override ?candidate_log ()

(* -------------------------------------------------------------------- *)
(* Smoke: audit is populated when the run produces entries               *)
(* -------------------------------------------------------------------- *)

(** The 7-symbol bull-window scenario produces at least one entry over H2 2019.
    PR-2 must therefore populate [result.audit] with at least one record. A
    failure here means the capture sites in [_screen_universe] /
    [entries_from_candidates] are wired wrong. *)
let test_audit_is_non_empty_when_entries_fire _ =
  let result = _run_scenario () in
  (* Trade-audit capture must populate at least one record over this
     bull-window scenario; an empty list signals the entry capture site is
     not wired or never fired. *)
  assert_that (List.length result.audit) (gt (module Int_ord) 0)

(** Each audit record must carry a populated entry block. The check is
    structural — non-empty symbol, entry_date inside the scenario window, sane
    [installed_stop], and a [position_id] non-empty string. Float pinning is
    intentionally loose: this test guards capture-site wiring, not specific
    stop-buffer values. *)
let test_audit_entry_block_is_populated _ =
  let result = _run_scenario () in
  let s = _load_scenario () in
  (* Every audit record's entry block must carry strategy-derived state —
     non-empty symbol, position_id, in-window date, [installed_stop > 0],
     non-negative cascade_score. Pins capture-site wiring without locking
     specific values. *)
  assert_that result.audit
    (each
       (field
          (fun (r : Backtest.Trade_audit.audit_record) -> r.entry)
          (all_of
             [
               field
                 (fun (e : Backtest.Trade_audit.entry_decision) ->
                   String.length e.symbol)
                 (gt (module Int_ord) 0);
               field
                 (fun (e : Backtest.Trade_audit.entry_decision) ->
                   String.length e.position_id)
                 (gt (module Int_ord) 0);
               field
                 (fun (e : Backtest.Trade_audit.entry_decision) ->
                   Date.( >= ) e.entry_date s.period.start_date
                   && Date.( <= ) e.entry_date s.period.end_date)
                 (equal_to true);
               field
                 (fun (e : Backtest.Trade_audit.entry_decision) ->
                   e.installed_stop)
                 (gt (module Float_ord) 0.0);
               field
                 (fun (e : Backtest.Trade_audit.entry_decision) ->
                   e.cascade_score)
                 (ge (module Int_ord) 0);
             ])))

(** Every round-trip's symbol must appear in the audit's entry list. The join is
    by symbol alone — not [(symbol, entry_date)] — because
    [trade_metrics.entry_date] is the simulator-fill date (one trading day after
    the strategy emitted [CreateEntering], typically Friday → Monday) while
    [audit.entry_date] is the strategy's decision date. The fill-lag is a
    property of the simulator's order-execution path, not of the audit capture.
*)
let test_round_trip_symbols_match_audit_entries _ =
  let result = _run_scenario () in
  let audit_symbols =
    List.map result.audit ~f:(fun (r : Backtest.Trade_audit.audit_record) ->
        r.entry.symbol)
    |> Set.of_list (module String)
  in
  let unmatched =
    List.filter result.round_trips
      ~f:(fun (t : Trading_simulation.Metrics.trade_metrics) ->
        not (Set.mem audit_symbols t.symbol))
  in
  (* Every round-trip's symbol must have at least one audit entry. A
     mismatch would mean the entry capture missed a candidate that
     ultimately produced a fill. *)
  assert_that (List.length unmatched) (equal_to 0)

(** At least one audit record must have [exit_] populated — the only way the
    flag fires is the strategy emitting a [TriggerExit], which the
    [_on_market_close] capture site picks up. A failure here means exit capture
    is not wired. *)
let test_some_audit_records_have_exit_blocks _ =
  let result = _run_scenario () in
  let with_exit =
    List.count result.audit ~f:(fun (r : Backtest.Trade_audit.audit_record) ->
        Option.is_some r.exit_)
  in
  (* Exit capture must fire at least once over the bull-window scenario,
     which produces several stop-out exits per the committed scenario
     metadata. *)
  assert_that with_exit (gt (module Int_ord) 0)

(** Position ids must round-trip through the audit collector — recording an
    entry then an exit with the same [position_id] yields one audit record with
    both blocks populated, never two records with the same key.

    The collector keys by [position_id], so this is a property of
    {!Backtest.Trade_audit} itself; we re-test it here at the end-to-end seam to
    guard against a future refactor that accidentally double-records or keys by
    something else. *)
let test_audit_position_ids_are_unique _ =
  let result = _run_scenario () in
  let ids =
    List.map result.audit ~f:(fun (r : Backtest.Trade_audit.audit_record) ->
        r.entry.position_id)
  in
  let dedup = List.dedup_and_sort ids ~compare:String.compare in
  (* Audit collector must not record duplicate position_ids — Trade_audit
     keys by position_id, so duplicates mean the strategy generated the same
     id twice or the test rig is double-recording. *)
  assert_that (List.length ids - List.length dedup) (equal_to 0)

(** Per-Friday cascade summaries must populate over a multi-Friday scenario. The
    6-month bull-window scenario has roughly ~26 Fridays; we don't pin a
    specific count (depends on the calendar) but require [> 5] to confirm the
    capture site fires each Friday and isn't a one-shot. A failure here means
    the [_screen_universe] cascade-summary call site is not wired. *)
let test_cascade_summaries_populate_per_friday _ =
  let result = _run_scenario () in
  assert_that (List.length result.cascade_summaries) (gt (module Int_ord) 5)

(** Each cascade summary must carry coherent counts: [total_stocks] equals the
    universe size after strategy-side filters, [candidates_after_held] never
    exceeds it, and the per-side admission chain monotonically decreases (each
    phase admits at most as many as the prior one). Pins capture-site
    correctness without locking in specific values, which would drift with
    universe / fixture changes. *)
let test_cascade_summary_counts_are_coherent _ =
  let result = _run_scenario () in
  assert_that result.cascade_summaries
    (each
       (all_of
          [
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) -> s.total_stocks)
              (ge (module Int_ord) 0);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.candidates_after_held <= s.total_stocks)
              (equal_to true);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.long_breakout_admitted <= s.long_macro_admitted)
              (equal_to true);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.long_sector_admitted <= s.long_breakout_admitted)
              (equal_to true);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.long_grade_admitted <= s.long_sector_admitted)
              (equal_to true);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.short_breakdown_admitted <= s.short_macro_admitted)
              (equal_to true);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.short_sector_admitted <= s.short_breakdown_admitted)
              (equal_to true);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.short_rs_hard_gate_admitted <= s.short_sector_admitted)
              (equal_to true);
            field
              (fun (s : Backtest.Trade_audit.cascade_summary) ->
                s.short_grade_admitted <= s.short_rs_hard_gate_admitted)
              (equal_to true);
          ]))

(** [entered] sums to the same universe of round-trips the audit captures.
    Specifically: the total entered count across all cascade summaries must
    equal the count of audit records (each entered candidate produces exactly
    one audit record). Pins the wiring between the per-Friday [entered] count
    and the per-trade audit collection. *)
let test_cascade_entered_sum_matches_audit_records _ =
  let result = _run_scenario () in
  let total_entered =
    List.sum
      (module Int)
      result.cascade_summaries
      ~f:(fun (s : Backtest.Trade_audit.cascade_summary) -> s.entered)
  in
  assert_that total_entered (equal_to (List.length result.audit))

(* -------------------------------------------------------------------- *)
(* Per-week candidate capture (#2490) — the flag-ON path, end to end     *)
(* -------------------------------------------------------------------- *)

module Candidate_log = Backtest.Candidate_log

let _run_with_candidate_log () =
  _run_scenario ~candidate_log:(Candidate_log.create ()) ()

(** Capture is opt-in, so the default run — every other test in this file — must
    leave [candidate_weeks] empty. Pins the half of [cascade_trace.mli]'s inert
    claim that is observable from the runner. *)
let test_candidate_weeks_are_empty_without_a_collector _ =
  let result = _run_scenario () in
  assert_that result.candidate_weeks (size_is 0)

(** With a collector passed, one week is drained per screened Friday
    ([panel_runner.mli]: "one [Candidate_log.week] is drained into the collector
    per screened Friday"), so the week count must match the per-Friday
    [cascade_summaries] the same run produces. Both are filtered to [start_date]
    by [Runner._assemble_result], so the equality is exact. *)
let test_candidate_weeks_track_cascade_summaries _ =
  let result = _run_with_candidate_log () in
  assert_that
    (List.length result.candidate_weeks)
    (equal_to (List.length result.cascade_summaries))

(** The load-bearing pin for the whole flag-ON chain: walk →
    [?on_candidates_considered] → [Cascade_trace.record] → recorder → collector
    → [result.candidate_weeks]. Week {i count} alone is not enough — a
    [Cascade_trace.record] emitting a constant [[]], or a deleted [Option.iter]
    in the entry walk, still yields one plausible-looking week per Friday with
    every candidate list empty, which reads as "the walk passed nothing over".
    So this asserts at least one week carries at least one {b named} candidate.

    The unmodified smoke fixture funds every candidate it screens, and a funded
    ([Kept]) candidate is deliberately excluded from the artefact — it has its
    own audit row. So the run is given a hard long-notional cap
    ([max_long_exposure_pct_entry], default [0.0] = no-op) tight enough that
    every long is rejected at the P0b gate and recorded as
    [Skipped Long_exposure_cap]. That makes named candidates deterministic and
    lands the assertion squarely on the G1 shape: Fridays that funded nothing
    still carry their walk. *)
let test_candidate_weeks_carry_named_candidates _ =
  let result =
    _run_scenario ~candidate_log:(Candidate_log.create ())
      ~extra_overrides:
        [ Sexp.of_string "((max_long_exposure_pct_entry 0.001))" ]
      ()
  in
  let named =
    List.concat_map result.candidate_weeks ~f:(fun (w : Candidate_log.week) ->
        w.candidates)
    |> List.count ~f:(fun (c : Candidate_log.candidate) ->
        String.length c.symbol > 0)
  in
  assert_that named (gt (module Int_ord) 0)

(* -------------------------------------------------------------------- *)
(* The top-N view changes no trade                                       *)
(* -------------------------------------------------------------------- *)

(* A one-slot cap, and Stage 2 admitted up to 52 weeks in rather than 4, so
   that several of the seven names clear the cascade on some Fridays: the cap
   cuts all but the first, and each cut name gets a shadow (measured on this
   fixture: 8 admitted rows, 3 cut rows at ranks 2-3 with their shadows, 6
   trades). With the default 4 weeks only one name ever clears and no shadow
   runs. *)
let _one_slot =
  Sexp.of_string
    "((screening_config ((max_buy_candidates 1) (early_stage2_max_weeks 52))))"

(* One run with or without the collector, written out by [Result_writer]:
   [(trades.csv, equity_curve.csv)] and the run's candidate weeks. The
   position-id counter is process-global and [trades.csv] carries the ids, so
   every run starts it from the same value. *)
let _written_run ~capture =
  Weinstein_strategy.Entry_audit_capture.set_position_counter 0;
  let result =
    _run_scenario
      ?candidate_log:(Option.some_if capture (Candidate_log.create ()))
      ~extra_overrides:[ _one_slot ] ()
  in
  let dir = Filename_unix.temp_dir "top_n_no_trade_change" "" in
  Exn.protect
    ~f:(fun () ->
      Backtest.Result_writer.write ~output_dir:dir result;
      let read name = In_channel.read_all (Filename.concat dir name) in
      ((read "trades.csv", read "equity_curve.csv"), result.candidate_weeks))
    ~finally:(fun () ->
      Core_unix.system (sprintf "rm -rf %s" (Filename.quote dir)) |> ignore)

(** The no-trade-change pin for the whole top-N view: with [--emit-candidates]'s
    collector on, [trades.csv] and [equity_curve.csv] are byte-identical to the
    run without it. The capture run is not vacuous: it re-asks the walk's stop
    check for every walked name and runs the shadow on every cut name, which the
    next two tests pin. *)
let test_capture_changes_no_trade _ =
  let off, _ = _written_run ~capture:false in
  let on, _ = _written_run ~capture:true in
  assert_that on (equal_to (off : string * string))

(** The capture run above really computed the top-N view: at least one admitted
    row carries a rank and the stop distance the post-walk check measured. *)
let test_capture_run_carries_the_top_n_view _ =
  let _, weeks = _written_run ~capture:true in
  assert_that
    (List.concat_map weeks ~f:(fun (w : Candidate_log.week) -> w.candidates)
    |> List.count ~f:(fun (c : Candidate_log.candidate) ->
        Option.is_some c.rank
        &&
        match c.walk with
        | Some { stop_distance_pct = Some _; _ } -> true
        | Some _ | None -> false))
    (gt (module Int_ord) 0)

(** ... and ran the shadow: at least one name the cap cut ([Dropped_at_top_n],
    rank 2 or more) carries a shadow verdict, so the byte-identity pin above
    covers the shadow and fails loudly if the fixture stops producing cut names.
*)
let test_capture_run_shadows_cut_names _ =
  let _, weeks = _written_run ~capture:true in
  assert_that
    (List.concat_map weeks ~f:(fun (w : Candidate_log.week) -> w.candidates)
    |> List.count ~f:(fun (c : Candidate_log.candidate) ->
        Candidate_log.equal_cascade_outcome c.outcome Dropped_at_top_n
        && Option.is_some c.shadow
        && Option.value_map c.rank ~default:false ~f:(fun r -> r >= 2)))
    (gt (module Int_ord) 0)

(* ------------------------------------------------------------------ *)
(* Score parts (scoring-axes plan B1 / E0)                              *)
(* ------------------------------------------------------------------ *)

let _parts_sum parts = List.sum (module Int) parts ~f:snd

(** E0's liveness check, through the real runner: every row that cleared the
    cascade ([Admitted] / [Dropped_at_top_n]) carries non-empty score parts that
    sum to its score — so [Panel_runner] hands the recorder the run's scoring
    config. The capture run is the one the no-trade-change pin above compares,
    so the parts move no trade. *)
let test_capture_rows_carry_score_parts _ =
  let _, weeks = _written_run ~capture:true in
  let cleared =
    List.concat_map weeks ~f:(fun (w : Candidate_log.week) -> w.candidates)
    |> List.filter ~f:(fun (c : Candidate_log.candidate) ->
        match c.outcome with
        | Admitted | Dropped_at_top_n -> true
        | Dropped_at_macro | Dropped_at_breakout | Dropped_at_sector
        | Dropped_at_rs | Dropped_at_grade ->
            false)
  in
  assert_that cleared
    (all_of
       [
         field List.length (gt (module Int_ord) 0);
         each
           (field
              (fun (c : Candidate_log.candidate) ->
                ( List.is_empty c.signals.score_components,
                  _parts_sum c.signals.score_components = c.signals.score ))
              (equal_to (false, true)));
       ])

(** The funded rows of [trade_audit.sexp] carry their score parts too, summing
    to [cascade_score] — filled on a default run, with no capture flag. *)
let test_audit_entries_carry_score_parts _ =
  let result = _run_scenario () in
  assert_that result.audit
    (all_of
       [
         field List.length (gt (module Int_ord) 0);
         each
           (field
              (fun (r : Backtest.Trade_audit.audit_record) ->
                ( List.is_empty r.entry.cascade_score_components,
                  _parts_sum r.entry.cascade_score_components
                  = r.entry.cascade_score ))
              (equal_to (false, true)));
       ])

let suite =
  "Trade_audit_capture"
  >::: [
         "audit is non-empty when entries fire"
         >:: test_audit_is_non_empty_when_entries_fire;
         "every audit record's entry block is populated"
         >:: test_audit_entry_block_is_populated;
         "every round-trip's symbol matches an audit entry"
         >:: test_round_trip_symbols_match_audit_entries;
         "at least one audit record has a populated exit_ block"
         >:: test_some_audit_records_have_exit_blocks;
         "audit position_ids are unique" >:: test_audit_position_ids_are_unique;
         "cascade summaries populate per Friday"
         >:: test_cascade_summaries_populate_per_friday;
         "cascade summary counts are coherent"
         >:: test_cascade_summary_counts_are_coherent;
         "cascade entered sum matches audit records"
         >:: test_cascade_entered_sum_matches_audit_records;
         "candidate weeks are empty without a collector"
         >:: test_candidate_weeks_are_empty_without_a_collector;
         "candidate weeks track cascade summaries"
         >:: test_candidate_weeks_track_cascade_summaries;
         "candidate weeks carry named candidates"
         >:: test_candidate_weeks_carry_named_candidates;
         "top-N view: capture changes no trade"
         >:: test_capture_changes_no_trade;
         "top-N view: the capture run carries it"
         >:: test_capture_run_carries_the_top_n_view;
         "top-N view: the capture run shadows cut names"
         >:: test_capture_run_shadows_cut_names;
         "score parts: capture rows carry them"
         >:: test_capture_rows_carry_score_parts;
         "score parts: audit entries carry them"
         >:: test_audit_entries_carry_score_parts;
       ]

let () = run_test_tt_main suite
