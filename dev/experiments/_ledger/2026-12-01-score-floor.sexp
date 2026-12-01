((date 2026-12-01) (slug score-floor)
 (hypothesis
  "Buy only longs scoring >= 95 (F95) or >= 96 (F96) (screening_config min_score_override, #892) vs the record, K = 5 paired 26y. Pre-registered in dev/experiments/score-floor-2026-12-01/PREREG.md at 1033bbf10 (#3769): per arm, paired delta ln(F/S3); PASS median >= +0.20, >= 4/5 positive, median dDD <= +3 pp, median dBW >= -0.10, trace Net = sum_A w - sum_D w >= 0.5 delta on >= 3 seeds; HARM median <= -0.20, >= 4/5 negative; S3 tripwire = udr-S3 trades md5; V6 per pair; LIVE >= 30 differing placed longs on >= 3 seeds; F96 vs F95 description only.")
 (base_scenario
  "score-floor-2026-12-01: 15 cells (S3/F95/F96 x k0-k4), SC_SHA 1033bbf10, image sha256:11be20ea9dd4 (all seeds), warehouse v13pit-12710, corpact-2026-11-23, record spec rk-kK 2000-01-01 -> 2026-06-26 at initial_cash 100k with live-size overrides, pit-v13 top-3000; TRIPWIRE MATCH 5/5; V6 exit 0 10/10; LIVE F95 372-388, F96 515-546; mark-free artifacts in results/k0..k4, price-bearing files and review packs in the private results repo (106d2bf)")
 (window_id top3000-pitv13r-2000-2026-live100k-kseed5)
 (baseline_label sf-S3)
 (variants
  (
   ((label sf-S3-k0) (config_hash S3-seeded-k0@1033bbf10) (aggregate (((mean_sharpe 0.59) (mean_calmar 0.24) (mean_return_pct 1304.38) (mean_max_drawdown_pct 43.01)))))
   ((label sf-S3-k1) (config_hash S3-seeded-k1@1033bbf10) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.23) (mean_return_pct 857.43) (mean_max_drawdown_pct 38.15)))))
   ((label sf-S3-k2) (config_hash S3-seeded-k2@1033bbf10) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.24) (mean_return_pct 614.74) (mean_max_drawdown_pct 32.10)))))
   ((label sf-S3-k3) (config_hash S3-seeded-k3@1033bbf10) (aggregate (((mean_sharpe 0.43) (mean_calmar 0.25) (mean_return_pct 537.18) (mean_max_drawdown_pct 29.56)))))
   ((label sf-S3-k4) (config_hash S3-seeded-k4@1033bbf10) (aggregate (((mean_sharpe 0.48) (mean_calmar 0.31) (mean_return_pct 676.20) (mean_max_drawdown_pct 26.16)))))
   ((label sf-F95-k0) (config_hash F95-min-score-95-seeded-k0@1033bbf10) (aggregate (((mean_sharpe 0.41) (mean_calmar 0.21) (mean_return_pct 436.44) (mean_max_drawdown_pct 31.36)))))
   ((label sf-F95-k1) (config_hash F95-min-score-95-seeded-k1@1033bbf10) (aggregate (((mean_sharpe 0.36) (mean_calmar 0.18) (mean_return_pct 344.78) (mean_max_drawdown_pct 31.96)))))
   ((label sf-F95-k2) (config_hash F95-min-score-95-seeded-k2@1033bbf10) (aggregate (((mean_sharpe 0.36) (mean_calmar 0.19) (mean_return_pct 334.65) (mean_max_drawdown_pct 30.03)))))
   ((label sf-F95-k3) (config_hash F95-min-score-95-seeded-k3@1033bbf10) (aggregate (((mean_sharpe 0.36) (mean_calmar 0.18) (mean_return_pct 344.36) (mean_max_drawdown_pct 32.33)))))
   ((label sf-F95-k4) (config_hash F95-min-score-95-seeded-k4@1033bbf10) (aggregate (((mean_sharpe 0.39) (mean_calmar 0.20) (mean_return_pct 388.96) (mean_max_drawdown_pct 31.23)))))
   ((label sf-F96-k0) (config_hash F96-min-score-96-seeded-k0@1033bbf10) (aggregate (((mean_sharpe 0.24) (mean_calmar 0.14) (mean_return_pct 177.45) (mean_max_drawdown_pct 27.66)))))
   ((label sf-F96-k1) (config_hash F96-min-score-96-seeded-k1@1033bbf10) (aggregate (((mean_sharpe 0.24) (mean_calmar 0.14) (mean_return_pct 173.07) (mean_max_drawdown_pct 27.75)))))
   ((label sf-F96-k2) (config_hash F96-min-score-96-seeded-k2@1033bbf10) (aggregate (((mean_sharpe 0.23) (mean_calmar 0.13) (mean_return_pct 169.46) (mean_max_drawdown_pct 28.77)))))
   ((label sf-F96-k3) (config_hash F96-min-score-96-seeded-k3@1033bbf10) (aggregate (((mean_sharpe 0.23) (mean_calmar 0.13) (mean_return_pct 171.11) (mean_max_drawdown_pct 29.83)))))
   ((label sf-F96-k4) (config_hash F96-min-score-96-seeded-k4@1033bbf10) (aggregate (((mean_sharpe 0.24) (mean_calmar 0.15) (mean_return_pct 178.85) (mean_max_drawdown_pct 26.91)))))
  ))
 (verdict Reject)
 (notes
  "F95 vs S3 HARM: delta -0.962 / -0.767 / -0.497 / -0.360 / -0.462, median -0.497 (0/5 positive), median dDD -2.07 pp, dBW median -0.136 (rest -0.448); F96 vs S3 HARM: -1.622 / -1.255 / -0.976 / -0.855 / -1.024, median -1.024 (0/5), dDD -3.32 pp, dBW -0.049 (rest -1.053); HARM shape at every year-end 2010-2026, all 25 cross-seed pairings negative. Trace 0/5 (gates PASS only); Net = sum_A - sum_D negative 5/5 both arms; 87-98 pct of cohort D scored below the floor and carry all of D's sum w. Top-5 walk: no confirmed defect in A; SK (D, suspect zero-volume series, not confirmed) bounded, HARM holds (F95 median -0.415, F96 -0.943). WHY: the record long score caps a later-Stage-2 name at 90 (no stage points), so any floor > 90 removes the virgin re-admission class (15 pct of S3 trips, mean w +0.87 pct vs early +0.37, breakout +0.12; 14 of 41 doublers); per-trip mean w falls with score at the record config. The list falls below 20 on 57 / 87 pct of open Fridays; invested 40 / 28 pct vs 53 (Bullish 50 / 35 vs 64, Neutral 25 / 16 vs 42, Bearish 13 / 7 vs 18); nearly all the loss accrues on Bullish-read days; the freed cash buys S3's cash skips (94 pct of F95 A), no better per trip and fewer than half as many. Signatures: fewer tail draws + idle cash; not a lost brake (W1 +0.04 / +0.07 5/5, but the 2009 and 2023 reopen winners ODSY, CLS, MMYT are sub-floor). Floor collapses seed spread (SD 0.088 / 0.015 vs 0.311). F96 vs F95 -0.494 (5/5): the 95 tier out-earns the >= 96 tier. Close per PREREG HARM: do-not-revive at 95 or 96 without a new mechanism argument; min_score_override stays (default None, screener ablation axis); picks unchanged. Writeup: dev/experiments/score-floor-2026-12-01/RESULTS.md."))
