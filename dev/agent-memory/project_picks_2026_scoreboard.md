---
name: project-picks-2026-scoreboard
description: All 50 2026 Fridays regenerated on 6ce8cfbde (#3824) + per-pick outcome scoreboard; 49 actionable picks, OOS median -10 % vs GSPC, 0 doublers since July
metadata:
  type: project
---
2026-12-14: weekly picks for every Friday 2026-01-02..12-11 regenerated on one build (6ce8cfbde, record profile, with #3820 breadth macro), superseding earlier rows. Public summaries #3824; private records + scoreboard trading-results 64c208f (`dev/experiments/picks-scoreboard-2026-12-14/`, prereg 9ccf6cd; scripts extract.sh/score.awk/score.sh/summary.awk).

- 940 listed longs, only 49 actionable (866 record_would_skip fallback stop, 25 extended).
- Actionable filled: in-sample 13 (median log -0.105, 2 doubled MPC/TWLO), out-of-sample 13 (median -0.106, 0 doubled). All-listed median ~-0.046; 14 doublers, all from Feb–Jun lists.
- Scorer has no stop raises (win rate understated); matched sim exits on 6 shared forward trades.
- Parity (6dc31c3, #3825): of 31 sim decisions 15 on the same Friday list; 12 in picks universe but outside its top-20 (both paths cap 20 before the stop gate; 136-525 eligible beyond cap, tie lottery = universe + seed, not depth); 3 under the $5 picks floor; 1 not in eligible list. 8/27 sim fills came >=1 week after placement: lists do not carry standing tickets.

**Why:** user 12-14 asked for retro picks for all 2026 and forward performance tracking of all of them.
**How to apply:** rescore by rerunning score.sh on new bars each Saturday; read medians/doublers, not win rate. Related [[project-trade-and-improve-decision]], [[project-weekly-picks-backfill]].

**12-14 follow-ups:** #3826 merged (c35d614ce): weekly report lists standing tickets (52-wk replay on the same build, Extended included, record_would_skip excluded; +~10-18 min per Saturday run). Universe measurement (trading-results 19ca081, prereg f26e959): forward sim on the picks' weekly $5/$1M list vs PIT top-3000-2026 -> same-seed Jaccard 0.33-0.41 vs own-seed 0.92-0.96; ~900 extra small names (mostly small Financials) take top-20 slots; floor removes only 3 fills. PENDING USER DECISION: switch picks universe to the backtest's yearly top-3000 (May-31 dollar-volume rank, live-computable) — recommended; user picked it then asked "live should use live, right?" — answered (top-3000 is live-computable), awaiting go.

**USER decision 2026-12-15 ("live"):** live picks keep their own universe rule ($5 / $1M ADV, rebuilt weekly); backtest stays top-3000. #3825 closed. Known gap: ~60 % of bought names differ, same mean return, ~2× seed spread. Follow-up: quarterly forward track should add a picks-universe arm so the traded pool is what gets measured.
