# The baseline again, with blank sector labels filled (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

The score gives a stock 10 points for a strong sector and takes 10 away for a weak one. A stock with no sector label gets neither. In
the month-end lists behind the baseline (`../record-live-rule-2026-12-30/`), 42 % of the entries have no label, and nearly all
of those are companies that later stopped trading: 90.5 % of the entries of companies still trading have a label, and 5.3 % of
the entries of the others. So the sector points go almost only to companies that survived (issue #3964). The lists also exclude property
companies, but can only recognise them by the label, so unlabelled ones stayed in.

The fix is a rule, not an edit of names (`../forward-track-2026-12-13/label_lists.sh`, #3976). One table of labels, derived from the
industry codes in the SEC's company records, fills blanks on every list. It never changes a label that is there. An entry it
labels Real Estate is dropped, as the lists' own rule asks.

## Decision rule

The rule in bold is the user's, of 2026-12-26, given for an earlier change of lists. Applying it to this one is the kit author's
choice, made before any cell ran, and is reported to the user as such.

**If the data checks pass, the LAB cells become the baseline, whether returns go up or down.** No return, drawdown or doubler
count can pass or fail this run. No name or label is ever added by hand. The data checks are:

1. **Before the cell, by the chain:** the lists equal `lists.md5.txt`; every listed name has bars in the warehouse; no list holds both
   names of a `twin-pairs.txt` row while its date is inside that row's span; `VTIQ` is on no 2018-2021 list and `NKLA` is listed
   before 2020-06; every listed name has the volume file that the split correction reads.
2. **Per seed, by the chain:** V6COUNT, LISTWIRED and MACROSERIES (see "Validity").
3. **After the run, the bar walk,** with the test and rules of `../live-rule-rerun-2026-12-28/PREREG.md`, decision rule item 3,
   unchanged: the 10 largest gains and 10 largest losses by w = P&L / NAV at entry in each valid seed; a trade is defective if its
   prices belong to another listing or company, are placeholders, or jump on an unadjusted split. **The check fails if, in any
   valid seed, defective trades hold 5 % or more of the summed |w| of all that seed's trades.** A wrong but constant price scale
   is not a defect. Two readers call every walked trade, the second blind; the stricter call stands unless a new fact, as
   defined there, settles it; uncertain calls are reported beside the deciding share and do not decide.
   - **Carried calls** come from `barwalk-public.tsv` in `../symbol-change-rerun-2026-12-30/`, `../live-rule-rerun-2026-12-28/` and
     `../live-rule-universe-2026-12-27/`. Where they differ on the same trade, the latest table's call is carried.
   - **Every trade in a name on `../symbol-change-rerun-2026-12-30/renames.tsv` is walked,** whatever its rank. A defect found
     this way counts in the numerator.

If a check fails, the present baseline stays. The fix is then another **rule**, followed by a new pre-registration and a rerun. The 5 %
line is not raised, and no name is taken out by hand to get under it.

## What is run

| cell | seeds | spec | comparison |
|---|---|---|---|
| LAB | k0-k4 | the baseline's `scr-VOL-kK` with a new name and description, on the relabelled lists | the published `scr-VOL-kK` cell of the same seed |

2000-01-01 to 2026-06-26, `initial_cash` 100,000, `tiebreak_seed` K with `Seeded` tie order. The warehouse (`live-rule-13161`),
corporate actions (`corpact-2026-12-27`) and bars (`data-20261227`) are the baseline's own. All 318 lists differ, in sector labels
and dropped property companies. Dropping an entry also changes the count at the head of a list and rescales its `weight` column, which
the simulator does not read.

**Two changes in one arm.** Filling a label and dropping a property company both follow from the same table, and this run cannot
separate them. The read counts the baseline's trades in dropped companies, but does not credit an effect to either part.

**Code.** The baseline cells ran at 1c9369011. From there to 8c2075675, `trading/` changes no strategy code (a dependency record and
one check script); #3976 adds a check of the label step. `git diff` is repeated at launch.

**How a schedule acts.** An entry dated d governs screening from d until the next entry. It gates new candidates only.

## Known before the run

None of this enters the decision rule.

- **What the rule did** (`coverage.tsv`, per list): of 936,629 entries, 398,634 were blank; 294,987 were filled, 14,767 dropped as
  property companies (164 names), and 88,880 stay blank. By entry, label coverage goes from 90.5 to 94.0 % for companies still
  trading and from 5.3 to 84.4 % for the others. By ticker it goes from 81.0 to 85.0 % and from 2.8 to 59.5 %: two in five of the
  tickers that later stopped trading still have no label, typically ones on few lists (half are on 9 or fewer).
  No existing label changed, no entry was added.
- **The labels are not point-in-time.** The SEC gives only a company's latest industry code. A company that changed business
  carries its last code throughout.
- **The labels are not exact.** On 97 companies that already had a label, the rule agreed on 85. Twenty-nine tickers with conflicting
  matches stay blank. Companies were matched by name, and a few matches will be wrong.
- **The baseline's results:** returns 542 / 575 / 585 / 415 / 581 % (k0-k4), maximum drawdowns 34.7 / 35.5 / 33.2 / 38.7 / 33.5 %,
  defective shares 0.65 to 0.96 %. SPY with dividends returned 701 %.
- **The baseline's trades:** 3 to 6 per seed are in dropped property companies, and 177 to 192 of 606 to 633 are in names that are
  blank on at least one list.
- **An older seed's shortlists** (other lists and settings): without any sector points, the share of later-delisted companies in the
  top 20 was 41.9 %, against 29.5 % with them. The mean one-year gain was 11.5 % against 12.7 %, and 6.8 % doubled against 6.6 %.

**Expected:** paths differ from early 2000 on, and more purchases are later-delisted companies. No direction is expected for the return.

## Validity (per seed)

- **V6COUNT.** Expected to be 0. A violation is traced. A real twin pair makes the seed INVALID; any other violation is reported and the
  seed stays valid.
- **LISTWIRED.** Every placed long is on the list governing its decision date. A miss in the preflight aborts the session. A miss in
  the full cell makes the seed INVALID unless the cause is traced. This is also the check that the new lists were read: the
  baseline's k0 cell, tested against them, fails it on 9 placed names.
- **MACROSERIES.** `macro_trend.sexp` has md5 `9ded2c4fce8fe10ad5488bc0c47e8953`. Any other value is INVALID.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules. An INVALID seed is
  walked and reported, but cannot fail the check.

## What is measured (description only)

- Δ_k = ln(NAV / NAV) at 2026-06-26 and ΔDD_k in percentage points, each also without its single largest trade. A seed with
  |Δ_k| < 0.20 is one path draw. The read may call one side higher or lower only if |median Δ| is at least 0.20 and at least 4 of 5 seeds
  share its sign (all 4, with four valid seeds).
- For placed trades in each arm: the share in companies that later stopped trading, the share with no label, and the share in a strong,
  neutral and weak sector where the audit records it.
- Where the first difference falls in each seed, and its cause.
- The baseline's own numbers, whole run and 2000-08 / 2009-16 / 2017-26: return, CAGR, maximum drawdown, trades, win rate, doublers,
  share of profit in the top five trades, and SPY with dividends beside them.
- The profile card (`chain.sh card`).

## What each outcome licenses

- **Checks pass:** the baseline PR. It moves the baseline's specs and pins to the LAB cells, and the label step becomes part of building
  its lists.
- **A check fails or INVALID:** the present baseline stays, and the cause is fixed by rule.
- **No outcome** changes a strategy default or the sector points, re-opens or confirms earlier verdicts, or says whether sector points
  earn more.
