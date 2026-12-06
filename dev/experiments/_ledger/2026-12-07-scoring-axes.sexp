((date 2026-12-07) (slug scoring-axes)
 (hypothesis
  "PRE-REGISTERED, NOT RUN. Plan dev/plans/scoring-axes-2026-12-06.md (#3783) wave after pre-steps, pre-registered in dev/experiments/scoring-axes-2026-12-07/PREREG.md. E1 (RS label, do-no-harm): RC = w_positive_rs_flat 20 (rising = flat, #3784), RG = RC + enable_rs_positive_declining (direction as a gate, #2556), RL13 = rs_trend_lookback 13 (#3787). E2 (coarse score key, do-no-harm): T4 = score_tier_edges (85 95 105), T2 = (95) (#3785). Each vs one shared S3 control, K = 5 paired 26y. Rule: PASS median delta >= +0.20, >= 4/5 positive, median dDD <= +3 pp, median dBW >= -0.10, trace test; HARM median <= -0.20 and >= 4/5 negative; NO-HARM median >= -0.10, at most 3/5 negative, median dDD <= +3 pp, median dBW >= -0.10; else INCONCLUSIVE; arm SD > 1.5x S3's caps RC/RG/T4/T2 at INCONCLUSIVE on the return clauses. No outcome flips a default: PASS / NO-HARM = eligible for the confirmation grid only. E0: S3 k0 + --emit-candidates (#3786), score-part log, no verdict.")
 (base_scenario
  "scoring-axes-2026-12-07: 33 cells. S3 and RC/RG/RL13/T4/T2 x k0-k4 on the record spec udr-S3-kK (live size 100k, pit-v13 top-3000 yearly schedule minus BASFY on every seed, #3775 open; 2000-01-01 -> 2026-06-26, warehouse v13pit-12710, corpact-2026-11-23, bars data-20261123); E0 = udr-S3-k0 unchanged + --emit-candidates; S3u = udr-S3-k1/k2 unchanged. Tripwire per seed: E0 / S3u trades md5 = udr-S3-kK (k0-k2), S3 = sf2q-S3-kK (k3/k4). SC_SHA = the main commit merging the kit after #3784-#3787. Cloud sessions, one per seed.")
 (window_id top3000-pitv13r-noBASFY-2000-2026-live100k-kseed5)
 (baseline_label sa-S3)
 (variants
  (((label sa-RC) (config_hash sa-RC-w-positive-rs-flat-20-seeded-k0-k4-noBASFY) (aggregate ()))
   ((label sa-RG) (config_hash sa-RG-rs-flat-20-plus-positive-declining-gate-seeded-k0-k4-noBASFY) (aggregate ()))
   ((label sa-RL13) (config_hash sa-RL13-rs-trend-lookback-13-seeded-k0-k4-noBASFY) (aggregate ()))
   ((label sa-T4) (config_hash sa-T4-score-tier-edges-85-95-105-seeded-k0-k4-noBASFY) (aggregate ()))
   ((label sa-T2) (config_hash sa-T2-score-tier-edges-95-seeded-k0-k4-noBASFY) (aggregate ()))))
 (verdict Inconclusive)
 (notes
  "STATUS: PRE-REGISTERED (no cell has run). The ledger schema has no pending verdict (Experiment_ledger.verdict = Accept | Reject | Inconclusive), so the verdict field holds Inconclusive as a placeholder until the results PR rewrites this entry with the per-arm reads (do-no-harm rows, PREREG.md). Do not read this entry as a result. Cells: k0 E0, S3, RC, RG, RL13, T4, T2; k1/k2 S3u, S3 and the five arms; k3/k4 S3 and the five arms. Not run, per plan s2 pre-steps: RL8 (P1 flip rate missed the bar), E3 Q07/QM (P3), E4 W (P4)."))
