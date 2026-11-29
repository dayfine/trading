((date 2026-11-29) (slug universe-depth-rerun)
 (hypothesis
  "Rerun of universe-depth-2026-11-23 (INVALID: v13 rename twins failed V6) on the repaired pit-v13 lists (composition.md5 140ae53e42ab75d812ebbe4350fd5688, #3727/#3734), S3 and U4 only. Pre-registered in dev/experiments/universe-depth-rerun-2026-11-26/PREREG.md, carrying the first run's decision rule and addendum word for word: paired delta ln(U4/S3) per seed; PASS median >= +0.20, >= 4/5 positive, median dDD <= +3 pp; HARM median <= -0.20, >= 4/5 negative; V6-failing seed dropped, < 4 valid = INVALID.")
 (base_scenario
  "universe-depth-rerun-2026-11-26: 10 cells (S3/U4 x k0-k4), kit #3732, build SC_SHA e7412f20, image sha256:3f6295d1efe4, warehouse v13pit-12710, record spec rk-kK 2000-01-01 -> 2026-06-26 at initial_cash 100k with live-size overrides, five Claude cloud sessions 2026-11-29; TRIPWIRE MATCH 5/5 (md5 f7746eb8, 563 lines); V6 agree 5/5; U4 LIVE 5/5 (124-137 deep-band round trips); mark-free artifacts in results/k0..k4, price-bearing files in the private results repo")
 (window_id top3000-top4000-pitv13r-2000-2026-live100k-kseed5)
 (baseline_label udr-S3)
 (variants
  (
   ((label udr-S3-k0) (config_hash S3-seeded-k0@e7412f20) (aggregate (((mean_sharpe 0.59) (mean_calmar 0.24) (mean_return_pct 1304.38) (mean_max_drawdown_pct 43.01)))))
   ((label udr-S3-k1) (config_hash S3-seeded-k1@e7412f20) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.23) (mean_return_pct 857.43) (mean_max_drawdown_pct 38.15)))))
   ((label udr-S3-k2) (config_hash S3-seeded-k2@e7412f20) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.24) (mean_return_pct 614.74) (mean_max_drawdown_pct 32.10)))))
   ((label udr-S3-k3) (config_hash S3-seeded-k3@e7412f20) (aggregate (((mean_sharpe 0.43) (mean_calmar 0.25) (mean_return_pct 537.18) (mean_max_drawdown_pct 29.56)))))
   ((label udr-S3-k4) (config_hash S3-seeded-k4@e7412f20) (aggregate (((mean_sharpe 0.48) (mean_calmar 0.31) (mean_return_pct 676.20) (mean_max_drawdown_pct 26.16)))))
   ((label udr-U4-k0) (config_hash U4-seeded-k0@e7412f20) (aggregate (((mean_sharpe 0.60) (mean_calmar 0.28) (mean_return_pct 1168.56) (mean_max_drawdown_pct 35.75)))))
   ((label udr-U4-k1) (config_hash U4-seeded-k1@e7412f20) (aggregate (((mean_sharpe 0.51) (mean_calmar 0.24) (mean_return_pct 813.68) (mean_max_drawdown_pct 35.55)))))
   ((label udr-U4-k2) (config_hash U4-seeded-k2@e7412f20) (aggregate (((mean_sharpe 0.56) (mean_calmar 0.29) (mean_return_pct 966.77) (mean_max_drawdown_pct 31.95)))))
   ((label udr-U4-k3) (config_hash U4-seeded-k3@e7412f20) (aggregate (((mean_sharpe 0.55) (mean_calmar 0.28) (mean_return_pct 941.82) (mean_max_drawdown_pct 32.94)))))
   ((label udr-U4-k4) (config_hash U4-seeded-k4@e7412f20) (aggregate (((mean_sharpe 0.51) (mean_calmar 0.24) (mean_return_pct 779.52) (mean_max_drawdown_pct 35.65)))))
  ))
 (verdict Inconclusive)
 (notes
  "U4 vs S3 INCONCLUSIVE: per-seed delta -0.102 / -0.047 / +0.400 / +0.492 / +0.125, median +0.125, 3/5 positive, median dDD -0.15 pp. k0/k1 inside the 0.45 floor and untraced (no effect). A2: no bar defect in any top-5 deep-band contributor. WHY: depth displaces rather than adds - the 20-row shortlist is cut before the structural-stop gate and the book is cash-bound, so deep names (~24 % of U4 shortlist rows, same ~90 % gate-fail and ~7 % placement rate) replace top-3000 placements one for one; the sign follows which monsters (APPS, MSTR, CLS, ADMA) each re-drawn path lands. Endpoint fragile: PASS shape at end-2025 (+0.268, 4/5) and at 9 of 27 year-ends. Decision per PREREG: weekly picks stay on top-3000. Writeup: dev/experiments/universe-depth-rerun-2026-11-26/RESULTS.md."))
