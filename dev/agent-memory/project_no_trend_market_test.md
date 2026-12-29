---
name: project-no-trend-market-test
description: "No-trend fake-market test DONE 12-29 (#3939): PASS, mean gain -5.9 % over 40 fair markets; fills err slightly against us; real-data faults not covered"
metadata:
  type: project
---

Run 2026-12-29 at 62ce2e096, 50 markets, rule fixed in `dev/plans/no-trend-market-test-2026-12-28.md` (#3933, amendments #3936/#3937); generator #3934; kit and RESULT.md in `dev/experiments/no-trend-market-2026-12-28/`.

- **PASS:** 40 no-trend markets, 10 years each: mean gain −5.9 %, interval −12.3..+1.6 %. Control: 10 of 10 trend markets gained, mean +354 % (strength chosen to pay).
- **Fills err against the strategy:** stop exits 0.31 % below a fair fill (2.2 % of the account over 10 years), entries 0.18 % above the close (1.2 %). Without both: −2.6 %, interval −9.3..+5.3 %.
- **Luck alone:** single markets −34 % to +77 % with no edge.
- **Limits:** money in closed trades averaged only 12.5 % of the account; Bearish 59 % of weeks (median); split/dividend/delisting code and real-data faults untested. Median 86.5 trades: the original minimum of 100 would have voided it (lowered to 40 on practice runs).

**Why:** a gain from nothing would have put every backtest in doubt.
**How to apply:** do not suspect fills or look-ahead in the core loop first; suspect data. Never quote the bound as a yearly figure for real runs. Next step in the plan: planted big winners (not yet approved).
Related: [[project-live-rule-universe]].
