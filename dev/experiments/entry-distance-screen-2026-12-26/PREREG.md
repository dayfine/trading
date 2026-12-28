# Entry-distance screen (#3883, N2): plan, written before outcomes were split for this test

Weinstein's chart examples break out 0 to 15 % above a flat or just-turning 30-week average, and up to about 20 % above it for
continuations (`dev/notes/weinstein-chart-audit-2026-12-24.md`, N2). Our screener does not limit or score that distance. Would
refusing, or ranking lower, names far above their average be worth an A/B?

**Known beforehand (outcomes already seen)**

- `../volume-rule-screen-2026-12-26/README.md`, next step 6: a first look at listed names gave +0.17 pp per ten points of distance
  (SE 0.39), so no support for the rule.
- `../decision-walk-rk-2026-11-06/out/tables.txt`, 566 filled trades of an older record: mean +3.4 % under 10 % above the average,
  +7.4 at 10 to 20, +4.2 at 20 to 35, −7.9 at 35 to 50 (15 trades) and +29.1 at 50 and more (17 trades, one of them +526 %).
- `../base-length-screen-2026-12-26/`: distance served as a control there; its own effect was not read.

So this is not a blind test. It adds a comparison within the quarter, buyable names apart from refused ones, and a fixed rule.

**Estimand and gap.** A mechanism would drop or demote far names, and the freed cash would buy something else or wait. The screen
measures what listed names returned under simple exits. It sees neither the portfolio path nor what replaces a dropped name.

**Data.** As in `../base-length-screen-2026-12-26/`: seed 0's listed longs, 2000-01 to 2026-06, top-3000 point-in-time, first listing
after a gap of more than 56 days, *buyable* (not refused with `No_structural_stop`) and refused names never pooled. Second sample:
the closed longs of five seeds, measured at the Friday the order was placed, joined by `position_id`.

**Distance.** Weekly close of the listing Friday over the 30-week average, minus one. *Near*: under 15 %. *Far*: 20 % and more.
Counted without outcomes, buyable rows with a year of outcome: near 283 and 385, far 115 and 165 (2000-12 and 2013-26).

**Outcomes.** *Ride*: return to the first weekly close below the 30-week average, 52 weeks at the latest. A far name has further to
fall before that exit, so the ride is tied to distance by construction. *26 weeks*: return after 182 days, with no exit, is
therefore required too. *Doubler*: a weekly close at twice the listing close within 52 weeks. Trades use their realised return.

**Decision rule.** Near minus far, buyable rows. Escalate only if all hold:

1. mean ride at least 2 pp better in both halves, compared within the same calendar quarter;
2. mean 26-week return at least 2 pp better in both halves, compared the same way;
3. both pooled gaps still at least 2 pp with prior-year weekly volatility held fixed, and with any single year left out;
4. far names do not double more often than near ones, pooled over both halves. Our return comes from the few big winners, so a
   limit that removes more of them than it should is not worth testing;
5. in the trades, near beats far on mean return in at least 4 of 5 seeds;
6. at least 100 rows in each group in each half.

Otherwise: do not prioritise a build. The screen cannot reject the book's rule. Power is low: with about 280 far rows and a spread
near 30 pp, a gap must reach roughly 4 to 5 pp to stand two standard errors clear.

**Shape only, no decision:** six bands (under 10, 10 to 15, 15 to 20, 20 to 30, 30 to 50, 50 and more); the refused names; gaps with
returns capped at 60 %; and near against far split by whether the average had risen less or more than 5 % over the prior 26 weeks,
as a rough stand-in for first breakouts against continuations.
