# Planted-winners test: run kit

Plan and reading rules: `dev/plans/planted-winners-test-2026-12-29.md`. The markets are generated, so nothing here is real price
data, and the result says where the strategy loses known winners, not whether it makes money.

| file | what it does |
|---|---|
| `run.sh` | generates each market, runs the live-rule record's settings on it, counts what was caught |
| `read.sh` | void checks, rates and 95 % intervals over the markets, then the answer to each of the plan's rules |

```sh
TREE=<clean checkout> sh run.sh all            # seeds 100..119, JOBS markets at a time (about 3 GB each)
sh read.sh <OUT>/art                         # stops unless the markets are exactly seeds 100..119 at drift 0.12
```

`sh read.sh <art dir> practice` reads any other set and labels it. A set that fails a void check ends in `VOID` with exit 3. The header
of `read.sh` names the line each rule of the plan reads.

In the miss table, `not_in_log` is not only "never looked at": the strategy drops stocks in Stage 1 or 3, and Stage 2 stocks in a Weak
sector, before it writes the log. So `sector` counts only stocks that got as far as the log.

The spec comes from `../no-trend-market-2026-12-28/make_spec.sh`, so both generated-market tests run the same settings.

## What had been seen before the rules were settled

The last rule (caught winners keep under a third) is read per kind, as the plan words it. An earlier version of `read.sh` pooled the
four kinds. That line was picked after the practice figures below were known, so it was dropped; `kept all` stays as detail only.

Kept share on the eight practice markets at 12 % drift (seeds outside the test; mean over the markets with a catch):

| all pooled | textbook-3x | textbook-8x | plain-3x | plain-8x |
|---:|---:|---:|---:|---:|
| 0.24 | 0.02 | 0.28 | -0.09 | 0.57 |

The other figures were seen too: textbook winners were caught more often than placebo windows, and two steps, the stop check and the
breakout check, both passed the main-leak line. The plan does not say what to do when two steps pass. Settled here, before any test
market: each step that passes is named and gets its own follow-up.
