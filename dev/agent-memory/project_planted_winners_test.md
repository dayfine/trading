---
name: planted-winners-test
description: Planted-winners fake-market test done 2026-12-29 (#3962) - textbook winners caught 8.4 % vs 1.4 % chance; stop 49 % and breakout 34 % of misses; order does not carry to real data
metadata:
  type: project
---

20 synthetic markets, main defaults at f2c04672e (`dev/experiments/planted-winners-2026-12-29/RESULT.md`, #3962).

- Caught 67/798 textbook winners (8.4 % vs 1.4 % for ordinary stocks); plain winners no better than chance. Kept about 41 % of the rise.
- Misses: stop check 49 % (57 % with stops logged as `Sized_to_zero`), breakout check 34 % = stage age / market / sector, NOT breakout volume.
- The stop rule refuses winners and ordinary stocks equally: it rations, it does not choose. 90 % refusal here and on five real seeds.
- Real data (one seed, 12-07 settings): 58 % of 1,405 big winners lost in the cut to 20, 26 % stage age, 10 % stop.
- Switching the stop rule off alone WAS run (ud-N3, `universe-depth-2026-11-23`): -1.09 log 5/5, formally invalid.
- Analyst: build nothing; at most a read-only check of names refused only for age.

**Why:** the user's view (12-29) is that scoring is weak and cash short; the cut-to-20 number supports it.
**How to apply:** proposed to the user, NOT approved: read-only real-data check of whether anything known on the day separates later big winners among qualified names. New information (fundamentals, group strength) is untested; reordering existing score parts is closed, see [[project_score_floor_run]], [[project_scoring_axes_wave]].
Defect found: held stocks age by trading days (#3963).
