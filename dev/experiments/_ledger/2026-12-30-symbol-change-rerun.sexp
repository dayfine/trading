((date 2026-12-30) (slug symbol-change-rerun)
 (hypothesis
  "The live-rule baseline rerun on month-end lists that name the successor of a company whose ticker changed (#3957), K = 5, 26y, two arms: REN = the baseline's settings on the corrected lists, VOL = REN plus true_dollar_volume. Pre-registered in dev/experiments/symbol-change-rerun-2026-12-30/PREREG.md at 1c9369011. Rule: if the data checks pass, VOL becomes the baseline whether returns rise or fall. Data check: defective trades hold < 5 pct of summed |w| in every valid seed; a wrong but constant price scale is not a defect.")
 (base_scenario
  "symbol-change-rerun-2026-12-30: 10 cells (REN, VOL x k0-k4), SC_SHA 1c9369011, image sha256:55ebf7f781b2, warehouse live-rule-13161, lists live-rule-lists-2026-12-30, 2000-01-03 -> 2026-06-26 at initial_cash 100k; V6 0/0, LISTWIRED 0 misses, macro series equal, all cells; mark-free artifacts in results/k0..k4, price-bearing files in the private results repo")
 (window_id live-rule-13161-2000-2026-live100k-kseed5)
 (baseline_label lrr-LR)
 (variants
  (
   ((label scr-VOL-k0) (config_hash VOL-symbol-change-rerun-seeded-k0@1c9369011) (aggregate (((mean_sharpe 0.37) (mean_calmar 0.21) (mean_return_pct 537.48) (mean_max_drawdown_pct 34.73)))))
   ((label scr-VOL-k1) (config_hash VOL-symbol-change-rerun-seeded-k1@1c9369011) (aggregate (((mean_sharpe 0.39) (mean_calmar 0.21) (mean_return_pct 568.88) (mean_max_drawdown_pct 35.49)))))
   ((label scr-VOL-k2) (config_hash VOL-symbol-change-rerun-seeded-k2@1c9369011) (aggregate (((mean_sharpe 0.39) (mean_calmar 0.23) (mean_return_pct 579.48) (mean_max_drawdown_pct 33.19)))))
   ((label scr-VOL-k3) (config_hash VOL-symbol-change-rerun-seeded-k3@1c9369011) (aggregate (((mean_sharpe 0.33) (mean_calmar 0.17) (mean_return_pct 417.30) (mean_max_drawdown_pct 38.72)))))
   ((label scr-VOL-k4) (config_hash VOL-symbol-change-rerun-seeded-k4@1c9369011) (aggregate (((mean_sharpe 0.39) (mean_calmar 0.22) (mean_return_pct 575.36) (mean_max_drawdown_pct 33.50)))))
  ))
 (verdict Accept)
 (notes
  "ACCEPT ON FIDELITY, NOT ON RETURNS: the data checks pass, so VOL becomes the baseline under the rule fixed before the run; the baseline moves in a separate PR. With the stricter of two readers' calls, defective trades hold 0.65 / 0.70 / 0.96 / 0.86 / 0.91 pct of summed |w| against the 5 pct line (the present baseline: 3.81 to 4.30). Returns: median delta VOL - OLD +0.044 log, inside path noise; REN - OLD -0.195 and VOL - REN +0.237, both mostly one position (NKLA, the successor of VTIQ, which REN cannot buy because its stored volume is 30 times too low). NKLA also sets the maximum drawdown in four of five seeds. SPY total return +701 pct to 2026-06-26: every seed ends below it. The volume flag was the kit author's choice; it removes a look-ahead through later splits. Not licensed: a change of the true_dollar_volume code default, or any claim that the correction earns more. Writeup: dev/experiments/symbol-change-rerun-2026-12-30/RESULT.md."))
