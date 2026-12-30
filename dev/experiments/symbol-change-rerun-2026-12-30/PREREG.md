# The baseline again, on lists that follow a symbol change (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

The baseline (`../live-rule-rerun-2026-12-28/`) passed its data checks with one large known fault. `VTIQ` became `NKLA` on
2020-06-04, but the lists and the position stayed on the old symbol, whose file repeats its last close at zero volume from
that day. Every seed bought it, held it through the change, and sold it on a placeholder bar on 2020-07-13. It is the largest
profit in every seed and holds 3.81 to 3.96 % of the summed |w| on its own (issue #3957).

The fix is a rule, not an edit of names (`../../plans/symbol-change-2026-12-30.md`; #3967, #3968, #3969). Where a symbol's file
ends in placeholders and another file carries the same company on, the month-end lists name the successor from the start of the
successor's usable history, and drop the old symbol while it is a placeholder. The successor's file already holds the
shared history, so the simulator needs no change: a position opened before the change is opened in the successor.

The rule brings a second problem. A file's prices are adjusted for later splits and its volume is not, so a company that later
did a reverse split shows too little dollar volume. `NKLA`'s 1-for-30 split of June 2024 makes its 20-day average dollar volume
on 2020-04-17 read $45,864, under the $50,000 hold floor; corrected, it is $1.38M. With stored volume the rule would name
the right company and the liquidity exit would then sell it for a wrong reason. `true_dollar_volume` (#3605) corrects this, so
the baseline candidate turns it on.

## Decision rule

The rule in bold is the user's, of 2026-12-26. The user also asked, on 2026-12-29, that the `VTIQ` fault be fixed. Turning on
`true_dollar_volume` in the candidate is the kit author's choice, made before any cell ran, and is reported to the user as such.

**If the data checks pass, the VOL cells become the baseline, whether returns go up or down.** No return, drawdown or doubler
count can pass or fail this run, and none can choose between VOL and REN. No name is ever added by hand. The data checks are:

1. **Before the cells, by the chain:** the lists equal `lists.md5.txt`; every listed name has bars in the warehouse; no list
   holds both names of a `twin-pairs.txt` row while its date is inside that row's span; the renamed names are where the rule
   puts them (`VTIQ` on no 2018-2021 list, `NKLA` listed before 2020-06); and every listed name has the volume file that the
   correction reads, `NKLA` with its 2024 split.
2. **Per seed, by the chain, on the VOL cell:** V6COUNT, LISTWIRED and MACROSERIES (see "Validity").
3. **After the run, the bar walk on the VOL cells,** with the test and the rules of
   `../live-rule-rerun-2026-12-28/PREREG.md`, decision rule item 3, unchanged: the 10 largest gains and 10 largest losses by
   w = P&L / NAV at entry in each valid seed; a trade is defective if its prices belong to another listing or company, are
   placeholders, or jump on an unadjusted split. **The check fails if, in any valid seed, defective trades hold 5 % or more of
   the summed |w| of all that seed's trades.** A wrong but constant price scale is not a defect. Two readers call every walked
   trade, the second blind; the stricter call stands unless a new fact, as defined there, settles it; uncertain calls are
   reported beside the deciding share and do not decide.
   - **Carried calls** come from both `../live-rule-universe-2026-12-27/barwalk-public.tsv` and
     `../live-rule-rerun-2026-12-28/barwalk-public.tsv`. Where they differ on the same trade, the later table's call is carried,
     because it includes the earlier one and any new fact.
   - A trade in a renamed symbol is not the old symbol's trade. It is walked as new, and no call is carried to it.
   - **Every trade in a name the rule renamed is walked,** whatever its rank. The names and lists are in `renames.tsv`. A
     defect found this way counts in the numerator.

If a check fails, the present baseline stays. The fix is then another **rule**, followed by a new pre-registration and a rerun.
The 5 % line is not raised, and no name is taken out by hand to get under it.

## What is run

| cell | seeds | spec | role |
|---|---|---|---|
| REN | k0-k4 | the published `lrr-LR-kK` with a new name and description, on the renamed lists | shows what the lists do alone |
| VOL | k0-k4 | REN plus `((liquidity_config ((true_dollar_volume true))))` | the baseline candidate |

2000-01-01 to 2026-06-26, `initial_cash` 100,000, `tiebreak_seed` K with `Seeded` tie order. Corporate actions
(`corpact-2026-12-27`) and bars (`data-20261227`) are the present baseline's. The warehouse `live-rule-13161` is its warehouse
plus `AACH`, `ELGXQ` and `HILI`; the price files of the other 13,158 names have the same md5s. 173 of the 318 lists differ.
The comparison is the published `lrr-LR-kK` cell of the same seed.

- REN against the old cell: the effect of the lists.
- VOL against REN: the effect of the volume correction.
- VOL against the old cell: how far the baseline moves.

**Code.** The old cells ran at 59cbe3c51. Under `trading/`, the commits from there to 356342d7c change no strategy default. One of
them (#3945) changes shared code that reads price columns, and is meant to leave results alone. No cell isolates it, so REN
against the old cell includes any effect it has. The first difference in each seed is traced for this reason.

**How a schedule acts.** An entry dated d governs screening from d until the next entry. It gates new candidates only.

## Known before the run

None of this enters the decision rule.

- **Defective shares in the present baseline:** 3.81 / 4.15 / 4.12 / 4.16 / 4.30 % (k0-k4). `VTIQ` is 89 to 100 % of each.
- **Its results:** returns of 431 to 574 %. SPY with dividends returned 701 % over the same window.
- **The `VTIQ` trade:** sold at +217 %. At `NKLA`'s close that day it would have been about +404 %.
  Re-marking that one trade and changing nothing else would put the typical return near 657 %. The rerun need not land there:
  the stop, the exit and the size can all differ on the successor's bars.
- **`NKLA`'s volume stays about a quarter of `VTIQ`'s even when corrected.** The size of a purchase limited by volume can be
  smaller for this reason. No rule here repairs it. (`OPCH` against `BIOS` looks the same as stored, but the correction closes it.)
- **Other baseline trades in renamed names:** `ELGX` 2000-09-05 (k0-k2, -12 %) becomes `ELGXQ`.
- **The volume correction** moved about 1 % of decisions when it was last read (#3605), on other lists.
- **The list faults** of `../live-rule-universe-2026-12-27/RESULT.md` §7 are still there.

**Expected:** the paths agree until the first list change that reaches a purchase, and the defective share falls well below 5 % in
every seed. No direction is expected for the median return beyond the `NKLA` trade.

## Validity (per seed)

A seed is valid if its VOL cell is. A REN cell that fails a check is reported and left out of its two comparisons; it does not
make the seed INVALID. The chain finishes, reads and saves VOL before REN starts, and a REN failure does not stop it.

- **V6COUNT.** The cell's own V6 count is expected to be 0. A violation is traced. A real twin pair makes the seed INVALID; any
  other violation is reported and the seed stays valid.
- **LISTWIRED.** Every placed long is on the list governing its decision date. A miss in VOL's preflight aborts the
  session; a miss in REN's drops REN. A miss in a full cell makes that cell INVALID unless the cause is traced.
- **MACROSERIES.** `macro_trend.sexp` has md5 `9ded2c4fce8fe10ad5488bc0c47e8953`, as in every stored cell with
  `index_prior_stage_from_bars` on. The flag-off md5 is INVALID, and so is any third value.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules. An INVALID seed is
  walked and reported, but cannot fail the check.

## What is measured (description only)

- For each of the three comparisons: Δ_k = ln(NAV / NAV) at 2026-06-26 and ΔDD_k in percentage points. A seed with |Δ_k| < 0.20 is
  one path draw. The read may call one side higher or lower only if |median Δ| is at least 0.20 and at least 4 of 5 seeds share its
  sign (all 4, with four valid seeds).
- What became of the `VTIQ` position in each arm: size, stop, exit date and reason, and return. The same for every other trade
  in a renamed name.
- Where the first difference falls in each seed and comparison, and its cause.
- The baseline's own numbers, whole run and 2000-08 / 2009-16 / 2017-26: return, CAGR, maximum drawdown, trades, win rate,
  doublers, share of profit in the top five trades, and SPY with dividends beside them.
- The profile card (`chain.sh card`).

## What each outcome licenses

- **Checks pass:** the baseline PR. It moves the baseline's specs and pins to the VOL cells, `true_dollar_volume` included. It
  does not change the code default of `true_dollar_volume`.
- **A check fails or INVALID:** the present baseline stays, and the cause is fixed by rule.
- **No outcome** changes a strategy default, re-opens or confirms earlier verdicts, or says whether the volume correction earns
  more.
