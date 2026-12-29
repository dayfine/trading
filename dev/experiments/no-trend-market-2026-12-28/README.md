# No-trend market test: run kit

Plan and rule: `dev/plans/no-trend-market-test-2026-12-28.md`, amendments 1 and 2 included. This directory holds the scripts;
the reading is added after the run.

| file | what it does |
|---|---|
| `make_spec.sh` | One cell's spec: the live-rule record's config with the tie seed set to the market seed, cash interest off and dividends off. It fails if a line it replaces is not found exactly once. |
| `run.sh` | Generates a market, self-checks it, builds its warehouse, runs the backtest, keeps the small artifacts and deletes the rest. `all` runs seeds 0-39 without trends and 0-9 with them; a stopped run resumes. `all` builds the checkout first. A cell counts only if the runner did not crash and its equity curve reaches the last day. `table` refuses to pool cells from different commits. |
| `trend-config.sexp` | The generator config of the trend markets: drift 0.8 a year, mean regime 500 days (amendment 2). `run.sh` passes it with `-trend`; the no-trend markets use the built-in config. |
| `read.sh` | Applies the plan's rule to the table that `run.sh table` writes, and names the markets that failed the self-check. It gives no reading unless the table holds exactly the plan's seeds. The generator's average drift is read from `art/` beside the table. |
| `report.sh` | The plan's reported-only numbers: spread across markets, gain per trade, and where entries and stop exits fill in the day's bar. Written before any test market was run. |
| `decompose.sh` | Splits the no-trend gain into closed trades, open positions and fill charges, and prints the exposure, Bearish-week and pooled self-check figures. Written after the result was read. |

```sh
TREE=<clean checkout with the generator> sh run.sh all
sh run.sh table
sh read.sh <OUT>/table.csv
```

Choices the plan leaves open, fixed here before any test market is run:

- **Traded window:** 2013-01-01 to 2022-12-31 of the generator's 13-year calendar, which starts on 2010-01-01.
- **Commission added back:** the runner charges `max(1, 0.01 x shares)` a fill (`runner_metrics.ml`). It is rebuilt from
  `trades.csv` (two fills a trade) plus one fill for each position still open at the end. A trade closed in several
  fills would be charged more than this counts, which understates the gain slightly.
- **Bootstrap:** 10,000 resamples of the markets, percentile interval, `srand(20261228)`.
- **Fills:** `<tag>-fills.csv` puts every entry and exit beside that day's bar, for the plan's fill-price report.

At most four markets run at once (`JOBS=4`): six put one session over the Mac's 4-core budget. A market takes 7 to 14 minutes.

Fifteen practice backtests ran on seeds 1000-1004, which are outside both seed ranges: five without trends and ten with, over
four trend settings. They checked the kit end to end and set the two numbers in amendment 2. They are not part of the result.
