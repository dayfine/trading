---
description: PR merge policy — all 3 gates (CI + qc-structural + qc-behavioral) must be green AND completed before merge. `gh pr merge` does not enforce CI on this repo's main branch protection; verify manually.
harness: project
---

# PR merge gates

## Rule 0 — the `do-not-merge` label is a HARD hold

**A PR carrying the `do-not-merge` label is not mergeable, no matter what the
gates say.** It outranks CI, qc-structural, qc-behavioral, and `--admin`. Remove
it only on an explicit human decision, and never as a step in your own merge.

`sh dev/scripts/pr_gate_status.sh` enforces this: a held PR prints
`HOLD -- do-not-merge label` instead of `MERGE`, even at `pass / ok / ok`.

**Converting a PR to draft does NOT hold it.** `gh pr merge --admin` merges
drafts without complaint, and the orchestrator reads *gate state*, not draft
state. On 2026-08-19 PR #2384 was drafted with an explicit hold comment
explaining that new measurements contradicted its evidence, and the cron merged
it **~30 minutes later** — behaving correctly on the only signals it could see.
The result was a −40.91pp regression on `main` (#2397, issue #2396).

The general form, worth internalising beyond this label: **anything that must
not happen while nobody is watching has to be expressed in the vocabulary
automation reads.** Draft status, review comments and TODO notes are
human-vocabulary. Labels, failing checks and branch protection are
automation-vocabulary.

Corollary: if you find evidence against a PR you cannot merge-block yourself,
**prepare the revert before you walk away.** That is what turned the #2384
episode from a lost decision into a 30-minute recovery.

---

A PR is mergeable only when **all three** are green:

1. **GitHub CI** — `build-and-test` + `perf-tier1-smoke` (and any other
   required PR workflows). Status must be `COMPLETED SUCCESS`, never
   `IN_PROGRESS` or `PENDING`.
2. **qc-structural** — APPROVED verdict at the current PR tip, posted as a
   GitHub PR review comment (query: `gh pr view <N> --json reviews`).
3. **qc-behavioral** — APPROVED verdict at the current PR tip, posted as a
   GitHub PR review comment. NA only for the cases listed in
   `dev/rules/qc-behavioral-authority.md` §"When to skip this file
   entirely" (pure infra / refactor / harness PRs that touch no domain
   logic — still requires the generic CP1–CP4 review plus row F1; only the
   S*/L*/C*/T* domain rows are skipped).

