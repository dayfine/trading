# Index previous stage (REF = none, IP = from the index's own bars): run kit

`PREREG.md` beside this file is the pre-registration: cells, build guard, validity, measures, decision rule, and what
each outcome licenses. This file covers how the run is launched and where its outputs go. Run 2026-12-27: INCONCLUSIVE, see `RESULT.md`. Issue #3883
defect 1, code under test PR #3894.

## Files

- `make_specs.sh` writes the 10 specs in `specs/`: `ips-REF-k{0..4}` (the scoring-axes wave's `sa-S3-kK` with a new name
  and description) and `ips-IP-k{0..4}` (REF plus `((index_prior_stage_from_bars true))`).
- `specs.md5.txt`: md5 of the five wave specs REF is copied from. `check` asserts they are unchanged.
- `make_expected.sh` writes `expected_macrodiff.tsv`, the 123 Fridays on which the two arms' macro trend differs, from
  `macro_dump`. Regenerate it only if the macro code or the data stage changes before launch, and say so in PREREG
  before any cell runs.
- `chain.sh` runs one seed per cloud session, and has the dispatcher's `pack` and `card` steps.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run one SC_SHA: a main commit that contains both #3894 and this kit. A session aborts in the guards if
its HEAD is not SC_SHA, SC_SHA is not on `origin/main`, or HEAD lacks a NEED commit, a guarded code line, or a tool the
chain calls. Check whether `results/index-prior-stage-k*` branches exist before launching.

Send each session the block below with K and SC_SHA filled in:

> Run seed K of the index-prior-stage A/B kit (issue #3883, PR #3894). Do not edit any file in the repo and do not open
> a PR.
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
>    mkdir -p .sweep-output/index-prior-stage
>    SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/index-prior-stage-2026-12-26/chain.sh run K \
>      >> .sweep-output/index-prior-stage/run.out 2>&1 < /dev/null &
>    ```
> 3. Keep a Monitor on `.sweep-output/index-prior-stage/chain.log` and a heartbeat alive for **6.5 h**. Report these
>    lines as they appear:
>    - `IPWIRED kK preflight` (an `ABORT` there means the flag does not act as expected);
>    - `RESULT ips-REF-kK-s0`, `REFNOTE kK`, `RESULT ips-IP-kK-s0`;
>    - `PAIR kK`, `LIVE kK`, `MACRODIFF kK`, `IPWIRED kK`, `GATEWIRED kK` (a `FAIL` is reported, not acted on);
>    - `INDEX-PRIOR-STAGE kK DONE`, any `PACKPREP` failure, or any `ABORT`.
>
>    Do not report the `GATECOHORT` lines: they show how the blocked tickets ended, which belongs to the read.
>    If the session is cut, relaunch step 2 unchanged: finished cells, preflights, extracts and V6 logs are skipped.
> 4. After `DONE`, run `sh dev/experiments/index-prior-stage-2026-12-26/chain.sh publish K` and report its two
>    `PUBLISH kK` lines. Never force-push; if the branch exists already, stop and report.

`publish K` pushes the private half to `dayfine/trading-results` main and the public half as one commit on SC_SHA to
branch `results/index-prior-stage-kK`. The dispatcher opens the results PR from those branches.

**Session length.** The ad-splice cells took 7,508–9,074 s. Two cells, the stage, the build, two preflights and the
extracts give about **4.5–5.5 h per session**. `CELL_TIMEOUT` is 28,000 s.

## Image

`IMG` defaults to `ghcr.io/dayfine/trading-ci:latest`, pulled at the first launch. `IMAGE_PIN` records the Id after a
session's first successful build, and a relaunch must run that Id.

## Subcommands

- Host only, no docker or network: `dry-run [K]`, `check K`, `tools`, `flags`, `lists`, `qlists`, the extracts
  `entries`, `nss` and `cascade`, `macrodiff REF_MACRO IP_MACRO`, and `gatecohort ARM ENTRIES TRADES OPEN`.
- Session steps: `run K`, `stage v13`, `collect K` and `publish K`.
- Dispatcher, after all five publishes (needs `TR`, and `DATA`, a bar store with SPY and GSPC.INDX, default `data/`):
  - `pack REF` and `pack IP`, then `sh dev/scripts/review_pack_render.sh --site .sweep-output/index-prior-stage/review-<ARM>/site`;
  - `card`, which writes `card/` (with tickers, private) and `card-public/` (`--no-tickers`).

The order of `run K` is in the header of `chain.sh`.

## What differs from the ad-splice kit

- **Cells and specs:** the arm's one line is `((index_prior_stage_from_bars true))`.
- **SC_SHA** must be on `origin/main`. #3894's squash commit is not known here, so `flag_guards` checks its code.
- **IPWIRED** replaces RSWIRED: the real macro difference must equal `expected_macrodiff.tsv`, in the preflight up to
  2000-03-31 and over the full cells. The Momentum Index extract is gone.
- **GATEWIRED** and **`gatecohort`** are new: the ten closed Fridays, the one opened, and the longs placed on them.
- **`tools`** is new: every executable and script the chain names must exist in the checkout. It runs in `dry-run`,
  `check` and `run`, before the build. `trade_audit_report_bin` is now built with the others, before the cells; the
  ad-splice run's five PACKPREP steps failed on a stale path to it.
- **REFNOTE** reads the ad-splice kit's `asr-REF-kK` md5. **NEED** adds 80cb50863 (#3835).
- **Kept:** lock, image pull and pin, the R2 retry, stage, list checks, preflight, `run_cell`, `CELL_TIMEOUT`, the
  entries / nss / cascade extracts, V6, `LIVE`, packprep, collect, publish, `pack` and `card`.

## Outputs

- **Public**, on branch `results/index-prior-stage-kK` at `results/kK/`: `actual.sexp`, `summary.sexp`, `params.sexp`,
  `nss.tsv`, `absent.txt`, IP's `macrodiff.tsv`, the `trades.csv` md5, `.rss`, the validator and V6 logs,
  `chain-kK.log` and `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path: `trades.csv`, `equity_curve.csv`, `open_positions.csv`,
  `final_prices.csv`, `splits.csv`, `force_liquidations.sexp`, validator reports, cell logs, `entries.tsv`,
  `cascade.tsv`, `gatecohort.tsv`, `macro_trend.sexp` and the review-pack inputs.
- **Not kept:** `trade_audit.sexp` uncompressed.

## Checked by the kit's author, and not

At 0a51c2563 (#3894's branch) plus this kit:
- `sh -n`, `dash -n` and `shellcheck -s sh -S warning` are clean on the three scripts.
- `dry-run 0` and `check K` for K = 0..4 pass. `make_specs.sh` reproduces the specs.
- `check 0` aborts on each of: IP with the flag `false`; IP without its line; IP with an extra override; REF carrying
  the line; REF with another seed. `tools` aborts on the stale path the ad-splice kit carried.
- Every build-guard pattern matches HEAD, and every NEED commit is an ancestor of `origin/main`.
- The five executables build, and the flags the chain passes appear in their sources.
- IPWIRED, GATEWIRED and `macrodiff` pass on a real REF macro file with the expected changes applied, and fail on a
  missing Friday, an unchanged macro, and an IP that still buys on closed Fridays.
- `gatecohort` on a real REF cell, with 16 substitute dates that are not gate Fridays, matches a hand join.
- **Not exercised:** anything that needs the cloud stage (R2, the Linux build, preflight, cells, V6, packprep, collect,
  publish, `pack`, `card`), and `flock` (not on macOS).
