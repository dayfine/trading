# live-rule-rerun-2026-12-28: run notes

Five cloud sessions, one per seed, each running one 26-year cell: the month-end live-rule lists on main's current defaults.
Pre-registration: `PREREG.md`. All five ran on 2026-12-28 and are valid; the reading is `RESULT.md`. The `card` step calls docker; on a Mac without it, run the same command through `dev/lib/run-in-env.sh`.

| file | what it is |
|---|---|
| `PREREG.md` | the rule, the checks and the expected result |
| `chain.sh` | the whole session: `run K`, then `publish K` |
| `make_specs.sh` | writes `specs/` and `specs.md5.txt` from the old kit's LR specs |
| `specs/lrr-LR-kK.sexp` | the five cells |
| `specs.md5.txt` | md5s of the five source specs |

The lists' md5s, the twin table, the old cells and the bar-walk table are read from `../live-rule-universe-2026-12-27/`.

## Running it

Before launch: this kit is on main, SC_SHA is a main commit that holds it, and no `results/live-rule-rerun-*` branch exists.
At launch, re-run `git diff 8eb345220..<SC_SHA> -- trading` and confirm that no strategy default besides
`index_prior_stage_from_bars` changed. Each session has `dayfine/trading-results` attached as a second source (`docs/howtos/claude_cloud_sessions.md`). `run` needs it
from the start, because the old cell is the comparison, and it aborts at the guards if the checkout is missing (`TR`, default
`../trading-results`). Before `run`, each session does a dry-run push to trading-results `main` and stops if it is refused;
that step is in the launch brief, not in the chain.

```sh
mkdir -p .sweep-output/live-rule-ab
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/live-rule-rerun-2026-12-28/chain.sh run K \
  >> .sweep-output/live-rule-ab/run.out 2>&1 < /dev/null &
```

Lines to report from `.sweep-output/live-rule-ab/chain.log`: `OLD CELL OK`, `LIVE LISTS OK`, `SPEC CHECKS OK`, `PREFLIGHT_OK`,
`RESULT lrr-LR-kK-s0`, `LISTWIRED`, `PAIR`, `V6COUNT`, `LIVE`, `MACROSERIES` (a `FAIL` is reported, not acted on),
`LIVE-RULE-RERUN kK DONE`, any `PACKPREP WARN`, any `ABORT`. A cut session is relaunched with the same command; finished steps
are skipped. After `DONE`, run `chain.sh publish K`. Never force-push; if the branch exists already, stop and report.

**Session length:** about 3 h. The five old LR cells took 2.2-2.6 h each and their preflights 5-6 minutes; setup comes on top.

## What differs from the live-rule-universe kit

- **One arm.** The yearly-list cells are not rerun, so the derivation and checks of the yearly lists are gone.
- **The old LR cell stands in as the comparison.** `OLD CELL OK` checks its trades against the md5 in this repo. V6 and LIVE
  read it from trading-results.
- **MACROSERIES replaces MACROSAME:** the macro series must equal the known flag-on series.
- **Build guard:** `index_prior_stage_from_bars` must be on. NEED adds e2778c7cf (#3917) and drops six older commits, all of them
  its ancestors. A spec that sets the flag aborts.
- **Warehouse:** the manifest's md5 must equal the old run's; before, it was only logged.
- **Kept:** data stage, lists, twin guard, lock, image pin, R2 retry, preflight, `run_cell`, extracts, LISTWIRED, packprep,
  collect, publish.

## Checked by the kit's author, and not

- `sh -n` and `shellcheck -s sh -S warning` are clean, and `make_specs.sh` reproduces the specs.
- `flags` passes, and `check K` passes for K = 0..4 with the 318 lists in place. `check` aborts on other cash, another seed, a missing
  schedule line and an edited source spec.
- The after-run checks and `collect` were run on the old k0 cell renamed as a new one, with the V6 step stubbed. The trades read as
  identical, LISTWIRED had 0 misses, and MACROSERIES failed on the flag-off series and passed on a flag-on one. No trades or
  equity file reached the public half.
- **Not exercised:** the R2 pulls, Linux build, preflight, cell, V6, packprep and publish as edited here, `pack`, `card`, and
  `flock` (not on macOS).
