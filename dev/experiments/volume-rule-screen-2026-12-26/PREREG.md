# Volume-rule screen (#3883, D3): plan, written before any outcome was split by volume

The book asks for breakout volume of at least 2x the prior four-week average, in the breakout week, or a 3-4 week
build-up of at least 2x with a rise on the break (`docs/design/weinstein-book-reference.md` section 4.2). Our screener
admits at 1.5x and measures the biggest week of the last eight. Would the book's version be worth an A/B?

Known beforehand: about a fifth of seed 0's audited entries are in the 1.5-2x band; the fill week itself passes the
book's test on only 6.5 % of fills (`../arc-rerun-2026-09-01/README.md`, D3), so the fill-week version is not re-asked here.

**Estimand and gap.** The mechanism would remove the entries below a threshold and free their cash. The screen measures
what those entries earned and what listed candidates did next. It cannot see which candidates would replace them.

**Data.** Five record seeds (arm REF of `../ad-splice-rescale-2026-12-22/`, private), 2000-01 to 2026-06, top-3000
point-in-time. Listed candidates come from seed 0's trade audit (funded and skipped, long side).

**Reads**

1. *Threshold.* Closed longs by `entry_volume_ratio`: below 2, 2-3, 3-4, 4 and up. Mean, median, p10/p90, share of
   +50 % winners, by unique trade and by seed. Then the first-order change in log account value from dropping every entry
   below T, for T = 2.0, 2.5, 3.0 and 4.0, with freed cash (a) idle, (b) earning the average return per day of
   the trades that are kept, only on days the portfolio is more than 60 % invested (the "full" convention of
   `../flat-ma-band-screen-2026-12-25/`: with room to spare, the cash would not have been put to use), and (c) always
   earning it.
2. *Listed candidates.* Adjusted-close returns 4, 8, 12 and 26 weeks after the first listing in an episode (a gap of more
   than 8 weeks starts a new one), at least 2x minus below 2x within the same week, standard error clustered by quarter.
3. *Measurement week.* For the same listings, the age of the peak-volume week at the listing Friday (0 = the listing
   week). Same-week difference between a peak in the last two weeks and an older one, among listings at 2x or more.

**Decision rule**

- *Escalate to an A/B* if, at T = 2.0, estimate (b) is at least +0.10 log over the window, positive in at least 4 of 5
  seeds and with every single year left out, **and** read 2 favours 2x or more at 12 weeks by at least two standard errors.
- *Escalate read 3 separately* if its 12-week difference is at least two standard errors and holds its sign with every
  single year left out.
- Otherwise: do not prioritise a build. The screen cannot reject the rule.

T = 2.0 is the only threshold the rule reads, because it is the book's number; the others show the shape.