**Issue links (#3019):** a PR that references an issue carries exactly one of: `Closes #N` (`Fixes`/`Resolves` count as `Closes`) -- every `[merge]` item of its `## Done when` met by the diff, each named with its test/check, and the issue has no `[after-merge]` items; `Refs #N -- verify: <items>` -- every `[merge]` item met, `[after-merge]` items remain (add `verify/pending` to the issue); `Refs #N -- remaining: <items>` -- some `[merge]` item unmet (append `; verify: <items>` if `[after-merge]` items also exist). A bare `(#N)` closes nothing; a detector-only diff never `Closes` (qc-structural row I1).

Both QC verdicts are **Claude Code** reviews. A Codex review (the advisory
`CODEX` column, `dev/rules/cross-agent-review.md`) never substitutes for
either gate; `review/codex-required` can only turn a would-be MERGE into a
timed HOLD, never bypass a gate.

## Docs-only PRs — both QC gates skipped

A PR is **docs-only** if its diff touches **only** files in:
- `dev/notes/`
- `dev/plans/`
- `dev/reviews/`
- `dev/status/`
- `.md` files at repo root
- `*.md` files anywhere (READMEs, in-tree docs)
- `dev/budget/*.json` — spend records (the orchestrator's per-run cost files and
  `budget_local_record.sh`'s `local-<date>.json`); written by scripts, never code.
  User decision 2026-09-24 (#2922 item 3).

For docs-only PRs, **both qc-structural and qc-behavioral are
skipped**. CI is still required (`build-and-test` linters may catch
status-file-integrity, magic-numbers-in-docstrings, etc.) but the QC
agents add no value over CI for pure prose changes — they were
designed to pin code contracts and architecture, neither of which is
in scope for a doc-only diff.

**The two-gate (CI + skip-QC) workflow for docs-only:**
1. `gh pr view <N> --json files --jq '.files[].path'` — verify every file matches the docs-only allowlist above.
2. `gh pr checks <N>` — verify all checks `pass`.
3. `gh pr merge <N> --squash --delete-branch`.

**Mixed PRs** (any code file + any docs file) follow the full
three-gate rule.

**Carve-out rationale:** docs-only PRs (V3 result writeups, axis-3
proposals, methodology plans, status-file refreshes, README updates)
were burning ~30 min per PR on QC agents that consistently APPROVED
with no findings. Per 2026-05-22 user feedback: "no QC for doc only
PR." Keeps CI as the structural safety net (linter rules catch
malformed sexp in fixtures, magic numbers in code examples, etc.).

## Results-only PRs — one gate (qc-results) instead of the pair

A PR is **results-only** if every path is under `dev/experiments/` (the
`_ledger/` included) **and** every file is an experiment artifact or record:
`*.sexp`, `*.csv`, `*.tsv`, `*.log`, `*.rss`, `*.txt`, `*.json`, `*.md`, `*.sh`,
`*.awk`, `*.md5` (`private-manifest.md5`). `pr_gate_status.sh` tests docs-only first, so an experiment
README-only change stays docs-only; a results-only PR shows `STRUCT=skip`
and its NEXT-ACTION reads `dispatch qc-results` / `MERGE (results-only)`.

For that class the two Claude gates are replaced by **one**:
**qc-results** (`.claude/agents/qc-results.md`) — no `dune`, no container
slot, so it can run beside a multi-hour backtest. It checks what the pair
was actually catching on these PRs (the 08-18 corrections were all of this
kind): the pre-registered rule applied as written, every quoted number
traceable to a committed per-arm artifact, the metric-glob tripwire, the V6
gate on every paired read, same-build/same-input evidence, universe
discipline, a paired per-event read, verdict calibration with a stated why,
ledger/memory consistency, chain hygiene. Its verdict posts under
`## Results QC` and is read into the BEHAV column.

Why: an experiment-result PR (#2884, #2900 shape: specs + writeup + chain
script + `trades.csv`) paid two full container builds for a review of prose
and sexp; issue #2902. Anything outside `dev/experiments/`, any other
extension (a dune file, a `.png`, a golden under `trading/test_data/`), or a
mixed PR takes the full three gates as before — the lane is about what is
reviewed, not an exemption for experiment directories.

**The three-gate rule still holds for the merge:** CI green + the one
results verdict APPROVED at the current tip; `do-not-merge` outranks it.

## Why each gate matters

- **CI catches what local + QC cannot.** Local `dune build && dune runtest`
  skips the linter steps that GHA runs as part of the PR build
  (`fn_length_linter`, `nesting_linter`, `linter_magic_numbers.sh`,
  `file_length_linter`, `status_file_integrity_linter`). QC agents
  inherit the same blind spot when their host environment lacks opam
  deps. Per `feedback_pr_merge_gates.md` 2026-05-03: ~28 PRs merged in
  autonomous mode on QC alone caused linter regressions on main because
  their local QC environments couldn't run the full linter suite. CI is
  the only place the full lint surface runs.
- **QC structural catches what CI doesn't.** Architecture constraints
  (A1–A3), test patterns (P6), pattern-match exhaustivity, naming
  hygiene — these are not in any linter; they're in `.claude/agents/
  qc-structural.md` + `dev/rules/qc-structural-authority.md`.
- **QC behavioral catches contract drift.** The .mli docstring,
  feature plan, and PR body each name claims; qc-behavioral pins each
  claim against a test. Without it, "the test suite is green" is a
  much weaker guarantee than "every documented contract is pinned."

## Verifying CI before merge

`gh pr merge --squash` does **not** automatically block on CI when
branch protection isn't enforcing required checks. This repo's main
branch DOES have `build-and-test` + `perf-tier1-smoke` as required
checks with `strict: true` since 2026-05-09, but the requirement
applies to `--squash` only when the PR is up-to-date; a stale PR will
fail with "GraphQL: 2 of 2 required status checks are expected" and
must be rebased (`gh pr update-branch <N>`) before re-attempting. Per
`feedback_pr_merge_ci_gate.md` 2026-05-06: PR #883 merged with
`build-and-test: FAILURE` because the merge command was invoked while
build-and-test was still `IN_PROGRESS` and finished red seconds later.

### The hard rule

Before `gh pr merge`:

```bash
gh pr checks <N>
```

Read column 3 on every line — `pass` / `fail` / `pending`. **If any
line shows `pending` or `fail`, DO NOT merge.** This is non-negotiable
even with `--admin` privileges. Per `feedback_pr_merge_ci_gate.md`
2026-05-15: PR #1113 admin-merged with `build-and-test: fail` despite
QC double-approval; the linter failures (file_length, nesting) landed
on main and blocked 12 subsequent PRs.

### When `fail` is admissible (rare exception)

A `fail` is treated as an actionable failure unless ALL of:

1. Reproducibly the same silent failure on 2+ reruns — same step, no
   test assertion message, no source-level error.
2. Verifiable infra signal in the log (e.g. sandbox-race `find: …
   No such file or directory`).
3. PR content has QC structural + behavioral APPROVED with no findings
   that would interact with the failing step.
4. Main is blocked on this merge (the PR is itself the unblock).

If any of (1)–(4) is missing, treat as a real fail. Even when an
exception fires, file a follow-up to fix the underlying infra race.

### Hard stop: any `^FAIL:` line means real failure

```bash
gh run view <run_id> --log 2>&1 | grep -E 'FAIL:'
```

`FAIL: nesting linter`, `FAIL: file length linter`, `FAIL: magic
numbers`, `FAIL: status_file_integrity_linter`, `FAIL: fn_length`,
`FAIL: mli_coverage`, OUnit `FAIL:` — none of these are ever infra
flakes. Reject the exception. Fix on a new PR before merging anything
else.

### Hard stop: main must be green BEFORE merging the next PR

```bash
gh run list --branch main --workflow CI --limit 1 \
  --json conclusion,headSha,status
```

If main is red, fix main first via a dedicated `[main-fix]`-prefixed
PR (single commit, scope = revert/fix the violation, no new feature
work). Do not pile new merges on a red main — diagnosis ambiguity
multiplies as each successive PR adds noise, and watchdog issue
comments accumulate without a recovery trigger.

## Polling pattern

```bash
# Poll until all checks are COMPLETED SUCCESS, then merge
until [ "$(gh pr view <N> --json statusCheckRollup \
  -q '[.statusCheckRollup[] | select(.status != "COMPLETED" or .conclusion != "SUCCESS")] | length')" = "0" ]; do
  sleep 30
done
gh pr merge <N> --squash --delete-branch
```

Or simpler: `gh pr checks <N>`, eyeball, only merge if all `pass`.

## Don't trust stale "CI was green" reads

CI status can change between QC approval and merge invocation if a
rework was pushed during QC. Always re-verify `gh pr checks <N>`
immediately before `gh pr merge`, not 5 minutes earlier.
