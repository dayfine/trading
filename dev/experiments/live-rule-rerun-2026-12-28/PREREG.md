# Month-end live-rule lists on today's defaults: rerun before the baseline moves (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

`../live-rule-universe-2026-12-27/` compared the record's yearly top-3000 lists with 318 month-end lists built by the live
rules (LR). Its data checks passed, so by the user's rule LR becomes the baseline. Its cells cannot serve as that baseline:
they ran with `index_prior_stage_from_bars` off, and main has had it on by default since #3917. On 2026-12-28 the user chose
"rerun, then switch" over fixing the known list faults first.

## Decision rule

The rule in bold is the user's, of 2026-12-26. The checks under it, the 5 % line included, were set by the old kit's author.
The bar walk's test and its 5 % line are the old ones. New here: how readers' differences are settled, the written position on
constant scales, MACROSERIES in place of MACROSAME, V6 judged on the cell's own count because there
is no second arm, and the handling of INVALID seeds (see "Validity").

**If the data checks pass, LR on today's defaults becomes the baseline, whether returns go up or down.** No return, drawdown
or doubler count can pass or fail this run. No name is ever added by hand. The data checks are:

1. **Before each cell, by the chain:** the lists equal the old kit's `lists.md5.txt`; every listed name has bars in the
   warehouse; and on no list do both names of a `twin-pairs.txt` row appear while the list's date is inside that row's span.
2. **Per seed, by the chain:** V6, LISTWIRED and MACROSERIES (see "Validity").
3. **After the run, the bar walk,** with the old kit's test (`../live-rule-universe-2026-12-27/PREREG.md`,
   decision rule item 3). For each valid seed, take the 10 largest gains and the 10 largest losses by w = P&L / NAV at
   entry. A trade is defective if its prices belong to another listing or company, are placeholders, or jump on an
   unadjusted split. **The check fails if, in any valid seed, defective trades hold 5 % or more of the summed |w| of all that
   seed's trades.** The numerator is the walked trades found defective plus any other trade found defective by any other
   route before the read is merged.
   - **A file on a wrong but constant price scale is not a defect.** Fill and exit share the scale, so the trade's return is
     right. This is how the old read applied the rule. The pass depends on it: with these trades counted, all five old seeds
     would have failed. The share including them is reported in the same table as the deciding share, and the result's
     summary says which way the check would go if they counted. Two shares are reported: one from the first reader's list of
     such trades and one from every trade that either reader puts on a wrong scale.
   - **A factor that changes during the hold** is a defect only where it makes the trade's return wrong, which is the old
     test's unadjusted jump. Both old reads left out `VHI` 2007-03-26 and `VGR` 2021-12-06, where a spin-off is folded into
     the earlier prices and the return is fair. They stay out, and are included in the second share above.
   - **Two readers.** `results-analyst` calls every walked trade from the bars. A second reader does the same for every walked
     trade, blind: it sees neither the first read nor the old table nor this file, only the test in item 3 and these rules with the
     trade names taken out. `qc-results` re-checks every defect and a sample of the
     clean calls.
   - **Which call stands.** The calls, strictest first, are defective, uncertain, clean (wrong constant scale and the old table's
     OTHER_FAULT, whose hold prices are real, included). Where
     the two readers differ, the stricter call stands, unless a new fact settles it. A trade is uncertain only if neither
     reader calls it defective. The rule counts defective trades only. The share with every uncertain call added is reported
     beside it and does not decide.
   - **Carried calls.** A trade with the same symbol, decision, fill and exit as a row of
     `../live-rule-universe-2026-12-27/barwalk-public.tsv` has the same bars. That row's call counts as one more reader's
     call, so a trade already called defective stays defective unless a new fact clears it.
   - **A new fact** is one about the bars or the security that no earlier read cites: a filing, an exchange or vendor record,
     or a price from another source. Another reading of the same bars is not one. Each use is listed with its source and its
     effect on the share, and `qc-results` checks it.

If a check fails, the record stays the baseline. The fix is then a **rule** applied to every list, followed by a new
pre-registration and a rerun. The 5 % line is not raised, and no name is taken out by hand to get under it.

## What is run

| cell | seeds | spec | role |
|---|---|---|---|
| LR | k0-k4 | `lrr-LR-kK` = the old kit's `lru-LR-kK` with a new name and description | the baseline candidate |

