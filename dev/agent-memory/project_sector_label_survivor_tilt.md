---
name: sector-label-survivor-tilt
description: sectors.csv labels mostly survivors; sector points (+/-10) tilt the top 20 to them (delisted 29.5 % vs 41.9 % without). Return effect on baseline unmeasured. Earnings data free only from ~2009.
metadata:
  type: project
---
Found 2026-12-29 (one older seed, scoring-axes k0). Issue: search "Sector labels cover mostly surviving companies".
- Among labelled stocks strong sector = +0.004 log, no edge. Live-rule lists: 42 % rows unlabelled; baseline buys 28-30 %.
- In the candidates log, Admitted rows leave sector blank: blank is NOT labelled. Join on data/sectors.csv.
- Data check for new information: SEC per-company JSON works anonymously and covers delisted companies (SIC industry, current value only). EPS with filing dates starts ~2009-2011. SEC bulk/name-lookup files returned 403 to a generic client (a contact address may be needed: user's call). EODHD fundamentals = paid tier.
- Perl: never `my $b` in a script that uses sort (hit twice).

**Why:** the score uses hindsight through label coverage.
**How to apply:** do not quote sector results without separating unlabelled names. See [[book-elimination-screen]].

**SEC labels built 2026-12-30 (#3964), not used yet:** SEC industry codes matched by company name label 91.1 % of delisted list tickers (2.2 % before) and 94.0 % of live ones (86.8 %). Working files: main checkout `.sweep-output/sector-labels/`. Codes are latest-only. Next: one rule on every list, then a pre-registered five-seed run after the [[project-symbol-change-rerun]] switch.
