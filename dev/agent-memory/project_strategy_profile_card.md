---
name: project-strategy-profile-card
description: "Profile card (#3806 plan, #3808 tool, #3807 benchmark wiring, 12-10): strategy is per-trade convex but NOT market-convex (γ≈0, β≈0.36, defensive via macro cash); scoring arms share one shape, differ only in tail draws"
metadata:
  node_type: memory
  type: project
  originSessionId: d0b6bd60-0f4e-4e98-8f9e-846275e033c2
  modified: 2026-12-10T04:29:15.032Z
---

User asked 2026-12-09 for convexity/antifragility metrics: "the fat tail is not a deficiency", want a few metrics describing different aspects.
Built: plan `dev/plans/strategy-profile-card-2026-12-09.md` (#3806); tool `trading/trading/backtest/strategy_profile/` (#3808, `strategy_profile_bin.exe --cell ARM:SEED:PREFIX ... --data-dir --out-dir --reference ARM [--no-tickers]`); #3807 wires `config.indices.primary` as simulator benchmark so ConcavityCoef/beta/alpha stop reading 0 (were 0 in every run before 12-10). BucketAsymmetry formula sign-cancels: #3809 open.

Scoring-axes card (6 arms × 5 seeds, private repo trading-results 4e4cb84):
- Every arm same shape: win rate 39–41 %, avg win/loss 2.45–2.68, β 0.35–0.38, up/down capture ~.52/.41, ~45 % invested, ~92 % of days below prior peak.
- Weekly γ ≈ 0: defensive (dot-com +4 % vs −49 %, GFC −7 % vs −57 %), not antifragile. Convexity is per trade (R skew 5–6).
- Top-5 trades ≈ 100 % of pnl; arms hit same monsters with different $ or miss some → arms are tail redraws, not shape changes.
- S3 baseline best avg win/loss and longest winner hold; T2 less pain (Ulcer 11.0 vs 12.0) but thinner tail; RL13 longest DD 2,387 d.

**Why:** end-value-only verdicts can't distinguish lost tail vs fragility vs pain trade-off ([[project_edge_is_the_fat_tail]], [[project_26y_path_noise_floor]]).
**How to apply:** run the card on any new arm set alongside the pre-registered read; cards with tickers stay in the private repo. Open next: #3809, cards for score-floor / price-band.

**Directions after the card (12-09, user "go"):**
- A (breakout-gate sub-reasons) was ALREADY DONE: sub-reasons logged since #2550; #3602 found cheap-monster breakout loss = `Stage_setup` at lift ≤1 (breadth), NSS/ADV-floor/top-N all screened closed ([[project_trait_y_low_price]], [[project_monster_funnel_top_of_funnel]]). Don't re-propose.
- B (let winners run) screen, read-only (trading-results c4efa73, `profile-card/winner-exit-screen/`): 10 of 12 distinct +100 % baseline trades exit on `laggard_rotation` (record hysteresis 2), not the stop. After those exits the stock's next-12 m vs SPX: median +0.013 log, mean ex-CLS +0.012, +100 % winners −0.023; APPS/MSTR exits near tops, CLS the one big miss. → exempting winners from laggard = one-name lottery; no build. Caveat: 12 m-hold counterfactual, not trailing-stop.
- D DONE (#3811, merged 2eb9b6491; card re-run trading-results 375a254): marked % invested 52.8 % overall (cost 44.5 %); by macro state Bullish 63.5 % (cost 52.9 %), Neutral 42.1 %, Bearish 18.2 %; same across all six arms. So ~1/3 of NAV is cash even in bullish weeks (where ~90 % of growth is made). Prior screens on that idle cash: concentration probe REJECT, top-N cap 40 dominated, cash-reserve rejected; barbell declined (USER 06-27).
- Bull exposure is time-varying (S3-k0 weekly marked): Bullish median 72 %, p90 95 %; weeks 1–13 of a bull run mean 51 % (39 % of weeks < 40 %), weeks 27+ mean 74 %. Low-bull weeks cluster in post-bear ramps (2009, 2016, 2023, 2012, 2003). USER 12-10 asked about margin to reach 100 % in bull: answered with M4 (unconditional) + leverage-dawn (bull-conditional) REJECTs; ramp is candidate-bound, not cash-bound. Note: [[project_envelope_knobs_dead]]'s "89–99 % deployed" is stale for the current record config.

**C done 12-12 (plan #3813, code #3814 merged 2baf85e63): card aspect G, big-winner capture.** `strategy_profile_bin --monsters <monster_scan breakout CSV>` adds section G + `capture.sexp`: per cell caught count of a fixed >=100 %-run episode list (G1-G5), per arm a paired-seed t test vs `--reference` (t >= 2 = Changes_capture) and Jaccard of caught sets vs own-seed baseline (Redraw / Different_winners). Reference list for v13pit-12710 + validation card in trading-results `scoring-axes-2026-12-07/profile-card/capture/` (d9a1148). Scoring arms: RC Changes_capture (-2.2/seed, t -3.8), RL13 Different_winners (Jaccard 0.35 vs 0.58-0.69; lost GME/MSTR/BTU), RG/T4/T2 Redraw. **How to apply:** run section G on every future arm wave before reading end-NAV gaps; a 0.3 log gap with "Redraw" is a tail draw, not a mechanism. The warehouse must be pulled from R2 to build a new list (`r2_bars.sh pull-dir`, use --jobs 6; 16 lost 6.8k files).
