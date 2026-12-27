# Backtest universe: yearly top-3000 lists (REF) vs month-end lists built with the live rules (LR) (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Why this run

The backtest and the weekly picks choose from different stock lists. The record reads one top-3000 list a year, dated
May 31. Live rebuilds its list every week: close of at least $5, at least $1M average daily dollar volume, REITs and
preferreds excluded, no size cap. A backtest on the yearly lists measures a strategy we do not trade.

LR replaces the 27 yearly lists by 318 month-end lists (1999-12-31 to 2026-05-31) built by live's own program,
`build_eligible_universe_runner.exe`, with true dollar volume (#3910). Nothing else in the config changes.

## Decision rule (the user's, 2026-12-26, before any 26-year result)

**If the data checks pass, LR becomes the baseline, whether returns go up or down.** The reason is matching live, not a
better number. No name is ever added by hand.

So no return, drawdown or doubler count can pass or fail this run. The data checks are:

1. **Before launch:** the lists equal `lists.md5.txt`; every listed name has bars in the warehouse; the cleaning rules
   below have been applied to every list; no confirmed twin pair shares a list.
2. **Per seed, by the chain:** V6 on LR vs REF, LISTWIRED on both arms and MACROSAME (see "Validity").
3. **After the run, the bar walk.** For each LR seed, take the 10 closed or open trades with the largest gain and the 10
   with the largest loss, measured as P&L / NAV at entry (w). Look at each name's bars around the trade. A trade is
   defective if its prices belong to another listing or company, are placeholders, or jump on an unadjusted split.
   - Gains and losses are walked the same way, and the table is reported in full for both arms.
   - **The check fails** if the defective trades hold 5 % or more of the summed |w| of all LR trades in any seed.
   - Below that, LR passes and each defect is filed as an issue.

If a check fails, the fix is a **rule** applied to every list, never a name taken out by hand, followed by a new
pre-registration and a rerun. The 5 % line is this file's reading of "the data checks pass"; the user did not set it.

## Known before the run

None of this enters the decision rule.

**1. List sizes.** The yearly average runs from about 2,170 names (2002) to about 3,820 (2021), and is about 3,530 in
2026. The union over 318 lists is 12,288 names, against 9,582 in the record.

**2. Overlap with the record** at three June starts (names on both / on the record's list): 2,601 of 2,847 in 2000,
2,320 of 2,685 in 2010, 2,520 of 2,919 in 2025.

**3. Record tickets LR would not have offered.** On the ad-splice kit's REF cells (the same config), 65, 48, 51, 59 and
53 placed longs (k0-k4), of 690-722 per seed, are in names that are not on the live-rule list governing that date. How
those trades ended was not looked at.

**4. Foreign price series in the record.** Of about 600 trades per seed in the record, 3-7 are in names the foreign rule
below flags. They hold -0.1 % to +4.3 % of summed trade P&L. Which trades they displaced was not measured. REF keeps
them; LR does not have them.

**5. A one-year, one-seed wiring check** (June 2025 to June 2026) returned -3.1 % on the yearly lists and -8.3 % on
month-end lists built before the cleaning rules. One year on one path does not rank the lists.

**6. A related run.** Reading deeper lists was INCONCLUSIVE: median +0.125, 3 of 5 seeds positive
(`../universe-depth-rerun-2026-11-26/`).

**Expected result.** The arms separate in the first weeks and stay apart, so Δ_k will mix the lists' effect with a full
re-draw of the path. No direction is predicted.

## The lists, and how they were cleaned

The raw lists hold other companies' bars, twins and test symbols, because the vendor reuses tickers. Each rule was
applied to all lists by one script. No rule looks at how a name performed or at any trade; the twin rule compares two
series' returns only to see whether they are the same series. Counts are over 319 lists; the 319th
(2026-06-30) was built but is not used.

| rule | names | list entries dropped |
|---|---:|---:|
| twin: two symbols carrying the same company's bars, judged per list on trailing returns; one is kept | | 94,564 |
| foreign: the series skips the same non-US holidays as an unrelated ticker (4 or more gaps a year, half of them shared, in 2 or more years); dropped from the first to the last flagged year only | 207 | 19,177 |
| scale flicker: the price level jumps back and forth within the year | 115 | 872 |
| placeholder price: 999,999 or more at the list date | 19 | 364 |
| gold future filed under the stock ticker `GC` | 1 | 297 |
| exchange test tickers (`ZVZZT` and similar) | 5 | 119 |
| known bad in the record's data: `BASFY` (#3775, off its lists) and `SYNI` (quarantined, no bars) | 2 | 394 |

`GC`, `BASFY` and `SYNI` are drops by name, each for a documented data fault. Nothing was added by name.

**Known limits**
- A stock's old closes are restated for later reverse splits, so a name that traded under $5 can pass the $5 rule. Live
  sees the true close.
- The foreign rule may miss some series (Vietnam is the known weak spot), and it drops a few years of genuine US-traded
  foreign shares, such as `NSRGY` in 2001-02.
- About 492 names had an adjusted one-day jump of 5x or more in the three months before a list they are on. These were
  kept.
- 75 of 943,137 list entries have a last bar more than 8 days old, and 2,426 have fewer than 50 bars in the prior three
  months.

## Data, universe and config

REF is the scoring-axes wave's control at the current defaults, `../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp`, pinned
by `specs.md5.txt`, with only its name and description changed: the record config at live size, 2000-01-01 to
2026-06-26, `initial_cash` 100,000, `tiebreak_seed` K with `Seeded` tie order.

Both universes are broad and point-in-time. There is no sp500 cell (`.claude/rules/universe-discipline.md`), and `check`
aborts on a spec that names one.

**One data stage for both arms:** warehouse `live-rule-13158` (every name on any list of either arm, window from
1998-01-01), `corpact-2026-12-27` and bars `data-20261227`. Bars, dividends and splits are therefore identical between
the arms. The stage is newer than the record's, so REF is not expected to reproduce older cells, and there is no check
that it does.

**How a schedule acts.** An entry dated d governs screening from d until the next entry. It gates new candidates only: a
held name that leaves the list keeps its normal exits.

## Cells (10)

| cell | seeds | spec | role |
|---|---|---|---|
| REF | k0-k4 | `lru-REF-kK` = `sa-S3-kK` with a new name and description | control: 27 yearly top-3000 lists |
| LR | k0-k4 | `lru-LR-kK` = REF with `universe_path` and `universe_schedule` replaced | 318 month-end live-rule lists |

`make_specs.sh` writes all ten. `chain.sh check K` asserts that LR equals REF outside those two fields, and that its
schedule is `lists.md5.txt`, in order, with each date matching its file.

All five sessions run one SC_SHA on `origin/main`, and both arms of a seed run on one pinned image, one after the other.

## Validity (per seed)

- **V6** (`validator_diff.exe -check V6`) on LR vs REF. A failing pair drops that seed.
- **LISTWIRED.** Every placed long, in both arms, is on the list governing its decision date. A miss in the preflight
  aborts the session. A miss in a full cell makes the seed INVALID unless the cause is traced.
- **MACROSAME.** The two arms' `macro_trend.sexp` are byte-identical, because the macro reads the index and breadth
  files and not the lists. A difference means the arms differ by more than their lists: the preflight aborts, and a full
  seed is INVALID unless it is explained.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules.

## What is measured (description only)

Paired Δ_k = ln(NAV_LR / NAV_REF) at 2026-06-26, same seed k, with ΔDD_k in percentage points. Then, per arm, measures
1-8 of `../score-floor-2-2026-12-01/PREREG.md`, whole run and 2000-08 / 2009-16 / 2017-26. In addition:

- **L1, where LR's trades come from.** LR's placed longs split into names also on REF's governing list and names only LR
  offers: count, win rate, doublers, summed w. The same split for REF's.
- **L2, liquidity.** Dollar volume at entry of the LR-only names, and the position's share of it.
- **L3, sector labels.** Placed longs with a blank sector, per arm.
- **L4, big-winner capture:** card section G, LR against REF (`chain.sh card`).
- **L5, the bar walk** of the decision rule, both arms.

**Wording.** A seed with |Δ_k| < 0.20 is one path draw. The read may say LR's return is higher or lower than REF's only
if |median Δ| is at least 0.20 and at least 4 of 5 seeds share its sign (all 4, with four valid seeds). Otherwise it says
the difference is within path noise. Neither wording changes the decision.

## What each outcome licenses

- **Checks pass:** LR becomes the baseline. That is a separate PR which moves the record's specs and pins, and later
  experiments compare against LR. Earlier verdicts were measured on the yearly lists; they are not re-opened by this
  run, and they are not confirmed on LR either.
- **A check fails or INVALID:** the record stays, and the cause is fixed by rule.
- **No outcome** changes a strategy default, licenses "the live rules pick better stocks", or says which of the bundled
  changes caused a difference.

## Known confounds, stated in advance

- **LR bundles several changes:** monthly instead of yearly refresh, the $5 and $1M floors, REITs and preferreds out, no
  size cap, the cleaning rules and newer sector labels. The run measures the bundle.
- **Sector labels differ** on some shared names: 24 of 2,600 in 2000, 69 of 2,319 in 2010, 79 of 2,331 in 2020 and 29 of
  2,520 in 2025. Most are blank in the record and labelled in LR. A blank name is rated Neutral, while a labelled one
  can be blocked by a Weak sector or helped by a Strong one. No cap on sector positions or exposure acts in this config.
- **Many names have no label in either arm.** Blanks on the May lists, LR / record: 1,954 / 2,070 (2000),
  1,377 / 1,403 (2010), 944 / 825 (2020), 511 / 301 (2025).
- **The section-G reference list** was built from the record's universe, so it cannot credit LR for a big winner that
  only LR's lists hold.
- **Month-end is not weekly.** Live rebuilds each week, so LR is up to a month staler than live.
- **One market history.** Five seeds re-draw ties, not markets.

## Run plan

Five cloud sessions, one per seed (README). Each runs the guards, the build, the stage, the list and spec checks, both
preflights, REF, LR, the extracts and checks, the review-pack inputs and collect. After the five publishes the
dispatcher runs `pack REF`, `pack LR` and `card`, and looks at them before the read is written. `results-analyst` writes
the read and `qc-results` reviews it.
