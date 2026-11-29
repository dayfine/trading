---
name: project-orchestrator-off
description: "GHA Daily orchestrator DISABLED 2026-11-28 (user OK): ~$8/run for summary-only passes; dead 11-15..11-28 unnoticed"
metadata:
  node_type: memory
  type: project
  originSessionId: d0b6bd60-0f4e-4e98-8f9e-846275e033c2
  modified: 2026-11-29T07:35:53.418Z
---

GHA `Daily orchestrator` workflow is **disabled** (`gh workflow disable orchestrator.yml`, 2026-11-28, user "ok do it"). The file is still in `.github/workflows/`; `gh workflow enable orchestrator.yml` restores the 2 nightly slots (00:17 / 05:17 PT).

**Why:** 11-01..11-15 it cost $172 API credit for ~21 successful runs (~$8/run), and its summaries were mostly "fast-exit not taken / lane skipped / nothing actionable", because real work runs in local sessions and it correctly avoids colliding with them. From 11-15 to 11-28 every run failed instantly on `ANTHROPIC_API_KEY` "Credit balance is too low" (the key's Console balance, not the user's plan credit) and no work stalled. Each run also left a $0 `ops(budget)` commit on main.

**How to apply:**
- Do not expect `dev/daily/<date>.md` summaries or orchestrator budget records; the dispatcher session is the only orchestrator.
- `health-deep-weekly.yml` uses the same `ANTHROPIC_API_KEY` and fails the same way; kept on (cheap, catches lint drift) pending the user fixing the key.
- To see the real error of a claude-code-action failure, run it on a throwaway branch with `show_full_output: true` and a 1-turn prompt: the default log hides the result text.
- Cadence history: 4 → off 04-25 → 2 (#581) → drifted to 8 → 2 (#2172, 07-29) → disabled 11-28.
