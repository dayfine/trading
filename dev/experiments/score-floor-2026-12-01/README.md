# Buy only score ≥ 95 / ≥ 96: run kit

The pre-registration is `PREREG.md` beside this file; it fixes the arms, the tripwire, liveness, the measures and the
decision rule, and nothing here changes them. This file covers how the run is launched and where its outputs go.
The run is done; the result is in `RESULTS.md`. `chain.sh` is derived from `../gate-before-cap-2026-11-30/chain.sh`.

## Files

- `make_specs.sh` writes `specs/sf-{S3,F95,F96}-k{0..4}.sexp` (15 cells). S3 is `udr-S3-kK` below its header (the same
  body as `gbc-S3-kK`); F95 and F96 are S3 plus `((screening_config ((min_score_override (95)))))` /
  `((screening_config ((min_score_override (96)))))` after the last override.
- `chain.sh` runs one seed per cloud session.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run at the same SC_SHA: the main commit that merges this kit (or a later main commit named in the
launch brief). A session whose HEAD is not SC_SHA, or whose SC_SHA is not on `origin/main`, aborts in the guards. Pull the
image first, then detach, since a background task dies at 2 h:

```sh
git checkout <SC_SHA>
docker pull ghcr.io/dayfine/trading-ci:latest
mkdir -p .sweep-output/score-floor
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/score-floor-2026-12-01/chain.sh run K \
  >> .sweep-output/score-floor/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/score-floor/chain.log` for `SCORE-FLOOR kK DONE` or `ABORT`. Then
`sh dev/experiments/score-floor-2026-12-01/chain.sh publish K` pushes the private half to `dayfine/trading-results`
(checkout at `../trading-results` or `TR=<path>`). The dispatcher commits
`.sweep-output/score-floor/results/kK/public/dev/experiments/score-floor-2026-12-01/results/kK/` here.

Optional (PREREG "Validity outcomes", the addendum route): hold the F cells until all five sessions have logged
`TRIPWIRE MATCH`. The chain does not enforce this; a mismatch on one seed after another seed's F cell has started leaves
the run INVALID with a fresh pre-registration as the route.

## Image

`chain.sh run` also pulls `$IMG` on a first launch (`PULL=0`, or an image name without a registry path, skips the pull)
and writes `IMAGE_PIN <name> <digest> <Id>` after the first successful build. A relaunch must run the pinned Id whatever
`IMG` is called; before the pin, the image may be replaced.

Last time (gate-before-cap k3) the build failed on `trading-ci:latest` (digest `886851cbc0f1`, freshly republished) and
the seed ran on a fallback image `trading-ci-matchers:99a0352` (`sha256:5e93d624a7a6`); its S3 tripwire still matched. If
the build fails here (`ABORT: build failed`, see `.sweep-output/score-floor/work/build.log`), the fallback is the
published image plus the pinned `dayfine/matchers` packages, built in the session and named in the relaunch:

```sh
docker run --name sf-matchers --user 0 -e HOME=/home/opam -v "$PWD:/w" -w /w ghcr.io/dayfine/trading-ci:latest \
  bash -c 'eval $(opam env) && sh .devcontainer/pin_matchers.sh'
docker commit sf-matchers trading-ci-matchers:99a0352 && docker rm sf-matchers
IMG=trading-ci-matchers:99a0352 SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/score-floor-2026-12-01/chain.sh run K \
  >> .sweep-output/score-floor/run.out 2>&1 < /dev/null &
```

The session reports which image each seed ran (the `IMAGE_PIN` line); the read lists it per seed. The fallback recipe
is this kit's, not a record of how the k3 image was made.

## Subcommands

`dry-run [K]` (host only: spec and list checks, prints the plan), `run K`, `stage v13`, `check K`, `lists`, `collect K`,
`publish K`, `pack S3|F95|F96`, `entries AUDIT`, `nss AUDIT`, `cascade AUDIT`. `sh chain.sh dry-run` and
`sh chain.sh check K` need no docker, network or guards.

`run K` order: lock, image pull (first launch), guards, spec checks, list checks, build, image pin, v13 stage, list
checks, preflight (three arms, three months), **S3's cell, the tripwire, F95's cell, F96's cell**, extracts, V6 (each F
arm vs S3), liveness, review-pack inputs, collect. A relaunch resumes: finished cells, a logged tripwire result,
preflights and extracts are skipped.

## What differs from the model chain

