# Long cap after the stop gate: run kit

The pre-registration is `PREREG.md` beside this file; it fixes the arms, the tripwire, liveness, the measures and the
decision rule, and nothing here changes them. This file covers how the run is launched and where its outputs go.
Nothing has run yet. `chain.sh` is derived from `../universe-depth-rerun-2026-11-26/chain.sh`.

## Files

- `make_specs.sh` writes `specs/gbc-{S3,C3}-k{0..4}.sexp` (10 cells). S3 is `udr-S3-kK` below its header; C3 is S3 plus
  `((cap_longs_after_stop_gate true))` after the last override.
- `chain.sh` runs one seed per cloud session.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run at the same SC_SHA: main at or after the merge of the flag PR and this kit. A session whose HEAD
is not SC_SHA, or whose SC_SHA is not on `origin/main`, aborts in the guards. Detach, since a background task dies at 2 h:

```sh
git checkout <SC_SHA>
mkdir -p .sweep-output/gate-before-cap
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/gate-before-cap-2026-11-30/chain.sh run K \
  >> .sweep-output/gate-before-cap/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/gate-before-cap/chain.log` for `GATE-BEFORE-CAP kK DONE` or `ABORT`. Then
`sh dev/experiments/gate-before-cap-2026-11-30/chain.sh publish K` pushes the private half to `dayfine/trading-results`
(checkout at `../trading-results` or `TR=<path>`). The dispatcher commits
`.sweep-output/gate-before-cap/results/kK/public/dev/experiments/gate-before-cap-2026-11-30/results/kK/` here.

## Subcommands

`dry-run [K]` (host only: spec and list checks, prints the plan), `run K`, `stage v13`, `check K`, `lists`, `collect K`,
`publish K`, `pack S3|C3`, `entries AUDIT`, `nss AUDIT`. `sh chain.sh dry-run` and `sh chain.sh check K` need no
docker, network or guards.

`run K` order: guards, spec checks, list checks, build, v13 stage, list checks, preflight (both arms, three months),
**S3's cell, the tripwire, C3's cell**, extracts, V6, liveness, review-pack inputs, collect. A relaunch resumes: finished
cells, a logged tripwire result, preflights and extracts are skipped.

## What differs from the model chain

- Arms S3 and C3, both top-3000; one V6 pair (C3 vs S3). The U4 depth extract, the 3001-4000 liveness and the top-4000
  nesting loop are gone; the `composition.md5` md5 and the twin check stay, and so do S3's counts (union 9,583, loads
  9,598, ABSENT exactly the four quarantine names).
- The tripwire is PREREG's: after S3's cell, its `trades.csv` md5 must equal the committed
  `../universe-depth-rerun-2026-11-26/results/kK/udr-S3-kK-s0-trades.md5.txt`. Mismatch is a hard stop and C3 does not
  run; `TRIPWIRE_WAIVE="<reason>"` continues past it (dispatcher only). The NAV-scale v12 stage and tripwire cell are
  gone, so there is no `trip` subcommand and no data stage but v13.
- Spec checks: `gbc-S3-kK` body equals `udr-S3-kK` (minus header, name, description); `gbc-C3-kK` equals S3 plus exactly
  the one flag line. The guards also require the flag in the checkout (`git grep`).
- Liveness: C3 is live on a seed when it places at least 30 long entries (`entries.tsv`) that S3 did not (symbol, decision
  date). The log line is `LIVE kK C3: <n> placed long entries S3 did not place (live | NOT live; ...)`; the rule is applied over five seeds (3 of 5) at read time.
- The two cells run one after the other (the tripwire gates C3), so PAR is only a memory report. A session takes about 5-6 h.
- Guards (SC_SHA pin, image Id on relaunch), lock, preflight, extracts (`entries.tsv`, `nss.tsv`), V6, packprep, collect
  and publish are the model's.

## Outputs

- **Public**, `results/kK/` here: `actual.sexp`, `summary.sexp`, `params.sexp`, `macro_trend.sexp`, `entries.tsv`,
  `nss.tsv`, `absent.txt`, the `trades.csv` md5 (the tripwire's evidence beside the committed one), `.rss`, validator and
  V6 logs, `chain-kK.log`.
- **Private**, `dayfine/trading-results` at the same path: `trades.csv`, **`equity_curve.csv`** (the NAV paths PREREG
  measure 4 needs), `open_positions.csv`, `final_prices.csv`, `splits.csv`, `force_liquidations.sexp`, validator
  reports, cell logs, and the review-pack inputs (`trade_audit_report.md/.html`, `trade_audit.sexp.gz`).
- Not kept: `trade_audit.sexp` uncompressed.

## Review pack

After all five `publish` steps, on the dispatcher's machine: `TR=<trading-results> DATA=<bar store with SPY from 1999>
sh dev/experiments/gate-before-cap-2026-11-30/chain.sh pack S3` (and `pack C3`), then
`sh dev/scripts/review_pack_render.sh --site .sweep-output/gate-before-cap/review-S3/site`. The pack is looked at
(`dev/rules/backtest-result-review.md`) before the read is written. The read is drafted by `results-analyst` and reviewed
by `qc-results`.

## Checked by the kit's author, and not

- `sh chain.sh dry-run` and `sh chain.sh check K` pass for K = 0..4; a spec with a changed seed makes `check` abort.
  The tripwire step was run against a fake cell (MATCH, MISMATCH stops, WAIVE continues). `entries_line` and the
  placed-long count were run on the committed `udr-S3-k0` entries.
- Not exercised: anything needing the cloud stage (R2 pulls, build, preflight, cells, V6, packprep, publish).
