# Scoring axes, AKR dividend rerun (T2-k3, T2-k4, T4-k4): run kit

`PREREG.md` beside this file is the pre-registration addendum. It amends `../scoring-axes-2026-12-07/PREREG.md`
(6a2048f4a) and fixes the three rerun cells, the build guard, the tripwire, AKRCHECK and how the verdict uses them;
nothing here changes them. This file covers the launch and the outputs. Nothing has run yet. `chain.sh` is derived from
`../scoring-axes-2026-12-07/chain.sh`.

**Launch only after #3791 has merged** (issue #3790). The guards abort unless HEAD declares
`dividend_max_price_fraction`, and unless #3791's commit is the only one that touched `trading/` since the wave's
SC_SHA 328be0825. So launch soon after both this kit and #3791 are on main, before another `trading/` change lands.
If one has landed, the launch needs `SRC_ALLOW="<sha> ..."`, on the user's word only (PREREG "What changes" 3).

## Files

- `chain.sh` runs one seed per cloud session. It has no specs of its own: each cell reads the wave's
  `../scoring-axes-2026-12-07/specs/sa-<ARM>-kK.sexp` in place.
- `specs.md5.txt`: md5 of the five wave specs used (`sa-S3-k3`, `sa-T2-k3`, `sa-S3-k4`, `sa-T4-k4`, `sa-T2-k4`).
  `check` also asserts they are unchanged since 328be0825.
- `orig.md5.txt`: md5 of the wave's original `trades.csv` and `equity_curve.csv` for those five cells, in
  `dayfine/trading-results`, checked at c988d4df4 (#3790's evidence; AKRCHECK's reference; the S3 lines are the tripwire
  md5s).

## Launch (one cloud session per seed, K = 3 and 4)

Both sessions run at the same SC_SHA: the main commit at launch, which contains this kit and #3791. The session needs
a `dayfine/trading-results` checkout at `../trading-results` (or `TR=<path>`) before launch: `originals` and AKRCHECK
read the wave's cells from it, and `publish` pushes to it. Pull the image first, then detach, since a background task
dies at 2 h:

```sh
git checkout <SC_SHA>
docker pull ghcr.io/dayfine/trading-ci:latest
mkdir -p .sweep-output/scoring-axes-akr
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/scoring-axes-akr-rerun-2026-12-07/chain.sh run K \
  >> .sweep-output/scoring-axes-akr/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/scoring-axes-akr/chain.log` for these lines:
- `RESULT sa-<cell>-kK-s0` (one per finished cell);
- `TRIPWIRE MATCH`;
- `AKRCHECK sa-<ARM>-kK-s0: PASS` (or `FAIL`);
- `SCORING-AXES-AKR kK DONE`, or `ABORT`.

Then run `sh dev/experiments/scoring-axes-akr-rerun-2026-12-07/chain.sh publish K`. It pushes the private half to
`dayfine/trading-results` main, and the public half as one commit on top of SC_SHA to branch `results/scoring-axes-akr-kK`.
It never force-pushes: if the branch exists, it stops and the dispatcher decides. The dispatcher opens the results PR
from those branches.

**Session length.** Cells run one after the other, because the tripwire gates the arms. The wave's walls for these
cells were:
- S3: 7,339 s (k3) and 7,034 s (k4);
- T2: 6,680 s (k3) and 6,724 s (k4);
- T4-k4: 6,524 s.

| session | cells | cells' wall | with the rest |
|---|---|---:|---:|
| k3 | S3, T2 | 3.9 h | about 4.3–4.8 h |
| k4 | S3, T4, T2 | 5.6 h | about 6.0–6.6 h |

The rest is the stage (~0.12 h in the wave, more if R2 retries), the build (minutes, a fresh image), two or three
three-month preflights (~0.1–0.2 h), and the extracts, V6 and packprep (minutes). `CELL_TIMEOUT` (28,000 s) is 3.8× the
slowest. Brief the k3 session to keep its Monitor and heartbeat alive for 6 h and the k4 session for 8 h. A relaunch
resumes: finished cells, a logged tripwire, AKRCHECK logs, preflights and extracts are skipped.

## Image

`IMG` defaults to `ghcr.io/dayfine/trading-ci:latest`, pulled at launch. It is **not** pinned to the wave's digest
(`sha256:11be20ea9dd4`): the build changed (#3791), so the build checks are the source guard and the tripwire. As in
the wave, `IMAGE_PIN` records the Id after a session's first successful build, and a relaunch must run that Id. If the
build fails, the wave README's "Image" fallback applies unchanged (the published image plus the pinned
`dayfine/matchers` packages, `IMG=trading-ci-matchers:sa`).

## Subcommands

- Host only, no docker or network:
  - `dry-run [K]`: derives the lists, runs the spec, tripwire-md5 and list checks, and prints the plan;
  - `check K`, `lists` and `qlists`;
  - `entries`, `nss` and `cascade AUDIT`.
- Need the trading-results checkout:
  - `originals K`: verify the wave's cells of seed K against `orig.md5.txt`, fast-forwarding TR once if needed;
  - `qcheck ARM K [TRADES EQUITY]`: AKRCHECK of one rerun cell, by default from this run's `art/`.
