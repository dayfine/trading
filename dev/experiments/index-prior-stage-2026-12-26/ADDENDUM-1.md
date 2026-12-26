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
