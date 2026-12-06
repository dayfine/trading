# Scoring axes (E1 RS label, E2 score tiers, E0 score-part log): run kit

The pre-registration is `PREREG.md` beside this file; it fixes the cells, the tripwire, liveness, the measures and the
decision rules, and nothing here changes them. This file covers how the run is launched and where its outputs go.
Nothing has run yet. `chain.sh` is derived from `../score-floor-2-2026-12-01/chain.sh`, with the BASFY-free lists of
`../score-floor-2-basfy-rerun-2026-12-05/`.

**Launch only after #3784, #3785, #3786 and #3787 have merged** (B1–B4 of `dev/plans/scoring-axes-2026-12-06.md`). The
guards abort unless HEAD declares `w_positive_rs_flat`, `score_tier_edges`, `rs_trend_lookback` and the B1 score parts.

## Files

- `make_specs.sh` writes the 33 specs in `specs/`:
  - `sa-{S3,RC,RG,RL13,T4,T2}-k{0..4}.sexp` (30): S3 is `udr-S3-kK` below its header with every schedule list moved to
    `../../../.sweep-output/scoring-axes/qlists/composition/` (the same list minus BASFY, resolved against the runner's
    `--fixtures-root`); each arm is S3 plus its override line(s) after the last override.
  - `sa-E0-k0.sexp`: `udr-S3-k0` unchanged, run with `--emit-candidates` (E0, and k0's tripwire).
  - `sa-S3u-k{1,2}.sexp`: `udr-S3-kK` unchanged (the tripwire of k1 and k2).
- `chain.sh` runs one seed per cloud session.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run at the same SC_SHA: the main commit at launch, which contains this kit and #3786 and #3787 (named
in the launch brief). A session whose HEAD is not SC_SHA, or whose SC_SHA is not on `origin/main`, aborts in
the guards. The session needs a `dayfine/trading-results` checkout at `../trading-results` (or `TR=<path>`) for
`publish`. Pull the image first, then detach, since a background task dies at 2 h:

```sh
git checkout <SC_SHA>
docker pull ghcr.io/dayfine/trading-ci:latest
mkdir -p .sweep-output/scoring-axes
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/scoring-axes-2026-12-07/chain.sh run K \
  >> .sweep-output/scoring-axes/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/scoring-axes/chain.log` for `RESULT sa-<cell>-kK-s0` lines (one per finished cell),
`TRIPWIRE MATCH`, and `SCORING-AXES kK DONE` or `ABORT`. Then
`sh dev/experiments/scoring-axes-2026-12-07/chain.sh publish K` pushes the private half to `dayfine/trading-results`,
and the dispatcher commits `.sweep-output/scoring-axes/results/kK/public/dev/experiments/scoring-axes-2026-12-07/results/kK/`
here.

The five sessions can also be started by RemoteTrigger / cloud scheduled tasks, one per seed, each with the block above
as its brief and the same SC_SHA.

**Session length.** Cells run one after the other, because the tripwire gates the rest:

| seed | cells | estimate |
|---|---|---|
| k0 | E0, S3, RC, RG, RL13, T4, T2 | about 12.5–16.5 h (E0 2–2.5 h) |
| k1, k2 | S3u, S3, RC, RG, RL13, T4, T2 | about 12–16 h |
| k3, k4 | S3, RC, RG, RL13, T4, T2 | about 10.5–14 h |

The first score-floor run's S3 cells took 6,309–8,304 s and score-floor-2's 6,518–7,826 s (1.75–2.3 h each); add the stage (~0.15 h, more if R2 retries), the
build, the preflights (~0.5 h) and the review-pack inputs (minutes). `CELL_TIMEOUT` (28,000 s per cell) is 3.4× the
slowest cell seen; the script has no session-wide limit. Brief each session to keep its Monitor and heartbeat alive for
17 h. A relaunch resumes: finished cells, a logged tripwire, preflights and extracts are skipped.

## Image

As in score-floor-2: `chain.sh run` pulls `$IMG` on a first launch (`PULL=0`, or an image name without a registry
path, skips the pull) and writes `IMAGE_PIN <name> <digest> <Id>` after the first successful build. A relaunch must run
the pinned Id whatever `IMG` is called. If the build fails (`ABORT: build failed`, see
`.sweep-output/scoring-axes/work/build.log`), the fallback is the published image plus the pinned `dayfine/matchers`
packages:

```sh
docker run --name sa-matchers --user 0 -e HOME=/home/opam -v "$PWD:/w" -w /w ghcr.io/dayfine/trading-ci:latest \
  bash -c 'eval $(opam env) && sh .devcontainer/pin_matchers.sh'
docker commit sa-matchers trading-ci-matchers:sa && docker rm sa-matchers
IMG=trading-ci-matchers:sa SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/scoring-axes-2026-12-07/chain.sh run K \
  >> .sweep-output/scoring-axes/run.out 2>&1 < /dev/null &
```

## Subcommands

- Host only, no docker or network: `dry-run [K]` (derives the lists, runs the spec and list checks, prints the plan),
  `check K`, `lists`, `qlists`; the extracts `entries`, `nss`, `cascade AUDIT` and `parts`, `topn CANDIDATES`.
