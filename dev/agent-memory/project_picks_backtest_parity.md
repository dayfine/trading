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

- **Short price history (#3949, fixed 12-29 by #3950):** the lists loaded prices from 2024-06-01 only, while overhead resistance looks back 520 weeks; now ten years. Over the 26 lists from July, buy tickets differ in 4 (07-31, 08-07, 08-28, 10-02); market state and sectors never. January to June not checked. About 19 min per list instead of 4.
- #3941 closed 12-29: a list with no sector rated is now flagged (#3944); 07-31 is marked, not rebuilt.

**Why:** a drop in overlap means live and simulated code have drifted: a bug, not a strategy signal.
**How to apply:** count the FULL shortlist (listed plus `record_would_skip`), never `long_candidates` alone; that error made the first count look far worse. Compare with the two-seed yardstick.
Related: [[project-picks-2026-scoreboard]], [[project-trade-and-improve-decision]].
