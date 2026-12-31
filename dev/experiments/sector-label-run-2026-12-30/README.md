# sector-label-run-2026-12-30: run notes

Five cloud sessions, one per seed, each running one 26-year cell: the baseline on month-end lists whose blank sector labels are filled by
one rule (LAB). Pre-registration: `PREREG.md`. Issue #3964. Not run yet.

| file | what it is |
|---|---|
| `PREREG.md` | the rule, the checks and what is known beforehand |
| `chain.sh` | the whole session: `run K`, then `publish K` |
| `make_specs.sh` | writes `specs/` and `specs.md5.txt` from the baseline's specs |
| `specs/slr-LAB-kK.sexp` | the five cells |
| `specs.md5.txt` | md5s of the five source specs |
| `lists.md5.txt` | md5s of the 318 lists, which are private |
| `coverage.tsv` | per list: entries and blank labels before and after, labels filled, property companies dropped (no names) |

The lists are the baseline's, passed through `../forward-track-2026-12-13/label_lists.sh` (#3976). The label table is private.
The twin table is read from `../live-rule-universe-2026-12-27/`, the comparison cells from `../symbol-change-rerun-2026-12-30/` and
trading-results.

## Running it

Before launch: this kit is on main, SC_SHA is a main commit that holds it, and no `results/sector-label-run-*` branch exists. Re-run
`git diff 1c9369011..<SC_SHA> -- trading` and confirm that no strategy code changed. Each session has `dayfine/trading-results` attached as a
second source (`docs/howtos/claude_cloud_sessions.md`); `run` aborts at the guards without it (`TR`, default `../trading-results`).
Before `run`, each session does a dry-run push to trading-results `main` and stops if it is refused; that step is in the launch brief,
not in the chain.

```sh
mkdir -p .sweep-output/live-rule-ab
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/sector-label-run-2026-12-30/chain.sh run K \
  >> .sweep-output/live-rule-ab/run.out 2>&1 < /dev/null &
```

Lines to report from `.sweep-output/live-rule-ab/chain.log`: `OLD CELL OK`, `LIVE LISTS OK`, `RENAMED OK`, `SPEC CHECKS OK`,
`VOLUME FILES OK`, `PREFLIGHT_OK`, `RESULT`, `LISTWIRED`, `V6COUNT`, `MACROSERIES` (a `FAIL` is reported, not acted on), `PAIR`, `LIVE`,
`PUBLISH`, `SECTOR-LABEL-RUN kK DONE`, any `PACKPREP WARN`, `EARLY SAVE WARN`, `ABORT`.

- An `ABORT` followed by `EARLY SAVE WARN` does not end the run: the private files are pushed later, by `publish`.
- A cut session is relaunched with the same command; finished steps are skipped.
- After `DONE`, run `chain.sh publish K`. Never force-push; if the branch exists already, stop and report.
- Do not run `dev/scripts/fetch_test_bars.sh` in the session: the stage aborts if it finds its files.

**Session length:** 2 to 3 h with setup; the baseline cells of k0-k4 took 1.2 to 1.5 h each.

## What differs from the symbol-change-rerun kit

- **One arm** in place of two, so there is one comparison per seed and no second-arm failure path.
- **Specs** are the baseline's below the name and description, with no override added.
- **Lists:** `live-rule-lists-2026-12-30-labels`, with their own md5s and name counts (12,024 on the lists, 12,039 loaded).
- **Kept:** everything else, including the warehouse and its md5.

## Checked by the kit's author, and not

- `sh -n` and `shellcheck -s sh -S warning` are clean, and `make_specs.sh` writes the committed specs.
- `check K` passes for K = 0..4 with the 318 lists in place. It aborts on the baseline's own lists, and on `true_dollar_volume false`.
- The lists were compared entry by entry with the baseline's: the only differences in names and labels are filled blanks that match the label
  table, and dropped entries that were blank and are Real Estate in it. The list count and `weight` follow from the drops. The uploaded copy was verified against the local one.
- `volume_files` was run on the local bar store: 12,024 names, none without `data.csv`, 26 without `splits.csv`.
- The reads after a cell and `collect` were run on the baseline's k0 cell renamed, with the V6 step stubbed: trades identical, no trades or
  equity file in the public half, and LISTWIRED fails as it should, on 9 placed names.
- **Not exercised:** the R2 pulls, Linux build, preflight, cell, V6, packprep and publish as edited here, `pack`, `card`, and `flock` (not on
  macOS).
- Run `check` for one seed at a time: the checks share a temporary file.
