# Score floor 2, BASFY quarantined on k3 / k4: run kit

`PREREG.md` beside this file is the pre-registration addendum. It amends `../score-floor-2-2026-12-01/PREREG.md`
(e74bc1681) and fixes the quarantine, the six cells, QCHECK and how the verdict uses them; nothing here changes them.
This file covers the launch and the outputs. Nothing has run yet. `chain.sh` is derived from
`../score-floor-2-2026-12-01/chain.sh`.

## Files

- `make_specs.sh` writes `specs/sf2q-{S3,F85,F86}-k{3,4}.sexp`. Each is the original `sf2-<arm>-kK` with only the 27
  schedule lists moved to `../../../.sweep-output/score-floor-2-basfy/qlists/composition/` (resolved against the
  runner's `--fixtures-root`).
- `qlists.md5.txt`: md5 of each derived list (pit-v13 list minus BASFY). `chain.sh qlists` writes the lists and checks
  them against it.
- `orig.md5.txt`: md5 of the 18 original-cell files QCHECK reads from `dayfine/trading-results`
  (`trade_audit.sexp.gz`, `trades.csv`, `equity_curve.csv` for S3, F85 and F86 on k3 and k4, checked at e0c15e9).
- `chain.sh` runs one seed per cloud session.

## Launch (one cloud session per seed, K = 3 and 4)

Both sessions run at the same SC_SHA, the main commit that merges this kit. The guards also require that HEAD's
`trading/` equals e74bc1681's, so the build is the original run's. The session needs a `dayfine/trading-results`
checkout at `../trading-results` (or `TR=<path>`) before launch: QCHECK reads the original cells from it, and `publish`
pushes to it.

```sh
git checkout <SC_SHA>
docker pull ghcr.io/dayfine/trading-ci@sha256:11be20ea9dd447c8c10f47bb5da5dabb4665faeb7483c165ba2a3dd5f3669213
mkdir -p .sweep-output/score-floor-2-basfy
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/score-floor-2-basfy-rerun-2026-12-05/chain.sh run K \
  >> .sweep-output/score-floor-2-basfy/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/score-floor-2-basfy/chain.log` for `SCORE-FLOOR-2-BASFY kK DONE` or `ABORT`. Then run
`sh dev/experiments/score-floor-2-basfy-rerun-2026-12-05/chain.sh publish K`, and the dispatcher commits
`.sweep-output/score-floor-2-basfy/results/kK/public/dev/experiments/score-floor-2-basfy-rerun-2026-12-05/results/kK/`
here.

**Session length: about 6–6.5 h** (three cells in a row). The original walls of these six cells were S3 7,452 / 7,708 s,
F85 7,318 / 7,581 s and F86 6,362 / 6,175 s (k3 / k4), which is 5.9 h and 6.0 h per seed. Add the stage (~0.15 h, more if
R2 retries), the build, three three-month preflights (~0.2–0.3 h), QCHECKs and packprep (minutes). `CELL_TIMEOUT`
(28,000 s) is 3.6× the slowest. Brief the session to keep its Monitor and heartbeat alive for 8 h.

## Image

`IMG` defaults to the original run's image by digest. The guards require its Id to be `sha256:11be20ea9dd4`: with the
source guard, that makes every cell the original run's build. If ghcr no longer serves that digest, the pull aborts.
Running on another image (for example `ghcr.io/dayfine/trading-ci:latest`) then needs `IMAGE_WAIVE="<reason>"`, on the
user's word only. QCHECK's prefix identity is then the only build check. A relaunch must run the pinned Id, as before.

## Subcommands

- Host only, no docker or network:
  - `dry-run [K]`: derives the lists, runs the spec and list checks, and prints the plan;
  - `check K`, `lists` and `qlists`;
  - `decisions AUDIT [DROP] [all|placed]`, plus `entries`, `nss` and `cascade AUDIT`.
- Need the trading-results checkout: `originals K` (fetch and verify the original cells) and `qcheck ARM K`.
- Session steps: `run K`, `stage v13`, `collect K`, `publish K`.
- Dispatcher, after publish: `pack S3|F85|F86` (seeds 3 and 4).

`run K` order:
1. lock, image pull (first launch), guards (SC_SHA, NEED, the source guard, image Id), originals, qlists and the list
   checks, spec checks;
2. build, image pin, v13 stage (pulls retried), list checks again;
3. preflight of the three arms (union 9,582, loads 9,597, ABSENT exactly the four quarantine.txt names, the floor line in
   F only);
4. **S3's cell, QCHECK S3 (hard gate), F85's cell and its QCHECK, F86's cell and its QCHECK;**
5. extracts, V6 (each F arm vs `sf2q-S3`), liveness, review-pack inputs, collect.

A relaunch resumes: finished cells, logged QCHECKs, preflights and extracts are skipped.

## What differs from the original kit

- Three arms on seeds 3 and 4; names `sf2q-*`; outputs under `.sweep-output/score-floor-2-basfy/`.
- The schedule lists are the derived BASFY-free lists (`qlists`). The spec checks require each `sf2q` spec to equal its
  original with only the list directory changed, a union of 9,582 and loads of 9,597, and no BASFY in any list.
- The udr md5 tripwire is replaced by the source guard, the image digest pin and QCHECK (PREREG addendum).
- Long tables (≥ 1,000 lines: `entries.tsv`, `cascade.tsv`, `macro_trend.sexp`) go to trading-results only. `collect`
  writes `results/kK/private-manifest.md5` (md5, line count, path) in the public half: the b08689bc2 convention, per
  seed so the two sessions do not collide.
- Kept unchanged: the SC_SHA guard, lock, R2 retry, stage, the pit-v13 list checks, preflight, `run_cell`,
  `CELL_TIMEOUT`, the extracts, V6, liveness, packprep and publish.

## Outputs

Per cell:
- **Public**, `results/kK/` here: `actual.sexp`, `summary.sexp`, `params.sexp`, `nss.tsv`, `absent.txt`, the
  `trades.csv` md5, `.rss`, the validator, V6 and `.qcheck.log` files, `chain-kK.log` and `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path:
  - `trades.csv`, `equity_curve.csv`, `open_positions.csv`, `final_prices.csv`, `splits.csv`,
    `force_liquidations.sexp`;
  - validator reports and cell logs;
  - `entries.tsv`, `cascade.tsv` and `macro_trend.sexp`;
  - the review-pack inputs.

## Checked by the kit's author, and not

- **Lint and dry run.**
  - `sh -n`, `dash -n` and `shellcheck -s sh -S warning` are clean on both scripts.
  - `make_specs.sh` reproduces the committed specs.
  - `chain.sh dry-run` passes, as do `check 3` and `check 4`.
- **The derived lists.**
  - All 27 match `qlists.md5.txt`.
  - Each list that held BASFY differs from its source by exactly BASFY's two lines; the other seven are byte copies.
  - The union is 9,582 and the loads 9,597.
- **The checks catch bad specs.** `check` aborts on a spec with one list pointed back at pit-v13 and on an S3 spec with
  a changed seed.
- **`originals 3` and `originals 4`** pass against a local clone of trading-results (e0c15e9).
- **QCHECK on the original artifacts** (S3 / F86 k3):
  - the original S3 as the "rerun" FAILs on the leak, and reports B = the 7 Fridays, Bp 2017-08-25 and Ef 2017-09-08;
  - the original S3 with BASFY renamed in its audit and trades PASSes, with Fm 2017-08-25 (a BASFY Friday) and 4,596
    equity rows, 348 closed trips and 355 entries identical;
  - the same file with one 2010 equity row changed FAILs;
  - F86 as the "rerun" of S3, with an absent quarantine symbol, FAILs: its first placed difference, 2002-05-03, has no
    BASFY cause;
  - the identity case PASSes with the whole run identical.
- **`collect`'s manifest split** was checked on stub files.
- **Not exercised:** anything that needs the cloud stage (R2, build, preflight, cells, V6, packprep, publish), and the
  local Docker, which was unresponsive.
