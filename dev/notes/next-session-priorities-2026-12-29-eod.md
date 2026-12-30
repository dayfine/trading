# Next-session priorities, 2026-12-29 (end of day)

Supersedes `next-session-priorities-2026-12-29.md`.

## What changed

- **Planted-winners test: done** (user: "Build it"; #3962, `dev/experiments/planted-winners-2026-12-29/RESULT.md`). The strategy
  caught 67 of 798 textbook winners (8.4 %) against 1.4 % for ordinary stocks. The stop rule is the largest leak there. On one older
  real seed the largest leak is the cut to the best 20 instead (58 % of big winners). No rule change follows.
- **Old record against new baseline** (#3960, `dev/experiments/baseline-old-vs-new-2026-12-29/`).
- **Book-style elimination, offline screen** (user, 12-29). Four versions against today's top 20 on one older seed; none passed the
  bar set before scoring. No backtest. The score fills about 15 of the 20 places and the seeded tie draw about 5.
- **Sector labels cover mostly surviving companies** (#3964). On the same seed 29.5 % of the top 20 later delisted, against 41.9 % when
  the sector points are removed. The points add almost nothing among labelled stocks. The effect on the baseline is not measured.
- **Can new information be tested?** SEC company records work for delisted companies: industry code (current value only) and, from
  about 2009, earnings per share with filing dates. The bulk and name-lookup files refused an anonymous client (403).

## Next

1. **Sector labels that include delisted companies** (#3964), after the decision below. It removes the hindsight and gives the finer
   groups to test.
2. **Symbol changes** (#3957, user go-ahead): the VTIQ/NKLA fault fixed by a rule, then a pre-registered five-seed rerun. The launch
   needs Remote Control off.
3. **Stage age of held stocks** (#3963): count the wrong refusals on real seeds first.
4. **After the Saturday 2027-01-02 09:00 picks run:** see item 0 of the earlier 12-29 note. Items 1 to 6 there are still open.
5. **Small test gaps from #3954:** a `Sized_to_zero` case, other stocks' log rows, CSV cells for kept share, held stock and
   waiting order.

## Decision waiting (after 11:00 PT)

- **SEC contact address.** The SEC asks automated clients for a contact email, which may be why it refused the bulk files. Options: the
  user allows an address of their choice; or match delisted tickers through the per-company pages only, which needs another source for
  the company numbers. Recommended: the first, with an address the user picks.

Already raised with the user and unanswered, do not press: whether the 13 December "fine to trade" still stands on the new baseline.

## Know before touching

- In the candidates log, shortlisted rows leave the sector blank. Blank does not mean labelled: join on `data/sectors.csv`.
- The "Know before touching" list in the earlier 12-29 note still holds.
