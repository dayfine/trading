((date 2026-12-28) (slug live-rule-universe)
 (hypothesis
  "Month-end lists built with the weekly picks' own rules (LR: close >= $5, >= $1M average dollar volume, no REITs or preferreds, no size cap, 318 lists) vs the record's 27 yearly top-3000 lists (REF), record config, K = 5 paired 26y. Pre-registered in dev/experiments/live-rule-universe-2026-12-27/PREREG.md at 8eb345220. Rule (user, 2026-12-26): if the data checks pass, LR becomes the baseline whether returns rise or fall. Data check after the run: defective trades hold < 5 pct of summed |w| in every valid seed. Return wording only: higher/lower needs |median| >= 0.20 and >= 4/5 of one sign.")
 (base_scenario
  "live-rule-universe-2026-12-27: 10 cells (REF/LR x k0-k4), SC_SHA 8eb34522009c, image sha256:86a5159aa054, warehouse live-rule-13158, 2000-01-03 -> 2026-06-26 at initial_cash 100k, index_prior_stage_from_bars off; V6 0/0 5/5, LISTWIRED 0, MACROSAME 5/5; mark-free artifacts in results/k0..k4, price-bearing files in the private results repo")
 (window_id live-rule-13158-2000-2026-live100k-kseed5)
 (baseline_label lru-REF)
 (variants
  (
   ((label lru-REF-k0) (config_hash REF-live-rule-universe-seeded-k0@8eb345220) (aggregate (((mean_sharpe 0.54) (mean_calmar 0.26) (mean_return_pct 983.81) (mean_max_drawdown_pct 35.54)))))
   ((label lru-REF-k1) (config_hash REF-live-rule-universe-seeded-k1@8eb345220) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.24) (mean_return_pct 904.15) (mean_max_drawdown_pct 37.68)))))
   ((label lru-REF-k2) (config_hash REF-live-rule-universe-seeded-k2@8eb345220) (aggregate (((mean_sharpe 0.45) (mean_calmar 0.29) (mean_return_pct 572.09) (mean_max_drawdown_pct 25.65)))))
   ((label lru-REF-k3) (config_hash REF-live-rule-universe-seeded-k3@8eb345220) (aggregate (((mean_sharpe 0.41) (mean_calmar 0.24) (mean_return_pct 508.54) (mean_max_drawdown_pct 29.06)))))
   ((label lru-REF-k4) (config_hash REF-live-rule-universe-seeded-k4@8eb345220) (aggregate (((mean_sharpe 0.44) (mean_calmar 0.29) (mean_return_pct 566.90) (mean_max_drawdown_pct 25.49)))))
   ((label lru-LR-k0) (config_hash LR-live-rule-universe-seeded-k0@8eb345220) (aggregate (((mean_sharpe 0.44) (mean_calmar 0.25) (mean_return_pct 595.04) (mean_max_drawdown_pct 30.31)))))
   ((label lru-LR-k1) (config_hash LR-live-rule-universe-seeded-k1@8eb345220) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.30) (mean_return_pct 656.90) (mean_max_drawdown_pct 26.76)))))
   ((label lru-LR-k2) (config_hash LR-live-rule-universe-seeded-k2@8eb345220) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.27) (mean_return_pct 637.83) (mean_max_drawdown_pct 28.50)))))
   ((label lru-LR-k3) (config_hash LR-live-rule-universe-seeded-k3@8eb345220) (aggregate (((mean_sharpe 0.39) (mean_calmar 0.22) (mean_return_pct 475.43) (mean_max_drawdown_pct 30.72)))))
   ((label lru-LR-k4) (config_hash LR-live-rule-universe-seeded-k4@8eb345220) (aggregate (((mean_sharpe 0.43) (mean_calmar 0.25) (mean_return_pct 549.32) (mean_max_drawdown_pct 29.59)))))
  ))
 (verdict Accept)
 (notes
  "ACCEPT ON FIDELITY, NOT ON RETURNS: the data checks pass, so LR becomes the baseline under the user's rule; the baseline moves in a separate PR. Defective trades (VTIQ 2020 in all five seeds, LACO 2020 in three) hold 3.76 / 4.07 / 4.03 / 3.90 / 4.05 pct of summed |w| against the 5 pct line. A second blind read also passes 5/5; pooling every trade either read doubted gives k4 5.25 pct. The pass rests on the rule not covering files on a wrong but constant price scale: counting those would fail every seed. Returns are within path noise: median delta -0.070, 4/5 negative, one trade decides the wording either way (without VTIQ the median is -0.336). SPY total return +706 pct: all five LR seeds and three of five REF seeds end below it. Not licensed: that the live rules pick better or worse stocks. These cells ran with index_prior_stage_from_bars off and all hold MMYT 2023-10-06, so they cannot pin main as it stands (flag on since #3917): rerun on current defaults and repeat the bar walk, or pin the flag false. Writeup: dev/experiments/live-rule-universe-2026-12-27/RESULT.md."))
