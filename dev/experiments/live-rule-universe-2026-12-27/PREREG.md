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
   below have been applied to every list; and on no list do both names of a `twin-pairs.txt` row appear while the list's
   date is inside that row's span. The chain checks the first two and the last again in every session.
2. **Per seed, by the chain:** V6 on LR vs REF, LISTWIRED on both arms and MACROSAME (see "Validity").
3. **After the run, the bar walk.** For each valid LR seed, take the 10 trades with the largest gain and the 10 with the
   largest loss, measured as w = P&L / NAV at entry. NAV at entry is the equity curve's value on the last trading day
   before the entry date. A trade still open at the end is marked at the run's final price. Look at each name's bars
   around the trade. A trade is defective if its prices belong to another listing or company, are placeholders, or jump
   on an unadjusted split.
   - **Who judges:** `results-analyst` calls each trade from the bars, and `qc-results` re-checks every defect and a
     sample of the clean calls. Each row records the symbol, the dates, w, the call and the bar dates and prices it rests
     on (prices in the private half only).
   - Gains and losses are walked the same way, and the table is reported in full for both arms.
   - **The check fails** if, in any valid seed, defective trades hold 5 % or more of the summed |w| of all that seed's LR
     trades. The numerator is the walked trades found defective plus any other LR trade found defective by any other
     route before the read is merged.
   - Below that, LR passes and each defect is filed as an issue.
   - An INVALID seed is walked and reported, but cannot fail the check. It is rerun first (see "Validity").
   - **What this can catch.** On the ad-splice kit's REF cells the largest winner alone holds 3.4-4.8 % of summed |w|, the
     second 2.9-3.9 %, the ten largest losses together 2.5-2.7 %, and all 20 walked trades 21-28 %. So this is in
     practice a test of the winners: two defective top winners fail it, and the ten losses alone cannot.

If a check fails, the fix is a **rule** applied to every list, never a name taken out by hand, followed by a new
pre-registration and a rerun. The 5 % line is this file's reading of "the data checks pass"; the user did not set it.

## Known before the run

None of this enters the decision rule.

**1. List sizes.** The yearly average runs from 2,161 names (2002) to 3,798 (2021), and is 3,511 over the five 2026
lists. The union over 318 lists is 12,193 names, against 9,582 in the record.

