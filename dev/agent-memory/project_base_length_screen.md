---
name: project-base-length-screen
description: "#3883 N1 screen 2026-12-26: base length as weeks the 30-wk MA stayed flat is no build; result is about this measure, which misfiles fast breakouts"
metadata:
  type: project
---

Read-only screen, `dev/experiments/base-length-screen-2026-12-26/` (#3890). All five pre-registered clauses failed.

- Buyable listings, 52+ weeks vs under 20: doublers 0 % vs 12.7 % (2000-12), 4.2 % vs 15.8 % (2013-26); ride gap -4.8 pp (SE 3.2), +0.8 capped at 60 %.
- Record trades, measured at the placing Friday: long bases worse in 5/5 seeds (-3.0 to -8.2 pp). But by weeks since the price was last this high they are BETTER in 5/5 (+2.1 to +5.5), not seen in the listings (-0.5, SE 3.5).
- Sign of the ride gap flips with the measuring point (-9.5 four weeks before, +7.8 for the longest run in 26 weeks): breakouts from long bases get counted as short.

**Why:** volatility explains most of the doubler gap among refused names, about half among buyable, none of the ride gap; the rest is open.
**How to apply:** do not add this measure to score, order or size. Reopen only with a base label that ends at the breakout. For any chart trait that sorts by volatility, show doubler rate inside volatility thirds. For trades, measure features at the Friday the order was placed: `placement_date` in that seed's trade audit, joined by `position_id` (fills come a median 10 days later; the fill week's close is look-ahead). Related: [[project_volume_rule_screen]], [[project_trait_y_low_price]], [[project_edge_is_the_fat_tail]].
