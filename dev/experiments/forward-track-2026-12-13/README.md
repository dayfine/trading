# Forward track: the record config on bars no experiment has read

Run kit for §1 of `dev/plans/forward-track-2026-12-13.md`. Each run is a backtest of the frozen record config
from the origin to the latest Friday, K = 5 tie seeds, on freshly fetched bars, plus the strategy profile card
over the five cells. This directory holds only the kit. Every price-bearing or per-ticker output (trades,
equity curves, the card, the monster list, coverage lists) goes to the private results repo under
`dev/forward-track/record-<sha>/run-<END>/` (EODHD terms).

## Frozen

| what | value |
|---|---|
| code | `484ae7c99` (origin/main on 2026-12-13, #3818). `run.sh` refuses a tree whose `trading/` differs (`FROZEN`) |
| config | the `config_overrides` of `../scoring-axes-2026-12-07/specs/sa-S3-kK.sexp`, verbatim: the record at live size (participation 0.10, entry ADV floor 100k, hold floor 50k), `tiebreak_seed K` |
| cash, size | `initial_cash 100000`, `universe_size 3000` |
| universe rule | the PIT top-3000 list of each year the window touches (`pit-v13/composition/top-3000-YYYY.sexp`, schedule date YYYY-05-31) |
| origin | 2026-07-03, the first Friday after the 26-year runs' `end_date` 2026-06-26 |
| seed | `tiebreak_seed` 0..4 in the overrides, `TRADING_PATH_SEED_SALT=0`, as `../scoring-axes-2026-12-07/chain.sh` |

A code change that leaves the 26-year goldens unchanged does not restart the track; move `FROZEN` and say so
in the private run's notes. A promotion starts a new track (new SHA, new `record-<sha>/` directory); the old
one keeps running as the control.

## The cells

`make_specs.sh <END> <dir>` writes `fwd-k0` .. `fwd-k4`. Each spec's `config_overrides` block and `expected`
block are copied byte for byte from `sa-S3-kK`, and the script fails unless the five blocks are equal but for
the seed line. The 26-year schedule's BASFY quarantine (#3775) does not apply: BASFY is not in the 2026 list.
The four `pit-v13/quarantine.txt` names are kept out of the warehouse, as in the 26-year one (HLAN is in the
2026 list, so the runner reports one absent name).

## Steps

`END=<Friday> sh run.sh all`, or the steps one at a time (`sh run.sh` prints the list). Everything bulky lands
under `.sweep-output/forward-track/` of the main checkout (git-ignored):

| step | what | output |
|---|---|---|
| `specs` | the five specs | `run-END/specs/` |
| `coverage` | last bar date of every universe name (schedule lists + `pit-v13/warehouse-extras.txt`) in `data/` | `run-END/coverage-pre.txt` |
| `build` | `dune build` of the six executables in this checkout | |
| `fetch` | re-fetch every name whose last bar is before END, shard-disjoint buckets via `dev/weekly-picks/fetch_buckets.sh` (key from `EODHD_API_KEY`, never printed) | `data/`, `run-END/fetch/` |
| `recheck` | coverage again; names still ending before END are delisted or halted (EODHD has nothing newer) | `run-END/coverage-post.txt` |
| `breadth` | synthetic A-D through END: re-fetch the `data/sectors.csv` names whose last bar falls between the committed synthetic files' last date (2026-06-22) and END, run `compute_synthetic_adl` in a scratch data dir (it writes beside its input, never `data/breadth/`), then splice: the committed `synthetic_{advn,decln}.csv` rows byte for byte, then only the new rows after 2026-06-22. Logs the overlap (identical days, max |diff|, mean new/old) | `breadth-END/spliced/` |
| `warehouse` | `build_snapshots` 1998-01-01 .. END over the names minus the quarantine, with the PIT builder's flags (`-dedupe-rename-twins -twin-basis returns -tail-exceptions`). The start is the PIT builder's: resistance looks back 520 weeks | `warehouse-END/` |
| `td` | `TRADING_DATA_DIR`: `data/` shards as symlinks, with `trading/test_data`'s `share_classes.sexp`, `sectors.csv`, `macro/` and `breadth/` copied on top, as the record's staged TD had them; `breadth/synthetic_*.csv` then replaced by the spliced files | `td-END/` |
| `run` | the five cells, one at a time, then `post_run_validator_cli` on each | `run-END/art/` |
| `monsters` | `monster_scan` breakouts ORIGIN .. END over the warehouse (book volume rule, 52-week forward horizon) | `run-END/monsters.csv` |
| `card` | `strategy_profile_bin --cell FWD:kK:<prefix> ... --data-dir data --monsters` | `run-END/card/` |
| `collect` | copy the private set to `$TR/dev/forward-track/record-<sha>/run-END/`; commit and push it there by hand | |

Runs on the host; dune and the executables run in the dev container (`sh dev/lib/ensure_container.sh` first).
The checkout must sit under the main checkout (the container's mount): the main checkout or a worktree under
`.claude/worktrees/`.

## Known differences from the 26-year cells

- **Data stage.** The 26-year cells read a staged bar archive (`data-20261123`) with a frozen corpact
  snapshot. Here dividends and splits are whatever `data/` holds after the fetch, and test_data's per-symbol
  fixture CSVs are not overlaid (bars come from the warehouse either way).
- **T-bill series.** `macro/tbill_3m_dtb3.csv` ends 2026-10-02; the cash yield forward-fills its last value.
- **Breadth.** The NYSE counts end 2020-02-14 and the committed synthetic counts 2026-06-22, so without the `breadth` step every A-D vote in the forward window is frozen (the runner warns "AD breadth gap"). The first run did exactly that (private `run-2026-12-11-stale-breadth/`). The recomputed rows are **not on the committed rows' scale**: the committed series counts about 530 issues a day (the ~731 deep-fetched names of #1725), the recomputation all of `data/sectors.csv` (about 5,000 a day), so on 2026-01-02 .. 06-22 the new counts run about 10x the old and no day is identical. The splice is therefore a level break at 2026-06-23; any A-D window that straddles it (momentum MA, 26-week line) is dominated by the new rows, and levels across it are not comparable. A rescaled or same-universe recomputation would remove the break; it is not done here.
- **Monster list.** Forward runs are clipped at END, so breakouts late in the window cannot reach +100 %
  yet, and breakouts in the last week carry `fwd_run_pct nan` (no forward bars; never an episode). Card G is
  therefore a lower bound on episodes; read it next to the 26-year band only for early breakouts.
- **Last day.** The equity curve ends on the last trading day before END (as the 26-year cells end 2026-06-25
  for an `end_date` of 06-26), so compare with the index over the same span.

## Next quarter

`END=<new Friday> sh run.sh all`. The `fetch` step refreshes stale names; a new year past its 05-31 needs that
year's `pit-v13/composition/top-3000-YYYY.sexp` (feat-data builds it): `make_specs.sh` fails rather than reuse
the old list. Each run builds its own warehouse (`warehouse-END/`); delete the previous one once its run is
collected.
