---
name: project_entry_distance_screen
description: "Entry-distance screen #3883 N2 (12-26): no build on a limit or score for distance above the 30-week MA. Far names (20 %+) double 17.1 vs 3.7 % when listed, 15.2 vs 3.5 % in our trades; we closed 12 of those 25 at a loss"
metadata:
  type: project
---

`dev/experiments/entry-distance-screen-2026-12-26/` (#3892). Near = under 15 % above the 30-week MA, far = 20 %+, buyable first listings and five seeds' trades.

- Listings: mean ride gap near minus far -2.5 / +1.5 pp by half, 26-week +3.9 / -5.9, doublers 3.7 vs 17.1 %. Plan clauses 1-4 fail, 5 (trades 4/5 seeds) and 6 pass.
- Trades: counted once each near 3.9 %, far 3.5 %; within-quarter gap +4.0 pp (SE 3.3), +4.7 (SE 1.4) capped at 60 %. Median far -7.1 %, near -1.5 %.
- Earlier test of the same rule: `entry-timing-screen-2026-11-12` H1 (skip > 20 % above MA), worse in 5/5 seeds. My plan missed it.

**Why:** distance trades the typical result for the tail; volatility explains about half of the doubler gap. Far doublers DO reach us; our exits, like the simple below-MA exit, keep few of them. Far first stops sit 8.0 % under entry vs 11.6 % near (reviewer's count); cause untested.
**How to apply:** do not add a distance limit or score (a 20 % limit drops 48 of 80 listed doublers). The exit lead is already covered, do not re-screen it: volatility-scaled first stops no-build (`dev/experiments/p0-screens-2026-06-20/FINDINGS.md`, return halved at 1 ATR; older simulator, flag `vol_scaled_stop_atr_mult` stays off), re-buy after a stop no-build (ledger `2026-11-12-post-stop-reentry-screen`), stops by 30-week MA structure closed. Reviewer: 17 of 25 far doublers were sold before they doubled, 15 of them on a stop, median 18 weeks before. Compare like with like: "stock touched 2x" is not "trade closed at 2x" (my first draft mixed them). Grep `dev/experiments/_ledger` for the rule before writing a plan's known-beforehand list. Related: [[project_base_length_screen]], [[project_volume_rule_screen]], [[project_edge_is_the_fat_tail]], [[project_entry_cap_horizon_reversal]], [[feedback_check_ledger_before_proposing_a_dial]].