2000-01-01 to 2026-06-26, `initial_cash` 100,000, `tiebreak_seed` K with `Seeded` tie order. The lists, warehouse
(`live-rule-13158`), corporate actions (`corpact-2026-12-27`) and bars (`data-20261227`) are the old run's.

**What differs from the old LR cells:** under `trading/`, the commits after the old run's 8eb345220 change one strategy
default, `index_prior_stage_from_bars`, besides comments, tests and test pins. The yearly-list arm is not rerun.

**How a schedule acts.** An entry dated d governs screening from d until the next entry. It gates new candidates only.

## Known before the run

None of this enters the decision rule.

- **The margin was narrow.** Defective trades held 3.76 / 4.07 / 4.03 / 3.90 / 4.05 % of the summed |w| in the old cells (k0-k4).
  Nearly all of it is `VTIQ` 2020-03-13. The denominator will move.
- **The flag's effect in its own A/B** (`../index-prior-stage-2026-12-26/`) was the loss of `MMYT` 2023-10-06, which all five
  old LR cells hold. With `MMYT` simply taken out, the old shares become 3.86 / 4.18 / 4.14 / 4.01 / 4.16 %, and with every
  uncertain call 4.61 / 4.94 / 4.58 / 4.66 / 5.09 %.
- **Other ways of counting the old cells.** With wrong constant scales counted: 5.24 / 6.68 / 6.12 / 5.33 / 5.65 %. With every
  trade that either old reader doubted: 4.49 / 4.80 / 4.45 / 4.79 / 5.25 %.
- **The list faults** in the old `RESULT.md` §7 are still there: foreign series in edge years, files on a wrong price scale,
  funds and notes, REITs with no label. This run does not fix them.
- **Old LR results** (k0-k4): return 595 / 657 / 638 / 475 / 549 %, maximum drawdown 30.3 / 26.8 / 28.5 / 30.7 / 29.6 %. SPY
  with dividends returned 706 % over the same window.

**Expected:** `MMYT` 2023-10-06 is not bought, the paths agree up to the first Friday on which the flag changes the macro
state and differ after it, and the bar walk passes with a share near 4.2 %. The median return is expected to be somewhat
lower than the old one.

## Validity (per seed)

- **V6COUNT.** The cell's own V6 count is expected to be 0. A violation is traced; a real twin pair makes the seed INVALID.
  V6 against the old cell (`validator_diff.exe -check V6`) is logged beside it.
- **LISTWIRED.** Every placed long is on the list governing its decision date. A miss in the preflight aborts the session. A
  miss in the full cell makes the seed INVALID unless the cause is traced.
- **MACROSERIES.** `macro_trend.sexp` has the md5 it had in every stored cell run with the flag on (the index A/B and the
  half-size run). It depends on the index and breadth files, not on the lists or the seed. The flag-off md5 means the
  default did not reach the run: INVALID. Any third value is traced before the read.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules. An INVALID
  seed is walked and reported, but cannot fail the check.

## What is measured (description only)

- Δ_k = ln(NAV_new / NAV_old) at 2026-06-26 against the old LR cell of the same seed, and ΔDD_k in percentage points. A seed
  with |Δ_k| < 0.20 is one path draw. The read may call the new cells higher or lower only if |median Δ| is at least 0.20 and
  at least 4 of 5 seeds share its sign (all 4, with four valid seeds). This is not a second test of the flag, whose default
  the user has decided.
- The baseline's own numbers, whole run and 2000-08 / 2009-16 / 2017-26: return, CAGR, maximum drawdown, trades, win rate,
  doublers, share of profit in the top five trades, and SPY with dividends beside them.
- Where the first difference from the old cell falls in each seed, and what became of the cash `MMYT` would have used.
- The profile card (`chain.sh card`). Its section G reference list was built from the record's universe, and is replaced only
  when the baseline moves.

## What each outcome licenses

- **Checks pass:** the baseline PR: it moves the record's specs and pins to these cells, on this frozen data stage.
- **A check fails or INVALID:** the record stays, and the cause is fixed by rule.
- **No outcome** changes a strategy default, re-opens or confirms earlier verdicts, or licenses "the live rules pick better
  stocks".
