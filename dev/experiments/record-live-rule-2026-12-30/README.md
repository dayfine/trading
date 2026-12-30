# record-live-rule-2026-12-30: the record on lists that follow renamed companies

The record moved here from `../record-live-rule-2026-12-28/` on 2026-12-30, after the data checks of
`../symbol-change-rerun-2026-12-30/` passed (user decision: fix the renamed-stock fault by a rule, rerun, then switch if
the checks pass, whether returns go up or down). Two things changed from the last record:

- **Renamed companies.** When a company changes its ticker, the lists now name the new one from the start and drop the
  old one, whose prices freeze on the day of the change. The last record held `VTIQ` on such a frozen price (#3957).
- **Dollar volume** (`true_dollar_volume`). The stored volume is adjusted for splits that happened later, so a stock that
  reverse-split years afterwards looked too thinly traded to buy. The flag undoes that, which also removes a look-ahead.
  **Setting it was the kit author's choice, not part of the user's request.** The code default is still off.

The five specs are that run's `scr-VOL-kK` with a new header, name and description, plus `index_prior_stage_from_bars`
written out (`params.sexp` does not show defaults). The numbers below are from the `scr-VOL-kK` cells; the `rl-kK` specs
themselves have not been run.

## Data stage (one stage; pin all of it)

| item | pin |
|---|---|
| commit | `1c9369011` |
| image | `ghcr.io/dayfine/trading-ci@sha256:55ebf7f781b24c44bdad7e4ea119c5b1a77824eded2a77d1ee72b18e21870463` |
| warehouse | `live-rule-13161`, manifest md5 `ad9dd0d85d0354ff08da66ef183964e3` |
| corporate actions | `corpact-2026-12-27` |
| bars | `data-20261227` |
| lists | `live-rule-lists-2026-12-30` (318 month-end lists), md5s in `../symbol-change-rerun-2026-12-30/lists.md5.txt` |
| expected counts | 13161 warehouse entries, 12203 names loaded, 0 absent, 16119 `dividends.csv` files |

The image row is the one the numbers below came from. The observatory lane runs `trading-ci:latest` unless `IMG` is
set; its tripwire (k0's `trades.csv` md5) shows whether a newer image changes the trades.

The lists are vendor data, so only their md5s are committed. The specs read them from
`.sweep-output/live-rule-ab/lists/`. The flag reads volume from the bar store, so test bars left under
`trading/test_data` (`dev/scripts/fetch_test_bars.sh`) would change trades; the lane stops when it finds any.

| seed | `trades.csv` md5 | return % to 2026-06-26 | max drawdown % |
|---|---|---:|---:|
| k0 | `235a7dd226b5262d44f322fa2a0b9929` | 542 | 34.7 |
| k1 | `23bedd43f6fe0c48822ecc544fd59c76` | 575 | 35.5 |
| k2 | `ad60f7f9aba67a8863a2a49f6d43450e` | 585 | 33.2 |
| k3 | `65548ea3e80e2b7113dda20858f10d9d` | 415 | 38.7 |
| k4 | `271c542728de34e2ab52e7d23ff72b18` | 581 | 33.5 |

**Seed band, for later pre-registrations** (ln(1+R) to 2026-06-26): 1.64 to 1.92 log, median 1.91, standard deviation
0.12; maximum drawdown 33 to 39 %, median 35.

## What this does and does not say

The median return is 575 %, against 536 % on the last record. That difference is inside the noise between seeds, so it
is **not** evidence that either change earns more. One trade, `NKLA`, sets the maximum drawdown in four of the five
seeds. Every seed ends below SPY with dividends.

The full reading, the limits and the known list faults are in `../symbol-change-rerun-2026-12-30/RESULT.md`.
