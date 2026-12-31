; Findings registry -- one row per backtest finding, naming the guard that
; pins it (issue #3001). Checked by
; trading/devtools/checks/findings_registry_check.sh (dune runtest).
; Rules and status meanings: .claude/rules/findings-registry.md
;
; Row: ((issue N) (ref "...") (finding "...") (guard G) (reason "...") (status S))
;   issue  optional integer; a row needs an issue or a ref
;   guard  none | ((unit (FILE "test name")) (validator Vn) ...)
;   reason required when guard is none
;   status open | fixed | fixed-behind-flag | wontfix | observation
; Validator ids must be registered in
; trading/trading/backtest/validation/lib/validator_checks.ml.
;
; Seeded 2026-09-29 from dev/experiments/obvious-fixes-2026-09-25/salt0-analysis.md
; section 3 plus issues #2961..#2989. Test names re-derived by grep on the tree.

; ---- salt0-analysis section 3, in its own numbering ----

((issue 2961) (ref "salt0-analysis s3 #1")
 (finding "stop exits filled at next open instead of on the trigger bar")
 (guard ((unit ("trading/trading/simulation/test/test_sim_stop_exit_trigger_bar.ml"
                "ON fills the stop exit on the trigger bar"))))
 (status fixed-behind-flag))

((issue 2963) (ref "salt0-analysis s3 #2")
 (finding "Saturday entries filled on Friday's bar")
 (guard ((unit ("trading/trading/simulation/test/test_sim_entry_stoplimit_fresh_bar.ml"
                "on waits for the fresh Monday bar"))
         (validator V13)))
 (status fixed-behind-flag))

((ref "salt0-analysis s3 #3")
 (finding "same-bar stop fill costs -0.6% per shared stop exit")
 (guard none)
 (reason "cost of the faithful fix, measured in a #2961 comment; no mechanism to pin")
 (status observation))

((issue 2966) (ref "salt0-analysis s3 #4-5")
 (finding "automatic 4% stop on 78% of trades; stops inside 2 ATR")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_entry_audit_capture.ml"
                "require_structural_stop: on skips Buffer_fallback"))))
 (status fixed-behind-flag))

((issue 2975) (ref "salt0-analysis s3 #6")
 (finding "installed stop is about half of the audit's suggested_stop (screener proxy read as installed)")
 (guard ((unit ("trading/trading/backtest/test/test_trade_audit.ml"
                "entry_decision sexp writes the screener_proxy_stop key"))
         (validator V21)))
 (status fixed))

((issue 2974) (ref "salt0-analysis s3 #7")
 (finding "trailing stops rarely rise (675 of 724 trades never raised)")
 (guard ((unit ("trading/trading/weinstein/stops/test/test_stop_anchor_rules.ml"
                "correction_must_follow_peak on: pure advance never raises"))
         (unit ("trading/trading/backtest/test/test_stop_log.ml"
                "installed stop, then one raise"))
         (validator V22)))
 (status fixed-behind-flag))

((ref "salt0-analysis s3 #8")
 (finding "shakeouts: stopped names recover")
 (guard none)
 (reason "consequence of #4-7 (findings above); pinned through those rows")
 (status observation))

((ref "salt0-analysis s3 #9")
 (finding "resting tickets never expire in the record spec")
 (guard none)
 (reason "spec-level: entry_order_max_rest_weeks 0 in the record spec; the investor preset uses the 52 week default")
 (status observation))

((issue 2976) (ref "salt0-analysis s3 #10")
 (finding "resting tickets fill in Bearish weeks (bypass the macro gate)")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_entry_ticket_suspend.ml"
                "On: withdraw, then re-issue unchanged"))
         (validator V23)))
 (status fixed-behind-flag))

((ref "salt0-analysis s3 #11")
 (finding "Neutral macro admits buys in bear rallies")
 (guard none)
 (reason "record only; index-stage veto measured REJECT-as-default 2026-09-21")
 (status observation))

((ref "salt0-analysis s3 #12")
 (finding "idle cash while tickets rest")
 (guard none)
 (reason "record only; no mechanism proposed")
 (status observation))

((ref "salt0-analysis s3 #13")
 (finding "result is a few monsters")
 (guard none)
 (reason "salt band pending (chain A); a distributional fact, not a defect")
 (status observation))

((ref "salt0-analysis s3 #14-15")
 (finding "2020-26 invested but flat; picks about equal to alternatives")
 (guard none)
 (reason "explained by #4-8; pinned through those rows")
 (status observation))

((ref "salt0-analysis s3 #16")
 (finding "4-8 positions at 14% each")
 (guard none)
 (reason "record only; see the concentration surface memory")
 (status observation))

