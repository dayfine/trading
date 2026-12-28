;; perf-tier: 3
;; perf-tier-rationale: ~500-symbol S&P 500 universe over 5 years (2019-2023, includes COVID + recovery + 2022 bear). Weekly cadence (≤2 h budget). See dev/plans/perf-scenario-catalog-2026-04-25.md tier 3.
;;
;; S&P 500 golden — regression-pinned trading + performance benchmark.
;; Universe is a 491-symbol S&P 500 snapshot (universes/sp500.sexp,
;; generated 2026-04-26). Period covers a full Weinstein cycle:
;;   * 2019: late-cycle advance.
;;   * 2020 H1: COVID crash (Stage 4 trigger).
;;   * 2020 H2 - 2021: V-shaped recovery (Stage 1 → Stage 2 transitions).
;;   * 2022: bear (Stage 4 across most names).
;;   * 2023: recovery, leadership rotation.
;;
;; This is the foundation benchmark for downstream feature work — short-side
;; strategy, segmentation-based stage classifier, stop-buffer tuning, etc.
;; Once metrics here are pinned, follow-on PRs measure against this baseline.
;;
;; Expected ranges are pinned around the canonical run with cushion sized to
;; absorb the start-date IQR observed in the PR #788 fuzz (5 variants at
;; ±2w around 2019-01-02). Re-pin with each deliberate strategy behaviour
;; change; don't bump these to absorb regressions.
;;
;; Measured baseline (2026-05-02, post-#744+#745+#746+#771):
;;   total_return_pct  +60.86  total_trades 86   win_rate ~22.35
;;   sharpe_ratio       0.55   max_drawdown 34.15
;;
;; Verified via PR #788 fuzz: 5 variants ±2w start_date all returned
;; +37.92% to +60.86% / Sharpe 0.41-0.56 / MaxDD 31.28-35.99 / 82-99 trades
;; (see dev/experiments/fuzz-startdate-canonical-full/fuzz_distribution.md).
;; The pin shift from the prior 2026-04-30 baseline (-0.01% / 32 trades /
;; 5.81% MaxDD) reflects the structural changes in #744 (sizing fix), #745
;; (cash-deployment fix), #746 (long/short cap split), and #771 (stop
;; tuning). Bands are sized to absorb the fuzz IQR plus cushion so future
;; small drift (start-date sensitivity, calendar rolls) does not flap CI.
;;
;; (Pre-rename: this metric was named [unrealized_pnl] but its semantics
;; matched the renamed [Metric_types.OpenPositionsValue] — signed mtm value
;; of open positions, NOT true paper P&L. The rename in PR
;; feat/metrics-unrealized-pnl-rename clarifies the distinction; the
;; corrected [UnrealizedPnl] metric (= OpenPositionsValue minus position
;; cost basis) is now also emitted but not yet pinned here.)
;;
;; The S&P 500 is a moving target; the universe sexp is a fixed snapshot
;; so reruns are reproducible. Refresh the universe via the build script
;; (TODO: dev/scripts/build_sp500_universe.sh) when re-baselining.
((name "sp500-2019-2023")
 (description "S&P 500 over 2019-2023 — full Weinstein cycle benchmark — Cell E config")
 (period ((start_date 2019-01-02) (end_date 2023-12-29)))
 (universe_path "universes/sp500.sexp")
 (universe_size 500)
 ;; Cell E rollout 2026-05-11: applies the new standard strategy config
 ;; (max_position_pct_long=0.14, max_long_exposure_pct=0.70, min_cash_pct=0.30,
 ;; stage3 force-exit h=1, laggard rotation h=2). Replaces prior 0.30/0.90/0.10
 ;; default-sized baseline (58.34% / 81 trades / 33.6% DD).
 ;; Measured 2026-05-12 (Cell E, post-#1052 force-liq fix + #1053 metric schema):
 ;;   total_return_pct   50.66  total_trades 264   win_rate 37.5
 ;;   sharpe_ratio       0.56   max_drawdown 21.56 avg_holding_days  40.78
 ;;   open_positions_value 1,221,041
 ;;   sortino_ratio_annualized 0.75   calmar_ratio 0.40   ulcer_index 8.41
 ;; MaxDD cut 12pp (34 → 22), trade count 3.3x. Tolerances ±15%.
 (config_overrides
  (((cash_yield No_yield)) ;; #3137: price-only pin, keeps this regression golden byte-identical
   ((dividend_crediting false) (split_dividend_guard false)) ;; #3137/#3173: no-dividend pin, keeps the metric set byte-identical
   ((portfolio_config ((max_position_pct_long 0.14))))
   ((portfolio_config ((max_long_exposure_pct 0.70))))
   ((portfolio_config ((min_cash_pct 0.30))))
   ((enable_stage3_force_exit true))
   ((stage3_force_exit_config ((hysteresis_weeks 1))))
   ((enable_laggard_rotation true))
   ((laggard_rotation_config ((hysteresis_weeks 2))))))
 ;; Deviations from the live weekly-picks config
 ;; (dev/weekly-picks/live-config-overrides.sexp), enforced by the
 ;; golden_live_drift linter (#2403). Data-only: Scenario.t is
 ;; [@@sexp.allow_extra_fields], so the runner parses and ignores this block.
 (deviates_from_live
  ((cash_yield "price-only regression pin (#3137); the code default (and live config) arm the 3-month T-bill series")
   (dividend_crediting "no-dividend regression pin (#3137); the code default (and live config) credit cash dividends")
   (split_dividend_guard "no-guard regression pin (#3173); the code default (and live config) reject dividend-shaped splits")
   (portfolio_config "record-convention concentration arming (exposure 0.70 / min_cash 0.30, plus position 0.14 where armed); live runs the code defaults")
   (enable_stage3_force_exit "record-convention Stage-3 force-exit arming; live leaves it default-off")
   (stage3_force_exit_config "hysteresis_weeks 1 belongs to the arming above; the code default is 2")
   (enable_laggard_rotation "record-convention laggard-rotation arming; live leaves it default-off")
   (laggard_rotation_config "hysteresis_weeks 2 belongs to the arming above; the code default is 4")
   (extension_stop_config "live arms the extension-stop insurance (trigger 2.0 / trail 0.25, ledger 2026-07-14-extension-stop-insurance-accept); this cell pins the pre-insurance basis")
   (reject_declining_ma_long_entry "live arms the declining-MA long-entry rejection (#1775); this cell pins the pre-arming basis")
   (screening_config "live arms candidate_ranking=Quality (#1782, report ordering) and failed_breakout_tolerance_pct=0.05 (#2084); the backtest defaults stay unarmed per experiment-flag R1")
   (resistance_lookback_bars "live feeds the resistance/support mapper 520 weekly bars for the human report only")
   (entry_through_band_pct "live-only entry-reconciliation band for the printed ticket (#2103); read by Weekly_snapshot_generator, never by on_market_close")
   (sparse_tail_min_bars "live-only sparse-tail eligibility gate (#2083 fix 1); report-layer data hygiene, no backtest consumer")
   (sparse_tail_window_trading_days "live-only sparse-tail eligibility gate (#2083 fix 1); report-layer data hygiene, no backtest consumer")
   (rename_detect_min_overlap_days "live-only ticker-rename detector (#2083 fix 2); report-layer data hygiene, no backtest consumer")
   (rename_detect_match_fraction "live-only ticker-rename detector (#2083 fix 2); report-layer data hygiene, no backtest consumer")))
 ;; Cost-model overlay (PR #1260 wiring). See goldens-small/bull-crash-2015-2020.sexp
 ;; for the full rationale. [retail_default] with per_trade=0 is byte-equal
 ;; to [None] under current wiring (only [apply_per_trade_commission] is
 ;; hooked); spread / per_share will activate once
 ;; [Cost_model.to_engine_costs] is wired into [Panel_runner] — Open work
 ;; item in `dev/status/cost-model.md`. Pinning the overlay declaratively now
 ;; means future wiring lands without touching every golden again.
 (cost_model
  ((per_trade_commission 0.0)
   (per_share_commission 0.0)
   (bid_ask_spread_bps 5.0)
   (market_impact_bps_per_pct_adv 0.0)))
 (expected
  ;; Re-pinned 2026-08-24 for the book-faithful stops basis (PR #2530:
  ;; initial_stop_buffer 1.0 + reset_anchor_on_stalled_cycle default-on;
  ;; user-directed #2486; ledger 2026-08-24-stops-basis-book-faithful).
  ;; ±15% around new-basis actuals at c7660cac3 (dev/experiments/record-baseline-2026-08-24/).
  ;; Re-pinned 2026-06-23 for the A-D-live default flip (synthetic breadth tail).
  ;; A-D-live's conservative COVID gate raised risk metrics here (MaxDD 21.6→31.3,
  ;; Calmar 0.46→0.26); return held (in band). Longshort still beats its long-only twin.
  ;; Re-pinned 2026-07-08 for the warmup 210→364 fix (RS present from the first
  ;; screen; dev/notes/warmup-364-repin-2026-07-08.md), ±15% around 364 actuals:
  ;;   ret 45.73  trades 274  win 36.50  sharpe 0.56  maxDD 24.90  hold 38.67
  ;;   OPV 1,180,589  sortino 0.69  calmar 0.31  ulcer 9.67
  ;; Risk metrics IMPROVED here (DD 31.3→24.9) — the RS-honest early-window
  ;; cohort holds a less crash-exposed 2019 book into COVID on this window.
  ;; Verified IN-BAND under the 2026-07-11 REALISM-DEFAULTS flip (user mandate;
  ;; min_entry_dollar_adv 0.0→1e6 + stale_exit_after_days None→Some 5; ledger
  ;; 2026-07-10-realism-defaults-flip): re-measured against test_data (--parallel 3)
  ;; = 44.43% / 276 / 35.14 / 0.541 / 24.95 / 40.28 / OPV 1,169,563 / sortino 0.670
  ;; / calmar 0.306 / ulcer 10.19 / force_liqs 1 — a −2.8% return drift vs the 364
  ;; center (45.73), all metrics comfortably in-band. SP500 names are liquid, so
  ;; the entry gate is near-inert here (STOP-rule >20% not triggered). Bands
  ;; unchanged.
  ;; RE-PINNED 2026-08-26 for the #2380 RS-trend fix (PR #2555: lookback_bars
  ;; 52->56 makes the trend classifier + its FOUR consumers live for the
  ;; first time; the 4 deeper bars also reach volume/breakout detection).
  ;; +-15% around actuals from the paired run at PR tip 5b6472afd (local,
  ;; pinned worktree, committed store). CORRECTNESS re-pin: per the #2380
  ;; record, NO return-improvement claim attaches to these deltas -- the
  ;; large top-line swings are tail-path reshuffling on a pin, not evidence.

  ;; RE-PINNED 2026-08-26 for the fill-model default flip (PR #2569:

  ;; enable_sim_entry_stoplimit + entry_extension_max_pct 2.0 as the

  ;; default pair -- USER-directed fidelity decision, #2405 precondition;

  ;; entries now rest as StopLimit tickets like live). +-15% around the

  ;; paired-sweep actuals at PR tip aa4a513e2 (local pinned worktree,

  ;; committed store). NO return claim: the swings are entry-timing

  ;; reshuffles on regression pins, not evidence about the fill model.


  ;; RE-PINNED 2026-09-03 for the D1/D2 exit-basis default flip (PR #2648: sim_exit_fill_next_open + stop_skip_entry_bar on). ±15% around the NEW-arm actual at pinned build 398f57111; paired old arm + dissection in dev/experiments/exit-basis-flip-2026-09-03/. Correctness re-pin: no return claim attaches to the delta.
  ;; RE-PINNED 2026-10-25 for the Seeded candidate_ranking default (#3425; ties broken by a seeded hash, not by symbol name). +-15% (total_return_pct: at least +-5pp) around the Seeded actual, failing metrics only; Alphabetical->Seeded: OPV 1,569,054->1,302,898 (GHA 40232165563 vs main 40229425989). Tie-order path change: no return claim.
  ;; RE-PINNED 2026-12-27 for index_prior_stage_from_bars default on (#3917, #3883; user decision 2026-12-27). The previous band was already stale: main has failed it since #3874 (momentum_period 40, 2026-12-22), which the non-blocking golden workflows did not surface, so this re-pin covers both changes. +-15% around the new actual (total_return_pct: at least +-5pp), every pinned metric. Paired local run, committed test bars, only the flag changed (off->on): total_return_pct 26.75->45.53, total_trades 191->181, win_rate 27.23->29.28, sharpe_ratio 0.3724->0.5423, max_drawdown_pct 23.92->23.92, avg_holding_days 64.68->69.41, open_positions_value 1.086e+06->1.406e+06, sortino_ratio_annualized 0.4166->0.6776, calmar_ratio 0.2035->0.3266, ulcer_index 11.45->10.38. No return claim attaches to the delta.
  ((total_return_pct ((min 38.6972) (max 52.3550)))
   (total_trades ((min 153.8500) (max 208.1500)))
   (win_rate ((min 24.8895) (max 33.6740)))
   (sharpe_ratio ((min 0.4609) (max 0.6236)))
   (max_drawdown_pct ((min 20.3324) (max 27.5086)))
   (avg_holding_days ((min 59.0022) (max 79.8265)))
   (open_positions_value ((min 1195163.9540) (max 1616986.5260)))
   (sortino_ratio_annualized ((min 0.5760) (max 0.7793)))
   (calmar_ratio ((min 0.2776) (max 0.3755)))
   (ulcer_index ((min 8.8267) (max 11.9419)))
   ;; wall_seconds pin sized wide (CI ~920s, local parallel ~200s) —
   ;; catches only catastrophic 2x slowdowns per design intent.
   (wall_seconds       ((min 0.0)          (max 1500.0))))))