**2. Overlap with the record** at three June starts (names on both / on the record's list): 2,593 of 2,847 in 2000,
2,314 of 2,684 in 2010, 2,516 of 2,919 in 2025.

**3. Record tickets LR would not have offered.** On the ad-splice kit's REF cells (the same config), 65, 48, 51, 59 and
53 placed longs (k0-k4), of 690-722 per seed, are in names that are not on the live-rule list governing that date. How
those trades ended was not looked at.

**4. Foreign price series in the record.** Of about 600 trades per seed in the record, 3-7 are in names the foreign rule
below flags. They hold -0.1 % to +4.3 % of summed trade P&L. Which trades they displaced was not measured. REF keeps
them; LR does not have them.

**5. A one-year, one-seed wiring check** (June 2025 to June 2026) returned -3.1 % on the yearly lists and -8.3 % on
month-end lists built before the cleaning rules. One year on one path does not rank the lists.

**6. Related runs.** Reading deeper lists was INCONCLUSIVE: median +0.125, 3 of 5 seeds positive
(`../universe-depth-rerun-2026-11-26/`). Its first attempt, `../universe-depth-2026-11-23/`, was INVALID: V6 failed on
all 15 pairs because the lists still held one company under two symbols. That is why the twin rule below is checked on
every list before launch.

**Expected result.** The arms separate in the first weeks and stay apart, so Δ_k will mix the lists' effect with a full
re-draw of the path. No direction is predicted.

## The lists, and how they were cleaned

The raw lists hold other companies' bars, twins and test symbols, because the vendor reuses tickers. Each rule was
applied to all lists by one script. No rule looks at how a name performed or at any trade; the twin rule compares two
series' returns only to see whether they are the same series. Counts are over 319 lists; the 319th
(2026-06-30) was built but is not used.

| rule | names | list entries dropped |
|---|---:|---:|
| twin: two symbols carrying the same company's bars, judged per list on trailing returns; one is kept (rule below) | | 86,879 |
| foreign: the series skips the same non-US holidays as an unrelated ticker (4 or more gaps a year, half of them shared, in 2 or more years); dropped from the first to the last flagged year only | 207 | 19,177 |
| scale flicker: the price level jumps back and forth within the year | 115 | 872 |
| placeholder price: 999,999 or more at the list date | 19 | 364 |
| gold future filed under the stock ticker `GC` | 1 | 297 |
| exchange test tickers (`ZVZZT` and similar) | 5 | 119 |
| known bad in the record's data: `BASFY` (#3775, off its lists) and `SYNI` (quarantined, no bars) | 2 | 394 |

`GC`, `BASFY` and `SYNI` are drops by name, each for a documented data fault. Nothing was added by name. REF is the
record as it stands, so it still holds `GC`.

**The twin rule.** Two daily returns match when they differ by no more than 0.001.
- **A pair is confirmed** if it is in the committed v12, v13 or monthly twin tables, or a whole-history scan confirmed it,
  or on some list at least 95 % of its latest 20 shared returns match (at least 5 shared, and either one day that moved
  or 10 days of equal volume). Pairs in `../v12-twin-scan-2026-10-22/exclude-pairs.txt` (share classes and the like) are
  never twins.
- **One name of a confirmed pair is dropped** from every list where at least half of its latest 20 shared returns match
  (at least 3 shared). The name whose bars run later is kept; on a tie, the alphabetically first.
- **Two pairs are the same company throughout,** so one name is dropped from every list they share, whatever the match:
  `AZN` (`AZN_old` is kept, since it holds the NYSE bars and `AZN` turns into a thin off-exchange quote) and `WRE`
  (`ELMES` is kept).
- `twin-pairs.txt` records what was dropped: dropped name, kept name, first and last list date. The rule's second pass,
  2,495 of the 86,879 drops, was added after review and before any run.
- **The rule is applied to candidate pairs only:** pairs found by the scans of returns and volumes and in the tables above,
  not every two names on a list. Applied to every two names it would confirm about 120 false pairs, because series held at
  the 999,999 price cap are flat and so match each other.

**Known limits**
- **Confirmed pairs still sharing a list:** 2,895 pair-lists on 115 pairs, where fewer than half of the latest 20 returns
  match. Most are two different companies at that date (before a merger), an OTC line beside an ordinary line, or a
  warrant beside its stock. In 174 of them (49 pairs) 5-9 of the 20 match, mostly just after a merger. V6 is only a
  partial check on what the strategy then holds: it flags a pair only when both trades have the same entry and exit dates
  and near-equal prices and sizes, so a pair held on different dates passes.
- **`ZEST` / `ZESTD`** look like one company and share three lists (June, July and September 2020). At most 18 of 20
  returns match, so the 95 % line does not confirm them.
- **Seven tickers that look like European bond futures** (`FGBLM26`, `FGBMM26`, `FGBSM26`, `FGBXM26`, `FBTPM26`,
  `FBTSM26`, `FOATM26`) hold 18 entries on the lists of February to May 2026, the same kind of fault as `GC`.
- **The placeholder rule tests the raw close only.** Another 1,168 list entries on 50 names have an adjusted close at the
  999,999 cap, so their adjusted series is flat. No REF cell of the ad-splice run placed one of these names while it was
  capped.
- **Warrants.** Some warrant tickers (`WFC-WS`, `CMA-WS` and similar) stay on the lists. Some carry the common stock's
  volume, so they pass the $1M floor wrongly.
- A stock's old closes are restated for later reverse splits, so a name that traded under $5 can pass the $5 rule. Live
  sees the true close.
- The foreign rule may miss some series (Vietnam is the known weak spot), and it drops a few years of genuine US-traded
  foreign shares, such as `NSRGY` in 2001-02.
- 400 names had an adjusted one-day jump of 5x or more in the three months before a list they are on. These were kept.
- 73 of 940,248 list entries have a last bar more than 8 days old, and 2,390 have fewer than 50 bars in the prior three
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

- **V6** (`validator_diff.exe -check V6`) on LR vs REF. A failing pair drops that seed. The chain also logs LR's own V6
  count (`V6COUNT`), because the pair check passes when both arms hold the same number of twins. It is expected to be 0;
  any other count is traced before the read.
- **LISTWIRED.** Every placed long, in both arms, is on the list governing its decision date. A miss in the preflight
  aborts the session. A miss in a full cell makes the seed INVALID unless the cause is traced.
- **MACROSAME.** The two arms' `macro_trend.sexp` are byte-identical, because the macro reads the index and breadth
  files and not the lists. A difference means the arms differ by more than their lists: the preflight aborts, and a full
  seed is INVALID unless it is explained.
- **Fewer than 4 valid seeds:** INVALID. Diagnose, then rerun the affected seeds with the same specs and rules.

## What is measured (description only)

Paired Δ_k = ln(NAV_LR / NAV_REF) at 2026-06-26, same seed k, with ΔDD_k in percentage points. Then, per arm, measures
1-8 of `../score-floor-2-2026-12-01/PREREG.md`, whole run and 2000-08 / 2009-16 / 2017-26. Trades are matched between the
arms by symbol and decision date, never by `position_id`, which is numbered per run. In addition:

- **L1, where LR's trades come from.** LR's placed longs split into names also on REF's governing list and names only LR
  offers: count, win rate, doublers, summed w. The same split for REF's.
- **L2, liquidity.** Dollar volume at entry of the LR-only names, and the position's share of it.
- **L3, sector labels.** Placed longs with a blank sector, per arm, using the label the run itself uses: a name's label on
  the first list that holds it. On that basis 187 of the 8,726 names in both unions differ, 174 of them blank in REF.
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
- **Sector labels differ** on some shared names: 24 of 2,593 in 2000, 69 of 2,314 in 2010, 79 of 2,328 in 2020 and 29 of
  2,516 in 2025. Most are blank in the record and labelled in LR. A blank name is rated Neutral, while a labelled one
  can be blocked by a Weak sector or helped by a Strong one. No cap on sector positions or exposure acts in this config.
- **Many names have no label in either arm.** Blanks on the May lists, LR / record: 1,943 / 2,070 (2000),
  1,371 / 1,402 (2010), 941 / 824 (2020), 506 / 301 (2025).
- **The section-G reference list** was built from the record's universe, so it cannot credit LR for a big winner that
  only LR's lists hold.
- **Month-end is not weekly.** Live rebuilds each week, so LR is up to a month staler than live.
- **One market history.** Five seeds re-draw ties, not markets.

## Run plan

Five cloud sessions, one per seed (README). Each runs the guards, the build, the stage, the list and spec checks, both
preflights, REF, LR, the extracts and checks, the review-pack inputs and collect. After the five publishes the
dispatcher runs `pack REF`, `pack LR` and `card`, and looks at them before the read is written. `results-analyst` writes
the read and `qc-results` reviews it.