((ref "salt0-analysis s3 #17")
 (finding "laggard rotation exits names that keep rising")
 (guard none)
 (reason "open question, no action; rotation is still the profit engine (+$6.0M)")
 (status open))

((ref "salt0-analysis s3 #18")
 (finding "record config is a hybrid of investor and trader dials")
 (guard none)
 (reason "investor preset queued (QUEUE items 3, 4, 7); preset-level, no unit pin")
 (status open))

((issue 2973) (ref "salt0-analysis s3 #19")
 (finding "split basis keeps recurring (audit close raw vs MA adjusted)")
 (guard ((unit ("trading/trading/weinstein/split_corpus/test/test_split_corpus_entry_audit.ml"
                "entry_audit_reports_close_vs_ma_on_one_basis"))
         (validator V20)))
 (status fixed))

((issue 2977) (ref "salt0-analysis s3 #20")
 (finding "weekly stop decisions not recorded")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_stop_decision_capture.ml"
                "sibling positions each get a record"))))
 (status fixed))

((issue 2978) (ref "salt0-analysis s3 #21")
 (finding "review_pack.sh --no-container sed noise on an absent audit report")
 (guard ((unit ("trading/devtools/checks/review_pack_test.sh"
                "no-container: stderr holds only progress lines"))))
 (status fixed))

((ref "salt0-analysis s3 #22")
 (finding "runtime scaling 5y vs 26y")
 (guard none)
 (reason "tracked as QUEUE item 8; long-cell timings recorded in dev/status/perf-long-cells.csv, no pin")
 (status open))

; ---- recent findings not in salt0 section 3 ----

((issue 2982)
 (finding "stop raise mixes split-adjusted MA with raw bars")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_stop_ma_same_basis.ml"
                "later-split tape: flag on raises to the correction low"))
         (validator V22)))
 (status fixed-behind-flag))

((issue 2983)
 (finding "late-Stage-2 stop tighten never fired")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_late_stage2_stop_runner.ml"
                "tightened_level_triggers_exit"))
         (unit ("trading/trading/weinstein/strategy/test/test_late_stage2_stop_runner.ml"
                "writes_tightened_level_into_state"))
         (unit ("trading/trading/weinstein/strategy/test/test_late_stage2_stop_runner.ml"
                "compares_against_state_not_risk_params"))))
 (status fixed))

((issue 2984)
 (finding "no broker stop emitted on entry fill or on stop-level change")
 (guard ((unit ("trading/trading/weinstein/order_gen/test/test_order_gen.ml"
                "sync_entry_fill_emits_initial_stop"))))
 (status fixed))

((issue 2989)
 (finding "re-issued suspended entry tickets not linked to their original placement")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_entry_ticket_suspend.ml"
                "a re-issue event names the first placement"))
         (validator V19)))
 (status fixed))

; ---- share-class twins and short-stop side (#3055) ----

((issue 3015)
 (finding "investor preset held GOOG+GOOGL, two share classes of one issuer")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_share_class_gate.ml"
                "flag on skips second class while first held"))
         (validator V6)))
 (status fixed-behind-flag))

((issue 3035)
 (finding "V6 missed held share-class pairs such as FWONA+FWONK")
 (guard ((unit ("trading/trading/backtest/validation/test/test_validator_twin_check.ml"
                "fwon overlap is a violation"))
         (validator V6)))
 (status fixed))

((issue 3039)
 (finding "short Support_floor installed stop below the entry in pre-#2986 artefacts")
 (guard ((unit ("trading/trading/weinstein/stops/test/test_short_floor_stop_side.ml"
                "short Support_floor stop above entry (#3039)"))))
 (status fixed))

((issue 3043)
 (finding "split_safe_floors on: adjusted floor vs raw entry puts a short stop below entry")
 (guard ((unit ("trading/trading/weinstein/stops/test/test_split_safe_floor_raw_basis.ml"
                "split-safe short Support_floor stop above entry (#3043)"))))
 (status fixed-behind-flag))

((issue 3045)
 (finding "V6 share-class map resolved from -data-dir, missing when data lives elsewhere")
 (guard ((unit ("trading/trading/backtest/validation/test/test_validator_twin_check.ml"
                "run reads map from separate dir"))
         (validator V6)))
 (status fixed))

((issue 3104)
 (finding "split detector reads ADR dividends >5% (FUJIY 2020-09-28, DHLGY 2025-05-06) as 18:17 / 21:20 splits")
 (guard ((unit ("trading/analysis/data/types/test/test_split_detector.ml"
                "strict rule rejects adr dividends (fujiy, dhlgy)"))
         (unit ("trading/analysis/data/types/test/test_split_detector.ml"
                "real 3:2, 2:1, 1:10 detected rule on and off"))))
 (status fixed-behind-flag))

