# record-live-rule-2026-12-28: the record on the month-end live-rule lists

> **No longer the record (2026-12-30).** The record is now `../record-live-rule-2026-12-30/` (renamed companies followed,
> dollar volume corrected).

The record moved here from `../record-kseed-2026-10-27/` on 2026-12-28 (user decision, after the data checks of
`../live-rule-rerun-2026-12-28/` passed). The five specs are that run's `lrr-LR-kK` with a new header, name and
description, plus `index_prior_stage_from_bars` written out (`params.sexp` does not show defaults). The numbers below
are from the `lrr-LR-kK` cells; the `rl-kK` specs themselves have not been run.

## Data stage (one stage; pin all of it)

| item | pin |
|---|---|
| commit | `59cbe3c51` |
| image | `ghcr.io/dayfine/trading-ci@sha256:55ebf7f781b24c44bdad7e4ea119c5b1a77824eded2a77d1ee72b18e21870463` |
| warehouse | `live-rule-13158`, manifest md5 `d855e1235722f6b3d89545fc302b1ab8` |
| corporate actions | `corpact-2026-12-27` |
| bars | `data-20261227` |
| lists | `live-rule-lists-2026-12-27b` (318 month-end lists), md5s in `../live-rule-universe-2026-12-27/lists.md5.txt` |
| expected counts | 13158 warehouse entries, 12208 names loaded, 0 absent, 16119 `dividends.csv` files |

The image row is the one the numbers below came from. The observatory lane runs `trading-ci:latest` unless `IMG` is
set; its tripwire (k0's `trades.csv` md5) shows whether a newer image changes the trades.

The lists are vendor data, so only their md5s are committed. The specs read them from
`.sweep-output/live-rule-ab/lists/`.

| seed | `trades.csv` md5 | return % to 2026-06-26 | max drawdown % |
|---|---|---:|---:|
| k0 | `b4dc7ba46f4b8279df1f1f199de03ead` | 513 | 30.7 |
| k1 | `f280e8832c9a0add9ccd4fdf8651921e` | 536 | 35.1 |
| k2 | `8041c82a1ddad88631d80e931e259d33` | 574 | 31.8 |
| k3 | `6154ed8a9ec2832f6d802aee37cbfe04` | 431 | 34.0 |
| k4 | `bdaa71e641468a022e19879ea4e7031d` | 551 | 30.0 |

**Seed band, for later pre-registrations** (ln(1+R) to 2026-06-26): 1.67 to 1.91 log, median 1.85, standard deviation
0.09; maximum drawdown 30 to 35 %, median 32.

## The size of the account changed with the record

The record now starts with $100,000 (it was the $1M default), with liquidity floors of $100,000 a day to enter and
$50,000 to hold (they were $1M and $500,000) and an entry cap of 10 % of average daily volume. Together with the new
lists and data stage, this takes the quoted median return from +859 % to +530 % (to 2026-06-25, both on today's
defaults). **That drop is a change of what is measured, not a finding.** Do not compare a figure from here with one
from the old record.

The full reading, the limits (the largest profit is a defective trade, `VTIQ`) and the known list faults are in
`../live-rule-rerun-2026-12-28/RESULT.md`.
