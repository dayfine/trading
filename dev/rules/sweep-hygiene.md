# Sweep hygiene — operational rules for multi-hour BO / random / tuner runs

> **Since #3843 (2026-12-16) local builds run natively** (`dev/lib/env_mode.sh`) and the Docker disk image was
> deleted. `launch_sweep.sh` and `sweep_disk_watcher.sh` are still docker-only: a local Bayesian sweep needs
> `TRADING_ENV=docker` and a recreated container, or runs in a cloud session. The checks below describe that
> docker path.

Today's session (2026-05-23/24) lost ~16 hours of sweep wall-time
across five attempts (v1/v2/v3/v4/v5) to a combination of jj-tree-state
issues, Docker.raw runaway growth, and host disk exhaustion. Each
crash mode is well-understood; this file is the operational checklist
that prevents recurrence.

Pairs with:
- `dev/plans/safe-sweep-infrastructure-2026-05-24.md` (the structural
  changes — bind-mount, disk-watcher, checkpoint resume).
- `memory/feedback_jj_restore_killed_sweep.md`
- `memory/feedback_worktree_disk_kills_docker.md`
- `memory/feedback_clean_worktrees_during_session.md`

## Pre-launch checklist

Before launching any sweep that will run > 1 hour:

- [ ] **Host disk free > 50 GB** — `df -h /`. If less, clean first.
- [ ] **`Docker.raw` < 30 GB** — `du -sh ~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw`. If more, recompact via Docker Desktop Settings → Resources → Apply & restart.
- [ ] **No other agent dispatches active** in this session. QC / feat-agents and sweeps cannot share the container — they fight for writable-layer space. Either pause one or run in separate sessions.
- [ ] **`/tmp/sweeps/` is bind-mounted to host** — verify with `docker inspect trading-1-dev | grep -A1 '/tmp/sweeps'`. If not bind-mounted, recreate the container via `.devcontainer/setup.sh rebuild && .devcontainer/setup.sh start`.
- [ ] **No locked worktrees > 24h old** — `ls -lt .claude/worktrees/` and remove any whose owning agent has long since completed.

## Pinning the worktree isolates the CODE, not the INPUTS (2026-08-20)

A pinned worktree protects what the chain *builds*. It does nothing for what
the chain *reads* if the script resolves inputs through the parent tree:

```sh
SPECS_HOST="$REPO/dev/experiments/<exp>/specs"    # parent path — NOT pinned
docker cp "$SPECS_HOST/<arm>.sexp" $C:$d/
```

On 2026-08-20 the broad-5y chain ran salt 0 fine, then a `jj new main@origin`
in the parent workspace (to start an unrelated docs commit) moved `@` off the
branch holding the specs. Salts 1 and 2 died **1 second** apart with
`lstat .../specs: no such file or directory`. The build was pinned and healthy
throughout; only the inputs vanished. ~35 min of run time lost.

Two rules:

- **Stage inputs outside any VCS tree before launching** — copy specs to
  `/tmp/<exp>-run/specs` and point the chain there. Then no jj/git operation
  anywhere can reach them.
- **"No concurrent jj ops" still applies** (below), and it applies to the
  *interactive* session too. A pinned worktree is not a licence to resume
  normal VCS work in the parent while a chain is live.

Diagnostic note: a 1-second cell is **not** an OOM. OOM takes time and leaves
an empty child log after real work. An instant failure is a missing input or a
bad argument — read the launch log's stderr before reaching for the OOM
explanation the chain's own message suggests.

## A metric glob must be scoped to ONE arm (2026-08-20)

Concurrent arms share a single timestamped output root with a subdir per arm,
so this spans both:

```sh
out=$(grep 'Output root' $WORK/$tag.log | tail -1 | sed 's/.*: //')
m=$(grep -hoE 'total_return_pct ...' ${out}/*/actual.sexp)     # WRONG
m=$(grep -hoE 'total_return_pct ...' ${out}/<scenario>/actual.sexp)   # right
```