((issue 3109)
 (finding "split detector fires on adjusted-series steps with no raw gap (AABA 2000-02-14, KKD 2001-06-15) and on frozen-adjusted-close days")
 (guard ((unit ("trading/analysis/data/types/test/test_split_detector_misalignment.ml"
                "strict rule rejects aaba, kkd, frozen days"))
         (unit ("trading/analysis/data/types/test/test_split_detector_misalignment.ml"
                "real 2:1 and 1:5 on frozen adjusted close kept"))))
 (status fixed-behind-flag))

((issue 3075) (ref "26y investor review pack AAON-wein-951")
 (finding "a ticket resting across a split fills with the trigger unscaled and the stop rescaled; trades.csv stop columns showed the pre-split install")
 (guard ((unit ("trading/trading/backtest/test/test_stop_log_machine_sync.ml"
                "rested ticket across a split reseeds entry_stop at the fill"))))
 (status open))

((issue 3101) (ref "trader rerun tp-t1-5r-s0-v11 JOE/CTO/EC/BOKF/AEG")
 (finding "catastrophic (fast-crash) exits were recorded as structural StopLoss at the untouched structural stop, reading as stops that filled above their stop")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_stops_runner.ml"
                "catastrophic exit carries its own reason and level (#3101)"))))
 (status fixed))

((issue 3131) (ref "shorts-liveness shB RMD 2008-02-22; short-only soT-5d UMPQ/UCB")
 (finding "short tickets anchored at the base top never fill (RMD 34 % above market); short_min_price gated the screener level, not the order price, so sub-$17 shorts were admitted and margin-called")
 (guard ((unit ("trading/analysis/weinstein/screener/test/test_screener.ml"
                "#3131: short ticket anchors at the breakdown"))
         (unit ("trading/trading/weinstein/strategy/test/test_short_min_price_order_price.ml"
                "#3131: close-priced ticket gates the close"))
         (unit ("trading/trading/weinstein/strategy/test/test_short_min_price_order_price.ml"
                "#3131: armed ticket gates the breakdown level"))))
 (status fixed-behind-flag))

((issue 3145) (ref "short-only Phase A soTs ADSK-wein-314, TPL, CINF, TECK")
 (finding "a Tightened short stop tracked the running MAX of highs, so it could never move down: ADSK held at 41.75 for 137 decisions while the stock fell 70 %")
 (guard ((unit ("trading/trading/weinstein/stops/test/test_short_tightened_ratchet.ml"
                "#3145: short Tightened stop lowered across a decline"))
         (unit ("trading/trading/weinstein/stops/test/test_short_tightened_ratchet.ml"
                "#3145: long Tightened path unaffected"))))
 (status fixed-behind-flag))

((issue 3146) (ref "short-only Phase A soT HEI / HEI-A 2009-03")
 (finding "the share-class gate was long-only: the short book held HEI and HEI-A together (V6 twin position)")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_share_class_gate.ml"
                "#3146: covers_shorts on skips HEI-A short while HEI short held"))
         (unit ("trading/trading/weinstein/strategy/test/test_share_class_gate.ml"
                "#3146: covers_shorts on either side held blocks either side"))
         (validator V6)))
 (status fixed-behind-flag))

((issue 3173) (ref "total-return-26y-2026-10-06 Defect 1: TDG 2013-07-11, WING 2018-02-08, BCH 2010-03-17")
 (finding "large cash dividends on held positions read as 22:19 / 15:14 splits: phantom shares in both arms, credited again under dividend_crediting")
 (guard ((unit ("trading/analysis/data/storage/csv/split_dividend_guard/test/test_split_dividend_guard.ml"
                "tdg special dividend rejected"))
         (unit ("trading/analysis/data/storage/csv/split_dividend_guard/test/test_split_dividend_guard.ml"
                "wing dividend one bar off rejected"))
         (unit ("trading/analysis/data/storage/csv/split_dividend_guard/test/test_split_dividend_guard.ml"
                "bch dividend adjusted amount fallback rejected"))
         (unit ("trading/analysis/data/storage/csv/split_dividend_guard/test/test_split_dividend_guard.ml"
                "real split with vendor row kept"))
         (unit ("trading/analysis/data/storage/csv/split_dividend_guard/test/test_split_dividend_guard.ml"
                "dividend two bars off rejected"))
         (unit ("trading/analysis/data/storage/csv/split_dividend_guard/test/test_split_dividend_guard.ml"
                "vendor split two bars off kept"))
         (unit ("trading/trading/simulation/test/test_split_day_mtm.ml"
                "create_deps_split_guard_keeps_tdg_held"))
         (unit ("trading/trading/simulation/test/test_split_handler_dividend_guard.ml"
                "guard drops dividend split"))
         (unit ("trading/trading/simulation/test/test_split_handler_dividend_guard.ml"
                "detect_and_apply guard keeps held position"))
         (unit ("trading/trading/simulation/test/test_split_handler_dividend_guard.ml"
                "detect_and_apply no guard scales held position"))
         (unit ("trading/trading/weinstein/strategy/test/test_stops_split_dividend_guard.ml"
                "guarded reader drops dividend split"))))
 (status fixed))

