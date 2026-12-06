# Buy only score ≥ 85 / 86 / 90 / 91: run kit

The pre-registration is `PREREG.md` beside this file; it fixes the arms, the tripwire, liveness, the measures and the
decision rule, and nothing here changes them. This file covers how the run is launched and where its outputs go.
Nothing has run yet. `chain.sh` and `make_specs.sh` are derived from `../score-floor-2026-12-01/` (the 95 / 96 run).

## Files

- `make_specs.sh` writes `specs/sf2-{S3,F85,F86,F90,F91}-k{0..4}.sexp` (25 cells). S3 is `udr-S3-kK` below its header (the
  same body as `gbc-S3-kK` and `sf-S3-kK`); each FN is S3 plus `((screening_config ((min_score_override (N)))))` after the
  last override.
- `chain.sh` runs one seed per cloud session.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run at the same SC_SHA: the main commit that merges this kit (or a later main commit named in the
launch brief). A session whose HEAD is not SC_SHA, or whose SC_SHA is not on `origin/main`, aborts in the guards. Pull the
image first, then detach, since a background task dies at 2 h:

```sh
git checkout <SC_SHA>
docker pull ghcr.io/dayfine/trading-ci:latest
mkdir -p .sweep-output/score-floor-2
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/score-floor-2-2026-12-01/chain.sh run K \
  >> .sweep-output/score-floor-2/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/score-floor-2/chain.log` for `SCORE-FLOOR-2 kK DONE` or `ABORT`. Then
`sh dev/experiments/score-floor-2-2026-12-01/chain.sh publish K` pushes the private half to `dayfine/trading-results`
(checkout at `../trading-results` or `TR=<path>`). The dispatcher commits
`.sweep-output/score-floor-2/results/kK/public/dev/experiments/score-floor-2-2026-12-01/results/kK/` here.

**Session length: about 9–12 h** (five cells in a row). The first run's cells took 5,898–8,304 s (S3 6,309–8,304, F95
5,982–8,181, F96 5,898–7,791); the F arms here admit more names than F95, so S3's walls are the guide: 5 × 1.75–2.3 h,
plus the stage (~0.15 h), five three-month preflights (~0.3–0.4 h) and the review-pack inputs (minutes). `CELL_TIMEOUT`
(28,000 s per cell) is 3.4× the slowest cell seen; the script has no session-wide limit. Brief the session to keep its
Monitor and heartbeat alive for 12 h.

Optional (PREREG "Validity outcomes", the addendum route): hold the F cells until all five sessions have logged
`TRIPWIRE MATCH`. The chain does not enforce this.

## R2 pulls

In the first run, three of five sessions logged `ABORT: pull-dir v13pit-12710` with about 8.8k of the warehouse's 25,822
files missing, and each relaunch downloaded from zero. The cause is in `dev/scripts/r2_bars.sh pull-dir`:
- each file is one `curl -f` call with no retry, and its error is discarded (`2>/dev/null`; only `missing: <path>` is
  printed);
- `_par_run` stops after the first 1,000-file chunk in which any file failed, so one transient failure leaves every later
  chunk undownloaded (25,822 files less about 8.8k missing is about 17 chunks done, which fits);
- the staging directory `DEST.partial.$$` is removed on exit, and the chain also clears it at the next launch, so nothing
  carries over.

This kit does not change `r2_bars.sh`. `chain.sh` wraps each of the three stage pulls (warehouse and corpact `pull-dir`,
bars `pull`) in `r2_retry`: on a failure it logs `R2 <what>: attempt i of N failed (exit, files missing, --jobs)`, clears
the destination and any `.partial.*` beside it, waits `i × R2_PAUSE` seconds, and pulls again, up to `R2_TRIES` attempts
(defaults 4 attempts, 60 s, so at most 6 minutes of pauses). `pull-dir` gets `--jobs` from `R2_JOBS` (default `16 8 4`:
the first attempt is the old default, later attempts ask for fewer parallel requests, on the guess that the failures
are throttling or connection resets). Each attempt is all-or-nothing: `r2_bars.sh` hashes every file against
`SHA256SUMS` before it moves the result into place, so a retry cannot leave a partial or unverified warehouse, and the
manifest count check after it is unchanged. A retry still downloads from zero (about 3–8 min each); only an `r2_bars.sh`
change can make it resume.

**Proposed `r2_bars.sh` fix (for an issue, not this PR):**
1. Retry each file: `_get` with `curl --retry 5 --retry-all-errors --retry-delay 2` (curl ≥ 7.71; the script already
   needs 7.75), or a bounded loop in `_get1`.
2. In `pull-dir`, finish every chunk instead of breaking on the first failed one, so a failure report names only the
   files that actually failed.
3. Keep the staging directory on failure at a stable path (`DEST.partial`, without `$$`) and add `pull-dir --resume`,
   which skips files already present whose sha256 matches `SHA256SUMS`; the final `_wh_check` stays as the gate.
4. Log the HTTP status of a failed file (`-w '%{http_code}'`) instead of discarding curl's error, so throttling (429 /
   503) can be told from a network reset.
5. Extend `trading/devtools/checks/r2_bars_test.sh` with a `R2_LOCAL_FAIL_ON` hook for `_get1` (it exists for `_put1`
   only) to pin retry and resume offline.

## Image

