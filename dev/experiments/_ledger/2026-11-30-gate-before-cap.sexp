((date 2026-11-30) (slug gate-before-cap)
 (hypothesis
  "Cap longs after the stop gate (cap_longs_after_stop_gate, #3754) vs the record, K = 5 paired 26y. Pre-registered in dev/experiments/gate-before-cap-2026-11-30/PREREG.md at d0083593d (#3755): paired delta ln(C3/S3); PASS median >= +0.20, >= 4/5 positive, median dDD <= +3 pp, median dBW >= -0.10; HARM median <= -0.20, >= 4/5 negative; trace Net = sum_A w - sum_D w >= 0.5 delta on >= 3 seeds; S3 tripwire = udr-S3 trades md5; V6 per pair; LIVE >= 30 C3-only longs on >= 3 seeds.")
 (base_scenario
  "gate-before-cap-2026-11-30: 10 cells (S3/C3 x k0-k4), SC_SHA d0083593d, images sha256:3f6295d1efe4 (k0 k1 k2 k4) and sha256:5e93d624a7a6 (k3), warehouse v13pit-12710, corpact-2026-11-23, record spec rk-kK 2000-01-01 -> 2026-06-26 at initial_cash 100k with live-size overrides, pit-v13 top-3000; TRIPWIRE MATCH 5/5; V6 exit 0 5/5; LIVE 953-1005; mark-free artifacts in results/k0..k4, price-bearing files in the private results repo")
 (window_id top3000-pitv13r-2000-2026-live100k-kseed5)
 (baseline_label gbc-S3)
 (variants
  (
   ((label gbc-S3-k0) (config_hash S3-seeded-k0@d0083593d) (aggregate (((mean_sharpe 0.59) (mean_calmar 0.24) (mean_return_pct 1304.38) (mean_max_drawdown_pct 43.01)))))
   ((label gbc-S3-k1) (config_hash S3-seeded-k1@d0083593d) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.23) (mean_return_pct 857.43) (mean_max_drawdown_pct 38.15)))))
   ((label gbc-S3-k2) (config_hash S3-seeded-k2@d0083593d) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.24) (mean_return_pct 614.74) (mean_max_drawdown_pct 32.10)))))
   ((label gbc-S3-k3) (config_hash S3-seeded-k3@d0083593d) (aggregate (((mean_sharpe 0.43) (mean_calmar 0.25) (mean_return_pct 537.18) (mean_max_drawdown_pct 29.56)))))
   ((label gbc-S3-k4) (config_hash S3-seeded-k4@d0083593d) (aggregate (((mean_sharpe 0.48) (mean_calmar 0.31) (mean_return_pct 676.20) (mean_max_drawdown_pct 26.16)))))
   ((label gbc-C3-k0) (config_hash C3-cap-after-gate-seeded-k0@d0083593d) (aggregate (((mean_sharpe 0.17) (mean_calmar 0.07) (mean_return_pct 138.11) (mean_max_drawdown_pct 50.25)))))
   ((label gbc-C3-k1) (config_hash C3-cap-after-gate-seeded-k1@d0083593d) (aggregate (((mean_sharpe 0.26) (mean_calmar 0.11) (mean_return_pct 277.14) (mean_max_drawdown_pct 46.54)))))
   ((label gbc-C3-k2) (config_hash C3-cap-after-gate-seeded-k2@d0083593d) (aggregate (((mean_sharpe 0.23) (mean_calmar 0.09) (mean_return_pct 234.24) (mean_max_drawdown_pct 51.92)))))
   ((label gbc-C3-k3) (config_hash C3-cap-after-gate-seeded-k3@d0083593d) (aggregate (((mean_sharpe 0.24) (mean_calmar 0.10) (mean_return_pct 239.63) (mean_max_drawdown_pct 46.84)))))
   ((label gbc-C3-k4) (config_hash C3-cap-after-gate-seeded-k4@d0083593d) (aggregate (((mean_sharpe 0.27) (mean_calmar 0.11) (mean_return_pct 288.33) (mean_max_drawdown_pct 46.33)))))
  ))
 (verdict Reject)
 (notes
  "C3 vs S3 HARM: delta -1.775 / -0.932 / -0.760 / -0.629 / -0.693, median -0.760 (0/5 positive), median dDD +17.28 pp, dBW median -0.583 (rest -0.177); HARM shape at every year-end 2008-2026. Trace 0/5 (gates positive verdicts only); Net = sum_A - sum_D negative 5/5. Top-5 walk: KSWS (k2/k3) split 2003-12-29 not applied + 2.26x close 2003-09-10, net ~+0.01 log, cannot move HARM. WHY: the pre-gate cap is the bear brake - C3 76 % invested vs 53 % (Neutral 77 vs 42, Bearish 38 vs 18); C3-only Neutral-Friday entries 2000-08 lose 0/5; extra Bullish entries net positive but take the cash S3's winners need (ODSY cash-skipped 5/5; APPS, ADMA, MMYT, MSTR skipped or fill-rejected on most seeds); same -0.8 % NAV per loser, 1.8x the losers, 1.5x the winners. Close per PREREG HARM: do-not-revive without a new mechanism argument; flag stays default-off; picks keep cap-before-gate. Writeup: dev/experiments/gate-before-cap-2026-11-30/RESULTS.md."))