((issue 3174) (ref "total-return-26y-2026-10-06: AD 2025-08-20, BKE 2021-12-17")
 (finding "resting sell stops not reduced by the cash dividend on the ex-date: large specials stopped out at the open on the dividend drop")
 (guard ((unit ("trading/analysis/data/storage/csv/ex_dividend_stop/test/test_ex_dividend_stop.ml"
                "AD stop reduced below low"))
         (unit ("trading/analysis/data/storage/csv/ex_dividend_stop/test/test_ex_dividend_stop.ml"
                "BKE stop reduced below low"))
         (unit ("trading/trading/weinstein/strategy/test/test_stops_dividend_runner.ml"
                "AD stop reduced, not hit"))
         (unit ("trading/trading/weinstein/strategy/test/test_stops_dividend_runner.ml"
                "BKE stop reduced, not hit"))))
 (status fixed-behind-flag))

((issue 3138) (ref "26y investor deep-dive 2026-10-05: s1 ADMA $446.7k needed, $427.5k available")
 (finding "an at-fill cash rejection cancels the entry ticket outright and was visible only in the stderr WARN, with no amounts in the artifacts")
 (guard ((unit ("trading/trading/simulation/test/test_entry_cash_rejection.ml"
                "cancelled ticket recorded"))
         (unit ("trading/trading/backtest/test/test_ticket_cancel_observability.ml"
                "a portfolio-rejected fill records a cancel in trade_audit"))))
 (status fixed))

((issue 3147) (ref "short-only Phase A (#3135) D6: ALX 2008-11-25, SUN1 2009-05-07; 74 of 106 soT gap labels")
 (finding "trades.csv labelled a same-day force cover or stop-out as margin_call, and a short's gap through its stop as gap_down")
 (guard ((unit ("trading/trading/backtest/test/test_stop_log.ml"
                "#3147 force cover keeps force_liquidation label"))
         (unit ("trading/trading/backtest/test/test_stop_log.ml"
                "#3147 squeeze stop keeps stop_loss label"))
         (unit ("trading/trading/backtest/test/test_trade_context.ml"
                "short gap-through labelled gap_up"))))
 (status fixed))

((issue 3238) (ref "shorts Phase B reading #3237: A-D Momentum Index constant -11.0 before 2017")
 (finding "committed NYSE breadth fixture held one 1965 row then 2017+, and Ad_bars.load filled only the tail, so 26y runs had no A-D breadth 2000-2016")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_ad_bars_fixture.ml"
                "fixture: composed breadth has no gap over 1998-2020"))
         (unit ("trading/trading/weinstein/strategy/test/test_ad_bars_fixture.ml"
                "fixture: Unicorn breadth alone has no gap over 1998-2020"))
         (unit ("trading/trading/weinstein/strategy/test/test_ad_bars_compose.ml"
                "compose: Synthetic fills an interior Unicorn gap"))
         (unit ("trading/trading/weinstein/strategy/test/test_ad_bars_compose.ml"
                "gap_warnings: one documented line per wide hole"))))
 (status fixed))

((issue 2672) (ref "record-rebase 26y trades: STMP 2021 / CLE 2014 stop fills at stub prints")
 (finding "a delisted symbol's post-delisting stub prints (STMP $327.75 -> $0.04) filled stops at ~$0 and resting entry tickets could fill past the delisting marker")
 (guard ((unit ("trading/analysis/weinstein/snapshot_pipeline/test/test_series_tail.ml"
                "stmp_stub_tail_truncated"))
         (unit ("trading/trading/simulation/test/test_delisted_ticket_cancel_sim.ml"
                "with a marker the ticket never fills"))))
 (status fixed))

