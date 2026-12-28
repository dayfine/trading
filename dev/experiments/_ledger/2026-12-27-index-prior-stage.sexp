((date 2026-12-27) (slug index-prior-stage)
 (hypothesis
  "index_prior_stage_from_bars on (IP: the macro reads the primary index's previous stage from its own bars) vs off (REF: no previous stage), record spec, K = 5 paired 26y (#3883 defect 1, #3894). Pre-registered in dev/experiments/index-prior-stage-2026-12-26/PREREG.md and ADDENDUM-1.md at a26f78fb6, read under do-no-harm: HARM median <= -0.20 and >= 4/5 negative; PASS median >= +0.20, >= 4/5 positive, dDD <= +3 pp, dBW >= -0.10 and trace; NO-HARM median >= -0.10, <= 3/5 negative, dDD <= +3 pp, dBW >= -0.10; else INCONCLUSIVE.")
 (base_scenario
  "index-prior-stage-2026-12-26: 10 cells (REF/IP x k0-k4), SC_SHA a26f78fb6981, image sha256:86a5159aa054, 2000-01-03 -> 2026-06-25 at initial_cash 100k, pit-v13 top-3000 minus BASFY; REF trades md5 = asr-REF-kK 5/5; V6 exit 0 5/5; IPWIRED 5/5 (123 of 1335 Fridays); 11 gate Fridays; mark-free artifacts in results/k0..k4, price-bearing files in the private results repo")
 (window_id top3000-pitv13r-2000-2026-live100k-kseed5)
 (baseline_label ips-REF)
 (variants
  (
   ((label ips-REF-k0) (config_hash REF-index-prior-stage-off-seeded-k0@a26f78fb6) (aggregate (((mean_sharpe 0.56) (mean_calmar 0.23) (mean_return_pct 1156.83) (mean_max_drawdown_pct 43.85)))))
   ((label ips-REF-k1) (config_hash REF-index-prior-stage-off-seeded-k1@a26f78fb6) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.24) (mean_return_pct 864.96) (mean_max_drawdown_pct 37.66)))))
   ((label ips-REF-k2) (config_hash REF-index-prior-stage-off-seeded-k2@a26f78fb6) (aggregate (((mean_sharpe 0.45) (mean_calmar 0.24) (mean_return_pct 572.09) (mean_max_drawdown_pct 31.25)))))
   ((label ips-REF-k3) (config_hash REF-index-prior-stage-off-seeded-k3@a26f78fb6) (aggregate (((mean_sharpe 0.41) (mean_calmar 0.24) (mean_return_pct 494.85) (mean_max_drawdown_pct 28.77)))))
   ((label ips-REF-k4) (config_hash REF-index-prior-stage-off-seeded-k4@a26f78fb6) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.31) (mean_return_pct 634.74) (mean_max_drawdown_pct 25.43)))))
   ((label ips-IP-k0) (config_hash IP-index-prior-stage-on-seeded-k0@a26f78fb6) (aggregate (((mean_sharpe 0.53) (mean_calmar 0.22) (mean_return_pct 994.98) (mean_max_drawdown_pct 42.59)))))
   ((label ips-IP-k1) (config_hash IP-index-prior-stage-on-seeded-k1@a26f78fb6) (aggregate (((mean_sharpe 0.51) (mean_calmar 0.23) (mean_return_pct 828.78) (mean_max_drawdown_pct 37.66)))))
   ((label ips-IP-k2) (config_hash IP-index-prior-stage-on-seeded-k2@a26f78fb6) (aggregate (((mean_sharpe 0.43) (mean_calmar 0.23) (mean_return_pct 505.00) (mean_max_drawdown_pct 30.20)))))
   ((label ips-IP-k3) (config_hash IP-index-prior-stage-on-seeded-k3@a26f78fb6) (aggregate (((mean_sharpe 0.39) (mean_calmar 0.23) (mean_return_pct 451.30) (mean_max_drawdown_pct 29.07)))))
   ((label ips-IP-k4) (config_hash IP-index-prior-stage-on-seeded-k4@a26f78fb6) (aggregate (((mean_sharpe 0.44) (mean_calmar 0.28) (mean_return_pct 550.54) (mean_max_drawdown_pct 26.16)))))
  ))
 (verdict Inconclusive)
 (notes
  "INCONCLUSIVE (row 5): median delta -0.105, 5/5 negative, dDD +0.00 pp, dBW -0.030; NO-HARM fails on sign count and, by 0.005, on the median. The loss is one ticket shared by all five seeds: MMYT, listed 2023-10-06, +154.5 pct in REF, never bought by IP. The other blocked tickets cost about nothing (direct effect without it -0.002 to +0.037), so 5/5 is one observation. All ten closed Fridays come from the macro voting Bearish on a Stage 3 index, which the book reference calls caution and not a veto; a post-run replay with a neutral Stage 3 vote moves 11 Fridays and one gate Friday. Field stays an axis. DEFAULT FLIPPED ON 2026-12-27 BY USER DECISION, a human-gated R3 override for faithfulness (the book needs prior-stage context to label a flat average), taken knowingly against this result: it is NOT an Accept and claims no return. Every arm written after the flip that does not pin index_prior_stage_from_bars runs with it ON, unlike every earlier recorded run except this A/B's own IP arms; pin false to reproduce those. Writeup: dev/experiments/index-prior-stage-2026-12-26/RESULT.md."))
