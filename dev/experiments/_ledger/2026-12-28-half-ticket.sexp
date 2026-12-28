((date 2026-12-28) (slug half-ticket)
 (hypothesis
  "Half-size tickets (risk_per_trade_pct 0.01 -> 0.005 and max_position_pct_long 0.14 -> 0.07) vs the lane baseline S, K = 5 paired tie seeds, 26y. Rule fixed before launch in issue #3906 comments 8133860543 and 8133932631: a median D of -0.20 or less without the HARM flag still closes the arm as a route to more return; drawdown is read separately as a lower-risk setting.")
 (base_scenario
  "observatory lane at e2778c7cf (S = record config on top-3000 PIT v12), 2000-01-01 -> 2026-06-26; V6 agree 5/5; mark-free artifacts in dev/experiments/observatory/runs/e2778c7cf, price-bearing files in the private results repo at 6f400c8")
 (window_id observatory-2000-2026-kseed5)
 (baseline_label obs-S)
 (variants
  (
   ((label obs-S-k0) (config_hash obs-S-seeded-k0@e2778c7cf) (aggregate (((mean_sharpe 0.53) (mean_calmar 0.23) (mean_return_pct 892.13) (mean_max_drawdown_pct 39.01)))))
   ((label obs-S-k1) (config_hash obs-S-seeded-k1@e2778c7cf) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.26) (mean_return_pct 859.23) (mean_max_drawdown_pct 33.98)))))
   ((label obs-S-k2) (config_hash obs-S-seeded-k2@e2778c7cf) (aggregate (((mean_sharpe 0.51) (mean_calmar 0.30) (mean_return_pct 730.43) (mean_max_drawdown_pct 27.40)))))
   ((label obs-S-k3) (config_hash obs-S-seeded-k3@e2778c7cf) (aggregate (((mean_sharpe 0.42) (mean_calmar 0.23) (mean_return_pct 509.20) (mean_max_drawdown_pct 30.90)))))
   ((label obs-S-k4) (config_hash obs-S-seeded-k4@e2778c7cf) (aggregate (((mean_sharpe 0.54) (mean_calmar 0.34) (mean_return_pct 861.48) (mean_max_drawdown_pct 26.19)))))
   ((label obs-half-ticket-k0) (config_hash obs-half-ticket-seeded-k0@e2778c7cf) (aggregate (((mean_sharpe 0.53) (mean_calmar 0.24) (mean_return_pct 577.17) (mean_max_drawdown_pct 31.22)))))
   ((label obs-half-ticket-k1) (config_hash obs-half-ticket-seeded-k1@e2778c7cf) (aggregate (((mean_sharpe 0.50) (mean_calmar 0.31) (mean_return_pct 470.56) (mean_max_drawdown_pct 21.69)))))
   ((label obs-half-ticket-k2) (config_hash obs-half-ticket-seeded-k2@e2778c7cf) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.35) (mean_return_pct 510.09) (mean_max_drawdown_pct 20.37)))))
   ((label obs-half-ticket-k3) (config_hash obs-half-ticket-seeded-k3@e2778c7cf) (aggregate (((mean_sharpe 0.44) (mean_calmar 0.32) (mean_return_pct 375.15) (mean_max_drawdown_pct 19.03)))))
   ((label obs-half-ticket-k4) (config_hash obs-half-ticket-seeded-k4@e2778c7cf) (aggregate (((mean_sharpe 0.51) (mean_calmar 0.34) (mean_return_pct 497.60) (mean_max_drawdown_pct 20.60)))))
  ))
 (verdict Reject)
 (notes
  "LOWER END VALUE, NOT FLAGGED BY THE LANE RULE; closed as a route to more return. D k0-k4 -0.382/-0.520/-0.308/-0.249/-0.476, median -0.382; HARM missed on the year count only (3 seeds, 4 needed). Max drawdown 5.6 to 12.3 points shallower, median 7.8; names held +1.97. Classification: keep-as-axis (both dials stay in config at today's defaults); do not re-run half size as a route to more return. No half-size setting is built: at equal average exposure S on about 72 pct of the account with the rest in T-bills gives about the same (half-ticket +0.07 log, drawdown 0.3 points deeper at the median, both signs change by seed; gaps under about 0.3 log cannot be seen in this run). Not proof that half size is worse. Known fault: BASFY bar 2017-10-06 (#3775) costs k3 0.03 of D. Writeup: dev/experiments/observatory/reads/half-ticket.md."))
