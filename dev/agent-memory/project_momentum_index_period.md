---
name: project_momentum_index_period
description: #3831 Momentum Index 40 vs 200 weekly bars, 26y K=5 -- INCONCLUSIVE, median -0.113, all from the 2001-02 bear; USER 12-22 flipped default to 40 (#3874)
metadata:
  type: project
---

#3831 A/B (PR #3872, run 12-16 at bc36b7803; ledger 2026-12-16-momentum-index-period): MI40 (book's ~200-day MA of NYSE net advances) vs REF (as-built 200 weekly bars ~ 4 years). Median Δ −0.113 log, 4/5 negative → INCONCLUSIVE (not HARM ≤ −0.20, not NO-HARM ≥ −0.10). The A/B alone kept 200; the user then chose the book (line below).

**Why:** one episode — 67 of 95 differing Fridays are 2001-02, where the 40-week A-D mean was positive and opened the gate; the added longs lost on every seed. Tops called identically 2000-2025; tail capture Redraw. Echoes [[project_breadth_fix_ad_frozen]] (A-D "diverged bullishly" in 2001).

**How to apply:** USER DECISION 12-22: "200d -- just follow the book faithfully" -> default flipped 200 -> 40 weekly bars in #3874 (merged 091d7d215, 12-22; faithfulness over the measured −0.113; 6y lifecycle test re-pinned +2 losing trades). Ledger note added (#3878); goldens re-pinned #3874/#3875/#3876. Don't re-run this A/B. Lesson: the 12-16 run had published but no results PR was opened, and a duplicate 5-session cloud run was launched 12-22 — check `git ls-remote origin 'refs/heads/results/<kit>-*'` before launching any kit.

**Book rules 2-3 (length / depth of the stretch before a zero crossing), closed 2026-12-26 (#3883 N5, PR #3893):** not screened. 41 crossings 2000-2026, only 7 after 26+ weeks (2 up, 5 down); the Jan 2001 up-crossing (77 weeks, second-deepest) is the false signal that cost MI40, so a length/depth filter would keep it. **How to apply:** don't propose such a filter; reason is in the book reference section 2.3.
