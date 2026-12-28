---
description: New-session ramp-up sequence for this repo — main CI health check + most-recent priorities doc read, before any agent dispatch or feature work.
harness: project
---

# Session ramp-up

At the start of every new Claude Code session in this repo, run these
two steps **before** dispatching any agent, reading status files, or
starting feature work.

## Step 0 — Check main CI is green

```bash
gh run list --branch main --limit 3 \
  --json conclusion,name,headSha,status
```

If the latest `CI` workflow conclusion is `failure` (or status is
`completed` with `conclusion != success`), main is red. **Stop and
ship a fix PR before doing anything else.** Also scan open watchdog
issues:

```bash
gh issue list --label ci-red --state open --limit 5
```

An open `[ci-watchdog] main CI red on <sha>` issue is the same signal.

### Why

Per `feedback_session_rampup_check_main_ci.md` 2026-05-15: PR #1113
merged with red CI; watchdog issue #1114 fired and was ignored 12 times
across 14 hours while 12 more PRs piled on. The 2026-05-16 morning
session diagnosed red main only after the user flagged it manually.
Without the step-0 check, the rampup defaults to dispatching feature
work on a broken base — the fix lands on top of stale broken state
and obscures the original cause.

### Exception

If the failure is a confirmed CI-infra flake (sandbox race, GHA cache
state), document and proceed. The hard rule from
`.claude/rules/pr-merge-gates.md` applies: any `^FAIL:` line in the CI
log (linter, OUnit test) is never an infra flake.

### Recovery

After closing a red-main incident:

```bash
gh issue close <N> \
  --comment "Fixed by PR #<fix>; main green on <new-sha>."
```

## Step 0b — Read the quota and size the session

```bash
sh dev/scripts/quota_status.sh      # seven-day / five-hour use, today's allowance, suggest: line
sh dev/scripts/where_is_work.sh     # what is running where (PRs by lane, local jobs, Codex cloud)
```

Then read the async lane board (`gh issue view 3330`, rule `dev/rules/async-lanes.md`) and process every `turn/claude`
item: QC waves, merges, and hand-offs to Codex/Jules via `sh dev/scripts/lane_handoff.sh` (local session
only). Items on `turn/user` are raised with the user, batched, outside quiet hours.
Decide on proposed experiments too: `gh issue list --label experiment/proposed` (`dev/rules/experiment-proposals.md`).

Size the session from the `suggest:` line. 15 % of the week is reserved for managing (dispatch, results, QC,
merges); project work spends only the daily allowance. Any job over ~200 model calls follows the `batch-model-run`
skill (projection, pilot, `--guard`). Why: on 2026-10-14 one batch reader drained the week in under a day and every
session was blocked for three days (`dev/plans/delegation-lanes-2026-10-18.md`).

## Step 1 — Read the newest priorities doc

```bash
ls dev/notes/next-session-priorities-*.md | sed "s/\.md$//" | sort | tail -1 | sed "s/$/.md/"   # by name, not mtime; suffixed (-eod) beats plain same-date
```

The `SessionStart` hook (`dev/scripts/session_brief.sh brief`, on `startup` and `clear`)
already prints this doc, its age, main CI and the PR gate table into context. Read the
output rather than re-running the lookup. A `PreCompact` hook warns when no handoff is
dated today; write one before compacting if the plan changed.

`Read` that file. It carries the current P0/P1/defer framing, the
specific in-flight work items, the rationale, and the sequencing. The
file is the load-bearing handoff artefact between sessions.

The most recent doc supersedes older ones (header pointers usually
call out the supersession explicitly).

### Context-on-demand (do NOT auto-read)

These files are reference material — `Read` only if the priorities-doc
content points at them:

- `dev/status/*.md` — per-track Status + Next-task rows.
- `dev/plans/*.md` — open design plans.
- Memory files cited by the priorities doc.

Do NOT pre-load every memory or every status file at session start —
only the priorities doc + main-CI status. The rest is context-on-demand.

## Step 2 — Confirm + dispatch

After reading the priorities doc, briefly state to the user:

