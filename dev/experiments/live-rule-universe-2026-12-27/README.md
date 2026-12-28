# Live-rule universe (REF = yearly top-3000 lists, LR = month-end lists built with the live rules): run kit

`PREREG.md` beside this file is the pre-registration: the decision rule, the lists and their cleaning, validity and
measures. This file covers how the run is launched and where its outputs go. Run 2026-12-27: data checks pass, returns within
path noise; see `RESULT.md`.

## Files

- `lists.md5.txt`: md5 and name of the 318 month-end lists. The lists themselves are derived from EODHD prices, so they
  are private and live in R2 only.
- `twin-pairs.txt`: the twin drops, one row per run of lists (dropped name, kept name, first and last list date). The
  chain aborts if a list holds both names inside a row's span.
- `make_specs.sh` writes the 10 specs in `specs/` from the scoring-axes wave's `sa-S3-kK` and `lists.md5.txt`.
- `specs.md5.txt`: md5 of the five wave specs REF is copied from. `check` asserts they are unchanged.
- `chain.sh` runs one seed per cloud session, and has the dispatcher's `pack` and `card` steps.

## R2 objects

| object | holds |
|---|---|
| `live-rule-13158` | the warehouse: every name on any list of either arm |
| `corpact-2026-12-27` | dividends and splits, frozen the same night |
| `data-20261227` | the bar store |
| `live-rule-lists-2026-12-27b` | the 318 lists (`live-rule-lists-2026-12-27`, without the `b`, is an earlier set that still holds twins; not used) |

## Launch (one cloud session per seed, K = 0..4)

All five sessions run one SC_SHA: a main commit that contains this kit. Check whether `results/live-rule-universe-k*`
branches exist before launching. Each session needs push access to `dayfine/trading-results`; confirm it before the
cells start, because `publish` fails without it.

Send each session the block below with K and SC_SHA filled in:

> Run seed K of the live-rule-universe kit. Do not edit any file in the repo and do not open a PR.
>
> 1. Check out the commit and pull the image first:
>    ```sh
>    git fetch origin main
>    git checkout <SC_SHA>
>    docker pull ghcr.io/dayfine/trading-ci:latest
>    ```
>    Clone `dayfine/trading-results` to `../trading-results` (or set `TR=<path>`); `publish` needs it.
> 2. Detach the chain (a background task dies at 2 h):
>    ```sh
>    mkdir -p .sweep-output/live-rule-ab
>    SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/live-rule-universe-2026-12-27/chain.sh run K \
>      >> .sweep-output/live-rule-ab/run.out 2>&1 < /dev/null &
>    ```
> 3. Keep a Monitor on `.sweep-output/live-rule-ab/chain.log` and a heartbeat alive for **7.5 h**. Report these lines as
>    they appear:
>    - `LIVE LISTS OK`, `SPEC CHECKS OK`, and the preflights' `LISTWIRED` and `MACROSAME`;
>    - `RESULT lru-REF-kK-s0`, `RESULT lru-LR-kK-s0`;
>    - `PAIR kK`, `V6COUNT kK`, `LIVE kK`, `LISTWIRED`, `MACROSAME kK` (a `FAIL` is reported, not acted on);
>    - `LIVE-RULE-UNIVERSE kK DONE`, any `PACKPREP` failure, or any `ABORT`.
>
>    If the session is cut, relaunch step 2 unchanged: finished cells, preflights, extracts and V6 logs are skipped.
> 4. After `DONE`, run `sh dev/experiments/live-rule-universe-2026-12-27/chain.sh publish K` and report its two
>    `PUBLISH kK` lines. Never force-push; if the branch exists already, stop and report.

`publish K` pushes the private half to `dayfine/trading-results` main and the public half as one commit on SC_SHA to
branch `results/live-rule-universe-kK`. The dispatcher opens the results PR from those branches.

**Session length.** REF should take 7,500-9,100 s, as in the ad-splice kit. LR loads 12,208 names; the closest earlier
cells (universe-depth U4, 12,345 names) took up to 9,891 s. With the stage, build, preflights and extracts, expect about **5-6.5 h**.

## What differs from the index-prior-stage kit

- **Arms:** LR replaces `universe_path` and `universe_schedule`; no config line changes.
- **Data stage:** one new warehouse for both arms, new corporate actions and a new bar store. Expected union and load
  counts are per arm.
- **Private lists:** the stage pulls them from R2, and `livelists` checks each md5 and the exact set of 318. The spec
  checks read the lists, so `run` does them after the stage.
- **New checks:** LISTWIRED and MACROSAME. IPWIRED, GATEWIRED, REFNOTE, `macrodiff` and `gatecohort` are gone.
- **NEED** adds 197493956 (#3910).
- **Kept:** lock, image pin, R2 retry, preflight, `run_cell`, the extracts, V6, `LIVE`, packprep, collect, publish,
  `pack` and `card`.

## Outputs

- **Public**, on branch `results/live-rule-universe-kK` at `results/kK/`: `actual.sexp`, `summary.sexp`, `params.sexp`,
  `nss.tsv`, `absent.txt`, `listwired.tsv`, the `trades.csv` md5, `.rss`, the validator and V6 logs, `chain-kK.log` and
  `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path: trades, equity curve, open positions, final prices, splits,
  validator reports, cell logs, `entries.tsv`, `cascade.tsv`, `macro_trend.sexp` and the review-pack inputs.

## Checked by the kit's author, and not

- `sh -n` and `shellcheck -s sh -S warning` are clean on both scripts. `make_specs.sh` reproduces the specs.
- `check K` passes for K = 0..4. It aborts on each of: LR with another seed, a missing schedule line, a shifted schedule
  date, other cash, and an edited list. The twin check passes the 318 lists and aborts on the earlier set.
- LISTWIRED finds 0 misses on the ad-splice kit's five real REF cells (690-722 placed longs each) against REF's
  schedule, and 48-65 misses when the same tickets are held against LR's schedule.
- **Not exercised:** anything that needs the cloud stage (R2 pulls, the Linux build, preflights, cells, V6, packprep,
  collect, publish, `pack`, `card`), and `flock` (not on macOS).