- Session steps: `run K`, `stage v13`, `collect K`, `publish K`.
- Dispatcher, after publish: `pack S3|RC|RG|RL13|T4|T2`, then
  `sh dev/scripts/review_pack_render.sh --site .sweep-output/scoring-axes/review-<ARM>/site`. The pack is looked at
  (`dev/rules/backtest-result-review.md`) before the read is written.

`run K` order:
1. lock, image pull (first launch), guards (SC_SHA, NEED, B1–B4 declared, image Id);
2. list checks and qlists, spec checks, build, image pin, v13 stage (pulls retried), list checks again;
3. preflight of every cell (three months: params carry the cash, the live-size lines and the arm's lines in that arm
   only; union, loads and the four absent names; E0 with `--emit-candidates` and the parts check);
4. **the tripwire cell, TRIPWIRE (hard gate), then S3, then RC, RG, RL13, T4, T2**; on k0, E0's parts check (hard gate),
   top-N extract and gzipped candidate log right after its tripwire;
5. extracts (`entries.tsv` with an `rs_trend` column, `nss.tsv`, `cascade.tsv`), V6 (each arm vs S3), `LIVE`,
   `RGGATE`, `RLLABEL`, review-pack inputs, collect.

## What differs from the score-floor-2 kit

- Cells: a tripwire cell first (E0 on k0, S3u on k1 / k2, S3 itself on k3 / k4), then S3, then five arms; five V6 pairs;
  names `sa-*`; outputs under `.sweep-output/scoring-axes/`.
- The control and the arms read the BASFY-free lists (#3775 open), derived as the basfy kit derives them and checked
  against its committed `qlists.md5.txt`. The tripwire md5 is udr-S3's on k0–k2 (the tripwire cells read the pit-v13
  lists unchanged) and the basfy rerun's sf2q-S3 on k3 / k4.
- Guards: NEED adds e74bc1681, 2983bfa89 and aa53870a1; HEAD must declare the four B1–B4 fields.
- E0: `--emit-candidates` on that cell, the parts check, `topn.tsv`, `candidates.sexp.gz` (split into 95 MB parts if
  larger; `cat` the parts to rebuild).
- Liveness adds the RG gate proxy and the RL13 label check (PREREG "Liveness").
- Collect sends public files of 1,000 lines or more to the private half and lists them in `results/kK/private-manifest.md5`
  (the b08689bc2 convention, as the basfy kit).
- Kept: the SC_SHA guard, lock, image pull and pin, the stage and its R2 retry, the pit-v13 list checks, preflight,
  `run_cell`, `CELL_TIMEOUT`, `TRIPWIRE_WAIVE`, the entries / nss / cascade extracts, V6, `LIVE` (≥ 30), packprep,
  publish.

## Outputs

Per cell:
- **Public**, `results/kK/` here: `actual.sexp`, `summary.sexp`, `params.sexp`, `nss.tsv`, `absent.txt`, the
  `trades.csv` md5, `.rss`, the validator and V6 logs, E0's `.parts.log`, `chain-kK.log` and `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path:
  - `trades.csv`, `equity_curve.csv`, `open_positions.csv`, `final_prices.csv`, `splits.csv`,
    `force_liquidations.sexp`;
  - validator reports and cell logs;
  - `entries.tsv`, `cascade.tsv` and `macro_trend.sexp` (1,000 lines or more);
  - E0's `topn.tsv` and `candidates.sexp.gz`;
  - the review-pack inputs (`trade_audit_report.md/.html`, `trade_audit.sexp.gz`).
- Not kept: `trade_audit.sexp` and `candidates.sexp` uncompressed.

## Checked by the kit's author, and not

- `sh -n`, `dash -n` and `shellcheck -s sh -S warning` are clean on both scripts; `make_specs.sh` reproduces the
  committed specs.
- `sh chain.sh dry-run` passes (all five seeds), as do `check 0` … `check 4`. The derived lists match the basfy kit's
  `qlists.md5.txt` (20 lists had BASFY, 7 copied). `sa-S3-k3` / `k4` equal `sf2q-S3-k3` / `k4` below the list
  directory; `sa-S3u-k1` / `k2` and `sa-E0-k0` equal `udr-S3-kK` below the header.
- `check` aborts on an RC spec with `(15)` in place of `(20)`, an S3 spec with a changed seed, a T4 spec with one list
  pointed back at pit-v13, an RG spec with an extra override, an E0 spec with an arm line, and an RL13 spec with its
  line moved before the hold line.
- The preflight's params pattern on score-floor-2's committed `params.sexp`: S3 matches with no arm line, a copy with
  the RG lines appended matches RG and not RL13.
- `entries` on a real audit (the basfy rerun's sf2q-S3 k3): 8 columns on every row, `rs_trend` filled on 698 of 700
  placed longs. `first_diff_date`, `rg_gate` and `rl_label` on that extract and a perturbed copy give the expected
  counts.
- `parts` and `topn` on a hand-written `candidates.sexp` in the #3786 shape (quoted and bare labels, a negative part, a
  cap shadow, a skipped walk): PASS; a changed part and a removed part list each FAIL.
- Not exercised: anything needing the cloud stage or the four PRs' build (R2, build, preflight, cells, a real
  `candidates.sexp`, V6, packprep, publish), and `flock` (not on macOS).
