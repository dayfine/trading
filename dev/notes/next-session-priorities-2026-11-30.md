# Next-session priorities, 2026-11-30

Supersedes `next-session-priorities-2026-11-29.md`. Written 11-30 12:20Z. Main is green at 5fd37382a (#3754); #3755
(d0083593d) merged after it, docs/experiment only.

## In flight

**Gate-before-cap run (S3 + C3, K=5)**: kit #3755, flag #3754 (`cap_longs_after_stop_gate`, default off), SC_SHA
d0083593d. Five one-shot cloud routines, staggered 10 min to avoid the warehouse-pull throttling seen on 11-24:

| seed | routine | fires |
|---|---|---|
| k0 | trig_012pakGWshvD5v7dARZiHyoN | 12:09Z |
| k1 | trig_012RZftr5ZjMgRPWPSLjX4mB | 12:19Z |
| k2 | trig_012aSnMLGWwr6kPKVEmfKeTX | 12:29Z |
| k3 | trig_01C4X7VTfqTbFFASUohSbZkT | 12:39Z |
| k4 | trig_01NcNo7tnyghzjbu3S8VdFGo | 12:49Z |

- Each session runs S3, the tripwire (S3 trades md5 = udr-S3-kK, produced at e7412f20c), then C3. Expect 5–8 h each.
- A tripwire MISMATCH stops the session; only the user may authorize `TRIPWIRE_WAIVE` (PREREG: a real behaviour change
  goes through an addendum committed before any C3 cell).
- Check the sessions with `RemoteTrigger list_runs` per routine. If one stopped at setup (dockerd, image), relaunch
  with a new one-shot routine using the same brief.
- When all five post DONE: collect the `results/gate-before-cap-kK` branches into one results PR, render the review
  pack and look at it, dispatch results-analyst with the PREREG commit, then qc-results.
- Analyst note from qc-results: take each open position's `position_id` from the private `trade_audit.sexp.gz`, not by
  matching fill date to decision date.

## Done since 11-29

- Multi-Friday screen and reopen screen (private trading-results `dev/experiments/screen-multi-friday-2026-11-29/`):
  the cap starves the book (10 top-20 buyable names vs 346 anywhere on 11 bull Fridays); the stop gate selects stop
  geometry, not winners. On 4 reopen Fridays, the first 5 buyable doubled 25 % vs 9.6 % (thin). Rule: PROCEED to
  the K=5 run above.
- MA-fallback stop screen: CLOSE (dilution; 0.6× the doubler rate).
- #3753 filed: weekly picks macro reads the index only; the backtest also uses A-D breadth, global indices and prior
  stage (the generator read Bearish where the backtest read Neutral on 6 of 10 reopen dates).
- #3754 merged (flag, 2 CI fixes + 1 QC rework). #3755 merged (PREREG + kit, 1 CI fix + 2 qc-results reworks).
- `ANTHROPIC_API_KEY` repo secret deleted (user, 11-29). health-deep-weekly falls back to `CLAUDE_CODE_OAUTH_TOKEN`.
- Disk: 98 % (12 GB free) after `projects-gc --apply`. Next session: trim the dune cache before any local build.

## Next (P0 → P2)

1. **P0: collect and read the gate-before-cap run** (above).
2. **P1: #3753** picks macro parity (ready-for-agent). It decides whether the live picks would even be in Neutral on
   the reopen Fridays the run is about.
3. **P1: picks cap-before-gate.** Answered by the run: a PASS leads to the A1 confirmation; DEAD / INCONCLUSIVE /
   HARM answer it "keep the picks matching the backtest".
4. **P1: dollar-volume builder (#3736).**
5. **P2:** #3748 test gaps; the pin_matchers.sh follow-ups; universe-depth analyst defects D1–D10 (unfiled).

## Decisions waiting (for the user, raise once after 11:00 PT)

- **Was deleting `ANTHROPIC_API_KEY` enough?** Recommend letting the next scheduled health-deep-weekly run show
  whether the OAuth token works, rather than triggering a run now.
- **pit-v13 `composition-raw` WIP** on local branch `backup/pit-v13-composition-raw-wip-2026-11-28`: keep, land or drop?
- **Matchers pre-rewrite bundle** in the 11-26 session scratchpad: OK to delete?
- **File the universe-depth defects D1–D10** as issues? Recommend yes, one issue per defect class.
- **`Entry_walk` export widening** (#3746): recommend keep.
- **Backtest wrong-side guard:** recommend skip.
- **`TRADING_RESULTS_READ_TOKEN`:** optional hardening; recommend defer.