((issue 3266) (ref "index-hedge screen #3265 §9 defect 2: SPY 2001-12-31 / 2002-01-04 two weekly bars")
 (finding "week_bucketing keyed weeks on week_number plus the calendar year, so a week crossing 1 January became two weekly bars")
 (guard ((unit ("trading/analysis/technical/indicators/time_period/test/test_week_bucketing.ml"
                "test_week_crossing_new_year_is_one_bucket"))
         (unit ("trading/analysis/technical/indicators/time_period/test/test_week_bucketing.ml"
                "test_week_53_crossing_new_year_is_one_bucket"))))
 (status fixed))

((issue 3388)
 (finding "pit-v12 lists held 127 co-occurring rename twins; both legs of one instrument took top-20 slots (34 weeks per seed); full dedupe moved the 26y record 0.10 band SD; V6 guards held doubles only, a ranking-level twin detector is not built")
 (guard ((validator V6)))
 (status fixed))

((issue 3420) (ref "V12 and stop_fill_distance_pct mixed split bases (NVDA-wein-240, AAON-wein-307)")
 (finding "V12 compared a decision-time stop with a restated post-split fill, and stop_fill_distance_pct did the same; V12 now reads the gate's own decision-time distance from the audit, the column uses the split-restated stop-log level")
 (guard ((unit ("trading/trading/backtest/validation/test/test_post_run_validator.ml"
                "v12_split_straddling_position_passes"))
         (unit ("trading/trading/backtest/validation/test/test_post_run_validator.ml"
                "v12_measures_from_e_not_fill"))
         (unit ("trading/trading/backtest/validation/test/test_post_run_validator.ml"
                "v12_reads_the_gates_own_distance"))
         (unit ("trading/trading/backtest/validation/test/test_validator_stop_macro_checks.ml"
                "load_audit projects gate stop distance"))
         (unit ("trading/trading/backtest/test/test_trade_context.ml"
                "fill distance uses split-restated stop (#3420)"))
         (unit ("trading/trading/backtest/test/test_trade_context.ml"
                "fill distance uses machine stop at fill (#3420)"))))
 (status fixed))

((issue 3420) (ref "V13 counted delisting exits as no-bar fills; cent-rounded fills flagged")
 (finding "V13 had no waiver for a delisted exit dated one session after the last bar (MIME-wein-200, LACO-wein-168) and no cent-rounding tolerance")
 (guard ((unit ("trading/trading/backtest/validation/test/test_post_run_validator.ml"
                "v13_waives_delisting_exit_one_session_after_last_bar"))
         (unit ("trading/trading/backtest/validation/test/test_post_run_validator.ml"
                "v13_still_flags_other_no_bar_fills"))
         (unit ("trading/trading/backtest/validation/test/test_post_run_validator.ml"
                "v13_tolerates_cent_rounded_fill"))))
 (status fixed))

((issue 3420) (ref "cash rejection available was gross cash (ADNT-wein-122)")
 (finding "the cash-rejection record carried current_cash while the refusing check budgets cash plus paper losses; it now also records budgeted")
 (guard ((unit ("trading/trading/simulation/test/test_cancel_handler.ml"
                "on_reject reports the budget the floor applies"))))
 (status fixed))


((issue 3424)
 (finding "force-liquidation recorded a phantom event for a position already closed by its stop the same bar (SIRI 2023-07-25: stop 6.31, close 5.13); the review pack's Filled-from-above detector read null for fills far under the bar's open (SDA 2023-07-12)")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_force_liquidation_runner.ml"
                "#3424 — skip_position_ids suppresses record and exit"))
         (unit ("trading/trading/weinstein/strategy/test/test_force_liquidation_strategy.ml"
                "#3424 — no force-liq record for a stop-closed position (SIRI)"))
         (unit ("trading/devtools/checks/review_pack_test.sh"
                "#3424 fbo: SDA reads filled from above, SDB (inside the 0.5 % tolerance, no audit) stays unknown"))))
 (status fixed))
((issue 3426)
 (finding "laggard rotation read raw closes across a split (forward split = false 50-75% loss exit) and keyed its streak by symbol with no clear on close (re-entry fired on first lagging Friday)")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_laggard_split_streak.ml" "adjusted_returns: 2:1 split inside the window does not read as a loss"))
         (unit ("trading/trading/weinstein/strategy/test/test_laggard_split_streak.ml" "clear_streak_on_close: re-entry does not fire on first lagging Friday"))))
 (status fixed-behind-flag))
