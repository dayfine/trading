---
description: Project-specific authority + checklist appendix for the qc-structural agent. The agent's generic protocol (build gates, format compliance, FAIL semantics) lives in `.claude/agents/qc-structural.md`. This file lists the project-specific checklist rows that get appended to the generic structural checklist for every PR review.
harness: project
---

# qc-structural authority — Weinstein Trading System

This file is the **project-specific augmentation** of the generic qc-structural
agent. The agent's protocol (run order, FAIL/PASS rules, PR review comment delivery,
harness_gap classification, etc.) is in `.claude/agents/qc-structural.md` and is
reusable across projects. The rows below are specific to *this* repo's
architecture and conventions.

## Project context

- Codebase: OCaml + Dune (see `.claude/rules/no-python.md`, `.claude/rules/ocaml-patterns.md`).
- Build gates (`dune build @fmt`, `dune build`, `dune runtest`), read from CI's
  `build-and-test` at the reviewed SHA (agent standing rule "CI is the build of record"),
  cover most checks via dune-wired linters: `fn_length_linter`,
  `linter_magic_numbers.sh`, `linter_mli_coverage.sh`, `nesting_linter`.
- Test framework of record: OUnit2 + the external dayfine/matchers library
  (pinned by `.devcontainer/pin_matchers.sh`). Test conventions are in `.claude/rules/test-patterns.md`.

## Situational rule checks (read the rule when the PR matches)

These rules load on demand, so read them by path when they apply:

- **Adds, flips or removes a strategy mechanism or flag:** `dev/rules/experiment-flag-discipline.md`
  §"What QC can check" (R1–R5).
- **Changes a strategy-config default** (a `[@sexp.default]`, a `let default*` field, or
  `live-config-overrides.sexp`): `dev/rules/config-default-blast-radius.md` §"What QC can check" (B1–B3).

Report each applicable row in the checklist below; a FAIL there blocks like any other row.

## Architecture rules to verify (append to the generic structural checklist)

After completing the generic checklist (H1–H3, P1–P5), append these rows:

