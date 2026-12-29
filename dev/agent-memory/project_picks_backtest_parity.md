---
name: project-picks-backtest-parity
description: "Weekly picks vs forward backtest, first count 12-29 (#3942): 74 % of shortlist names shared with the live-rule track, 60 % with the control, two seeds 88-91 %; tie draws ignored the date (#3940); 07-31 list built without sector ratings (#3941)"
metadata:
  type: project
---

First run of the 13 December plan's parity check, 2026-12-29, Jul-Dec 2026. `dev/weekly-picks/parity.sh`, the forward run's `parity` step.

- Shared names: 281/380 (74 %) live-rule track, 242/400 (60 %) old control. Two backtest seeds share 88 % and 91 %, so the gap is real.
- **Tie draws:** the picks broke score ties without the screen date, the backtest with it, so names tied at the 20-name cut differed. Fix #3940; published lists are not rebuilt.
- **2026-07-31 (`6ce8cfbde`)** was built with empty sector ratings and passed validation; it shares 4 of 20. Regenerates fine now, cause unknown: #3941.
- Market state: same 24/24 weeks with the control, 21/24 with the live-rule track (11-06, 11-13, 11-27). Probably the index previous-stage flag, which the picks' build predates; not checked.
- Untraced: some score differences on 09-18 and 10-23.

**Why:** a drop in overlap means live and simulated code have drifted: a bug, not a strategy signal.
**How to apply:** count the FULL shortlist (listed plus `record_would_skip`), never `long_candidates` alone; that error made the first count look far worse. Compare with the two-seed yardstick.
Related: [[project-picks-2026-scoreboard]], [[project-trade-and-improve-decision]].