((issue 3505)
 (finding "sell stop stored with float noise (23.759999999999998) missed a bar whose low printed 23.76, so the stop fired a day late (SGNT-wein-703); every stop-trigger compare now goes through Trading_base.Stop_trigger")
 (guard ((unit ("trading/trading/simulation/test/test_trigger_bar_stop_fill.ml" "SGNT stop 23.759999999999998 is reached by low 23.76 not 23.77"))
         (unit ("trading/trading/simulation/test/test_trigger_bar_stop_fill.ml" "SGNT stop fills on the bar whose low equals it"))
         (unit ("trading/trading/weinstein/stops/test/test_stop_hit_float_noise.ml" "SGNT stop hit by low 23.76, not 23.77"))))
 (status fixed))
((issue 3659) (ref "observatory read fbt-05: failed-breakout gate basis mix")
 (finding "the failed-breakout admission gate compared the back-adjusted current close with the raw breakout high, so on history it dropped names by the splits and dividends they paid later: the fbt-05 arm kept 0 of the record's 659 trades in later forward-splitters, and ADSK 2003-09 was dropped every week with its raw close above the breakout. The gate now reads Stock_analysis.t.current_raw_close")
 (guard ((unit ("trading/analysis/weinstein/screener/test/test_screener.ml"
                "test_failed_breakout_later_split_raw_close_passes"))))
 (status fixed))
((issue 3664) (ref "#3659 sibling audit: virgin test and supply grade basis mix")
 (finding "the virgin-crossing test and the overhead-supply grade compared the raw breakout with the back-adjusted sketch (520-week high, histogram), so on history a name below its 10-year high passed as virgin when it later split or paid dividends: in fbt-05's S run 374 of 2,816 trades (13 %, an upper bound) passed the virgin test only through the mix, carrying 31-47 % of the record's summed contribution per seed. virgin_supply_basis = One_basis puts the breakout on the sketch's basis for both. The paired K=5 run (vsb-1, #3671) read median D_end -0.35 (the mix carried ~0.35 log of the record); the default flipped from Legacy_mixed to One_basis on correctness (user, 2026-11-17, #3664 comment 6960893659; ledger 2026-11-17-virgin-supply-one-basis-correctness), Legacy_mixed stays selectable")
 (guard ((unit ("trading/trading/weinstein/strategy/test/test_virgin_supply_basis.ml"
                "test_virgin_later_split_not_virgin_on_one_basis"))
         (unit ("trading/trading/weinstein/strategy/test/test_virgin_supply_basis.ml"
                "test_supply_grade_later_split_not_virgin_on_one_basis"))
         (unit ("trading/trading/weinstein/strategy/test/test_virgin_supply_basis.ml"
                "test_default_is_one_basis"))))
 (status fixed))
((issue 3664) (ref "#3659 sibling audit: continuation detector basis mix")
 (finding "the continuation detector divided its raw consolidation range by a mean adjusted close (continuation.ml:114) and tested the adjusted close against the raw consolidation high (:133), so it picked its fires by later corporate actions: replayed on the 16y cells, its price tests fired 31 times where the adjusted/raw factor was below 0.95, against 13,783 on one basis. Both tests now read the raw close (default-off mechanism)")
 (guard ((unit ("trading/analysis/weinstein/stock_analysis/test/test_stock_analysis.ml"
                "test_continuation_later_split_reads_raw_close"))
         (unit ("trading/analysis/weinstein/continuation/test/test_continuation.ml"
                "later split: range and breakout read the raw close"))))
 (status fixed))
((issue 3664) (ref "#3659 sibling audit: range-top freshness basis mix")
 (finding "the F1 range-top freshness clock tested the adjusted close against the raw ticket anchor (entry_freshness.ml:25) and the raw anchor against the adjusted MA (:17), so the range-top route could never admit a name whose adjusted/raw factor was below 0.95 (none of the 5,753 such rt-freshness trades passed the coded test on any screen before entry). Both tests now read the anchor times the as-of split factor (default-off basis)")
 (guard ((unit ("trading/analysis/weinstein/stock_analysis/test/test_stock_analysis.ml"
                "test_freshness_verdict_independent_of_later_splits"))
         (unit ("trading/analysis/weinstein/stock_analysis/test/test_entry_freshness.ml"
                "later forward split: close reads the adjusted anchor"))
         (unit ("trading/analysis/weinstein/stock_analysis/test/test_entry_freshness.ml"
                "later reverse split: anchor clears the adjusted MA"))))
 (status fixed))
((issue 2973) (ref "split corpus scan column: prior-base scan blind after an ex-date")
 (finding "prior-base scan blind for base_end_offset_weeks - 1 weeks after an ex-date: the G14 guard only compares offsets >= base_end_offset_weeks, so breakout / breakdown come wholly from pre-split raw bars (AAPL 2014-06-13 breakout 575.14 vs close 91.28; GE 2021-08-06 14.42 vs 104.52)")
 (guard none)
 (reason "found by the split corpus scan column (test_split_corpus_scan.ml asserts only the guarded dates); the fix (check the boundary over offsets 1..base_end_offset_weeks, or restate) is a strategy change left to a follow-up on #2973")
 (status open))
