((date 2026-12-28) (slug live-rule-rerun)
 (hypothesis
  "The month-end live-rule lists (LR) rerun on main's defaults, index_prior_stage_from_bars on (#3917), K = 5, 26y. Pre-registered in dev/experiments/live-rule-rerun-2026-12-28/PREREG.md at 59cbe3c51. Rule (user, 2026-12-26): if the data checks pass, LR becomes the baseline whether returns rise or fall. Data check: defective trades hold < 5 pct of summed |w| in every valid seed; a wrong but constant price scale is not a defect.")
 (base_scenario
  "live-rule-rerun-2026-12-28: 5 cells (LR x k0-k4), SC_SHA 59cbe3c51, image sha256:55ebf7f781b2, warehouse live-rule-13158, 2000-01-03 -> 2026-06-26 at initial_cash 100k; V6 0/0 5/5, LISTWIRED 0, MACROSERIES 5/5; mark-free artifacts in results/k0..k4, price-bearing files in the private results repo")
 (window_id live-rule-13158-2000-2026-live100k-kseed5)
 (baseline_label lru-LR)
 (variants
  (
   ((label lrr-LR-k0) (config_hash LR-live-rule-rerun-seeded-k0@59cbe3c51) (aggregate (((mean_sharpe 0.41) (mean_calmar 0.23) (mean_return_pct 507.78) (mean_max_drawdown_pct 30.70)))))
   ((label lrr-LR-k1) (config_hash LR-live-rule-rerun-seeded-k1@59cbe3c51) (aggregate (((mean_sharpe 0.43) (mean_calmar 0.20) (mean_return_pct 530.14) (mean_max_drawdown_pct 35.11)))))
   ((label lrr-LR-k2) (config_hash LR-live-rule-rerun-seeded-k2@59cbe3c51) (aggregate (((mean_sharpe 0.44) (mean_calmar 0.23) (mean_return_pct 569.15) (mean_max_drawdown_pct 31.78)))))
   ((label lrr-LR-k3) (config_hash LR-live-rule-rerun-seeded-k3@59cbe3c51) (aggregate (((mean_sharpe 0.39) (mean_calmar 0.19) (mean_return_pct 433.68) (mean_max_drawdown_pct 34.00)))))
   ((label lrr-LR-k4) (config_hash LR-live-rule-rerun-seeded-k4@59cbe3c51) (aggregate (((mean_sharpe 0.43) (mean_calmar 0.24) (mean_return_pct 545.99) (mean_max_drawdown_pct 30.01)))))
  ))
 (verdict Accept)
 (notes
  "ACCEPT ON FIDELITY, NOT ON RETURNS: the data checks pass, so LR on today's defaults becomes the baseline under the user's rule; the baseline moves in a separate PR. Defective trades (VTIQ 2020 in all seeds, LACO 2020 in k1 k2 k4, GRA 2015 in k3 k4) hold 3.81 / 4.15 / 4.12 / 4.16 / 4.30 pct of summed |w| against the 5 pct line; a blind second read finds the same walked defects. Thin in k4: 4.62 pct with uncertain trades counted (5.03 before a filing cleared MRUS in review). The pass rests on the rule not covering files on a wrong but constant price scale (7.5 to 8.2 pct with them) nor file faults that leave the return right. Returns against the flag-off LR cells: median delta -0.098, 5/5 negative, inside path noise (p = 0.15), all of it MMYT 2023-10-06 not bought; +0.091 without that trade. SPY total return +701 pct to 2026-06-26: every seed ends below it. Not licensed: any change of a strategy default, or that these lists pick better stocks. Writeup: dev/experiments/live-rule-rerun-2026-12-28/RESULT.md."))
