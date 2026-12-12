---
name: project-scoring-axes-wave
description: "Scoring-axes wave DONE (PR #3801): RC/RL13/T4/T2 HARM, RG INCONCLUSIVE, E0 no single part; reordering a tie-cut redraws the tail"
metadata:
  type: project
---

Wave 2026-12-06/08: E1 RS representation (RC w_positive_rs_flat 20; RG = RC + enable_rs_positive_declining; RL13 rs_trend_lookback 13), E2 score tiers (T4 edges 85/95/105; T2 edge 95), E0 score-part log. Kit dev/experiments/scoring-axes-2026-12-07/ (#3788), SC 328be0825; AKR rerun addendum dev/experiments/scoring-axes-akr-rerun-2026-12-07/ (#3792) reran T2-k3/T2-k4/T4-k4 on #3791 (dividend cap), SRC_ALLOW #3794/#3795 on the user's word.

**Verdict (results PR #3801, RESULTS.md):** RC −0.344 4/5 HARM; RG −0.212 3/5 INCONCLUSIVE (keep-axis, default off); RL13 −0.445 5/5 HARM; T4 −0.230 4/5 HARM; T2 −0.255 4/4 HARM (k3 dropped by V6 ELME/ELMES twin). Close RC 20 / RL13 13 / T4 / T2 do-not-revive. No default change; §4.8 preset not licensed.
- **Why:** top-20 cut binds 1,097 Fridays, sits in a score tie 79.9 % (T4 94 %, T2 96 %); 91–96 % of top-20 unbuyable; any reorder redraws which ~0.6 tickets/week get bought → loses named tail (CLS 2023, MMYT 2023, MSTR, APPS). Flat-RS adds never double. RL13 = crossover inflation. T2's lower max DD = missing 2021–23 MSTR/APPS give-back, not a brake (P1 DD deeper).
- E0: buyable share falls with tier (8.1 → 3.9 %), no single part carries it.
- AKRCHECK false FAIL: trades.csv `dividends_received` ignores the cap (#3799); sim NAV fine.
- S3 control drew high (74th pct of arm cells) — weakest HARM is T2.
- Next options (user's): stop the line; or gate-alone cell (S3 + rs_positive_declining, flat 10). Defects: #3109 phantoms CORE/PNY/DPM, ERG one-bar print, SCTL spin-off.
- RG k2 CORE-quarantine rerun WAIVED (user 2026-12-08); #3801 merged 73a2cbe67.

**How to apply:** don't propose reordering/coarsening the score key again without a new mechanism; the tie-cut redraw dominates. Related: [[project-score-floor-run]], [[project-edge-is-the-fat-tail]], [[project-path-stability-seeded-noise]].