- Session steps: `run K`, `stage v13`, `collect K` and `publish K`.
- Dispatcher, after both publishes: `pack T2|T4|S3`. It takes k0..k4 from TR: this kit's cells where it reran them, and
  the wave's otherwise. Then run `sh dev/scripts/review_pack_render.sh --site .sweep-output/scoring-axes-akr/review-<ARM>/site`.

`run K` order:
1. lock, image pull (first launch), and the guards: SC_SHA, NEED, B1–B4 and #3791 declared, the source guard, image Id;
2. originals, the list checks and qlists, the spec checks, the build, the image pin, the v13 stage (pulls retried), and
   the list checks again;
3. the preflight of each cell (three months: cash, live-size lines, the arm's line in that arm only, union 9,582,
   loads 9,597, absent exactly DNGFF, HLAN, MDFI and SYNI);
4. **S3, then TRIPWIRE (hard gate), then each arm cell followed by its AKRCHECK** (T2 on k3; T4 then T2 on k4);
5. the extracts (`entries.tsv`, `nss.tsv`, `cascade.tsv`), V6 (each arm vs S3), `LIVE`, the review-pack inputs, collect.

## What differs from the wave's kit

- **Cells:** S3 and the AKR-hit arms only. There is no E0, S3u, RC, RG or RL13, so no parts check, top-N extract,
  `RGGATE` or `RLLABEL`.
- **Specs:** read in place from the wave and checked byte for byte; no `make_specs.sh`. The lists go to the wave's qlists
  directory, `.sweep-output/scoring-axes/qlists/`, because the specs name it. Every other output goes under
  `.sweep-output/scoring-axes-akr/`.
- **Guards:**
  - NEED adds 6a2048f4a (the wave kit) and 328be0825 (the wave's SC_SHA);
  - HEAD must declare `dividend_max_price_fraction`;
  - the source guard, with the `SRC_ALLOW` escape.
- **Tripwire:** the md5s are pinned in `chain.sh` and cross-checked against the basfy kit's committed files and
  `orig.md5.txt`.
- **New:** `originals`, AKRCHECK (`qcheck`) and the `.akrcheck.log` files (public).
- **`publish`** also pushes the public half to `results/scoring-axes-akr-kK`.
- **`pack`** mixes the rerun cells with the wave's other seeds.
- **Kept unchanged:** the SC_SHA guard, lock, R2 retry, stage, qlists, the pit-v13 list checks, preflight, `run_cell`,
  `CELL_TIMEOUT`, `TRIPWIRE_WAIVE`, the extracts, V6, `LIVE`, packprep and collect.

## Outputs

Per cell:
- **Public**, on branch `results/scoring-axes-akr-kK` at `results/kK/` here, then a results PR:
  - `actual.sexp`, `summary.sexp`, `params.sexp`, `nss.tsv` and `absent.txt`;
  - the `trades.csv` md5, `.rss`, the validator and V6 logs, and `.akrcheck.log`;
  - `chain-kK.log` and `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path:
  - `trades.csv`, `equity_curve.csv`, `open_positions.csv`, `final_prices.csv`, `splits.csv` and
    `force_liquidations.sexp`;
  - validator reports and cell logs;
  - `entries.tsv`, `cascade.tsv` and `macro_trend.sexp` (1,000 lines or more);
  - the review-pack inputs.

The wave's originals are not touched (PREREG "The originals are kept").

## Checked by the kit's author, and not

- **Lint and dry run.**
  - `sh -n`, `dash -n` and `shellcheck -s sh -S warning` are clean on `chain.sh`.
  - `sh chain.sh dry-run` passes for both seeds, as do `check 3` and `check 4`. They show the derived lists matching
    `qlists.md5.txt`, the five specs matching `specs.md5.txt` and 328be0825, and the S3 relations (udr minus BASFY,
    equal to sf2q-S3). They also show each arm equal to S3 plus its line, and the tripwire md5 agreeing in all three
    places.
  - `check` aborts when a wave spec is changed by one byte. `check 2` is refused.
- **`originals 3` and `originals 4`** pass against a local clone of trading-results (c988d4df4).
- **AKRCHECK on the original artifacts.** For each of T2-k3, T4-k4 and T2-k4:
  - the original as its own "rerun" FAILs on the AKR dividend ($8.42M / $6.86M / $7.46M), with the prefix identical;
  - a "fixed" copy PASSes. It has AKR's dividends set to 0, AKR's exit date moved, the quantity of every trip entered
    on or after 2005-06-28 changed, and every equity row from the cut on rescaled;
  - that copy FAILs with one 2003 equity row changed, with one pre-cut closed trip's P&L changed, and with AKR's
    dividends at $114.70 (the true 0.173 × 663);
  - the prefix compared 77 / 84 / 79 entries, 66 / 73 / 70 closed trips and 1,431 equity rows.
- **AKRCHECK on a wrong cell.** `sa-S3-k3` given as the rerun of T2-k3 FAILs: 154 entries differ before the cut and it
  has no AKR trade. `qcheck T4 3` is refused, since that cell is not a rerun.
- **The source guard** was run in a throwaway git repository:
  - no "(#3791)" commit aborts;
  - the fix alone passes, and so does the fix plus a commit outside `trading/`;
  - another `trading/` commit aborts, and passes when `SRC_ALLOW` names it.
- **Not exercised:** anything that needs #3791 on main or the cloud stage (guards on the real history, R2, build,
  preflight, cells, V6, packprep, collect, publish), and `flock` (not on macOS).
