# Addendum 1 (2026-12-26): read the blocked tickets first, before any cell runs

Committed before the outcomes were looked at, and before any launch. The PREREG's decision rule is unchanged.

**Why.** Only 11 of the 123 moved Fridays touch the long gate, and they hold 42 REF longs over five seeds (PREREG, "Known"
items 1 and 3). The seeds part ways on 2000-03-17, so most of a 26-year Δ_k would be later trades drawn again. The outcome
of those 42 is already in the private ad-splice REF files, which are the same config. Reading them costs nothing.

**What is read.** For each seed, direct_k = −Σ w over the REF longs placed on the ten closed Fridays, with
w = P&L ÷ NAV on the entry date (partial exits summed, open positions at the final mark). Reported per seed, per episode,
and once over distinct symbol-dates: filled, winners, doublers, median return.

**What it cannot see:** the cash freed, tickets re-placed when the gate re-opens, the longs IP would add on 2011-11-25, and
every later difference in path. It is the size of the direct effect and not an estimate of Δ_k.

**Rule, fixed now.**
- **max over seeds of |direct_k| < 0.10:** the 26-year run is not launched. Its smallest decision threshold is 0.10 and the
  path noise floor is 0.20, so any verdict it gave would rest on re-drawn trades. The question then goes to the user as a
  faithfulness decision, with this read, and the kit stays available.
- **Otherwise:** the run is launched as pre-registered. The read then says these outcomes were known.

## Read (2026-12-26, after the section above was committed as 37635a5ea)

| seed | placed | filled | winners | doublers | direct_k | direct_k without the largest trade |
|---|---:|---:|---:|---:|---:|---:|
| k0 | 6 | 6 | 2 | 1 | −0.235 | −0.007 |
| k1 | 8 | 7 | 2 | 1 | −0.226 | +0.005 |
| k2 | 12 | 12 | 3 | 1 | −0.188 | +0.037 |
| k3 | 7 | 7 | 2 | 1 | −0.226 | +0.005 |
| k4 | 9 | 9 | 2 | 1 | −0.217 | +0.011 |

| episode | placed | filled | winners | sum over seeds of −w |
|---|---:|---:|---:|---:|
| 2000-03-17 | 11 | 10 | 0 | +0.094 |
| 2007 | 0 | 0 | 0 | 0 |
| 2015-08 | 6 | 6 | 0 | +0.037 |
| 2023-10/11 | 25 | 25 | 11 | −1.223 |

The 42 tickets are 14 distinct symbol-dates, 13 of them filled: 3 winners, median return −4.6 %.

**The rule fires: max |direct_k| is 0.235, so the run is launched as pre-registered.** But it fires on one trade. All five
seeds hold the same stock, listed on 2023-10-06, which returned +155 % and was worth 0.23 of NAV. Without it the
direct effect is close to nothing: between −0.007 and +0.037, and positive on four of five seeds.

**What this makes the run's main question:** whether IP buys that stock later, once the gate re-opens (both arms are Bearish
from 2023-10-20 and both admit longs again on 2023-11-03). M2's "delayed or lost" split answers it. If it is lost, a HARM row
can rest on a single trade in a single autumn, and the read must say so. These outcomes were known before launch.

## The 105 in #3894's first description

PREREG "Known" item 1 notes that #3894's description said 105 Bullish to Neutral. That description is corrected to 103. The
105 (with 8 Neutral to Bearish) came from `data/breadth/`, a local copy that still holds the holiday rows #3263 removed from
`trading/test_data/breadth/`; only 2007-09-14 and 2007-09-28 move between columns. `expected_macrodiff.tsv` uses the clean
copy. Its REF side equals the real REF-k0 `macro_trend.sexp` on all 1,335 Fridays.
