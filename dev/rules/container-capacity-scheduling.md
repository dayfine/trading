# Container capacity scheduling — keeping the pipe full without killing the runs

> **Since #3843 (2026-12-16) local builds run natively** on the host (`dev/lib/env_mode.sh`), so the shared
> resource is the Mac itself: no VM cap, but host RAM and swap (the Mac runs near its swap limit). The container
> figures below apply in docker mode (`TRADING_ENV=docker`); the scheduling rules (waves of at most 3, no QC
> beside a multi-hour run) still hold natively.

`trading-1-dev` is a **fixed, shared 5 GB / 6-CPU resource** (7.75 GB / 10 CPUs until 2026-11-08, when
backtests moved to cloud sessions by default, `docs/howtos/claude_cloud_sessions.md`; a 26y or other
long run goes to the cloud, and runs locally only after raising the VM back). Every kind of
work in this repo draws on it differently, and the failure mode is silent: an
OOM-killed backtest child writes no exception, no `Killed` line, no stack — the
scenario just reports `FAIL (scenario crashed or did not write actual.sexp)` and
an empty log. Observed 2026-08-12: six concurrent agents linking OCaml binaries
pushed the container to 5.6/7.75 GB and killed a 26y run **1h53m in**, with the
only evidence being a `<no result>` in the chain log.

This file is the scheduling discipline. It is the throughput counterpart to
`dev/rules/sweep-hygiene.md` (which says what not to do during a sweep) — this one says
what to *run* when, so the session neither idles nor thrashes.

## The three work classes

| class | container cost | can run concurrently? |
|---|---|---|
| **Backtest / sweep** — `scenario_runner`, `panel_runner`, tuner | **~2.2-2.4 GB** by `docker stats` for a 26y top-3000 run; 1 core per `--parallel` unit; hours | **One at a time.** Two 26y workers do not fit. |
| **Agent (QC / feat / harness)** — dune build + runtest in its own worktree | ~1-2 GB while linking, bursty, all cores; 5-8 GB disk per worktree | **Cap 3.** Each is a full OCaml link. |
| **Dispatcher-side work** — `gh`, `jj`, `git`, reading logs, writing docs/memory | ~0 | **Unlimited.** Always safe. |

The rule that follows from the table: **a long backtest and an agent wave are
mutually exclusive; dispatcher-side work is free and should fill every gap.**

## GHA runner — memory-bound, not the local Cap 3

The table above is calibrated to `trading-1-dev`, the **local** devcontainer
(5 GB / 6 CPUs). The **GHA runner** is a different, tighter resource:
**15 GB total** (`free -g`), and it is **memory-bound, not core-bound** — the
"Cap 3" agent ceiling above does not transfer to it as-is.

Measured 2026-09-13, GHA run 34757914354: two QC agents were dispatched
concurrently, each running a full OCaml `dune build`/`dune runtest`, and one
was **OOM-killed (exit 137)**. Its verdict came back `NEEDS_REWORK` — but the
finding was entirely about scheduling, not the code: CI was green on the same
SHA, and the reviewer's own writeup recommended "retry in a fresh environment
with adequate memory." A resource-contention artifact was read as a code
defect.

| on the GHA runner | cap |
|---|---|
| concurrent agents (QC / feat / harness), dispatched | 3 |
| concurrent `dune build` / `dune runtest` in flight, of any kind | **1** |

The build cap is the binding one, and it is smaller than the agent cap: **an
agent that is not currently running `dune` does not consume it**, so up to 3
agents can be dispatched concurrently as long as no two of them are compiling
OCaml at the same instant. Two simultaneous full links is enough to trip the
OOM on this runner's 15 GB ceiling.

An OOM here behaves exactly as documented in "Diagnosing an OOM kill" below:
no exception, no stack, no `Killed` line — just a verdict or a result that
reads like a real finding. Absence of an error message is evidence *for* OOM
under memory pressure here too, not evidence the review or run was sound.

## QC outranks backtests (user directive, 2026-08-18)

**An open PR waiting on QC is scheduled BEFORE any backtest.** When the two
compete for the container, QC wins — including killing or deferring a run
already in flight if that is what frees the machine.

Why this ordering, even though a backtest looks like the more productive use:

- A queued QC gate blocks a **merge**, which blocks every branch that would
  build on it. A deferred backtest blocks only itself.
- QC is **bounded** (minutes); a backtest is **unbounded** (hours). The
  backtest waiting on QC costs far less total latency than QC waiting on the
  backtest.
- Backtests are **relaunch-resumable** — the spec is committed and the run is
  reproducible. A PR sitting unreviewed is pure dead time, and it accumulates:
  `.claude/rules/pr-gate-loop.md` opens with a session that found **eight** unreviewed PRs.

**Pre-flight, before launching anything long:**

```sh
sh dev/scripts/pr_gate_status.sh
```

If any PR reads `dispatch qc-structural` or `dispatch qc-behavioral`, run that
wave first. Do not start a multi-hour run "while QC is pending" on the grounds
that the container looks free — it is not free, it is committed.

Observed 2026-08-18: four CI-green PRs sat idle behind a tiebreak backtest that
was itself testing a baseline about to be retired. The backtest was killed, the
QC wave ran, all four merged, and nothing was lost — which is the general shape
of this trade. The wave also produced four corrections to the durable record
that CI could not have caught, including a README that would have sent the next
session on a 1.5-hour confounded run.

## Scheduling rules

0. **QC first.** See above — an open PR awaiting QC preempts any backtest, in
   flight or planned.
