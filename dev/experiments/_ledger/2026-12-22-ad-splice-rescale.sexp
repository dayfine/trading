((date 2026-12-22) (slug ad-splice-rescale)
 (hypothesis
  "ad_splice_rescale on (RS: synthetic A-D tail rescaled to the NYSE scale at the 2020-02-10 join, factor over 504 calibration days) vs off (REF), record spec at momentum_period 40, K = 5 paired 26y (#3834). Pre-registered in dev/experiments/ad-splice-rescale-2026-12-22/PREREG.md at 566561310 (#3835 branch), read under do-no-harm: row 1 GATE-INERT when macro trend never differs; HARM median <= -0.20 and >= 4/5 negative; PASS median >= +0.20, >= 4/5 positive, dDD <= +3 pp, dBW >= -0.10 and trace; NO-HARM median >= -0.10, <= 3/5 negative, dDD <= +3 pp, dBW >= -0.10; else INCONCLUSIVE; V6 and RSWIRED per seed.")
 (base_scenario
  "ad-splice-rescale-2026-12-22: 10 cells (REF/RS x k0-k4), SC_SHA 56656131009a, image sha256:86a5159aa054 (all seeds), warehouse v13pit-12710, 2000-01-01 -> 2026-06-26 at initial_cash 100k, pit-v13 top-3000 minus BASFY; REF trades md5 = mi-MI40-kK 5/5; V6 exit 0 5/5; RSWIRED 5/5; MACRODIFF 0 of 1335 Fridays 5/5; mark-free artifacts in results/k0..k4, price-bearing files in the private results repo")
 (window_id top3000-pitv13r-2000-2026-live100k-kseed5)
 (baseline_label asr-REF)
 (variants
  (
   ((label asr-REF-k0) (config_hash REF-ad-splice-rescale-off-mi40-seeded-k0@566561310) (aggregate (((mean_sharpe 0.56) (mean_calmar 0.23) (mean_return_pct 1156.83) (mean_max_drawdown_pct 43.85)))))
   ((label asr-REF-k1) (config_hash REF-ad-splice-rescale-off-mi40-seeded-k1@566561310) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.24) (mean_return_pct 864.96) (mean_max_drawdown_pct 37.66)))))
   ((label asr-REF-k2) (config_hash REF-ad-splice-rescale-off-mi40-seeded-k2@566561310) (aggregate (((mean_sharpe 0.45) (mean_calmar 0.24) (mean_return_pct 572.09) (mean_max_drawdown_pct 31.25)))))
   ((label asr-REF-k3) (config_hash REF-ad-splice-rescale-off-mi40-seeded-k3@566561310) (aggregate (((mean_sharpe 0.41) (mean_calmar 0.24) (mean_return_pct 494.85) (mean_max_drawdown_pct 28.77)))))
   ((label asr-REF-k4) (config_hash REF-ad-splice-rescale-off-mi40-seeded-k4@566561310) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.31) (mean_return_pct 634.74) (mean_max_drawdown_pct 25.43)))))
   ((label asr-RS-k0) (config_hash RS-ad-splice-rescale-on-mi40-seeded-k0@566561310) (aggregate (((mean_sharpe 0.56) (mean_calmar 0.23) (mean_return_pct 1156.83) (mean_max_drawdown_pct 43.85)))))
   ((label asr-RS-k1) (config_hash RS-ad-splice-rescale-on-mi40-seeded-k1@566561310) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.24) (mean_return_pct 864.96) (mean_max_drawdown_pct 37.66)))))
   ((label asr-RS-k2) (config_hash RS-ad-splice-rescale-on-mi40-seeded-k2@566561310) (aggregate (((mean_sharpe 0.45) (mean_calmar 0.24) (mean_return_pct 572.09) (mean_max_drawdown_pct 31.25)))))
   ((label asr-RS-k3) (config_hash RS-ad-splice-rescale-on-mi40-seeded-k3@566561310) (aggregate (((mean_sharpe 0.41) (mean_calmar 0.24) (mean_return_pct 494.85) (mean_max_drawdown_pct 28.77)))))
   ((label asr-RS-k4) (config_hash RS-ad-splice-rescale-on-mi40-seeded-k4@566561310) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.31) (mean_return_pct 634.74) (mean_max_drawdown_pct 25.43)))))
  ))
 (verdict Inconclusive)
 (notes
  "GATE-INERT (PREREG row 1): RS changes the Momentum Index after the 2020-02-10 join on every seed (RSWIRED 5/5) but macro trend and breadth state differ on 0 of 1335 Fridays, so trades.csv is identical RS vs REF 5/5 and every delta is 0. Ledger verdict Inconclusive because the enum has no gate-inert value; the reading licenses a flip proposal as a user decision item (data correctness, free on end value), not a promotion. Sharpe/calmar aggregates are the mi-MI40 values from the 2026-12-16 entry: REF trades md5 equals mi-MI40 5/5 on a different build. Writeup: dev/experiments/ad-splice-rescale-2026-12-22/RESULT.md."))
