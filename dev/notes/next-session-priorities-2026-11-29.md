# Next-session priorities, 2026-11-29

Supersedes `next-session-priorities-2026-11-25.md`. Updated 11-29 15:10Z after the #3726 work (#3746, #3747, #3749). Main is green at 7671cf519.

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
- **#3726 picks stop gate, PRs 1–3 merged** (design agreed with the user 11-29 in a grill session):
  - #3746: the live ticket's stop now comes from the backtest's own entry-walk path (`Entry_walk.entry_stop_check`,
    via `Entry_stop_overlay`), measured at E with the sim trigger flags forced on. `Stop_recompute.for_candidate`
    is gone.
  - #3747: `Record_skip_gate` moves a candidate the record would not take out of the sized tickets into an unsized
    "Screened, record would skip" section, with reason (wrong side, no daily bar, fallback stop, width).
  - #3749: backfill of 08-21..11-27 on 694cbbc60 with `backfill-comparison.md` (counts only; prices in
    trading-results c93816b). Sized longs on the 11 Bullish/Neutral weeks: 210 → 15. 262 of 264 skips are
    fallback stops (the >15 % structural stop is re-anchored to the buffer stop, then dropped as non-structural);
    2 wrong side. Only the 11-27 rows isolate #3746/#3747; older weeks also carry #3661/#3677/#3725/#3731.
  - #3726 stays open: `Refs -- remaining: F5` (screen-time volume waiver has no live counterpart or decision).
  - #3748 (ready-for-agent): the reviews' advisory test gaps.
  - Deviation from the plan: recent backtests have 0 wrong-side stops, so no backtest guard or finding row was
    added (see decisions).
- Host dune cache trimmed (disk 99 % → 86 %); backfill work dirs deleted after merge.

## Next (P0 → P2)

1. **Done: universe-depth rerun read (#3751).** U4 vs S3 INCONCLUSIVE (median +0.125 log, 3/5 positive): nothing moves to top-4000. Depth displaces because the shortlist is cut before the stop gate, the same shape as the picks cap below. Analyst defects D1-D10 in its RESULTS.md (review-pack SPY scaled to $1M vs $100k NAV; MDS splice; SWAY ticker reuse; pack-vs-sim `<` vs `<=` stop breach) are unfiled.
2. **P1: the picks cap-before-gate question.** The 20-candidate cap is applied before the skip gate, so skipped
   slots are not refilled (09-25: 2 longs sized, 177 eligible beyond the cap). Decide whether the live list should
   fill from beyond the cap, matching what the backtest would actually buy, then build it.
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
- **`Entry_walk` export widening.** #3746 made `stop_check` / `initial_stop_buffer_for` public and added
  `entry_stop_check` so the snapshot generator can reuse the backtest's stop path. Recommend keep (parity is the
  point); the alternative is a narrower shared module.
- **Backtest wrong-side guard.** 0 wrong-side stops in recent runs, so none was added. Recommend skip unless a run
  shows one; option: a cheap validator row.
- **Picks cap before the skip gate** (P1 above).