((issue 2973) (ref "split corpus scan column: split-week weekly bar mixes bases")
 (finding "split-week weekly bar mixes bases when the ex-date is not the week's first trading day: its high is the pre-split raw high but its split factor is read from the post-split close, so the G14 scan keeps it (NVDA 2021-07-20 Tue: breakout 761.68 vs close 219.00 for the rest of the 52-week window). Worst case is a Friday ex-date (ISRG 2017-10-06, 3:1): the split day is the screening day, so the decision-week bar itself has high 1094.55 against close 361.47 and every post-split decision is out of the guarded scope. Second specimen: INFY 2015-06-25 (Thursday ex-date, 2:1, the corpus second split of INFY-2014-12-08): its split week does not open the week, so all 20 weekly decisions from that week to the end of the window fall outside the guarded scope (test_split_corpus_scan.ml pins only the 20 before it); 12 of them have the split week at least base_end_offset_weeks (8) back, where the offset check would otherwise apply")
 (guard none)
 (reason "found by the split corpus scan column (test_split_corpus_scan.ml excludes mid-week ex-dates); fix belongs in the weekly roll-up or the scan, left to a follow-up on #2973")
 (status open))
((issue 2973) (ref "split corpus scan column: resistance / support grade reads raw highs across a split")
 (finding "Resistance.analyze / Support.analyze read raw weekly highs / lows with no split restatement or truncation: the overhead / underneath grade differs from the split-restated tape on 122 of 168 post-split decision dates across the 7 corpus windows (AAPL 2014-06-13 Moderate_resistance vs Clean; GE 2021-08-06 Clean vs Heavy_resistance)")
 (guard none)
 (reason "found by the split corpus scan column; no passing subset to assert, so no unit pin until the grade reads one basis (follow-up on #2973)")
 (status open))
((issue 2973) (ref "split corpus entry-ticket column: MA-fallback anchor on the adjusted MA")
 (finding "MA-fallback entry anchor prices a raw ticket off the classifier's ADJUSTED MA (screener.ml _build_candidate): the ticket moves with the vintage's later splits (AAPL 2014-08-01 trigger 20.13 against a ~96 close; a later 4:1 moves it to 5.03); fires once per split in the corpus, the week the G14 scan truncates to nothing")
 (guard none)
 (reason "found by the split corpus entry-ticket column (test_split_corpus_entry_ticket.ml asserts base-anchored decisions only); reaches an order only when sim_entry_trigger_at_suggested is armed (default prices at the raw close); follow-up on #2973")
 (status open))
((issue 2973) (ref "split corpus stop-fill column: intraday path noise in absolute dollars")
 (finding "intraday path noise is absolute-dollar (price_path.ml noise_scale = volatility_scale * sqrt(dt / n), added to a dollar price), so an intraday-traded stop's fill-vs-trigger % is not invariant across a split: a few bp apart on the corpus ex-date bars (e.g. -4.3 bp post-split vs -1.6 bp pre-split); the fill / no-fill decision agrees")
 (guard none)
 (reason "found by the split corpus stop-fill column (test_split_corpus_stop_fill.ml compares only fill / no-fill for intraday placements); a path-model change moves every golden, so it needs its own paired run; follow-up on #2973")
 (status open))
((issue 2973) (ref "split corpus volume column: ranker volume check drops GMCR's 3:1")
 (finding "Dollar_volume_basis.applied_splits drops GMCR's 2010-05-18 3:1 as stored volume not restated (10-bar median volume jump share ~0.66 >= volume_raw_min_share 0.5), so both true-dollar consumers (the PIT ranker's True_dollars and the armed Liquidity_metric via True_dollar_divisor, same rule) read GMCR's pre-split bars as raw close x stored volume: 3x the no-split tape if the store volume is restated as the corpus assumes. The window cannot settle which side is wrong: mean jump share 0.21 / 0.35 / 0.45 / 0.70 over 20 / 40 / 60 / 100 bars, a genuine 2010 volume rise or a raw-volume delisted file")
 (guard ((unit ("trading/trading/weinstein/split_corpus/test/test_split_corpus_volume.ml"
                "ranker_drops_gmcr_2010_split_pending_finding"))))
 (status open))
