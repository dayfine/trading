;; perf-tier: 2
;; perf-tier-rationale: 302-symbol small universe over 6 years; nightly cadence (≤30 min budget). See dev/plans/perf-scenario-catalog-2026-04-25.md tier 2.
;;
;; Golden scenario: strong bull market through 2020 crash.
;;
;; Baseline re-pinned on 2026-04-18 post-PR #409 (`_held_symbols` now
;; excludes Closed positions → symbols re-enter after stop-out). 302-symbol
;; small universe (`universes/small.sexp`). Representative values:
;;   final_portfolio_value ~4.39M        total_return_pct ~339
;;   total_trades 15 (= n_round_trips)   win_rate ~37
;;   sharpe_ratio ~1.04                  max_drawdown_pct ~37
;;   avg_holding_days ~101               open_positions_value ~4.37M
;;
;; Pre-#409 the count was 6 round-trips because once a symbol's position
;; closed it was blacklisted from re-entry (bug). Post-#409, symbols cycle
;; multiple times.
;;
;; IMPORTANT: `total_trades` = `List.length round_trips` (completed
;; buy→sell cycles), NOT `wincount + losscount`.
;;
;; Previous baseline (1,654 stocks, 2026-04-13) preserved in git history.
;; Ranges are wider than observed values to absorb Hashtbl iteration ordering
;; noise (see PR #298).
;;
;; [open_positions_value] range is wide: goal is to catch regression to
;; exactly 0 (PR #393's fix). (Pre-rename this pin was named
;; [unrealized_pnl] but matched mtm-value semantics; see metric_types.mli
;; for the corrected meaning.)
;;
;; Cell E rollout 2026-05-11: applies the new standard strategy config
;; (max_position_pct_long=0.14, max_long_exposure_pct=0.70, min_cash_pct=0.30,
;; stage3 force-exit h=1, laggard rotation h=2). Replaces prior default-sized
;; baseline (339% return / 15 trades / 37% DD on 0.30/0.90/0.10 sizing).
;; Measured 2026-05-11 (Cell E):
;;   total_return_pct  110.6   total_trades 283   win_rate 41.0
;;   sharpe_ratio       0.93   max_drawdown 18.5  avg_holding_days  46
;;   open_positions_value 2,085,155
;; MaxDD cut by half (37% → 18.5%) via Cell E rotation. Tolerances ±15%.
((name "bull-crash-2015-2020")
 (description "Strong bull market through the 2020 crash — Cell E config")
 (period ((start_date 2015-01-02) (end_date 2020-12-31)))
 (universe_size 302)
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
 ;; Cost-model overlay (PR #1260 wiring). [retail_default] declares the
 ;; expected cost regime: flat-fee retail broker (per_trade=$0, per_share=$0,
 ;; bid_ask=5 bps, no market impact). With the current wiring (only
 ;; [apply_per_trade_commission] hooked into the simulator),
 ;; [per_trade_commission=0.0] means this overlay is byte-equal to
 ;; [cost_model = None]; the pinned ranges below are unchanged. The
 ;; [bid_ask_spread_bps=5.0] and [per_share_commission] knobs will become
 ;; material once [Cost_model.to_engine_costs] is wired into [Panel_runner]
 ;; — Open work item in `dev/status/cost-model.md`. Pinning the overlay
 ;; declaratively now means future wiring lands without touching every
 ;; golden again.
 (cost_model
  ((per_trade_commission 0.0)
   (per_share_commission 0.0)
   (bid_ask_spread_bps 5.0)
   (market_impact_bps_per_pct_adv 0.0)))
 (expected
  ;; Re-pinned 2026-06-23 for the A-D-live default flip (synthetic breadth tail).
  ;; Re-centered 2026-07-08 for the warmup 210→364 fix (RS present from first
  ;; screen; dev/notes/warmup-364-repin-2026-07-08.md): 54.57% / 285 trades.
  ;; Re-pinned 2026-07-11 for the REALISM-DEFAULTS flip (user mandate;
  ;; liquidity_config.min_entry_dollar_adv 0.0→1e6 + stale_exit_after_days
  ;; None→Some 5; ledger 2026-07-10-realism-defaults-flip). A faithfulness basis
  ;; change (no fake fills, no held ghosts), not an alpha claim. This 302-symbol
  ;; window shifts modestly (54.6→48.7 return) — the entry gate drops a handful
  ;; of sub-$1M-ADV small-caps this window once bought. Measured against test_data
  ;; (--parallel 3), ±15% around the flip actuals:
  ;;   ret 48.72  trades 292  win 36.99  sharpe 0.562  maxDD 19.72  hold 42.25
  ;;   OPV 1,330,211  sortino 0.72  calmar 0.35  ulcer 6.68  force_liqs 0
  ;; RE-PINNED 2026-09-03 for the D1/D2 exit-basis default flip (PR #2648: sim_exit_fill_next_open + stop_skip_entry_bar on). ±15% around the NEW-arm actual at pinned build 398f57111 (total_return_pct: at least ±5pp); paired old arm (both knobs pinned false, run directly) + notes in dev/experiments/exit-basis-flip-2026-09-03/. NOTE: the prior pin was already stale — it predates the 2026-08-24 (#2530) and 2026-08-26 (#2569) default flips and the tier-2 nightly runs continue-on-error. Correctness re-pin: no return claim attaches to the delta.
  ;; RE-PINNED 2026-10-11 for the breadth-fixture fix (#3238): the committed
  ;; NYSE A-D fixture held one 1965 row then 2017+, so this window's warmup and
  ;; 2015-2016 ran with no A-D breadth (frozen A-D macro votes). Paired by hand,
  ;; same build base eda54e591, old fixture vs full Unicorn archive:
  ;;   old: ret -9.91  trades 235  win 28.51 maxDD 36.41  (= the old pin centre)
  ;;   new: ret 36.42  trades 210  win 31.43 maxDD 32.33  sharpe 0.420
  ;;        hold 67.11  OPV 985,268.61
  ;; ±15% around the new actual (total_return_pct: at least ±5pp). Correctness
  ;; re-pin of a data defect: no return claim attaches to the delta.
  ;; RE-PINNED 2026-10-13 for the #3266 ISO week-year bucketing fix (a week crossing 1 January is one weekly bar). +-15% around the new actual (total_return_pct: at least +-5pp); paired main-vs-branch table in the PR. Correctness re-pin: no return claim attaches to the delta.
  ;; RE-PINNED 2026-10-25 for the #3404 tie-order default flip (candidate_ranking Alphabetical -> Seeded, tiebreak_seed 0). +-15% around the new actual (total_return_pct: at least +-5pp). Old arm (Alphabetical override, same build): 67.50% / 207 trades / DD 22.02; new: 84.65% / 206 / DD 20.15. One seed is one draw of the tie order (dev/experiments/path-stability-2026-10-23/): no return claim attaches to the delta.
  ;; RE-PINNED 2026-10-31 for the same-day fill insertion order (#3483, #3477). +-15% around the new actual (total_return_pct: at least +-5pp). Base 1323351cc -> PR c65897fdf: ret 84.65->70.26, trades 206->209, DD 20.15->20.70. A same-day order change is one draw of the path (dev/experiments/path-stability-2026-10-23/): no return claim attaches to the delta.
  ;; RE-PINNED 2026-12-27 for index_prior_stage_from_bars default on (#3917, #3883; user decision 2026-12-27). The previous band was already stale: main has failed it since #3874 (momentum_period 40, 2026-12-22), which the non-blocking golden workflows did not surface, so this re-pin covers both changes. +-15% around the new actual (total_return_pct: at least +-5pp), every pinned metric. Paired local run, committed test bars, only the flag changed (off->on): total_return_pct 49.25->49.93, total_trades 209->210, win_rate 30.14->30.95, sharpe_ratio 0.5539->0.5627, max_drawdown_pct 20.78->20.78, avg_holding_days 62.16->62.83, open_positions_value 1.386e+06->1.392e+06. No return claim attaches to the delta.
  ((total_return_pct ((min 42.4444) (max 57.4248)))
   (total_trades ((min 178.5000) (max 241.5000)))
   (win_rate ((min 26.3095) (max 35.5952)))
   (sharpe_ratio ((min 0.4783) (max 0.6471)))
   (max_drawdown_pct ((min 17.6620) (max 23.8956)))
   (avg_holding_days ((min 53.4083) (max 72.2583)))
   (open_positions_value ((min 1183423.2950) (max 1601102.1050))))))
