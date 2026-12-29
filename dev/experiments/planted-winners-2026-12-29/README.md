# Planted-winners test: run kit

Plan and reading rules: `dev/plans/planted-winners-test-2026-12-29.md`. The markets are generated, so nothing here is real price
data, and the result says where the strategy loses known winners, not whether it makes money.

| file | what it does |
|---|---|
| `run.sh` | generates each market, runs the live-rule record's settings on it, counts what was caught |
| `read.sh` | void checks, rates and 95 % intervals over the markets |

```sh
TREE=<clean checkout> sh run.sh all            # seeds 100..119, four at a time
sh read.sh <OUT>/art
```

The spec comes from `../no-trend-market-2026-12-28/make_spec.sh`, so both generated-market tests run the same settings.