1. **Never dispatch agents while a multi-hour backtest is running.** Not "few
   agents" — none. A 26y run holds ~2.2-2.4 GB for hours; three linking agents
   spike past what remains. If a backtest is live and PR work is queued, either
   (a) let the backtest finish, or (b) decide the backtest is lower value, stop
   it *cleanly*, and record what was lost. Do not run both and hope.
2. **Cap concurrent agents at 3** when no backtest is running. Beyond that they
   contend on cores and on the dune lock, and per-agent wall time grows faster
   than throughput does — a 26y run slowed from 2h17m to 4h07m purely from
   agent contention on 2026-08-12.
3. **Batch by phase, not by PR.** Dispatch all the structural reviews together,
   collect, then all the behavioral ones. Mixed waves leave the container busy
   with a long tail while the dispatcher waits on one straggler.
4. **Fill agent-wait time with dispatcher-side work** — merges, memory updates,
   status/handoff docs, reading ledger entries, planning the next wave, writing
   specs for runs that will launch later. There is no reason to idle while
   agents run; there is every reason not to start a fourth agent.
5. **Check before launching anything long:**
   ```sh
   docker stats --no-stream --format 'mem={{.MemUsage}} cpu={{.CPUPerc}}' trading-1-dev
   ```
   A 26y run needs ≥4 GB headroom. If mem is above ~3.5 GB used, something else
   is live — find it before launching.
6. **Long runs go in a pinned worktree, detached, with a file log**
   (`dev/rules/sweep-hygiene.md`), so a dispatcher-side mistake cannot kill them and a
   session boundary cannot orphan them.

### ⚠ Measure with `docker stats`, not per-process RSS

Measured on the 2026-08-13 cell-09 run: `docker stats` sat at **2.2-2.4 GB** for
the whole leg, while a per-process peak-RSS sampler logged **10,460 MB** — which
is impossible as anonymous memory against a 7.75 GB container.

The gap is the **columnar mmap'd snapshot warehouse**
(`project_snapshot_format_v2`): mapped file pages count toward RSS but are
evictable, so RSS overstates the true footprint several-fold for anything that
opens the warehouse. Two operational consequences:

- An **RSS-based capacity guard would refuse to launch** on a container with
  plenty of room. Guard on `docker stats MemUsage`.
- An **RSS-based post-mortem would misattribute an OOM** — a 10 GB peak-RSS line
  in a log is not evidence the process was near the limit.

### ⚠ Pre-#2553 kill-report RSS figures are suspect on failing cells

`dev/scripts/golden_sp500_postsubmit.sh` reported peak RSS via
`rss_value=$(tr -d '\n' <"$rss_path")`, which strips ALL newlines from GNU
`/usr/bin/time`'s output file. On a zero-exit cell that file is just the
`%M` value and this is harmless; on a **non-zero-exit cell**, GNU time
additionally writes a leading status line ("Command exited with non-zero
status 1"), and stripping newlines fuses the trailing status digit onto the
RSS digits — e.g. a real `745192` kB reads as `1745192`, off by ~1 GB — and
only on **FAILING** cells, exactly when someone is reading the number to
diagnose a kill. Fixed in #2553 by parsing the file's last line instead of
stripping all newlines.

**#2559 (2026-08-27): the same bug was independently present in FIVE sibling
scripts** — `#2553` fixed only `golden_sp500_postsubmit.sh`; the identical
`rss_value=$(tr -d '\n' <"$rss_path")` line was still live in
`perf_tier1_smoke.sh` (which backs the **REQUIRED** `perf-tier1-smoke` PR
gate — the highest-stakes instance), `perf_tier2_nightly.sh`,
`perf_tier3_weekly.sh`, `perf_tier4_release_gate.sh`, and
`run_tier4_release_gate.sh`. The parser is now extracted to the single
shared `dev/lib/gnu_time_rss.sh` (`_parse_gnu_time_rss()`), sourced by all
six scripts, and pinned by one fixture-driven RED/GREEN regression test:
`trading/devtools/checks/gnu_time_rss_smoke.sh` (renamed from
`golden_sp500_postsubmit_rss_smoke.sh`, which tested only the
`golden_sp500_postsubmit.sh` copy).

Consequence: any peak-RSS figure quoted from **any of these six scripts'**
output **on a failing cell, from before its #2553/#2559 fix landed**,
should be read as suspect rather than as data — including the 2026-08-24/25
GHA "12.4 GB" figures cited in issue #2537 (unverifiable now, since those
runs uploaded no artifacts pre-#2549; a `1` + `2450164` split would put the
real figure at ~2.4 GB). Passing-cell RSS figures were never affected on any
of the six.

## Diagnosing an OOM kill (it does not announce itself)

Symptoms: scenario reports `FAIL (scenario crashed or did not write
actual.sexp)`; the runner's own log ends mid-stream with no exception; the chain
records `<no result>`. `dmesg` inside the container is typically empty (the kill
happens in the host VM's cgroup).

Confirm by reconstructing the load at the time — how many agents were building,
what `docker stats` showed. Absence of an error message is *evidence for* OOM,
not against it: a real crash leaves a stack trace, and a data error leaves a
`Sys_error`.

## Throughput self-check (run this at every natural pause)

> *Is the container idle right now? If yes — what long thing should be running?
> Is anything blocked only on a dispatcher-side action I could do in 30 seconds
> (a merge, a push, a bookmark move)? Am I about to start a 4th agent, or start
> agents on top of a backtest?*

Idle container plus a queue of long work is the throughput failure; agents-on-
backtest is the correctness failure. Both are caught by that one check.
