---
name: half-ticket-run
description: USER 12-27 decided to run half-size tickets (#3906) over 26 years despite the October SC result and a recommendation to close
metadata:
  type: project
---

Half-size tickets (risk 1 % -> 0.5 % and position cap 14 % -> 7 %), observatory lane arm `half-ticket`, 26 years, 5 seeds. The user chose "Run it anyway" on 2026-12-27 after being told that the close precedent, arm SC of `path-stability-2026-10-23` (cap 7 % only, 2019-2024), ended lower on 6 of 6 seeds.

**Why:** the exact version was never run; it prices a lower-risk setting over 26 years. A gain is not expected.
**How to apply:** don't re-argue whether to run it. Predictions and the seed-spread statistic were fixed before launch in the 12-27 comment on #3906. Launch at a main SHA that has the index prior-stage default on ([[index-prior-stage-ab]]). Related: [[edge-is-the-fat-tail]].

**Launched 2026-12-27 19:36 PT** at `e2778c7cf` (index flag on), cloud session `cse_013VUubfRYzhNPU49RJ6huDt`, 10 cells, due about 07:30 PT 12-28, publishing to `origin/observatory/lane-results`. Closing rule fixed before launch (#3906 comments): median end value about 18 % or more below full size closes it as a return lever; drawdown is judged separately as a safer setting.

**RESULT (2026-12-28, published 09:11 PT): lower end value, no lane flag; closed as a return lever.**
- D (log end-value ratio) k0-k4: -0.38, -0.52, -0.31, -0.25, -0.48; median -0.38, end wealth 22-41 % lower. HARM missed only because 3 seeds, not 4, had 60 % negative years.
- Max drawdown 5.6-12.3 points shallower, median 7.8, broad (44 of 45 window-seed pairs). Names held +1.97.
- **It is about S on ~72 % of the account with the rest in T-bills**: at equal exposure +0.07 log and 0.3 points deeper drawdown at the median, sign flips by seed; gaps under ~0.3 log are invisible here.
- **How to apply:** do not build a half-size setting for lower risk; hold part of the account out instead. Half size only adds milder single-name losses. Every half-size seed ends below SPY with dividends; S is above in 4 of 5.
- S itself fell 0.25 log between lane builds d7697dec5 and e2778c7cf, from #3874 + #3917 macro verdicts (split unknown). Read: `dev/experiments/observatory/reads/half-ticket.md`.
Classification: keep-as-axis; not re-run as a return lever. Results PR #3922.