```
| # | Check | Status | Notes |
|---|-------|--------|-------|
| P6 | Tests conform to `.claude/rules/test-patterns.md` (presence + conformance) | PASS/FAIL/NA | Load the rules file and apply three greppable sub-rules to every test file in the diff. Sub-rule 1: `List\.exists .* equal_to (true\|false)` in test files → FAIL (use `List.count + equal_to N`). Sub-rule 2: `let _ = .*on_market_close\b` or `let _ = .*\.run\b` in test files → FAIL (Result must be asserted, e.g. `assert_that result is_ok`). Sub-rule 3: `match .* with` followed by `\| Error .* -> assert_failure` or bare `\| Ok .* ->` without `assert_that`/`is_ok_and_holds` in test files → FAIL (use `is_ok_and_holds`). A file with `open Matchers` that still contains any of the three patterns is a FAIL, not a PASS. |
| A1 | Core module modifications (Portfolio/Orders/Position/Strategy/Engine) — FLAG if any found | PASS/FLAG/NA | FLAG does not block approval; it routes to qc-behavioral for generalizability judgment. |
| A2 | `analysis/` → `trading/trading/` dependencies respect the two-tier boundary | PASS/FLAG/FAIL/NA | Measured against `origin/main` @ 2b11c60d (2026-08-24) by extracting `(libraries ...)` stanzas from all 194 such stanzas under `trading/trading/`. **Tier 1 — strategy-neutral infrastructure** (`types` = `analysis/data/types`; `indicators.*` = `analysis/technical/indicators/`): allowed anywhere in `trading/trading/`, never a FAIL. Measured: `types` in 35 dune files (19 outside `backtest/`) including `strategy/lib/dune` and `simulation/lib/{data,types}/dune`; `indicators.*` in 7 non-backtest files including `simulation/lib/data/dune`. A FAIL here would fail main. **Tier 2 — Weinstein strategy libraries** (`weinstein.*` = `analysis/weinstein/`): allowed under `trading/trading/weinstein/**` and `trading/trading/backtest/**`; **FAIL** under `base/`, `orders/`, `portfolio/`, `engine/`, `strategy/`, `data_panel/`, or `simulation/lib/**`. Measured: 16 non-backtest consumers — 15 under `trading/trading/weinstein/**` (portfolio_risk, snapshot/gen, stops, strategy, strategy/gate/*, trading_state) plus `simulation/test/dune`; and zero in any core-module directory, which is the invariant this tier protects. `universe` (`analysis/data/universe/`): established under `backtest/**` (2 files); FLAG, not FAIL, elsewhere — strategy-neutral but no precedent yet. **Named exception:** `trading/trading/simulation/test/dune` carries two grandfathered Weinstein integration-test stanzas (`test_weinstein_backtest`, `test_audit_weinstein_bear`); `simulation/lib/**` is clean, and a test executable links into no shipped library, so the core library boundary holds. A *third* Weinstein-dependent stanza in that file is a FAIL — new Weinstein integration tests belong under `trading/trading/weinstein/**` or `backtest/**`. **Mechanically:** parse each changed dune file's `(libraries ...)` s-expression — do NOT grep the file, since `types` is also a module name in `(modules ...)` (`portfolio/lib/dune`, `engine/lib/dune`), which manufactures false positives; then classify each library by tier and the file by directory. Reverse direction (`trading/trading/` consumed by `analysis/`) is always fine. Prior revision of this row allow-listed only `weinstein.*` + `universe` under `backtest/**` and FAILed everything else; that was measured false on both counts above and produced a spurious A2 FAIL on PR #2505. |
| A3 | No unnecessary modifications to existing (non-feature) modules | PASS/FAIL/NA | Look for cross-feature drift using `$PR_FILES` from Step 3 (file list per `gh pr view <N> --json files`), NOT from a git-log ancestry walk. This is where PR #687's false-positive originated: the agent walked git ancestry and saw 128 unrelated files; `gh pr view 687 --json files` showed 6. |
| I1 | Issue link (#3019): a PR referencing an issue carries exactly one of `Closes #N` (`Fixes`/`Resolves` count as `Closes`), `Refs #N -- verify: <items>` (all `[merge]` met, `[after-merge]` remain), `Refs #N -- remaining: <items>` (some `[merge]` unmet; `; verify: <items>` appended when `[after-merge]` items exist) in its body | PASS/FAIL/NA | NA if the PR references no issue. FAIL: (a) a bare `(#N)` in title/body with none of the three lines; (b) `Closes #N` whose diff does not meet every `[merge]` item of the issue's `## Done when` (each must be named with its test/check), or the issue has `[after-merge]` items; (c) a detector-only diff (check/linter/report with no fix of the defect) claiming `Closes`. Grep the PR body for `(Closes|Fixes|Resolves|Refs) #`. |
```

## Operational requirements for QC agents in this repo

QC agents dispatched on this repo MUST be invoked with both of:

1. **`isolation: "worktree"`, checked out with plain `git`, never `jj`.**
   qc-structural and qc-behavioral aren't read-only — they must check out the
   PR into their own dispatched worktree, e.g. `git fetch origin <branch> &&
   git checkout FETCH_HEAD` or `gh pr checkout <N>`. Do **not** run `jj edit
   <branch>`: `jj` run inside a dispatched worktree addresses and mutates the
   **parent** workspace, not the agent's own checkout
   (`memory/project_jj_unreachable_from_dispatched_worktree`) — exactly the
   contamination `isolation: "worktree"` exists to prevent. Observed
   2026-05-14: two non-isolated QC agents rebased the parent `@` onto
   `experiments/continuation-tuning` and reverted `dev/status/screener.md`
   to pre-fix content on disk. Same rule as `feat-*` per
   `dev/rules/worktree-isolation.md`.

2. **Run `dune` through `run-in-env.sh`, against the agent's OWN checkout — never the
   parent tree.** The dispatch prompt must explicitly instruct the agent to
   run every `dune build` / `dune build @fmt` / `dune runtest` with the
   `cwd` set to the worktree the agent itself checked out the PR into (its
   dispatched `isolation: "worktree"` path, or a checkout it makes under
   `.claude/worktrees/` — repo-local, so docker mode's bind-mount can see it
   too), through that checkout's own `dev/lib/run-in-env.sh` (native
   toolchain since #3843; docker only with `TRADING_ENV=docker`):

   ```bash
   sh <your-worktree>/dev/lib/run-in-env.sh dune build <dirs>
   ```

   **Building the parent tree (`<main checkout>/trading`) is WRONG for a QC
   agent** — it builds whatever the dispatcher happens to have checked out,
   not the PR under review, and it contends for the parent's dune lock.
   `dev/rules/worktree-isolation.md` §"jj workspace isolation" is the
   authority on this cwd rule: the same "cd to the parent builds the parent,
   not your edits" hazard that section documents for feat-agents applies
   identically to QC agents. See issue #2386.

   Running dune against the host's *default* opam switch (not
   `trading-native`, which `run-in-env.sh` selects) produces separate ENVFAIL
   reports (ocamlformat 0.27.0 vs 0.29.0 skew, missing `core` / `owl`
   libraries) that aren't about the PR. Observed 2026-05-14 PR #1090:
   qc-structural reported ENVFAIL despite the PR being clean and its CI green.

   Two consequences of building the agent's own checkout, accepted
   deliberately: (a) each QC agent pays its own full build (~minutes) into
   its own `_build`, rather than sharing the parent's build cache; (b) the
   parent's dune lock is no longer contended by QC agents. Both are the
   price of the build gate meaning what it claims — see issue #2386.

If a QC review comes back ENVFAIL or with bookmark conflicts after the
agent ran, suspect one of these was skipped — re-dispatch with the
correct invariants rather than treating the verdict as authoritative.

## Project-specific reusable references

When filling notes:

- **Core modules** (A1 watch-list): `trading/trading/portfolio/`,
  `trading/trading/orders/`, `trading/trading/position/`,
  `trading/trading/strategy/`, `trading/trading/engine/`.
- **Test framework**: see `.claude/rules/test-patterns.md` for the canonical
  `assert_that` + matcher composition rules. P6 sub-rules above quote those.

## What the generic agent doesn't know about

- Which paths constitute "core modules" (A1) — listed above.
- The specific dune-wired linters (`fn_length_linter`,
  `linter_magic_numbers.sh`, etc.) — referenced from the generic checklist's
  P1/P2/P4 rows but the names are this repo's.
- Repo layout (`trading/`, `analysis/`, `dev/`).

If reusing the generic qc-structural agent in a new project, replace this
file with the new project's architecture rules. The agent itself does not
change.