The arm that finishes **second** gets a summary line carrying **both arms'
metrics concatenated**, which reads as one plausible result. Found in three of
four chains (26y rt #2433, 5y sp500 rt #2436, broad-5y); absent only where arms
ran sequentially (#2438).

**It corrupted no conclusion** — every affected record was verified
digit-for-digit against its per-arm `actual.sexp`. The reason is worth stating
because it is the actual control: **each experiment commits
`results/s<N>-<arm>-actual.sexp` and the writeups were built from those files,
not from the log line.** Artifact discipline absorbed a bug that review missed.

Readability also depended on two orderings cooperating — the clean line belongs
to whichever arm finishes first, and the contaminated line leads with whichever
arm sorts first alphabetically (`00-core` < `02-rangetop`). Rename the arms and
the leading numbers silently belong to the wrong one.

Tripwire for any results file:

```sh
awk '{n=gsub(/total_return_pct/,"&"); if(n>1) print FILENAME": "n" per line"}' <file>
```

## Pinned-worktree builds (mandatory since 2026-07-27)

Chain scripts MUST NOT build or run from the parent working copy. The
2026-07-26 leverage-dawn surface ran from the parent tree while that
workspace was mutated mid-run (picks commits, jj snapshots, git-head
import) — baseline folds 000-008 came out silently wrong and
irreproducible (issue #2108). The "no concurrent jj ops" rule below was
violated precisely because the run and the interactive session shared
one tree.

Required pattern:

```bash
# On the HOST, before launching the chain:
SHA=$(git rev-parse --short origin/main)   # or the pinned run commit
git worktree add --detach .claude/worktrees/sweep-<name> "$SHA"
# The chain script then cds into the WORKTREE's trading/, exports
# TRADING_DATA_DIR=<worktree>/trading/test_data, builds there, runs there.
# After the sweep completes and results are archived:
git worktree remove --force .claude/worktrees/sweep-<name>
```

Chain-preamble invariants (in addition to the flock + disk guard):

- Log `HEAD=$(git rev-parse --short HEAD)` **of the run tree** (the
  worktree, not the parent) — a parent-tree HEAD label is meaningless
  when jj's working copy tracks a different commit than git HEAD (the
  07-26 chain logged `HEAD=96c4c5ff8` while the files on disk were a
  different tree).
- Abort if the run tree is dirty: `[ -z "$(git status --porcelain)" ]`.
- The worktree lives under `.claude/worktrees/` (repo-local) so the
  container sees it; `/tmp` paths are host-only per
  `dev/rules/worktree-isolation.md`.

With a pinned worktree, parent-workspace jj/git activity during the
sweep is no longer fatal — but the "no concurrent jj ops" rule below
still applies to any sweep whose output path lives near the parent tree.

## During-sweep rules

- **Sweep output path:** ALWAYS launch with `--out-dir /tmp/sweeps/<sweep-name>` (matches the bind-mount). NEVER use a repo-relative output path — gitignore alone won't protect against jj-tree-state issues per `feedback_jj_restore_killed_sweep.md`.
- **`df -h /` check every 2 hours.** Hard threshold: if host free < 20 GB OR `Docker.raw` actual > 50 GB, abort the sweep manually before it crashes the daemon. `kill -TERM <pid>` is the graceful path (lets the BO runner write a final checkpoint).
- **No concurrent jj ops** on the parent workspace once the sweep is writing. Specifically: no `jj new`, `jj rebase`, `jj restore`, `jj git fetch + abandon`. Each of these can transiently change the working-tree shape, and if the sweep's output path is anywhere near a tree boundary, the file can disappear.
- **No concurrent agent dispatches** in this session. QC agents do `jj edit` on PR branches — that touches the shared `.jj/repo/`. See `memory/feedback_qc_agents_need_worktree_isolation.md`; this is a non-zero risk vector even with `isolation: "worktree"`.

## After each dispatched agent (sweep-active sessions)

- **`rm -rf .claude/worktrees/<agent-id>/` immediately** after task-notification confirms agent completion — DON'T batch. Single agent worktrees with `dune build` artifacts are 5-8 GB each. Three of them = 15-24 GB of writable-layer growth that compounds with sweep snapshot churn.
- Per `memory/feedback_clean_worktrees_during_session.md`.

## ENOSPC recovery sequence

If `ENOSPC: no space left on device` errors appear in tool output:

1. **STOP** — every command writes to a tool-output file; ENOSPC means the harness can't write that file. You're effectively dead in the water.
2. Ask the user to manually free disk: `rm -rf /private/tmp/claude-501/*/*/tasks/*.output` (frees enough to make tools work again).
3. Once tools work, identify the hog: `df -h /; du -sh ~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw`.
4. **Don't relaunch the sweep until the hog is mitigated.** Today's pattern was: free disk → relaunch → fill back up → ENOSPC again. Address the source, not the symptom.

## Per-sweep launch incantation

The canonical safe form (post-bind-mount + post-cap):

```bash
SWEEP_NAME="11knob-v6-random"  # always increment
docker exec -d trading-1-dev bash -c \
  "mkdir -p /tmp/sweeps/${SWEEP_NAME} && \
   cd /workspaces/trading-1/trading && eval \$(opam env) && \
   nohup dune exec --no-build trading/backtest/tuner/bin/bayesian_runner.exe -- \
     --spec <path-to-spec> \
     --walk-forward-spec <path-to-wf-spec> \
     --baseline-aggregate <path-to-aggregate> \
     --out-dir /tmp/sweeps/${SWEEP_NAME} \
     --parallel 4 \
     > /tmp/sweeps/${SWEEP_NAME}.log 2>&1 &"
```

Key invariants in this incantation:
- `--out-dir /tmp/sweeps/<name>` (uses the bind-mount → host disk)
- `nohup ... &` (sweep survives container restart? no — but survives Claude Code session exit; see § *Post-launch monitoring*)
- `2>&1` (stderr captured for crash diagnosis)

## Post-launch monitoring

- The sweep PID lives inside the container. `docker exec trading-1-dev ps -o etime= -p <pid>` for wall time.
- BO checkpoint at `/tmp/sweeps/<name>/bo_checkpoint.sexp` (visible on host at `$PROJECT_ROOT/.sweep-output/<name>/bo_checkpoint.sexp` via the bind-mount).
- Per-iter scores: `grep -E 'metric ' /tmp/sweeps/<name>/bo_checkpoint.sexp | awk '{print $2}' | tr -d ')' | sort -g`.
- Container can be restarted (`docker restart trading-1-dev`) without losing the bind-mounted output — but the running sweep process inside dies. Only restart the container if necessary; the sweep does NOT resume from checkpoint today (see `memory/project_bayesian_sweep_checkpoint_needed.md`).

## Chains that publish (2026-11-15)

A chain that ends in committed results splits `collect` from `publish`, so the
public/private line is drawn once, in code, not by hand at PR time.

- **Mark-free outputs** (counts, fractions, ride %, symbols, dates) go to the
  public experiment branch of `dayfine/trading`.
- **Price-bearing files** (`trades.csv`, `equity_curve.csv`,
  `open_positions.csv`, row-level outcome tables) go to the private
  `dayfine/trading-results`, at the same path, under the EODHD terms
  (`memory/project_eodhd_terms_private_bucket.md`).
- **Reference implementation:** `dev/experiments/gate-funnel-2026-11-15/chain.sh`
  with `run` / `read` / `collect` / `publish`, `TR=../trading-results`, and a
  push check against `TR` at start, so a missing credential shows up before the
  cell runs, not after.
- **Claude cloud session:** run `docker info` before BUILD; if the daemon is
  down, start `dockerd` and re-check. Log the cause on every ABORT, not just
  "BUILD failed".

Why: the gate-funnel's first cloud launch (2026-11-15) aborted at BUILD within
the same second because `dockerd` was not running. The public log gave no cause,
and the session restarted it by hand.

## Acceptance — these rules apply when

- A sweep is expected to take > 1 hour wall-time, OR
- A sweep writes anywhere under `/tmp/` inside the container at any sustained rate, OR
- Any concurrent agent dispatch is active.

For short ad-hoc backtests (< 30 min, single scenario), the bind-mount
is still nice-to-have but the operational discipline above is overkill.