- Three arms, all top-3000; two V6 pairs (F95 vs S3, F96 vs S3). The cells run one after the other (the tripwire gates
  the F arms), so PAR is only a memory report. A session takes about 7.5–8.5 h (gbc S3 walls 7,662–8,544 s).
- Spec checks: `sf-S3-kK` body equals `udr-S3-kK` and `gbc-S3-kK` (minus header, name, description), and the committed
  `gbc-S3-kK` md5 equals the `udr-S3-kK` md5 the tripwire reads; each `sf-FN-kK` equals S3 plus exactly the floor line,
  with `min_score_override` appearing once; every spec keeps `tiebreak_seed K`. The guards require
  `min_score_override : int option` in HEAD's `screener.mli`.
- The preflight's floor check is a hard gate: `params.sexp` echoes the override list, so the floor line must be in the F
  arm's and `min_score_override` absent from S3's.
- Liveness: an F arm is live on a seed when at least 30 placed long entries (`entries.tsv`, symbol and decision date)
  differ from S3, both directions counted. The log line is
  `LIVE kK FN: <n> placed long entries differ from S3 (<a> S3-only, <b> FN-only; live | NOT live; ...)`; the rule is
  applied over five seeds (3 of 5) at read time. On the gbc k0 pair the same count gives 1,307 (316 S3-only, 991
  C3-only; the C3-only part is gbc's logged LIVE 991).
- New mark-free extract `cascade.tsv` per arm (date, macro trend, long breakout / grade / top-N admitted, entered) from
  the audit's `cascade_summaries`; the floor acts at the grade phase, so `long_grade_admitted` is PREREG measure 6.
- The image is pulled on a first launch and pinned by Id after the first successful build (see "Image").
- Kept as in the model: SC_SHA guard, lock, stage, list checks and S3 counts (union 9,583, loads 9,598, ABSENT exactly
  the four quarantine names), preflight, run_cell, CELL_TIMEOUT 28,000 s, the tripwire and `TRIPWIRE_WAIVE`, extracts
  (`entries.tsv`, `nss.tsv`), V6, packprep, collect and publish.

## Outputs

- **Public**, `results/kK/` here: `actual.sexp`, `summary.sexp`, `params.sexp`, `macro_trend.sexp`, `entries.tsv`,
  `nss.tsv`, `cascade.tsv`, `absent.txt`, the `trades.csv` md5 (the tripwire's evidence beside the committed one), `.rss`,
  validator and V6 logs, `chain-kK.log`.
- **Private**, `dayfine/trading-results` at the same path: `trades.csv`, **`equity_curve.csv`** (the NAV paths PREREG
  measure 4 needs), `open_positions.csv`, `final_prices.csv`, `splits.csv`, `force_liquidations.sexp`, validator
  reports, cell logs, and the review-pack inputs (`trade_audit_report.md/.html`, `trade_audit.sexp.gz`).
- Not kept: `trade_audit.sexp` uncompressed.

## Review pack

After all five `publish` steps, on the dispatcher's machine: `TR=<trading-results> DATA=<bar store with SPY from 1999>
sh dev/experiments/score-floor-2026-12-01/chain.sh pack S3` (and `pack F95`, `pack F96`), then
`sh dev/scripts/review_pack_render.sh --site .sweep-output/score-floor/review-S3/site`. The pack is looked at
(`dev/rules/backtest-result-review.md`) before the read is written; the gate-before-cap pack rendered blank parts
silently (its RESULTS D3), so check that no two part images share an md5. The read is drafted by `results-analyst` and
reviewed by `qc-results`.

## Checked by the kit's author, and not

- `sh chain.sh dry-run K` and `sh chain.sh check K` pass for K = 0..4; `make_specs.sh` reproduces the committed specs.
  `check` aborts on an F spec with the bare spelling `(min_score_override 95)`, on an F spec with a changed seed, and on
  an S3 spec with a changed seed. `dash -n` and `shellcheck -s sh -S warning` are clean on both scripts.
- Run on committed or private gate-before-cap artifacts: `diff_longs` on the gbc k0 `entries.tsv` pair (316 / 991, and
  0 / 0 for S3 against itself); `cascade_extract` on gbc-C3-k0's audit (1,335 Fridays, no unparsed field); the preflight
  floor test on gbc-S3-k0's `params.sexp` (S3 passes, an F arm without the line aborts, an F arm with it passes, S3 with
  it aborts); the `IMAGE_PIN` parser on a fake log.
- Not exercised: anything needing the cloud stage (pull, R2, build, preflight, cells, V6, packprep, publish), and the
  tripwire step itself (its code is the gate-before-cap kit's with the names changed).
