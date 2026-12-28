---
name: volume-rule-screen
description: "D3 screen of #3883 (2026-12-26): book's 2x breakout-volume floor vs our 1.5x max-of-8 — no build; ratio mostly does not measure the breakout; 94 % of listed names are unbuyable"
metadata:
  type: project
---

`dev/experiments/volume-rule-screen-2026-12-26/`. Read-only, five record seeds. **No build: keep 1.5x and the eight-week maximum.**

- Dropping entries below 2x: -0.07 log over 26 y (SE 0.16), 0/5 seeds positive.
- Listed names at 2x+ vs below, same week, 12 wk: -1.10 pp raw, -0.42 pp (SE 0.48) after repairing price files; clipped at +-60 %, -1.12 (0.41). Nothing favours 2x.
- The heavy week is a median 5 weeks old at the fill; only 7 % of fills are within a week of it. High ratio = wilder stock.
- 94 % of listed rows are refused by `require_structural_stop`. **Any screen on listed names must split buyable from refused**: they can point opposite ways.
- Breakout-week volume of 1.5x+: +2.0 pp on refused names, no gain on buyable ones (too few to settle), negative on our own fills. Open, not next.
- Trap: a pooled model with week baselines from refused names overstated the buyable gap (-3.5 vs -1.2 in direct pairs). Pair like with like.

**Why:** the rule was fixed first (PREREG.md); the explanations are exploratory.
**How to apply:** do not re-propose a 2x floor. Revisit breakout-week volume only alongside a way to buy names the stop rule refuses ([[project_floor_after_breakout_pattern]]). Forward returns from raw bar files need guards for zero closes and reused tickers (#3239). Related: [[flat-ma-band-screen]], [[project_edge_is_the_fat_tail]].
