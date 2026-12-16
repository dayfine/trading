# Next-session priorities, 2026-12-15 (end of day)

Supersedes `next-session-priorities-2026-12-15.md`. Written 12-15 ~23:05 PT.

## Decided (user)

- 12-15: fix the A-D splice scale ("fix it"), then run the momentum A/B.
- 12-15: reorganize the whole codebase, one task per PR, kept in order; a worker ticks tasks off a tracker and an
  auditor appends area sections; the lead evaluates `[judgement]` tasks. Plan: `dev/plans/codebase-reorg-2026-12-15.md`.

## Done today (after the morning note)

- **Macro screens, all CLOSE** (private repo): ADL early warning (`adl-early-warning-screen-2026-12-15/`),
  real NH-NL counts (`nhnl-screen-2026-12-15/`), weights (`macro-weights-screen-2026-12-15/`). No breadth input
  warns early without many false alarms; the index stage is the hinge; the as-built Momentum Index (200 weekly
  bars, #3831) has voted bullish every Friday since 2003.
- **Exploratory addendum** (b54205c, not pre-registered): 40-week momentum agrees with the A-D vote 91 % of weeks
  (80 % as built). At weight 1 it is no worse than today on any measure and catches 2020 and 2025, but its
  median lead is 1 week earlier, under the 2-week bar. Candidate follow-up arm only.
- **#3833 merged:** `macro_dump`, per-Friday per-input macro votes; reproduces the recorded trend on 1,335 Fridays.
- **A-D splice rescale (#3835, issue #3834):** k = 3.87, 0 trend changes 2000-2026 when enabled. PR on hold, see
  below.
- **Momentum A/B (#3832 kit, issue #3831):** 5 cloud seeds running, launched 05:40Z (k0) and 06:21Z (k1-k4).
  Session ids in the triggers `momentum-index-period-k0..k4`. Expected DONE ~10:30-12:00Z 12-16. Each publishes to
  trading-results main and `results/momentum-index-period-kK`.
- **Reorg tracker (#3836, #3837):** 13 areas, ~100 tasks (~40 pure, ~60 judgement). First worker PR #3838
  (task 1.1, backtest/bin cleanup).
- Housekeeping: #3829, #3830 merged; #3828 closed (stale SPY bars, #3803).

## Next

1. **Momentum A/B results.** When all five seeds report DONE: collect, dispatch `results-analyst` with PREREG
   `dev/experiments/momentum-index-period-2026-12-15/PREREG.md`, open the results PR, `qc-results`. If NO-HARM or
   PASS, pre-register the 40-week-at-weight-1 arm (addendum above) before running it.
2. **#3838** (reorg 1.1): CI, then qc-structural, qc-behavioral, merge. Then the next pure task in order
   (1.2, 1.3, ...), one worker at a time.
3. **Reorg judgement clusters** to evaluate before any worker touches them: entry-gate home (3.4, 7.3, 10.8),
   breadth home (5.3, 10.6), corporate actions (6.6, 7.5, 8.8), universe (8.10, 8.11, 10.7), names
   ("snapshot" 2.2/7.7, `Types` 6.9).
4. Reorg rule to add to the tracker: experiment chains run at their pinned SHA and are never edited for a move
   (about a dozen old chains build `backtest/bin/trade_audit_report_bin.exe`, which #3838 moves).
5. Saturday 12-19: first live picks run with #3820 + #3826; check the log, rescore the scoreboard.

## Decisions waiting (deferred to 11:00 PT)

- **#3835 (A-D splice rescale) — third rework?** Rework iteration 2 (shared `load_ad_bars` loader + on/off tests)
  fixed the qc-behavioral finding but pushed `weinstein_strategy_config.ml` to 304 lines (limit 300), so CI is red.
  The 2-iteration cap is reached; the PR carries `do-not-merge`. Options: (a) **recommended**: allow one mechanical
  rework that moves `load_ad_bars` into its own small module beside `ad_bars` (no behaviour change), then both QC
  gates again; (b) close the PR, since enabling the rescale changes 0 macro readings and the momentum A/B already
  runs without it. Either is reversible.

## Open issues touched

#3831 (momentum period, A/B running), #3834 (splice scale, #3835 held), #3821, #3823, #3809, #3803.