- Main CI status.
- The P0 task per the doc.
- Any in-flight work that's still open (PRs, agents, long-running
  experiments).

Ask whether to dispatch P0 work or focus elsewhere. Two sessions in a
row have flipped strategy based on intra-session findings (see
`memory/project_strategic_pivot_broader_first.md`), so the priorities
doc is the most recent snapshot but not authoritative if the user
starts the session with new information.

## What NOT to do

- Don't dispatch new feature work on top of a red main.
- Don't auto-dispatch P0 without confirming the priorities doc still
  matches the user's current intent.
- Don't read every status file at session start — they're stale-prone
  (see `memory/feedback_status_refresh_must_verify.md`), and only the
  ones the priorities doc cites are load-bearing for this session.

## Step 3 — compact at ~250k, never ride to autocompact

The 2026-09-21 usage panel (issue #2902) put 85 % of spend in turns above
150k context, and the 09-08 token audit put main-context re-read at ~55 % of
all spend. The fixed per-turn cost (memory index + rules + tools) is ~110k
before any work happens, so a session that drifts to 300k+ pays double on
every wake of a chain-wait loop.

**Why 250k, not 150k (measured 2026-09-24, 8,060 main-session calls over 24
sessions, 08-24 → 09-24, `dev/scripts/token_usage_report.sh` data).** A
session STARTS at 100–125k (median 112k: rules + memory index + tools) and
lands at ~130k after a compaction, so 150k leaves ~15–20k of working room.
Replaying the real per-call context growth with a ~135k post-compact floor:

| threshold | saving vs never compacting | compactions | calls between |
|---|---:|---:|---:|
| 150k | 71 % | 695 | 11 |
| 200k | 69 % | 163 | 49 |
| **250k** | **65 %** | **89** | **90** |
| 300k | 60 % | 60 | 133 |
| 400k | 52 % | 35 | 229 |

Most of the saving is from compacting AT ALL (in practice sessions almost
never did: ~4 real compactions in 24 sessions, contexts rode to 500k–1M).
200k → 300k gives up ~9 pp of saving for ~⅓ the compactions; the model
ignores the re-reads a compaction forces, which favours the higher end. The
~112k floor is paid on every call (~25 % of main-session spend) — trimming
the rules / memory preamble helps at any threshold.

- `/compact` after every merge wave and before any multi-hour wait (a chain,
  a Monitor, a CI poll). Check `/context`; above ~250k, compact (~300k is
  acceptable in a long chain-wait session; never let it ride past 400k).
- Long chain-wait sessions wake many times; each wake re-reads the whole
  context. Compact *before* arming the wait, not after it fires.
- Keep `MEMORY.md` under its size limit (the loader truncates the index
  silently past 24.4 KB): one line per memory, ≤ 200 chars, detail in the
  topic file.

## Maintenance — refresh the committed memory snapshot

The agent's durable project knowledge (`project`- / `reference`-typed
memories) is exported into `dev/agent-memory/` as a versioned, shared
snapshot; the canonical copy stays in the local `~/.claude` store. After
a session that produced substantive new findings or retired stale ones,
refresh + commit it:

```bash
sh dev/scripts/export-memory.sh   # rewrites dev/agent-memory/ + its index
```

It curates automatically (excludes `feedback`-typed process notes and
dated `project_20YY-*` session logs); add superseded entries to the
script's `STALE` list. Docs-only change → admin-merge.

## Maintenance — record the session's token spend

At session end, alongside the memory export, write the day's local spend
record (issue #2922) so the weekly §Usage review
(`dev/rules/perf-review-weekly.md`) reads committed files instead of re-deriving them:

```bash
sh dev/scripts/budget_local_record.sh            # today (UTC) -> dev/budget/local-<date>.json
sh dev/scripts/budget_local_record.sh --date D   # a session that crossed UTC midnight: also D
```

Re-running for the same date overwrites that day's record. It commits with
the handoff doc; `dev/budget/*.json` is docs-only (`pr-merge-gates.md`), so CI + admin-merge.
