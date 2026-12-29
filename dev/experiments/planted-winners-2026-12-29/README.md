# Planted-winners test: run kit

Plan and reading rules: `dev/plans/planted-winners-test-2026-12-29.md`. The markets are generated, so nothing here is real price
data, and the result says where the strategy loses known winners, not whether it makes money.

| file | what it does |
|---|---|
| `run.sh` | generates each market, runs the live-rule record's settings on it, counts what was caught |
| `read.sh` | void checks, rates and 95 % intervals over the markets, then the answer to each of the plan's rules |

```sh
TREE=<clean checkout> sh run.sh all            # seeds 100..119, four at a time
sh read.sh <OUT>/art                         # stops unless the markets are exactly seeds 100..119 at drift 0.12
```

`sh read.sh <art dir> practice` reads any other set and labels it. A set that fails a void check ends in `VOID` with exit 3. The header
of `read.sh` names the line each rule of the plan reads.

In the miss table, `not_in_log` is not only "never looked at": the strategy drops stocks in Stage 1 or 3, and Stage 2 stocks in a Weak
sector, before it writes the log. So `sector` counts only stocks that got as far as the log.

The spec comes from `../no-trend-market-2026-12-28/make_spec.sh`, so both generated-market tests run the same settings.
