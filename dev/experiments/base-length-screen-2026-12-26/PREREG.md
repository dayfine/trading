# Base-length screen (#3883, N1): plan, written before any outcome was split by base length

The book: "the bigger the base, the bigger the move" (`docs/design/weinstein-book-reference.md`, ranking section). The chart
audit read it as 1 to 2 1/2-year bases making the big winners and 15 to 20-week bases lesser ones. Our screener does not
compute base length. Would ranking or sizing by it be worth an A/B?

**Known beforehand**

- `../price-band-tiebreak-2026-11-13/screen/` (20,195 breakouts, no stop rule): the longest fifth by weeks since the last
  52-week high had 1.18 and 1.24 times the usual share of doublers in the two halves, and no better average ride in either.
- `dev/notes/scoring-review-2026-12-06.md` 3a left one question open, base length on names we could buy, and expected
  a volatility effect in disguise.
- `../volume-rule-screen-2026-12-26/`: names we could buy and names the stop rule refuses can point opposite ways, so
  the two are never pooled, and names we could buy are compared only with each other.

**Estimand and gap.** A mechanism would order, or size, buyable candidates by base length. The screen measures what
listed names returned under a simple exit. It cannot see the portfolio path or what a new order would displace.

**Data.** Seed 0's trade audit (arm REF of `../ad-splice-rescale-2026-12-22/`, private): every listed long on every Friday,
2000-01 to 2026-06, top-3000 point-in-time. *Buyable* means not refused with `No_structural_stop`. One row per episode: the
first buyable listing after a gap of more than 56 days. Counted without outcomes: 448 rows in 2000-12, 689 in 2013-26.
The five seeds' closed longs (2,970 rows, 886 unique) are the second sample. Price files are repaired as in `why.sh` there.

**Base length**, in weeks, known at the listing Friday:

- *Flat average (primary).* Going back from the listing week, the number of consecutive weeks in which the 30-week
  average stayed within 10 % of its present value. At most 156. This is how long the average has been flat, the book's
  Stage 1 picture.
- *Ceiling.* Weeks since a weekly high last exceeded the highest high of the prior eight weeks. At most 156.
- *Last high.* Weeks since the last 52-week high before the prior eight weeks, close to the November measure.

Groups: under 20 weeks, 20 to 51, 52 and more. Rows with fewer than 186 weeks of clean history are kept and counted, because
their base may be cut short; the main read is repeated without them.

**Outcomes.** *Ride*: return to the first weekly close below the 30-week average, after 52 weeks at the latest. *Doubler*:
a weekly close at twice the listing close or more within 52 weeks. Trades use their realised return.

**Decision rule** (the bar of `scoring-review-2026-12-06.md` section 3, set for an earlier screen). Escalate only if all hold
for the primary measure, 52 weeks and more against under 20, buyable rows:

1. mean ride at least 2 pp better in both halves, compared within the same calendar quarter;
2. doubler rate at least 1.3 times as high in both halves;
3. the pooled ride gap is still at least 2 pp with prior-year weekly volatility and distance above the average held fixed,
   and with any single year left out;
4. in the trades, the gap in mean return is positive in at least 4 of 5 seeds;
5. at least 100 rows in each group in each half. With fewer, the screen is underpowered and cannot escalate.

Otherwise: do not prioritise a build. The screen cannot reject the rule. Same-week pairs are too few here (290 Fridays have two or
more buyable first listings), hence the quarter. Expected power is low: at a ride spread of about 30 pp, a gap must reach roughly
5 pp to stand two standard errors clear. The other two measures, the middle group and the refused names show the shape only.
