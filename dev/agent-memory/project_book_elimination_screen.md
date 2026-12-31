---
name: book-elimination-screen
description: Book-style elimination (overhead, RS, volume, age, nearest stop) re-picked offline from one run's saved candidates, 2026-12-29; no version beat the score's top 20, no backtest earned
metadata:
  type: project
---

USER asked 2026-12-29 for simple experiments with book-style elimination (no new data, no new rules). Offline re-pick
of the 12-07 scoring-axes k0 candidate log (one seed, older settings, 1,050 weeks), 52-week price moves, bar = gate-funnel Rule 2.

- Buyable picks (usable stop), mean / doubled: score top 20 +17.8 % / 8.5 %; random 20 +11.8 % / 6.2 %; no overhead + RS
  +12.3 % / 7.6 %; + 2x volume +13.3 % / 9.2 %; + age <= 4w +12.1 % / 10.2 %; + nearest stop +10.1 % / 8.7 %.
- None passes: every version has a lower mean in both halves; best doubler ratio 1.21x (bar 1.3x).
- Nearest-stop version finds 5.7 buyable a week vs 1.1, but poorer ones; same shape as [[gate-before-cap-run]] (HARM).
- "Strong sector" edge is a label artifact: half the rows have no sector; among labelled rows it is +0.002 log, 17/26 years.
- Busy weeks (>= 450 candidates): only 121 buyable top-20 picks, too few to separate anything.

**Why:** the score already beats random; elimination trades average gain for a few more doublers.
**How to apply:** do not re-propose elimination on existing fields; new information is the open route. Exploratory only: one
seed, repeated weeks, no stop-outs or cash, some traits already looked at. A usable stop must exclude rows with
No_structural_stop even though the log gives them a stop distance (check: 1,220 buyable admitted rows).
