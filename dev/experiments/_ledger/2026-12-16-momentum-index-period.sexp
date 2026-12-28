((date 2026-12-16) (slug momentum-index-period)
 (hypothesis
  "Momentum Index averaged over 40 weekly bars (MI40, ~ the book's 200-day MA of NYSE net advances) vs the as-built 200 weekly bars (REF), K = 5 paired 26y (#3831). Pre-registered in dev/experiments/momentum-index-period-2026-12-15/PREREG.md at bc36b7803 (#3832), read under do-no-harm: paired delta = ln(NAV_MI40 / NAV_REF); HARM median <= -0.20 and >= 4/5 negative; PASS median >= +0.20, >= 4/5 positive, dDD <= +3 pp, dBW >= -0.10 and trace; NO-HARM median >= -0.10, <= 3/5 negative, dDD <= +3 pp, dBW >= -0.10; else INCONCLUSIVE; V6 and MIWIRED per seed.")
 (base_scenario
  "momentum-index-period-2026-12-15: 10 cells (REF/MI40 x k0-k4), SC_SHA bc36b7803, image sha256:5f1044e66a5a (all seeds), warehouse v13pit-12710, 2000-01-01 -> 2026-06-26 at initial_cash 100k, pit-v13 top-3000 minus BASFY; REF trades md5 = sa-S3-kK 5/5; V6 exit 0 5/5; MIWIRED 5/5; MACRODIFF 95 of 1335 Fridays (one set on all seeds); mark-free artifacts in results/k0..k4, price-bearing files, private card and pack data in the private results repo (7a5bb87)")
 (window_id top3000-pitv13r-2000-2026-live100k-kseed5)
 (baseline_label mi-REF)
 (variants
  (
   ((label mi-REF-k0) (config_hash REF-momentum-period-200-seeded-k0@bc36b7803) (aggregate (((mean_sharpe 0.59) (mean_calmar 0.24) (mean_return_pct 1304.38) (mean_max_drawdown_pct 43.01)))))
   ((label mi-REF-k1) (config_hash REF-momentum-period-200-seeded-k1@bc36b7803) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.23) (mean_return_pct 857.43) (mean_max_drawdown_pct 38.15)))))
   ((label mi-REF-k2) (config_hash REF-momentum-period-200-seeded-k2@bc36b7803) (aggregate (((mean_sharpe 0.49) (mean_calmar 0.25) (mean_return_pct 660.04) (mean_max_drawdown_pct 32.11)))))
   ((label mi-REF-k3) (config_hash REF-momentum-period-200-seeded-k3@bc36b7803) (aggregate (((mean_sharpe 0.44) (mean_calmar 0.25) (mean_return_pct 565.69) (mean_max_drawdown_pct 29.56)))))
   ((label mi-REF-k4) (config_hash REF-momentum-period-200-seeded-k4@bc36b7803) (aggregate (((mean_sharpe 0.50) (mean_calmar 0.32) (mean_return_pct 726.44) (mean_max_drawdown_pct 26.13)))))
   ((label mi-MI40-k0) (config_hash MI40-momentum-period-40-seeded-k0@bc36b7803) (aggregate (((mean_sharpe 0.56) (mean_calmar 0.23) (mean_return_pct 1156.83) (mean_max_drawdown_pct 43.85)))))
   ((label mi-MI40-k1) (config_hash MI40-momentum-period-40-seeded-k1@bc36b7803) (aggregate (((mean_sharpe 0.52) (mean_calmar 0.24) (mean_return_pct 864.96) (mean_max_drawdown_pct 37.66)))))
   ((label mi-MI40-k2) (config_hash MI40-momentum-period-40-seeded-k2@bc36b7803) (aggregate (((mean_sharpe 0.45) (mean_calmar 0.24) (mean_return_pct 572.09) (mean_max_drawdown_pct 31.25)))))
   ((label mi-MI40-k3) (config_hash MI40-momentum-period-40-seeded-k3@bc36b7803) (aggregate (((mean_sharpe 0.41) (mean_calmar 0.24) (mean_return_pct 494.85) (mean_max_drawdown_pct 28.77)))))
   ((label mi-MI40-k4) (config_hash MI40-momentum-period-40-seeded-k4@bc36b7803) (aggregate (((mean_sharpe 0.47) (mean_calmar 0.31) (mean_return_pct 634.74) (mean_max_drawdown_pct 25.43)))))
  ))
 (verdict Inconclusive)
 (notes
  "MI40 vs REF: delta -0.111 / +0.008 / -0.123 / -0.113 / -0.118, median -0.113 (4/5 negative), median dDD -0.69 pp, dBW median -0.091 (rest +0.001) -> not HARM (> -0.20), not NO-HARM (< -0.10 and 4/5 negative) -> INCONCLUSIVE. WHY: one episode. 67 of the 95 differing Fridays fall 2001-01 -> 2003-04, all opening the gate (Bearish -> Neutral 48, Neutral -> Bullish 19): the 40-week NYSE A-D mean was positive through 2001-02 while the 200-week one, still carrying 1997-2000, was not. MI40 placed 23-29 more longs in 2001-02 per seed, 2-4 winners, no doubler, sum w -0.090 to -0.122; card B 2000-02 strategy -10.2 pct vs +3.9 pct. Tops: first Bearish Friday identical at every top 2000-2025; tail capture Redraw (G 26.2 vs 26.0, Jaccard 0.96). Net of 2000-02 the arms are within single-trade redraws (k1 +0.008 = one REF ticket killed by a 1.5 pct cash shortfall). Keep as axis: momentum_period default stays 200; the book-faithfulness call (keep and record the deviation / flip as a units fix at ~ -0.11 log / replay 2001-02 on a second breadth source / stop) goes to the user. Writeup: dev/experiments/momentum-index-period-2026-12-15/README.md ## Result. UPDATE 2026-12-22: USER decided to follow the book ('200d -- just follow the book faithfully'); #3874 (091d7d215) flipped the default to momentum_period 40, accepting about -0.11 log; goldens re-pinned in #3874, #3875 and #3876."))