((issue 3790) (ref "dividend crediting trusts corrupt vendor amounts")
 (finding "Dividend_crediting credited qty * unadjusted_amount with no plausibility check, so corrupt EODHD rows became cash: AKR 2005-06-28 12700.23529 per share on an $18 stock (scoring-axes T2-k3/T2-k4/T4-k4 credited $6.9M-$8.4M on a $10k position) and HNZ 2003-2013 cents recorded as dollars (stale-e-cap arm C, $157k-$194k). Fixed: an amount above dividend_max_price_fraction (default 0.5) of the held symbol's mark is skipped and counted in skipped_implausible")
 (guard ((unit ("trading/trading/simulation/test/dividends/test_dividend_crediting.ml"
                "implausible vendor rows skipped and counted"))
         (unit ("trading/trading/simulation/test/dividends/test_dividend_crediting.ml"
                "real large specials credited"))))
 (status fixed))
((issue 3799) (ref "trades.csv dividends_received ignores the price cap")
 (finding "Trade_dividends.received summed every held-through unadjusted_amount with no plausibility cap, so trades.csv showed AKR 2005-06-28 as 8,420,256 (663 shares x 12,700.24) while the sim credited about 57k. Fixed: rows above dividend_max_price_fraction x the cum-dividend close (last close strictly before the ex-date, the simulator's mark) contribute 0, via the shared Dividend_crediting.implausible")
 (guard ((unit ("trading/trading/backtest/test/test_trade_dividends.ml"
                "row above the cap contributes 0, a normal row still counts"))
         (unit ("trading/trading/backtest/test/test_trade_dividends.ml"
                "mark is the cum-dividend close, not the ex-date close"))
         (unit ("trading/trading/backtest/test/test_trade_dividends.ml"
                "non-positive mark never rejects"))
         (unit ("trading/trading/backtest/test/test_trade_dividends.ml"
                "price source lookback window edges"))
         (unit ("trading/trading/backtest/test/test_result_writer.ml"
                "dividend price cap reaches Trade_dividends from the result"))
         (unit ("trading/trading/backtest/test/test_runner_hypothesis_overrides.ml"
                "dividend_max_price_fraction override lands in Runner.result"))))
 (status fixed))
((ref "weekly picks tie draw ignored the screen date")
 (finding "the live list drew score ties from seed and ticker only, so its top-20 cut kept different names from the backtest's dated draw")
 (guard ((unit ("trading/trading/weinstein/snapshot/gen/test/test_weekly_snapshot_generator.ml"
                "ties are drawn with the screen date"))))
 (status fixed))
((issue 3941)
 (finding "the 2026-07-31 list was built with no sector rated and passed validation, because a sector ETF without bars was skipped silently")
 (guard ((unit ("trading/trading/weinstein/snapshot/gen/test/test_sector_ratings.ml"
                "a sector fund without bars is named"))
         (unit ("trading/trading/weinstein/snapshot/gen/test/test_weekly_snapshot_generator.ml"
                "a missing sector fund reaches the list's warnings"))
         (unit ("trading/trading/weinstein/snapshot/test/test_snapshot_validator.ml"
                "no_rated_sector_is_a_warning"))))
 (status fixed))
((issue 3949) (ref "weekly picks warehouse shorter than the resistance look-back")
 (finding "weekly.sh loaded prices from 2024-06-01 while overhead resistance looks back 520 weeks, so older highs were invisible and names below them were graded too clean")
 (guard ((unit ("trading/devtools/checks/weekly_picks_dry_run_check.sh"
                "the warehouse reaches back ten years"))))
 (status fixed))
((issue 3957) (ref "VTIQ to NKLA, live-rule baseline")
 (finding "a ticker that changed stays listed under its old name, whose bars freeze at the change, so a held position is marked and stopped on a frozen price")
 (guard ((unit ("trading/devtools/checks/rename_lists_check.sh"
                "a list before the change names the new ticker"))
         (unit ("trading/devtools/checks/rename_lists_check.sh"
                "the frozen ticker leaves on the change date"))))
 (reason "the lists are corrected by rule; the record moved to them on 2026-12-30 (dev/experiments/record-live-rule-2026-12-30)")
 (status fixed))
((issue 3964) (ref "sector labels, live-rule baseline")
 (finding "sector labels cover almost only companies that still trade, so the sector points of the score favour survivors")
 (guard ((unit ("trading/devtools/checks/label_lists_check.sh"
                "blanks are filled, a label stays, a property company leaves"))
         (unit ("trading/devtools/checks/label_lists_check.sh"
                "coverage is reported over all lists"))))
 (reason "the list step exists and is off by default; the baseline lists stay unlabelled until the five-seed comparison is read")
 (status open))
