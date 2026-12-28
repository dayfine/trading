# A-D splice rescale (REF = unscaled composition, RS = synthetic fills rescaled): run kit

`PREREG.md` beside this file is the pre-registration. It fixes the following, and nothing here changes them:
- the cells and the build guard;
- validity (V6, RSWIRED) and liveness;
- the measures and the mechanism read;
- the decision rule, and what each outcome licenses.

This file covers how the run is launched and where its outputs go. The run finished 2026-12-23; the read is `RESULT.md` (#3879: GATE-INERT, trades identical on 5/5 seeds). `chain.sh` is derived from
`../momentum-index-period-2026-12-15/chain.sh`. Issue #3834, code under test PR #3835.

The kit was built and run on the PR #3835 branch (`feat/backtest-ad-splice-rescale`), which carried a `do-not-merge`
label until the read was written. On the user's decision of 2026-12-25 the PR merged with the flag default-off
(80cb50863), so the kit is now on main. A rerun checks out a main commit at or after that one.

## Files

- `make_specs.sh` writes the 10 specs in `specs/`:
  - `asr-REF-k{0..4}.sexp`: the scoring-axes wave's `sa-S3-kK` (the record config at live size, pit-v13 top-3000 minus
    BASFY, Seeded tie order seed K, 26 years) with only its name and description changed. It runs the current
    defaults: `momentum_period` 40 (#3874) and `ad_splice_rescale` off;
  - `asr-RS-k{0..4}.sexp`: REF plus `((ad_splice_rescale ((enabled true))))` after the last override
    (`calibration_days` keeps its default 504).

  The schedule lists stay where the wave's specs name them, `.sweep-output/scoring-axes/qlists/composition/`, which
  `chain.sh qlists` derives and checks against the basfy kit's `qlists.md5.txt`.
- `specs.md5.txt`: md5 of the five wave specs REF is copied from. `check` asserts they are unchanged.
- `chain.sh` runs one seed per cloud session, and has the dispatcher's `pack` and `card` steps.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run at the same SC_SHA: the commit of `feat/backtest-ad-splice-rescale` at launch that contains this
kit (the kit commit itself unless the branch has moved; the dispatcher names it). A session aborts in the guards in any
of these cases:
- its HEAD is not SC_SHA, or SC_SHA is not an ancestor of `origin/feat/backtest-ad-splice-rescale`;
- HEAD lacks a NEED commit (091d7d215, #3874, among them) or fails the build guard (PREREG "Build").

### Per-seed cloud launch brief

Send each session the block below with K and SC_SHA filled in (five sessions, K = 0, 1, 2, 3, 4, one SC_SHA):

> Run seed K of the ad-splice-rescale A/B kit (issue #3834, PR #3835). Do not edit any file in the repo and do not open
> a PR.
>
> 1. Check out the PR branch commit and pull the image first:
>    ```sh
>    git fetch origin feat/backtest-ad-splice-rescale
>    git checkout <SC_SHA>
>    docker pull ghcr.io/dayfine/trading-ci:latest
>    ```
>    Clone `dayfine/trading-results` to `../trading-results` (or set `TR=<path>`); `publish` needs it.
> 2. Detach the chain (a background task dies at 2 h):
>    ```sh
>    mkdir -p .sweep-output/ad-splice-rescale
>    SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/ad-splice-rescale-2026-12-22/chain.sh run K \
>      >> .sweep-output/ad-splice-rescale/run.out 2>&1 < /dev/null &
>    ```
> 3. Keep a Monitor on `.sweep-output/ad-splice-rescale/chain.log` and a heartbeat alive for **6.5 h**. Report these
>    lines as they appear:
>    - `RSWIRED kK preflight` (an `ABORT` there means the rescale reached pre-join bars);
>    - `RESULT asr-REF-kK-s0`, `REFNOTE kK`, `RESULT asr-RS-kK-s0`;
>    - `PAIR kK` (trades.csv `IDENTICAL` or `differ`, and V6), `LIVE kK`, `RSWIRED kK`, `MACRODIFF kK`;
>    - `AD-SPLICE-RESCALE kK DONE`, or any `ABORT`.
>
>    If the session is cut, relaunch step 2 unchanged: finished cells, preflights, extracts and V6 logs are skipped.
> 4. After `DONE`, run `sh dev/experiments/ad-splice-rescale-2026-12-22/chain.sh publish K` and report its two
>    `PUBLISH kK` lines (the trading-results commit and the `results/ad-splice-rescale-kK` branch SHA). Never
>    force-push; if the branch exists already, stop and report.

`publish K` pushes:
- the private half to `dayfine/trading-results` main;
- the public half as one commit on top of SC_SHA, to branch `results/ad-splice-rescale-kK`.

The dispatcher opens the results PR from those branches.

**Session length.** The two cells of a seed run one after the other. The wave's S3 cells took 6,388–8,731 s (1.8–2.4
h). Add the stage (~0.15 h, more if R2 retries), the build, two three-month preflights (~0.1–0.2 h), and the extracts,
V6 and packprep (minutes). That gives about **4–5.5 h per session**. `CELL_TIMEOUT` (28,000 s) is 3.2× the slowest
wave cell.

The five sessions can also be started by RemoteTrigger or cloud scheduled tasks, one per seed, each taking the brief
above with the same SC_SHA.

## Image

As in the momentum kit: `IMG` defaults to `ghcr.io/dayfine/trading-ci:latest`, pulled at the first launch. `IMAGE_PIN`
records the Id after a session's first successful build, and a relaunch must run that Id. If the build fails, the wave
README's "Image" fallback applies unchanged.

## Subcommands

- Host only, no docker or network:
  - `dry-run [K]`: derives the lists, runs the spec and list checks, and prints the plan;
  - `check K`, `lists` and `qlists`;
  - the extracts `entries`, `nss`, `cascade` and `mival` of one `trade_audit.sexp`;
  - `macrodiff REF_MACRO RS_MACRO` of two `macro_trend.sexp`.
- Session steps: `run K`, `stage v13`, `collect K` and `publish K`.
- Dispatcher, after all five publishes (needs TR, and `DATA`, a bar store with SPY and GSPC.INDX, default `data/`):
  - `pack REF` and `pack RS`, then `sh dev/scripts/review_pack_render.sh --site .sweep-output/ad-splice-rescale/review-<ARM>/site`;
  - `card`: `strategy_profile_bin` over both arms × k0..k4, `--reference REF`, `--monsters` = the v13pit-12710
    breakout list from TR (md5 checked). It writes `card/` (with tickers: trading-results `$EXP/card/`) and
    `card-public/` (`--no-tickers`: `$EXP/card/` in the results PR). Skipped if every seed's `PAIR` line reads
    `IDENTICAL` (PREREG M4).

`run K` order:
1. lock, image pull (first launch), and the guards: SC_SHA on the PR branch, NEED, the build guard and the image Id;
2. the list checks and qlists, the spec checks, the build, the image pin, the v13 stage (pulls retried), and the list
   checks again;
3. the preflight of both cells (three months): cash, the live-size lines, RS's line in RS only, union 9,582, loads
   9,597, absent exactly DNGFF, HLAN, MDFI and SYNI; then **RSWIRED preflight (hard gate: the Momentum Index identical
   on shared pre-join decision dates)**;
4. **REF, REFNOTE (description only: REF vs the momentum kit's `mi-MI40-kK` md5), then RS**;
5. the extracts (`entries.tsv`, `nss.tsv`, `cascade.tsv`, `mival.tsv`), V6 (RS vs REF), `PAIR`, `LIVE`, `RSWIRED`
   (identical to 2020-02-10, differs after), `MACRODIFF` (`macrodiff.tsv`, with the count of differing Fridays on or
   before the join, expected 0), packprep, and collect.

## What differs from the momentum kit

- **Cells:** REF and RS on all five seeds. REF is the wave's S3 below its name and description, now at
  `momentum_period` 40 by default (it is the momentum kit's MI40 config).
- **SC_SHA guard:** SC_SHA must be an ancestor of `origin/feat/backtest-ad-splice-rescale` (`BRANCH`), not
  `origin/main`; the guard fetches that branch.
- **Build guard:** `flag_guards` checks the `ad_splice_rescale` declaration and default, the rescale record's
  `enabled` default and off branch, the one loader both A-D callers use, and the momentum plumbing at default 40.
- **NEED:** the commits the cells rest on, plus 091d7d215 (#3874). The momentum kit's entries for plans, earlier kits
  and flags S3 does not set are dropped.
- **RSWIRED** replaces MIWIRED: the preflight requires identical values (its window precedes the join); the full cells
  require identical values to the join and at least one difference after it.
- **REFNOTE** reads the momentum kit's `mi-MI40-kK` md5, not the wave's `sa-S3-kK`.
- **MACRODIFF** also counts differing Fridays on or before the join.
- **`publish`** pushes to `results/ad-splice-rescale-kK`; **`pack`** reads only this kit's cells.
- **Kept unchanged:** lock, image pull and pin, the R2 retry, stage, qlists and the pit-v13 list checks, preflight,
  `run_cell` and `CELL_TIMEOUT`, the entries / nss / cascade / mival extracts, V6, `LIVE`, packprep, collect, `card`.

## Outputs

Per cell:
- **Public**, on branch `results/ad-splice-rescale-kK` at `results/kK/` here, then a results PR:
  - `actual.sexp`, `summary.sexp`, `params.sexp`, `nss.tsv`, `mival.tsv` and `absent.txt`;
  - RS's `macrodiff.tsv`;
  - the `trades.csv` md5, `.rss`, and the validator and V6 logs;
  - `chain-kK.log` and `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path:
  - `trades.csv`, `equity_curve.csv`, `open_positions.csv`, `final_prices.csv`, `splits.csv` and
    `force_liquidations.sexp`;
  - validator reports and cell logs;
  - `entries.tsv`, `cascade.tsv` and `macro_trend.sexp` (1,000 lines or more);
  - the review-pack inputs (`trade_audit_report.md/.html`, `trade_audit.sexp.gz`).
- **Not kept:** `trade_audit.sexp` uncompressed.

The momentum kit's `private-manifest.md5` omitted `equity_curve.csv` (its README "Defects"); the read here lists every
private file it cites in an `evidence-manifest.md5`, as that kit's read did.

## Checked by the kit's author, and not

- **Lint and dry run.**
  - `sh -n`, `dash -n` and `shellcheck -s sh -S warning` are clean on `chain.sh` and `make_specs.sh`.
  - `sh chain.sh dry-run K` passes for K = 0..4 at b03dde908 plus this kit: the derived lists match `qlists.md5.txt`,
    the five wave specs match `specs.md5.txt`, REF equals the wave's S3 below the header, RS equals REF plus its line,
    and union/loads are 9,582/9,597.
  - `make_specs.sh` reproduces the committed specs.
- **`check 0` aborts** on each of: RS with `((enabled false))`; RS without its line; REF carrying the RS line; RS with
  an added `momentum_period` line; REF with a changed seed.
- **The build guard's 16 patterns** each match HEAD (b03dde908, the #3835 branch with main merged in), and every NEED
  commit is an ancestor of it.
- **The RSWIRED and MACRODIFF logic** on hand-made TSVs: identical pre-join + a post-join difference passes; identical
  everywhere fails ("0 after"); a pre-join difference fails. `macrodiff_line` on the momentum kit's committed k0
  `macrodiff.tsv` counts 84 of its 95 Fridays on or before 2020-02-10, as expected for that (pre-join) mechanism.
- **The plumbing** was traced by grep (PREREG "Why"); the A-D bars feed only the macro callbacks
  (`panel_callbacks.ml`, `macro_inputs.ml`, `ad_series_cache.ml`). The kit does not run an OCaml test of the merged
  config; #3835's `test_ad_bars_splice_rescale` and `test_snapshot_macro` pin the loader, and RSWIRED is the run-time
  check.
- **Not exercised:** anything that needs the cloud stage or a build (R2, build, preflight, cells, V6, packprep,
  collect, publish, `pack`, `card`), and `flock` (not on macOS).
