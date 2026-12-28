---
name: flat-ma-band-screen
description: "#3883 D1/D2 screen (12-26) - moving the ±0.5 % flat-MA band is not worth a build; why the MA slope cannot time exits, plus three code defects found"
metadata:
  type: project
---

Read-only screen of the stage classifier's flat band on five record seeds (`dev/experiments/flat-ma-band-screen-2026-12-25/`). Reading: do not prioritise a build; keep `slope_threshold` 0.5 %. A screen, so not a rejection.

- **D1 (lower edge):** changes no held-long stop, because Stage 3, Stage 4, flat and declining all tighten. For shorts, waiting for a steeper MA nets about zero.
- **D2 (upper edge):** T = 1.0 % is worth +0.01 to +0.05 log over 26 years, too small for an affordable A/B. At 1.5 % and up it loses if freed cash sits idle, and three trades carry the 1.5 % loss.

**Why:** a slope level cannot tell a starting trend from an ending one (half of the T = 1.5 trades armed within 10 days of entry), and the MA lags price at every threshold, so the give-back has already happened. See [[project_edge_is_the_fat_tail]].

**How to apply:** do not re-propose a slope-band exit. A give-back lever would have to act on price. If D2 is ever built: exit-only, near 1.0 %, not in a trade's first weeks (gain swings 0.002-0.023 log with that cut; the pp sum at 1.0 % flips sign when one year is dropped, though the log estimate is positive in all five seeds).

**Defects found (listed on #3883):** the index's prior stage is looked up but never stored (would change 121 of 1,323 Friday macro trends); lifecycle forward returns use raw closes, so splits count as moves (shorts look 0.2 to 0.6 pp better), see [[project_candidate_tracking_weekly]]; the sector band is hard-wired.
