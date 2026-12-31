# Forward track: the record config on bars no experiment has read

Run kit for §1 of `dev/plans/forward-track-2026-12-13.md`. Each run is a backtest of the frozen record config
from the origin to the last trading day of the latest week, K = 5 tie seeds, on freshly fetched bars, plus the strategy profile card
over the five cells. This directory holds only the kit. Every price-bearing or per-ticker output (trades,
equity curves, the card, the monster list, coverage lists) goes to the private results repo under
`dev/forward-track/<TRACK>/run-<END>/` (EODHD terms; the tracks are in "The tracks").

## The tracks

The record was switched on 2026-12-28 to the month-end live-rule lists with the index previous-stage flag on
(`../record-live-rule-2026-12-28/`, #3930), and on 2026-12-30 to lists that follow renamed companies with `true_dollar_volume`
on (`../record-live-rule-2026-12-30/`, #3973). A promotion starts a new track and the old ones keep running as controls
(plan §1), so `run.sh` takes `TRACK`:

| `TRACK` | role | code | config | stock lists |
|---|---|---|---|---|
| `live-rule-9168dddd7` | the record from 2026-12-30 | `9168dddd7` (#3973) | `../record-live-rule-2026-12-30/specs/rl-kK.sexp` | the same month-end lists as the row below |
| `live-rule-afdefa549` | control (the record from 2026-12-28 to 12-30) | `afdefa549` (#3930) | `../record-live-rule-2026-12-28/specs/rl-kK.sexp` | month-end live-rule lists, 2026-06-30 onwards |
| `record-484ae7c99` | control | `484ae7c99` (#3818) | `../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp` | PIT top-3000 by year |

Origin, seeds, cash, `universe_size` and every step are the same. The sections below describe the control track where
they name `484ae7c99`, `sa-S3` or the yearly lists; the live-rule tracks differ only as this section says. Their
directories end in `-<TRACK>`, so all three can run to one END. Run the `refresh`, `fetch` and `breadth`
steps of the tracks one after the other (they write the shared `data/`); the rest can run side by side.

**Not blind.** The live-rule configs were chosen on runs that end 2026-06-26, but the bars of July to December already existed when
the tracks were started. On 2026-12-28 the yearly control had been read to 2026-12-11; on 2026-12-30 it and the first live-rule track had
both been read to 2026-12-23. The quarters from 2027 on are
the ones nobody could have seen.

### The live-rule tracks' lists

`live_lists.sh <out-dir> <month-end>...` builds each list with the live picks' rule ($5, $1M a day on true dollars) and
cleans it by the rules the 26-year lists got (`../live-rule-universe-2026-12-27/PREREG.md`; the awk files are in
`lists/`). Lists are vendor-derived, so they stay in the git-ignored `.sweep-output/forward-lists/`; `lists.md5.txt`
has their md5s and `run.sh lists` copies them into the run tree only if they match. A list is fixed once it is in
`lists.md5.txt`. It needs the private work directory of the 26-year lists (`HIST`), which holds each name's list history.

The bars must be fresh before a list is built, or a name whose bars lag is dropped as inactive. The first build, on
unrefreshed bars, missed 2 to 4 names a list and kept old tickers of renamed ones; hence the `refresh` step. Order for a new quarter:

```
TRACK=live-rule-9168dddd7 END=<last trading day> sh run.sh tree && ... build && ... refresh
sh live_lists.sh <main>/.sweep-output/forward-lists <each new month-end before END>
TRACK=live-rule-9168dddd7 END=<last trading day> sh run.sh all
```

Sector labels: `sectors.csv` covers almost only companies that still trade. With `LABELS` and `GONE` set, `live_lists.sh` also fills
blank labels from a second table (`label_lists.sh`, #3964) and prints the labelled share of trading and delisted members. No track
uses it yet: leave both unset until its five-seed comparison is read.

A ticker that changed is listed under its new name and sector (`apply_lists.sh`, rule in `lists/renames.awk`), from the table
`symbol_change_scan.exe` writes. Write that table again after every `refresh`, before `live_lists.sh`: `CHANGES` names it.
The six lists of June to November 2026 in `lists.md5.txt` were built before this rule and stay as they are, for both live-rule tracks.
The rule changes one of them by one name: it takes a ticker that had stopped trading off the July list. The six are otherwise identical,
and no cell of the first live-rule run bought or considered that name. So over these months the two tracks differ only in code and in `true_dollar_volume`.

Refresh the split records too before a build: true-dollar volume reads them. Run `fetch_corporate_actions.exe` with `-refresh`; without it, names
that already have a file are skipped.

## Frozen

| what | value |
|---|---|
| code | `FROZEN=484ae7c99` (origin/main on 2026-12-13, #3818). Built and run from a detached worktree at that SHA ("Two trees"); `run.sh` refuses a run tree whose HEAD is not `FROZEN` or that is dirty |
| track id | `TRACK=record-484ae7c99`: the private directory every run of this track is collected into |
| config | the `config_overrides` of `../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp`, verbatim: the record at live size (participation 0.10, entry ADV floor 100k, hold floor 50k), `tiebreak_seed K`. That is `dev/weekly-picks/record-config-overrides.sexp` Part 1 (the record, which the plan names) plus the three live-size liquidity lines (`max_entry_adv_participation 0.10`, entry ADV floor 100k, hold floor 50k). The track uses S3 rather than the plain record file because the comparison band (plan §1, first step 1) is built from the S3 cells |
| cash, size | `initial_cash 100000`, `universe_size 3000` |
| universe rule | the PIT top-3000 list of each year the window touches (`pit-v13/composition/top-3000-YYYY.sexp`, schedule date YYYY-05-31) |
| origin | 2026-07-03, the first Friday after the 26-year runs' `end_date` 2026-06-26 |
| seed | `tiebreak_seed` 0..4 in the overrides, `TRADING_PATH_SEED_SALT=0`, as `../scoring-axes-2026-12-07/chain.sh` |

`FROZEN` and `TRACK` are separate on purpose. `FROZEN` may move within a track only when the new SHA leaves
behaviour unchanged: the 26-year goldens pass unchanged at the new SHA, and the move (old SHA, new SHA, why, the
golden check) is written in that run's private `NOTES.md`. `TRACK` stays the same, so the run lands in the same
directory. A typical reason is a later year's universe list, which exists only on a later SHA. A promotion (a
config or behaviour change) starts a new track: new `TRACK`, new `FROZEN`; the old track keeps running as the control.

## The cells

`make_specs.sh <END> <dir>` writes `fwd-k0` .. `fwd-k4`. Each spec's `config_overrides` block and `expected`
block are copied byte for byte from `sa-S3-kK`, and the script fails unless the five blocks are equal but for
the seed line. The 26-year schedule's BASFY quarantine (#3775) does not apply: BASFY is not in the 2026 list.
The four `pit-v13/quarantine.txt` names are kept out of the warehouse, as in the 26-year one (HLAN is in the
2026 list, so the runner reports one absent name).

## Steps

`TRACK=<id> END=<last trading day of a week> sh run.sh all`, or the steps one at a time (`sh run.sh` prints the list). Everything bulky lands
under `.sweep-output/forward-track/` of the main checkout (git-ignored):

| step | what | output |
|---|---|---|
| `tree` | create the run tree (`git worktree add --detach .claude/worktrees/forward-track-<FROZEN> FROZEN`) if absent, then check HEAD = `FROZEN` and a clean tree. The check runs again before `build`, `run`, `monsters` and `card` | `.claude/worktrees/forward-track-<FROZEN>/` |
| `refresh` | live-rule tracks, not part of `all`: re-fetch every store name whose last bar is between `REFRESH_FROM` (2026-05-15; move it forward each quarter) and END | `data/`, `run-END/refresh/` |
| `lists` | live-rule tracks: copy the month-end lists into the run tree, md5-checked | `<run tree>/.sweep-output/forward-lists/` |
| `specs` | the five specs | `run-END/specs/` |
| `coverage` | last bar date of every universe name (schedule lists + `pit-v13/warehouse-extras.txt`) in `data/` | `run-END/coverage-pre.txt` |
| `build` | `dune build` of the seven executables in the run tree, after the tree check | |
| `fetch` | re-fetch every name whose last bar is before END, shard-disjoint buckets via `dev/weekly-picks/fetch_buckets.sh` (key from `EODHD_API_KEY`, never printed) | `data/`, `run-END/fetch/` |
| `recheck` | coverage again; names still ending before END are delisted or halted (EODHD has nothing newer) | `run-END/coverage-post.txt` |
| `breadth` | synthetic A-D through END on the committed rows' own names (`dev/lib/breadth_names.txt`, below; the step calls the shared `dev/lib/breadth_extend.sh`): re-fetch those names whose last bar falls between the committed files' last date (2026-06-22) and END, run `compute_synthetic_adl` in a scratch data dir whose `sectors.csv` holds only them (the tool writes beside its input, never `data/breadth/`), check the overlap with the committed rows over their last calendar year (gate: >= 90 % of days identical and max \|diff\| <= 2 per series, else stop), then splice: committed rows byte for byte, then only the rows after 2026-06-22 | `breadth-END/spliced/` |
| `warehouse` | `build_snapshots` 1998-01-01 .. END over the names minus the quarantine, with the PIT builder's flags (`-dedupe-rename-twins -twin-basis returns -tail-exceptions`). The start is the PIT builder's: resistance looks back 520 weeks | `warehouse-END/` |
| `td` | `TRADING_DATA_DIR`: `data/` shards as symlinks, with `trading/test_data`'s `share_classes.sexp`, `sectors.csv`, `macro/` and `breadth/` copied on top, as the record's staged TD had them; `breadth/synthetic_*.csv` then replaced by the spliced files | `td-END/` |
| `run` | the five cells, one at a time, each under `timeout CELL_TIMEOUT` (3,600 s: ~10x the slowest first-run cell, 336 s), then `post_run_validator_cli` on each (its exit must be 0 before the cell is marked done) | `run-END/art/` |
| `monsters` | `monster_scan` breakouts ORIGIN .. END over the warehouse (book volume rule, 52-week forward horizon) | `run-END/monsters.csv` |
| `card` | `strategy_profile_bin --cell FWD:kK:<prefix> ... --data-dir data --monsters` | `run-END/card/` |
| `parity` | `dev/weekly-picks/parity.sh` over the newest record of each week in `$TR/dev/weekly-picks/` and seeds k0 and k1: how many names the picks and the backtest both shortlist, with the two seeds against each other as the yardstick; counts only | `run-END/parity.txt` |
| `collect` | copy the private set to `$TR/dev/forward-track/$TRACK/run-END/`, including `breadth/` (the spliced files, the recomputed series, `splice.log`, `compute.log`, `stale.txt`); commit and push it there by hand | |

Runs on the host; dune and the executables run in the dev container (`sh dev/lib/ensure_container.sh` first).
One run per END at a time: `run.sh` takes `run-END.lock` (a directory; removed on exit) and refuses to start while
it exists. The warehouse step first checks `DISK_MIN_GB` (5) free. The warehouse build, `compute_synthetic_adl`,
the validator, `monster_scan` and the card also run under timeouts (`WAREHOUSE_TIMEOUT` 10,800 s against the
first build's 1,781 s; `TOOL_TIMEOUT` 1,800 s).

## Two trees

- **Run tree:** a detached git worktree at `FROZEN` under `.claude/worktrees/` (`dev/rules/sweep-hygiene.md`
  "Pinned-worktree builds"), never the parent checkout. Every executable is built there, and the fixtures (the
  S3 specs, the universe lists, test_data's breadth, macro and share classes) are read from it, so a moving main
  never changes the track's code or inputs. Created by the `tree` step once per `FROZEN` and reused by later
  quarters.
- **Kit:** this checkout (main, or a worktree of it). It supplies only scripts: `run.sh`, `make_specs.sh`,
  `dev/lib/breadth_extend.sh` + `breadth_names.txt`, `dev/weekly-picks/{weekly_lib,fetch_buckets}.sh`. Script
  fixes therefore reach every quarter without moving `FROZEN`.

Both must sit under the main checkout (the container's mount). `data/` and `.sweep-output/` are the main
checkout's.

## Known differences from the 26-year cells

- **Data stage.** The 26-year cells read a staged bar archive (`data-20261123`) with a frozen corpact
  snapshot. Here dividends and splits are whatever `data/` holds after the fetch, and test_data's per-symbol
  fixture CSVs are not overlaid (bars come from the warehouse either way).
- **T-bill series.** `macro/tbill_3m_dtb3.csv` ends 2026-10-02; the cash yield forward-fills its last value.
- **Breadth.** The NYSE counts end 2020-02-14 and the committed synthetic counts 2026-06-22, so without the `breadth` step every A-D vote in the forward window is frozen (the runner warns "AD breadth gap"); the first run did that (private `run-2026-12-11-stale-breadth/`). A recomputation over all of `data/sectors.csv` (about 5,000 issues a day against the committed ~530) is a 10x level break at the splice (private `run-2026-12-11-breadth-5k/`), so the step computes on the committed rows' own names.
- **Participation breadth.** `breadth/synthetic_breadth_daily.csv` ends 2026-08-17 and is not extended (#3821), so
  every forward run reads its August row as current. Under the record config it changes only the displayed breadth
  state, not the macro regime or the entry gate (#3821, from the #3820 review).

- **Monster list.** Forward runs are clipped at END, so breakouts late in the window cannot reach +100 %
  yet, and breakouts in the last week carry `fwd_run_pct nan` (no forward bars; never an episode). Card G is
  therefore a lower bound on episodes; read it next to the 26-year band only for early breakouts.
- **Last day.** The equity curve ends on the last trading day before END (as the 26-year cells end 2026-06-25
  for an `end_date` of 06-26), so compare with the index over the same span.

## Breadth names

`dev/lib/breadth_names.txt` (740 names, 570 of them in `data/sectors.csv`) is the name set behind the committed
`synthetic_{advn,decln}.csv` (#1725). No list was recorded: the 2026-06-22 handoff says the deep store then held
"the union of sp500-2000/2010/2015/2020 PIT universes + ETFs + ^GSPC (731 names)", and `compute_synthetic_adl`
counts the `sectors.csv` names that have bars. Reconstructed as:

- the union of `universes/sp500-historical/sp500-{2000,2010,2015,2020}-01-01.sexp` as of 2026-06-22 (730 names);
- plus SPY and the 11 sector SPDRs (XLB XLC XLE XLF XLI XLK XLP XLRE XLU XLV XLY);
- plus META (the old FB history; `data/` now holds an unrelated 2025 instrument under FB, which stays in, as the
  committed 2026 rows count it);
- minus POM, Q and LIFE (reused tickers: `data/` now holds a later issuer's bars under them, which the committed rows
  never counted).

The last four were found by a greedy add/remove fit of per-name daily directions to the residual against the
committed rows (2016-01 .. 2026-06-22). Overlap with the committed rows: 2026-01-02 .. 06-22, 115 / 117 days identical
(advances) and 113 / 117 (declines), max |diff| 1; 2025-01 .. 2026-06-22, 333 / 367 and 317 / 367, max 1; 2016 on,
max 3. The off-by-one days were not traced (presumably single-bar vendor revisions). If a later fetch rewrites a name's history,
the gate stops the run; find the name and fix the list rather than loosen the gate.

## Result to 2026-12-23 (`live-rule-9168dddd7`)

Run on 2026-12-30 with `END=2026-12-24`. **Identical to `live-rule-afdefa549` below:** in all five seeds the trades, open positions,
daily equity and trade audit are byte for byte the same, so the live-rule returns, drawdowns, trades and exposure in the next section are this track's too. What they are compared with is
not: the bands, the worst drawdown of 35.1 %, the 62 % exposure and the V7 counts belong to the 2026-12-28 record. This track's record has a
worst drawdown of 38.7 %, and no band has been built for it, so "in line" below is a reading against the older record's band.

The volume setting was on in all five specs. It changes the reading of a name that splits after the decision, or inside the 20-day volume
window before it. The split records cannot show that no audited name split: of the 336 names in the trade audits, 307 have a file fetched on
2026-10-06 and 29 on 2026-11-23. The prices can. From 2026-07-03 to 12-24 the ratio of adjusted to raw close never moves more than 7.3 % in a day
on any of the 336; the same check finds 69 of the 70 names with a recorded split. One audited name split in late June, but is first considered in
November. Across all 3,917 names the records hold 72 splits in the period, and prices show at least three more. The lists are shared, so the
rename rule could not differ either (above).

The two tracks share future lists as well. They can part through splits, the code between the two frozen commits, a vendor revision of
prices between the two builds, or a refresh of the split records, which can also change past months because each run replays from the start.

Private repo at `7860d3d`, `dev/forward-track/live-rule-9168dddd7/run-2026-12-24/`.

## Result to 2026-12-23 (`live-rule-afdefa549` and the yearly control)

Run on 2026-12-28 with `END=2026-12-24`. The runner's end date is exclusive, so the last valued day is **2026-12-23**, and
every comparison below ends there. Over the same span (close of 2026-07-02 to close of 2026-12-23) the S&P 500 index
returned **-1.4 %**, and SPY with dividends -0.8 %.

| seed | live-rule return | control return | live-rule max drawdown | control max drawdown |
|---|---:|---:|---:|---:|
| k0 | +1.1 % | -3.2 % | 15.1 % | 18.2 % |
| k1 | +1.2 % | -4.2 % | 14.0 % | 17.8 % |
| k2 | -0.3 % | -4.1 % | 15.0 % | 19.2 % |
| k3 | -6.8 % | -5.2 % | 13.4 % | 18.8 % |
| k4 | -6.5 % | -2.1 % | 13.8 % | 17.4 % |
| median | -0.3 % | -4.1 % | 14.0 % | 18.2 % |

Log return minus the index's, by quarter, against the p10 to p90 band of Bullish quarters. The third quarter was Bullish on all
12 Fridays, on both tracks. The fourth was mostly Bullish on the control (7 Bullish, 1 Neutral, 4 Bearish) but tied on the
live-rule track (5, 2, 5), so that quarter is checked against the Bearish band as well, below:

| track | 2026Q3, k0 to k4 | 2026Q4 to 12-23, k0 to k4 | band | reading |
|---|---|---|---|---|
| live-rule | -0.038 / -0.026 / -0.027 / -0.077 / -0.087 | +0.063 / +0.052 / +0.038 / +0.021 / +0.034 | -0.118 to +0.066 | in line |
| control | -0.068 / -0.091 / -0.065 / -0.091 / -0.069 | +0.050 / +0.062 / +0.038 / +0.051 / +0.062 | -0.106 to +0.082 | in line |

- **Reading: in line on excess return and drawdown, both tracks. Exposure is not judged** (no quarterly band exists for it), so
  this is not the plan's full "every metric" reading. The fourth quarter is not complete. Largest drawdown of any seed in
  either quarter, against the p90 of Bullish quarters:

  | drawdown | live-rule | p90 | control | p90 |
  |---|---:|---:|---:|---:|
  | at quarter end | 10.6 % | 22.1 % | 14.4 % | 21.7 % |
  | worst inside the quarter | 15.1 % | 25.2 % | 19.2 % | 24.9 % |

  The tied live-rule quarter is also inside the Bearish band: excess +0.021 to +0.063 (band -0.055 to +0.124), drawdown at
  quarter end 8.2 to 9.6 % (3.9 to 23.1 %), worst inside the quarter 13.4 to 15.1 % (6.3 to 23.5 %). No drawdown is near its
  record's worst (35.1 % live-rule, 43.0 % control).
- **The live-rule track is not shown to be better.** It is ahead in three of five seeds on return. Its drawdown is smaller in all five, but
  the seeds share the same six months and most of their trades, so they are not five independent readings.
- **One trade explains most of the seed spread.** k0, k1 and k2 took the same stock on 2026-07-21 and closed it at +70 %
  (about 5.9 % of starting cash). k3 and k4 never entered it and closed no winning trade. All five control seeds held it.
- **Profit is concentrated.** Every seed's closed trades lost money in total, on both tracks. Each seed ends with 2 to
  5 open positions. One of them, held in all ten cells, carries an unrealized gain of 6.7 to 7.2 % of starting cash (market
  value 13.3 to 14.2 %).
- **Big winners.** Neither track caught a stock that had gained 100 % or more from its breakout (4 on the live-rule
  list, 1 on the control's). The record catches about one a year, so half a year with none says little.
  The open position above is itself up 101 % from its entry on 2026-10-12, in every seed. The card does not count it: the
  list dates that stock's breakout to November, and the card's off-list count covers closed trades only.
- **Exposure in Bullish weeks** was 70 % (live-rule) and 50 % (control), against 62 % and 64 % over 26 years. Recorded, not
  judged.
- **Validator.** The control passes every invariant in all five cells. V7 fails once each in live-rule k3 and k4: one stock with
  86 weekly bars is graded as having no overhead supply. It is the known short-history class, 28 to 32 a seed
  in the 26-year live-rule cells.

**What this does not show.** July to December 2026 is not blind for the live-rule track ("Not blind", above). The first
quarter nobody could have seen is January to March 2027.

`band/quarters.awk` starts the index at its first session on or after the equity curve's first row (2026-07-03, a market holiday), which
drops the index's move of 2026-07-06. The 2026Q3 figures here subtract that move (0.007) as well.

Per-seed trades, curves, cards and validator reports: private repo at `be7c3ba`,
`dev/forward-track/<TRACK>/run-2026-12-24/`.

## Next quarter

`TRACK=<id> END=<last trading day of the week> sh run.sh all`, for each of the three tracks (the live-rule ones after the lists are built, above; one build serves both), from an up-to-date main (the kit); the run tree stays at `FROZEN`. The `fetch`
step refreshes stale names. A new year past its 05-31 needs that year's `pit-v13/composition/top-3000-YYYY.sexp`
(feat-data builds it) in the run tree: `make_specs.sh` fails rather than reuse the old list, and the fix is a
justified `FROZEN` move ("Frozen") to a SHA that has the list. Each run builds its own warehouse (`warehouse-END/`); delete the previous one once its run is
collected.