As in the first kit: `chain.sh run` pulls `$IMG` on a first launch (`PULL=0`, or an image name without a registry path,
skips the pull) and writes `IMAGE_PIN <name> <digest> <Id>` after the first successful build. A relaunch must run the
pinned Id whatever `IMG` is called. All five first-run sessions built on `ghcr.io/dayfine/trading-ci:latest`
(`sha256:11be20ea9dd4`). If the build fails here (`ABORT: build failed`, see `.sweep-output/score-floor-2/work/build.log`),
the fallback is the published image plus the pinned `dayfine/matchers` packages:

```sh
docker run --name sf2-matchers --user 0 -e HOME=/home/opam -v "$PWD:/w" -w /w ghcr.io/dayfine/trading-ci:latest \
  bash -c 'eval $(opam env) && sh .devcontainer/pin_matchers.sh'
docker commit sf2-matchers trading-ci-matchers:99a0352 && docker rm sf2-matchers
IMG=trading-ci-matchers:99a0352 SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/score-floor-2-2026-12-01/chain.sh run K \
  >> .sweep-output/score-floor-2/run.out 2>&1 < /dev/null &
```

## Subcommands

`dry-run [K]` (host only: spec and list checks, prints the plan), `run K`, `stage v13`, `check K`, `lists`, `collect K`,
`publish K`, `pack S3|F85|F86|F90|F91`, `entries AUDIT`, `nss AUDIT`, `cascade AUDIT`. `sh chain.sh dry-run` and
`sh chain.sh check K` need no docker, network or guards.

`run K` order: lock, image pull (first launch), guards, spec checks, list checks, build, image pin, v13 stage (pulls
retried), list checks, preflight (five arms, three months), **S3's cell, the tripwire, then F85, F86, F90 and F91's
cells**, extracts, V6 (each F arm vs S3), liveness, review-pack inputs, collect. A relaunch resumes: finished cells, a
logged tripwire result, preflights and extracts are skipped.

## What differs from the first kit

- Five arms instead of three (S3, F85, F86, F90, F91); four V6 pairs; names `sf2-*`; outputs under
  `.sweep-output/score-floor-2/`, so a session that also holds the first run's outputs does not mix them.
- Spec checks also require `sf2-S3-kK`'s body to equal the first run's `sf-S3-kK` (and, as before, `udr-S3-kK` and
  `gbc-S3-kK`). The guards also require 1033bbf10 (#3769) in HEAD.
- The R2 pull retry above.
- Kept: the SC_SHA guard, lock, image pull and pin, stage, list checks and S3 counts (union 9,583, loads 9,598, ABSENT
  exactly the four quarantine names), preflight with the floor line as a hard gate, run_cell, CELL_TIMEOUT 28,000 s, the
  tripwire and `TRIPWIRE_WAIVE`, the entries / nss / cascade extracts, V6, liveness (≥ 30 placed long entries differ),
  packprep, collect and publish.

## Outputs

As in the first kit, per arm:
- **Public**, `results/kK/` here: `actual.sexp`, `summary.sexp`, `params.sexp`, `macro_trend.sexp`, `entries.tsv`,
  `nss.tsv`, `cascade.tsv`, `absent.txt`, the `trades.csv` md5, `.rss`, validator and V6 logs, `chain-kK.log`.
  *Update (#3776, after #3778/#3779):* `macro_trend.sexp`, `entries.tsv` and `cascade.tsv` are no longer public; they
  live only in `dayfine/trading-results` at the same path, listed with their md5s in `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path: `trades.csv`, `equity_curve.csv`, `open_positions.csv`,
  `final_prices.csv`, `splits.csv`, `force_liquidations.sexp`, validator reports, cell logs, and the review-pack inputs
  (`trade_audit_report.md/.html`, `trade_audit.sexp.gz`).
- Not kept: `trade_audit.sexp` uncompressed.

## Review pack

After all five `publish` steps, on the dispatcher's machine: `TR=<trading-results> DATA=<bar store with SPY from 1999>
sh dev/experiments/score-floor-2-2026-12-01/chain.sh pack S3` (and `pack F85`, `F86`, `F90`, `F91`), then
`sh dev/scripts/review_pack_render.sh --site .sweep-output/score-floor-2/review-S3/site`. The pack is looked at
(`dev/rules/backtest-result-review.md`) before the read is written; check that no two part images share an md5. The read
is drafted by `results-analyst` and reviewed by `qc-results`.

## Checked by the kit's author, and not

- `sh chain.sh dry-run K` and `sh chain.sh check K` pass for K = 0..4; `make_specs.sh` reproduces the committed specs.
  `check` aborts on an F spec with the bare spelling `(min_score_override 90)`, on an F86 spec carrying 85, and on an S3
  spec with a changed seed. `dash -n` and `shellcheck -s sh -S warning` are clean on both scripts.
- The preflight floor test on the first run's `sf-S3-k0` / `sf-F95-k0` `params.sexp` (and an F85 copy of the latter):
  S3 passes, F85 without its line aborts, F85 with it passes, S3 with it aborts.
- `r2_retry` against a fake `r2_bars.sh` (fails twice then succeeds; fails every time) and against the real
  `r2_bars.sh` on its offline store (`R2_LOCAL_STORE`): a clean pull, a missing archive (four attempts, exit 1), and a
  warehouse with one object removed (each attempt reports 1 file missing, no destination or `.partial` left behind).
  The `--jobs` sequence is 16, 8, 4, 4.
- Not exercised: anything needing the cloud stage (real R2, build, preflight, cells, V6, packprep, publish).
