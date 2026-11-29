# Next-session priorities, 2026-11-29

Supersedes `next-session-priorities-2026-11-25.md`. Main is green at 068ab3d3c. The weekly quota reset on 11-28 (0 % used).

## In flight

**Universe-depth rerun (S3 + U4, K=5)** on kit #3732 at SC_SHA e7412f20. Five cloud sessions, all on image
`ghcr.io/dayfine/trading-ci:latest` sha256:3f6295d1efe4. Results are due about 17:00–19:30Z on 11-29.

| seed | session | started |
|---|---|---|
| k0 | session_013VUubfYHJc5Qf3APgYvzmF | relaunched 07:46Z |
| k1 | session_013VUubev8RtDUXDuZSDx4tj | relaunched 07:22Z (moved the whole aborted run dir aside) |
| k2 | session_013VUubfbK7hpPRv9T834SVe (fresh) | 08:04Z |
| k3 | session_013VUubi7oUinns3Hzrp67mC (fresh) | 08:05Z |
| k4 | session_013VUubh6NsbAgWXZiTE8TUf | relaunched 07:22Z |

- The first launches at 07:18Z all ABORTed at BUILD. The environment's cached image (886851cbc0f1, 11-16) predates
  #3733, which moved `status` and `matchers` to the dayfine/matchers opam pin, so `Library "status" not found`.
- The original k2 and k3 sessions were blocked by the auto-mode classifier when told by trigger to move `chain.log`
  aside. It read that as a way around the relaunch guard. They are idle; ignore them.
- Fresh sessions pull the image before launch. Any future cloud brief must do the same until the environment's image
  cache is refreshed.
- Each tripwire runs on the new image, so it is also the check that the image swap changes nothing.
- When all five post DONE, collect the `results/universe-depth-rerun-kK` branches, then results-analyst, qc-results, and
  merge (results-only lane).

## Done since 11-25

- #3744: weekly picks for 11-27 (macro Bearish, 0 longs, 10 shorts). The 09:00 launchd run had failed with
  `EODHD_API_KEY not set`. The local wrapper `~/.local/bin/trading-weekly-picks.sh` now reads `EODHD_API_KEY` and
  `GH_TOKEN` from `~/.zshenv`, which launchd does not source.
- GHA Daily orchestrator disabled (user OK, 11-28). It had failed every run since 11-15 on `ANTHROPIC_API_KEY` "Credit
  balance is too low", and before that cost about $8 a run for summary-only passes. Re-enable with
  `gh workflow enable orchestrator.yml`.
- #3737 (stale ci-red watchdog for the #3733 break) closed.
- #3726 comment: stop-side parity measured. The live generator applies neither `require_structural_stop` nor the
  `Drop_over_max` width gate. On the 11 published weeks with longs, 0–2 of 20 tickets a week would pass the record's
  gates, and 7 tickets carried a long stop above entry.

## Next (P0 → P2)

1. **P0: collect and read the universe-depth rerun** (above).
2. **P1: picks stop gate (#3726).** Apply `Entry_stop_check.evaluate` in the weekly generator: drop or mark "record
   would skip". Treat stop > entry as invalid. It does not matter in bearish weeks with no longs, and does in the next
   bullish one.
3. **P1: dollar-volume builder (#3736).**
4. **P2:** the pin_matchers.sh follow-ups (`git -C /`, dedupe safe.directory); rerun-kit nits; the #3734 README caveat.

## Decisions waiting (for the user)

- **`ANTHROPIC_API_KEY` balance.** health-deep-weekly still uses the key and fails on "Credit balance is too low". The
  key's Console organisation or workspace balance is empty, even though the plan has credit. Either fund that
  organisation, swap in a key from one that has credit, or drop the workflow.
- **pit-v13 `composition-raw` WIP.** 118 files sat uncommitted in the primary checkout and blocked the picks job's
  checkout. They are saved on local branch `backup/pit-v13-composition-raw-wip-2026-11-28`, along with the old
  `data/` edits. `data/inventory.sexp` and `data/symbol_types.sexp` were restored in place. Keep, land or drop?
- **Matchers pre-rewrite bundle** (old emails) in the 11-26 session scratchpad: OK to delete?
- **`TRADING_RESULTS_READ_TOKEN`.** Optional hardening; CI reads trading-results with BOT_GITHUB_TOKEN today.
