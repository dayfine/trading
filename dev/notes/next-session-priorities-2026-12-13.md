# Next-session priorities, 2026-12-13

Supersedes `next-session-priorities-2026-12-12.md`. Written 12-14 ~06:30Z. No open PRs from this session.

## Decided (user, 12-13)

The record config is fine to trade, and we keep improving it. Research moves from rule tweaks to a forward track
plus an improvement lane gated by card section G (plan #3816).

## Done since 12-12

- **C, big-winner capture: merged** (plan #3813, code #3814). `strategy_profile_bin --monsters <monster_scan CSV>`
  adds card section G: per run, how many of a fixed list of >= 100 % breakouts were caught and kept; per arm, a
  paired-seed test vs the reference and the overlap of caught sets. On the scoring arms: RC catches fewer (t -3.8),
  RL13 different winners, RG/T4/T2 redraws. Run it on every future arm wave before reading an end-value gap.
- **Forward track: plan #3816, kit #3819, first run done.** Frozen record config at 484ae7c99, origin 2026-07-03,
  5 seeds to 12-10: excess vs GSPC median -0.003 log, max DD 17-19 %, in line with the 26y quarterly band. Results
  and band in the private repo `dev/forward-track/record-484ae7c99/`. Next run: end of March (`END=<Friday> sh
  run.sh all` from the kit, which builds in its own worktree at the frozen SHA).
- **Breadth.** The synthetic A-D files ended 2026-06-22, so every macro read after that used frozen breadth. Both the
  forward kit and the weekly picks now extend them on the committed rows' 740-name set with an overlap gate
  (`dev/lib/breadth_extend.sh`, `dev/lib/breadth_names.txt`). Recomputing on all `sectors.csv` names gives ~10x
  counts: never splice that.
- **Weekly picks macro parity: #3753 closed by #3820.** The generator now reads the macro from the backtest's
  inputs (A-D, global indices); the 10 reopen Fridays match 10/10 (index-only 3/10).
- **Weekly picks job:** 12-05 and 12-12 runs had failed silently (Docker cold start; a transient build error).
  Backfilled 12-04 (#3817) and 12-11 (#3818), both Bearish with 0 longs. The local wrapper now waits for Docker and
  retries once. Check `tail -3 ~/Library/Logs/trading-weekly-picks.log` at session start.
- Ramp-only MA-fallback stop screen: CLOSE (private repo, rule written first).

## Open

- #3821 participation breadth (`synthetic_breadth_daily.csv`) ends 2026-08-17; display-only under the record config.
- First Saturday on the #3820 generator: 12-19 picks. Check the log, the breadth step, and that the macro matches
  the forward kit's read for the same Friday.
- Pacer 12-13 (#3815): status index stale 28 days; the profile-card work sits under the MERGED `experiments` row.
  A status reconcile PR is due.
- #3809 BucketAsymmetry sign; #3803 SPY bar refresh; older queue unchanged (#3775, #3774, #3736, QC nits).

## Decisions waiting

None.
