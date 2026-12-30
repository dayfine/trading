# symbol-change-rerun-2026-12-30: run notes

Five cloud sessions, one per seed, each running two 26-year cells: the baseline on month-end lists that follow a symbol change
(REN), and the same with dollar volume corrected for later splits (VOL, the baseline candidate). Pre-registration: `PREREG.md`.
Issue #3957. Run on 2026-12-30: all five seeds finished, both arms valid. The reading is `RESULT.md`.

| file | what it is |
|---|---|
| `PREREG.md` | the rule, the checks and the expected result |
| `chain.sh` | the whole session: `run K`, then `publish K` |
| `make_specs.sh` | writes `specs/` and `specs.md5.txt` from the present baseline's specs |
| `specs/scr-REN-kK.sexp`, `specs/scr-VOL-kK.sexp` | the ten cells |
| `specs.md5.txt` | md5s of the five source specs |
| `renames.tsv` | which symbol the rule replaced or dropped, on which list (no prices) |
| `lists.md5.txt` | md5s of the 318 lists, which are private |
| `RESULT.md` | the reading |
| `results/kK/` | what each session published |
| `barwalk-public.tsv`, `barwalk-second-read.tsv` | the bad-price calls: the first read, and the blind second read (no prices) |
| `card/` | the profile card, without its list of stock episodes |
| `evidence-manifest.md5` | md5s of the private files the reading cites |

The profile card and the review pack were built on a Mac with a scratch copy of `chain.sh` that runs the native toolchain instead of
docker; only the way commands are started differs.

The twin table is read from `../live-rule-universe-2026-12-27/`, the comparison cells from `../live-rule-rerun-2026-12-28/` and
trading-results.

## Running it

Before launch: this kit is on main, SC_SHA is a main commit that holds it, and no `results/symbol-change-rerun-*` branch exists.
Re-run `git diff 59cbe3c51..<SC_SHA> -- trading` and confirm that no strategy default changed. Each session has
`dayfine/trading-results` attached as a second source (`docs/howtos/claude_cloud_sessions.md`); `run` aborts at the guards without
it (`TR`, default `../trading-results`). Before `run`, each session does a dry-run push to trading-results `main` and stops if it is
refused; that step is in the launch brief, not in the chain.

```sh
mkdir -p .sweep-output/live-rule-ab
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/symbol-change-rerun-2026-12-30/chain.sh run K \
  >> .sweep-output/live-rule-ab/run.out 2>&1 < /dev/null &
```

Lines to report from `.sweep-output/live-rule-ab/chain.log`: `OLD CELL OK`, `LIVE LISTS OK`, `RENAMED OK`, `SPEC CHECKS OK`,
`VOLUME FILES OK`, `PREFLIGHT_OK` (two), `RESULT` (two), `PUBLISH` (private, after VOL), `LISTWIRED`, `V6COUNT`,
`MACROSERIES` (a `FAIL` is reported, not acted on), `PAIR`, `LIVE`, `SYMBOL-CHANGE-RERUN kK DONE`, any `PACKPREP WARN`,
`EARLY SAVE WARN`, `REN FAILED`, any `ABORT`.

- An `ABORT` followed by `REN FAILED` does not end the run: the seed goes on with VOL alone. `DONE` then reads `(VOL only)`.
- An `ABORT` followed by `EARLY SAVE WARN` does not end it either: the VOL files are pushed later, by `publish`.
- A cut session is relaunched with the same command; finished steps are skipped.
- After `DONE (VOL only)`, relaunch once to retry REN **before** `publish`: a second `publish` stops because the branch exists.
- After `DONE`, run `chain.sh publish K`. Never force-push; if the branch exists already, stop and report.
- Files of a REN cell whose reads failed are still published. The log line `REN FAILED` marks them as unusable.
- Do not run `dev/scripts/fetch_test_bars.sh` in the session: the stage aborts if it finds its files.

**Session length:** about 5.5 h. The present baseline's kit took about 3 h for one cell with setup. VOL runs first,
and is read, packed and pushed to trading-results with the log before REN starts, so a session lost later keeps the cell that
decides.

## What differs from the live-rule-rerun kit

- **Two arms,** both checked line by line against the published spec of the same seed.
- **Lists and warehouse:** `live-rule-lists-2026-12-30` and `live-rule-13161`, with their own md5s.
- **RENAMED** checks that the renamed symbols are on the lists the rule gives them.
- **VOLUME FILES** checks the files behind the volume correction, because a missing one is read as "no split" without a message.
- **Build guard:** NEED adds 356342d7c (#3969), and the wiring of `true_dollar_volume` must be in the source.
- **Three comparisons** per seed in place of one, and a REN failure leaves VOL's intact.
- **Test bars:** the stage aborts if any `data.csv` sits under `trading/test_data`, where it would replace a full file.
- **Kept:** lock, image pin, R2 retry, preflight, `run_cell`, extracts, LISTWIRED, packprep, collect, publish.

## Checked by the kit's author, and not

- `sh -n` and `shellcheck -s sh -S warning` are clean, and `make_specs.sh` writes the committed specs.
- `check K` passes for K = 0..4 with the 318 lists in place. It aborts on other cash in VOL, on a volume line in REN, and on
  `true_dollar_volume false` in VOL.
- `volume_files` was run on the local bar store: 12,188 names, none without `data.csv`, 26 without `splits.csv`.
  macOS ignores case in paths, so its paths were also compared with a case-exact listing of the store: 0 of 12,188 missing.
- The warehouse was built from a verified copy of `live-rule-13158`. All its price files are unchanged; besides the manifest,
  only the builder's own `progress.sexp` and `terminal_runs.csv` differ.
- The reads after a cell, the three comparisons and `collect` were run on the old k0 cell renamed as both new ones, with the V6
  step stubbed. Trades read as identical in all three, no trades or equity file reached the public half, and LISTWIRED reported
  exactly the two placed names the rule renames, `ELGX` and `VTIQ`.
- The run order was exercised on that cell with the cells, the build and the pulls stubbed: no failure, REN failing in its
  preflight, REN failing in its cell, and VOL failing. VOL was read, collected and pushed (to a scratch repo) in the first
  three, and the run aborted in the last.
- **Not exercised:** the R2 pulls, Linux build, preflights, cells, V6, packprep and publish as edited here, `pack`, `card`, and
  `flock` (not on macOS).
- Run `check` for one seed at a time: the checks share a temporary file.
