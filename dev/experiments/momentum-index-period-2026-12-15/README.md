# Momentum Index period (REF = 200 weekly bars, MI40 = 40): run kit

`PREREG.md` beside this file is the pre-registration. It fixes the following, and nothing here changes them:
- the cells and the build guard;
- validity (V6, MIWIRED) and liveness;
- the measures and the mechanism read;
- the decision rule, and what each outcome licenses.

This file covers how the run is launched and where its outputs go. Nothing has run yet. `chain.sh` is derived from
`../scoring-axes-akr-rerun-2026-12-07/chain.sh`. Issue #3831.

## Files

- `make_specs.sh` writes the 10 specs in `specs/`:
  - `mi-REF-k{0..4}.sexp`: the scoring-axes wave's `sa-S3-kK` (the record config at live size, pit-v13 top-3000 minus
    BASFY, Seeded tie order seed K, 26 years) with only its name and description changed;
  - `mi-MI40-k{0..4}.sexp`: REF plus `((macro_config ((indicator_thresholds ((momentum_period 40))))))` after the last
    override.

  The schedule lists stay where the wave's specs name them, `.sweep-output/scoring-axes/qlists/composition/`, which
  `chain.sh qlists` derives and checks against the basfy kit's `qlists.md5.txt`.
- `specs.md5.txt`: md5 of the five wave specs REF is copied from. `check` asserts they are unchanged.
- `chain.sh` runs one seed per cloud session, and has the dispatcher's `pack` and `card` steps.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run at the same SC_SHA: the main commit at launch, which contains this kit (named in the launch
brief). A session aborts in the guards in any of these cases:
- its HEAD is not SC_SHA, or SC_SHA is not on `origin/main`;
- HEAD fails the build guard (PREREG "Build").

The session needs a `dayfine/trading-results` checkout at `../trading-results` (or `TR=<path>`) for `publish`. Pull
the image first, then detach, since a background task dies at 2 h:

```sh
git checkout <SC_SHA>
docker pull ghcr.io/dayfine/trading-ci:latest
mkdir -p .sweep-output/momentum-index-period
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/momentum-index-period-2026-12-15/chain.sh run K \
  >> .sweep-output/momentum-index-period/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/momentum-index-period/chain.log` for these lines:
- `MIWIRED k<K> preflight` (an `ABORT` there means the override did not reach the cache);
- `RESULT mi-REF-kK-s0` and `RESULT mi-MI40-kK-s0`;
- `REFNOTE` (description only);
- `PAIR`, `LIVE`, `MIWIRED` and `MACRODIFF`;
- `MOMENTUM-INDEX-PERIOD kK DONE`, or `ABORT`.

Then `sh dev/experiments/momentum-index-period-2026-12-15/chain.sh publish K` pushes:
- the private half to `dayfine/trading-results` main;
- the public half as one commit on top of SC_SHA, to branch `results/momentum-index-period-kK`.

It never force-pushes. The dispatcher opens the results PR from those branches.

**Session length.** The two cells of a seed run one after the other. The wave's S3 cells took 6,388–8,731 s (1.8–2.4 h).
Add the stage (~0.15 h, more if R2 retries), the build, two three-month preflights (~0.1–0.2 h), and the extracts, V6
and packprep (minutes). That gives about **4–5.5 h per session**. `CELL_TIMEOUT` (28,000 s) is 3.2× the slowest wave
cell. Brief each session to keep its Monitor and heartbeat alive for 6.5 h. A relaunch resumes: finished cells,
preflights, extracts and V6 logs are skipped.

The five sessions can also be started by RemoteTrigger or cloud scheduled tasks, one per seed. Each takes the block
above as its brief, with the same SC_SHA.

## Image

As in the akr kit: `IMG` defaults to `ghcr.io/dayfine/trading-ci:latest`, pulled at the first launch. `IMAGE_PIN`
records the Id after a session's first successful build, and a relaunch must run that Id. If the build fails, the
wave README's "Image" fallback applies unchanged: the published image plus the pinned `dayfine/matchers` packages.

## Subcommands

- Host only, no docker or network:
  - `dry-run [K]`: derives the lists, runs the spec and list checks, and prints the plan;
  - `check K`, `lists` and `qlists`;
  - the extracts `entries`, `nss`, `cascade` and `mival` of one `trade_audit.sexp`;
  - `macrodiff REF_MACRO MI40_MACRO` of two `macro_trend.sexp`.
- Session steps: `run K`, `stage v13`, `collect K` and `publish K`.
- Dispatcher, after all five publishes (needs TR, and `DATA`, a bar store with SPY and GSPC.INDX, default `data/`):
  - `pack REF` and `pack MI40`, then `sh dev/scripts/review_pack_render.sh --site .sweep-output/momentum-index-period/review-<ARM>/site`;
  - `card`: `strategy_profile_bin` over both arms × k0..k4, `--reference REF`, `--monsters` = the v13pit-12710
    breakout list from TR (md5 checked). It writes `card/` (with tickers: commit to trading-results
    `$EXP/card/`) and `card-public/` (`--no-tickers`: commit to `$EXP/card/` in the results PR).

  The packs and the card are looked at (`dev/rules/backtest-result-review.md`) before the read is written.

