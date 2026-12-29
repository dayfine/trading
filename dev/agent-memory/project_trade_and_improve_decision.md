---
name: project-trade-and-improve-decision
description: "USER 12-13: record config is fine to trade; keep improving continuously. Research shifts to forward tracking + C-gated improvement lane"
metadata:
  type: project
---

User 2026-12-13, after the capture section (#3814) showed most arms only redraw the tail: *"I think it's fine to trade but we always want to continuously improve."*

**Why:** the record config is judged tradeable (beta ~0.36, per-trade convex, ~40 % win rate, tail-driven); research has hit diminishing returns on rule tweaks, but improvement work is not to stop.
**How to apply:** treat the record config as the live baseline. Keep the weekly picks continuous ([[project-weekly-picks-backfill]]); run the forward track (plan `dev/plans/forward-track-2026-12-13.md`). New ideas enter a 26y run only after a cheap screen suggests a capture gain on card section G ([[project-strategy-profile-card]]); a promoted change starts a new forward track with the old one kept as control. Don't frame work as "is it good enough to trade" — that's decided.

**First forward run 12-13** (track `record-484ae7c99`, private trading-results `dev/forward-track/record-484ae7c99/`, kit PR #3819): 07-03..12-10, 5 seeds, GSPC −0.060 log; seed excess −0.015..+0.015 (median −0.003), max DD 17–19 %, 42 % invested marked; one ≥100 % episode (NTSK) in the window, not held → **in line** with the band (`band/`). Breadth gotcha: `data/breadth/synthetic_*.csv` end 2026-06-22 and count a ~740-name set (old S&P PIT unions; list `breadth-names.txt` in the kit); recomputing on all `sectors.csv` names gives ~10x counts (scale break). The kit extends breadth on the fixed set with an overlap check. Macro parity: fixed-set breadth reads Bullish to 11-13; index-only picks Bearish from 11-06 → #3753 dispatched 12-13 (generator full macro inputs + shared breadth-extend helper for weekly.sh).

**Second forward run, 12-28 (USER: "Start new track"; PR #3935 merged `023c52cf6`):** new track `live-rule-afdefa549` (month-end live-rule lists, baseline since #3930), old `record-484ae7c99` kept as control. Both 07-03..12-23 (spec end_date is exclusive), 5 seeds, private results `be7c3ba`. New +1.1/+1.2/−0.3/−6.8/−6.5 % (median −0.3), DD 13–15 %; control median −4.1 %, DD 17–19 %; SPY with dividends −0.8 %. Excess return and drawdown inside the 26y quarterly bands; exposure has no band, so not judged. NOT blind for the new track: those prices existed when the baseline was chosen. **First blind quarter = January–March 2027.** One name (AMLX) explains the seed spread.