`run K` order:
1. lock, image pull (first launch), and the guards: SC_SHA, NEED, the build guard and the image Id;
2. the list checks and qlists, the spec checks, the build, the image pin, the v13 stage (pulls retried), and the list
   checks again;
3. the preflight of both cells (three months): cash, the live-size lines, MI40's line in MI40 only, union 9,582, loads
   9,597, absent exactly DNGFF, HLAN, MDFI and SYNI; then **MIWIRED preflight (hard gate)**;
4. **REF, REFNOTE (description only), then MI40**;
5. the extracts (`entries.tsv`, `nss.tsv`, `cascade.tsv`, `mival.tsv`), V6 (MI40 vs REF), `LIVE`, `MIWIRED`,
   `MACRODIFF` (`macrodiff.tsv`), packprep, and collect.

## What differs from the akr kit

- **Cells:** REF and MI40 on all five seeds, from this kit's own specs (`make_specs.sh`). REF is the wave's S3 below its
  name and description.
- **No tripwire, no originals, no AKRCHECK, no source guard.** Both arms share one build per seed (PREREG "Build").
  REFNOTE logs REF against the wave's committed S3 md5 as description only.
- **Build guard:** `flag_guards` checks the momentum plumbing on HEAD in place of the B1–B4 and #3791 declarations.
  NEED is the wave's plus 6a2048f4a and 2baf85e63.
- **New:**
  - `mival` and MIWIRED (preflight gate and full-cell check);
  - `macrodiff` and the `MACRODIFF` line;
  - `card` (section G).
- **`publish`** pushes to `results/momentum-index-period-kK`. **`pack`** reads only this kit's cells.
- **Kept unchanged:**
  - the SC_SHA guard, lock, image pull and pin;
  - the R2 retry, stage, qlists and the pit-v13 list checks;
  - preflight, `run_cell` and `CELL_TIMEOUT`;
  - the entries, nss and cascade extracts;
  - V6, `LIVE`, packprep and collect.

## Outputs

Per cell:
- **Public**, on branch `results/momentum-index-period-kK` at `results/kK/` here, then a results PR:
  - `actual.sexp`, `summary.sexp`, `params.sexp`, `nss.tsv`, `mival.tsv` and `absent.txt`;
  - MI40's `macrodiff.tsv`;
  - the `trades.csv` md5, `.rss`, and the validator and V6 logs;
  - `chain-kK.log` and `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path:
  - `trades.csv`, `equity_curve.csv`, `open_positions.csv`, `final_prices.csv`, `splits.csv` and
    `force_liquidations.sexp`;
  - validator reports and cell logs;
  - `entries.tsv`, `cascade.tsv` and `macro_trend.sexp` (1,000 lines or more);
  - the review-pack inputs (`trade_audit_report.md/.html`, `trade_audit.sexp.gz`).
- **Not kept:** `trade_audit.sexp` uncompressed.

## Checked by the kit's author, and not

- **Lint and dry run.**
  - `sh -n`, `dash -n` and `shellcheck -s sh -S warning` are clean on `chain.sh` and `make_specs.sh`.
  - `sh chain.sh dry-run` passes for all five seeds. It shows the derived lists matching `qlists.md5.txt`, the five
    wave specs matching `specs.md5.txt`, REF equal to the wave's S3 below the header, MI40 equal to REF plus its line,
    and union/loads 9,582/9,597.
  - `make_specs.sh` reproduces the committed specs.
- **`check 0` aborts** on each of:
  - MI40 with `momentum_period 41`;
  - REF with a changed seed;
  - MI40 without its line;
  - REF carrying the MI40 line;
  - MI40 with the line in place of the hold line.
- **The build guard's eight patterns** each match `origin/main` at 824c32c9c, and every NEED commit is an ancestor of
  it.
- **The plumbing** was traced by grep (PREREG "Why"). The kit does not run an OCaml test of the merged config: MIWIRED
  is the run-time check.
- **The extracts on real artifacts** (the wave's k0 cells from trading-results):
  - `mival` on `sa-S3-k0` and `sa-RL13-k0` gives 479 and 483 decision dates;
  - `mival_cmp` gives 354 shared dates with 0 differing (same macro inputs), and 160 differing after a perturbation of
    one value in three;
  - `macrodiff` of S3 vs RL13 gives no rows (the macro reading is portfolio-independent), and one row for a copy with
    one Friday's trend changed.
- **Not exercised:** anything that needs the cloud stage or a build (R2, build, preflight, cells, V6, packprep,
  collect, publish, `pack`, `card`), and `flock` (not on macOS).
