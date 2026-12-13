# Track Pacer Report — 2026-12-13

## Summary
- Tracks audited: 50 index rows. Cadence was checked on the 21 non-MERGED rows: 20 IN_PROGRESS, plus `tuning-methods`, which is PENDING. The 29 MERGED rows are exempt. The row set is unchanged since 12-06.
- Active (≥1 PR last 7d): 3 (`screener`, `backtest-infra`, `simulation`)
- Slowing (7–30d since last PR): 4
- Stalled (>30d): 14. `backtest-perf` is newly stalled. 4 of the 14 are parked by the user's 11-15 decision.
- [info] items needing decision: 6. 4 queue items have been carried for ≥7 handoffs, and 2 standing index items are unchanged since 11-15.
- Capability gaps flagged: 6. 1 resolved since the last report (big-winner capture, #3814).

**Headline 1: none of the 12-06 recommendations was acted on, so the reconcile debt has grown another week.**
- `_index.md` was last touched 11-15 (#3641), **28 days** ago.
- No `dev/daily/` summary exists after 11-15, and the GHA orchestrator is still off. Nothing has recorded a re-enable decision.
- `screener.md` still carries the same 3 stale `PR OPEN` markers (#3785, #3754, #3677, all merged).
- The first Next Steps of `backtest-infra` and `data-foundations` are stale for the **5th cycle**.

**Headline 2: this week's main output, the strategy profile card, is booked under a MERGED track.**
- #3806/#3808 (card tool), #3807 (benchmark wiring), #3811 (mark-to-market % invested), and #3813/#3814 (big-winner capture, aspect G) all write to `dev/status/experiments.md`.
- That row is MERGED ("Track wraps 2026-05-22"), and `_index.md` still lists it as `experiments | MERGED | — | — | —`.
- This is the same pattern as last week's `weekly-snapshot` finding: real work sits under a closed row that no index scan shows as live.

**Headline 3: the selection programme recorded a 17th consecutive non-Accept, and the programme has turned to measurement.**
- `2026-12-08-scoring-axes` is a Reject (#3801: RC/RL13/T4/T2 HARM, RG INCONCLUSIVE).
- The 12-12 handoff also closed the ramp-only MA-stop screen (a read-only screen in the private repo).
- The response is instrumentation: the profile card and big-winner capture (C), built "before the next experiment". That is the right order after 17 non-Accepts.

## Active tracks (≥1 PR last 7d)
- **screener** — 4 PRs. Theme: the scoring-axes wave and its follow-ups.
  - #3792 (AKR dividend rerun kit, T2-k3/T2-k4/T4-k4) and #3801 (K=5 verdict, Reject).
  - #3794 and #3795 (`refactor(strategy)`), which brought `weinstein_strategy.mli` back under the A3 signature cap so #3791 could land. This settles the 12-07 deferred decision on #3791, by option (b).
  - B2/B3/B4 (#3784, #3785, #3787) landed on 12-06, at the 7-day edge.
- **backtest-infra** (booked in `experiments.md`) — 6 PRs: #3806, #3808, #3807, #3811, #3813, #3814. Theme: the strategy profile card, covering aspects A–G, including marked exposure and big-winner capture.
  - #3802 (`fix(backtest)`: dividend price cap on `trades.csv`) also belongs here.
- **simulation** — 2 PRs: #3791 (skip implausible dividend amounts against the mark, closes the #3790 finding) and #3805 (`[main-fix]`, one data dir per price-source test).
  - Neither is booked in `simulation.md`, which is still dated 11-02 (P2).

**Exempt or unbooked work this week:** 4 `ops` PRs (#3796 BAH sweep, #3797 deep scan, #3798 prune candidates, #3789 the 12-06 pacer) and 4 handoff notes (#3793, #3800, #3810, #3812).

## Slowing tracks (7–30d since last PR)
- **harness** — last PR #3778/#3779 was 8 days ago (12-05). Theme: price-bearing data moved to trading-results.
  - The file is dated 11-16, and #3701, #3706, #3733, #3778 and #3779 are not booked (2nd cycle).
  - Recommendation: KEEP_AS_INFO.
- **orchestrator-automation** — last PR #3777 was 8 days ago (12-05), a `[main-fix]` for a fixture time bomb. The subject workflow has been disabled since 11-28.
  - Recommendation: ESCALATE_TO_MAINTAINER. Either decide to re-enable it or park the row (see P3).
- **data-foundations** — last PR #3734 was 16 days ago (11-27). Theme: the pit-v13 repair.
  - #3736 (dollar-volume builder) and #3775 (BASFY bar repair) are still queued, not dispatched.
  - Recommendation: KEEP_AS_INFO.
- **cleanup** — last PR #3630 was 28 days ago (11-15). **It stalls next week.**
  - Its only next task, the `linter_coverage` test-file policy, has been open since 10-20.
  - Recommendation: ESCALATE_TO_MAINTAINER. Decide the policy or park the row.

## Stalled tracks (>30d since last PR)
- **backtest-perf [NEW]** — last PR #3567 at 2026-11-09 (34 days).
  - Reason: the weekly perf / issue / usage read is part of the scheduled lane that has been down since 11-15. The 11-16, 11-23, 11-30 and 12-07 reads did not run (4 missed).
  - Recommendation: ESCALATE_TO_MAINTAINER. Run it locally, or park the row until the orchestrator returns.
- **trade-audit** — last PR #3526 at 2026-11-04 (39 days). Reason: the ratings `position_id` join was never dispatched. Recommendation: KEEP_AS_INFO (park it with a named blocker).
- **post-run-validation** — last PR #3500 at 2026-11-02 (41 days). Reason: only the #3420 `[after-merge]` verify items remain. Recommendation: ESCALATE_TO_MAINTAINER (2nd ask: close it, or fold it into the issue).
- **short-side-strategy** — last PR #3502 at 2026-11-02 (41 days). Reason: user-parked on 11-15. Recommendation: KEEP_AS_INFO.
- **stage-accuracy** — last PR #2450 at 2026-08-20 (115 days). Reason: data-gated. Recommendation: KEEP_AS_INFO.
- **resistance-v2** — last PR #2145 at 2026-07-28 (138 days). Reason: user-parked on 11-15. Recommendation: KEEP_AS_INFO.
- **tuning** — last PR #2113 at 2026-07-27 (139 days). Reason: user-parked on 11-15. Recommendation: KEEP_AS_INFO.
- **extension-stop** — last PR #1960 at 2026-07-14 (152 days). Reason: the R3 flip is human-gated. Recommendation: KEEP_AS_INFO.
- **floor-quality** — last PR #1913 at 2026-07-10 (156 days). Reason: maintainer LOCAL. Recommendation: KEEP_AS_INFO.
- **rolling-start-lens** — last PR ~#1648 at 2026-06-18 (178 days). Reason: LOCAL and data-gated. Recommendation: KEEP_AS_INFO.
- **cash-floor-correctness** — last PR #1582 at 2026-06-14 (182 days). Reason: NS2 is human-gated and NS4 is data-gated. Recommendation: KEEP_AS_INFO.
- **sweep-perf** — last PR #1574 at 2026-06-13 (183 days). Reason: user-parked on 11-15. Recommendation: KEEP_AS_INFO.
- **spy-only-reference** — last PR #1438 at 2026-06-03 (193 days). Reason: it was never dispatched, and no parking decision has been made. Recommendation: ESCALATE_TO_MAINTAINER (12th ask).
- **tuning-methods** (PENDING) — no PR ever; the file is dated 2026-05-24 (203 days). Recommendation: ESCALATE_TO_MAINTAINER (12th ask).

## Next Steps staleness (P2)
- **`_index.md` (index-wide)** — 28 days since the last touch. All six rows flagged on 12-06 still contradict their files, and two more now do:
  - `screener`: "next: read the K=5 cloud runs (#3608)", which was done by #3621 on 11-14 (4th cycle).
  - `backtest-infra`: "11-15: #3634 obs reader". Not mentioned: #3697, #3786, or the profile card (#3808, #3811, #3814).
  - `experiments` **[NEW]**: MERGED with an empty next task, while the file records the 12-09 and 12-12 profile-card work and names a next step ("the plan's validation run on the scoring-axes arms").
  - `simulation` **[NEW]**: "next: #3535 verify a cloud cell pulls it". Not mentioned: #3791 (dividend plausibility).
  - `weekly-snapshot`, `data-foundations`, `harness`, `orchestrator-automation`: unchanged from 12-06.
- **screener** — the 3 stale `PR OPEN` markers (#3785, #3754, #3677) are still there (2nd cycle). #3784 (B2), #3787 (B3) and the #3801 scoring-axes verdict are booked in no status file.
- **experiments [NEW]** — this is the one status file kept current this week. But its Status is `MERGED`, which hides the live work from the index.
- **backtest-infra** — the first Next Step is still "[2026-09-14] PIT top-3000 universe migration — in flight locally" (5th cycle). Steps 1–6 merged in September.
- **data-foundations** — the first Next Step is still "the paired 26y read … runs after merge". That read was done in #3489 on 10-31 (5th cycle).
- **simulation** — dated 11-02 (4th cycle). Not booked: #3791, #3805.
- **orchestrator-automation** — dated 09-04. Not recorded: the 11-28 disablement and the 11-29 key deletion (2nd cycle).
- **harness** — dated 11-16. 5 PRs unbooked (2nd cycle).
- **post-run-validation** / **backtest-perf** — headers dated 09-20 / 09-22 (4th cycle).

## [info] items needing decision (P3)

Counts come from the handoffs (12-05, 12-07, 12-08, 12-09, 12-12), because no daily summaries have been written since 11-15. `_index.md` carries no `[info]` tags.

- **#3753 picks macro parity**: P1 on 11-30 and 12-05, then demoted to "Queued" / "Older queue" on 12-07, 12-08 and 12-12. Not started. Carried since 2026-11-30 (≥7 handoffs). Recommended action: ESCALATE_TO_MAINTAINER. Dispatch it or drop it with a reason.
- **#3736 dollar-volume builder**: the same path as #3753. Carried since 2026-11-29 (≥8 handoffs). Recommended action: ESCALATE_TO_MAINTAINER.
- **#3775 BASFY bar repair plus its registry row**: carried since 2026-12-05 (4 handoffs). The 12-05 sequencing condition ("after the rerun preflight") is satisfied, because #3792 and #3801 ran. Recommended action: ESCALATE_TO_MAINTAINER. It is now dispatchable.
- **#3803 SPY bar refresh [NEW]**: per the 12-08 handoff, the SPY bars stop at **2026-09-28**. Carried 12-08, 12-09 and 12-12 (3 handoffs). It affects the weekly BAH SPY sweep (#3796) and any live picks. Recommended action: ESCALATE_TO_MAINTAINER.
- **Re-enable the GHA orchestrator?** It has been off since 11-28. This is the 2nd pacer to ask, and no handoff since 12-05 mentions it. Recommended action: ESCALATE_TO_MAINTAINER. It gates the index reconcile and the weekly perf read.
- **`linter_coverage` test-file policy** (cleanup, since 10-20) and **H-GATE-TWO-VERDICTS-ONE-SHA** (harness, since 09-28): both are still their rows' next tasks. Recommended action: ESCALATE_TO_MAINTAINER.

**Resolved since the last report:**
- The #3791 A3 decision: settled by refactors #3794 and #3795, then #3791 merged on 12-07.
- `ANTHROPIC_API_KEY`: OAuth fallback confirmed again by the 12-08 deep scan (#3797) and the 12-06 pacer (#3789).
- Big-winner capture (C): built in #3814 on 12-12. The 12-12 handoff, written before the merge, still lists it as open.

**Dropped from the handoffs without a recorded answer** (last seen 12-05 or 12-07):
- the pit-v13 `composition-raw` WIP branch;
- filing universe-depth defects D1–D10;
- the P4 narrow-stop walk cancel (recommend keep);
- deleting `results/gate-before-cap-k*` (recommend yes);
- the W20 CLOSE (recommend accept).

The 12-09 and 12-12 handoffs say "Decisions waiting: None". Each of these items has a recommendation, so taking it costs nothing, but none is recorded.

## Tracks without owner (P4)
- No index row was created in the last 14 days, and every non-MERGED row has an owner. **PASS** on the check as written.
- Programmes with live work and no live row:
  - **Strategy profile card / capture measurement [NEW]** (#3806–#3814): booked in MERGED `experiments`. Recommend: RECOMMEND_NEW_TRACK, or reopen `experiments` as IN_PROGRESS (owner: dayfine LOCAL + feat-backtest).
  - **Live-picks parity** (#3726 F5, #3753): still booked in MERGED `weekly-snapshot`. RECOMMEND_NEW_TRACK (2nd ask).

## Recurring discussion topics (P5)

`dev/decisions.md` was last modified 2026-05-15 (**212 days**), so P5 cannot run as specified. Recommend: ESCALATE_TO_MAINTAINER (12th ask: retire it or revive it). Read instead from the handoffs, the ledger and the results PRs:

- **End NAV hides what an arm changes.** It appears in:
  - #3801 (scoring axes: arms redraw the tail);
  - the #3806 card plan;
  - the #3813 capture plan;
  - the 12-12 handoff item C.

  The tools are built (#3808, #3814), and the plan's validation run is the next step. KEEP_AS_INFO.
- **Dividend data trust.** It appears in:
  - #3790 / #3791 (implausible vendor amounts);
  - #3799 / #3802 (`trades.csv` ignores the cap);
  - #3792 (AKR dividend rerun);
  - the 12-12 open item "`skipped_implausible` as a run metric".

  Registry rows exist for #3790 and #3799. RESOLVED as a mechanism; the run metric is still open. KEEP_AS_INFO.
- **Post-bear exposure ramp.** It appears in:
  - #3811 (in the first 13 bullish weeks after a non-bullish week, average exposure is 51 %);
  - the 12-12 margin question (not recommended);
  - the ramp-only MA-stop screen (CLOSE).

  RESOLVED for now: both levers are closed on record. KEEP_AS_INFO.
- **Metric correctness in `summary.sexp`.** It appears in #3807 (benchmark never wired, so concavity and beta read 0 until 12-09) and #3809 (BucketAsymmetry sign-cancels, open).
  - Any earlier ledger entry that cited those metrics read zeros.
  - Recommend: KEEP_AS_INFO. If #3809 is a `kind/finding`, give it a registry row.
- **Live picks against the backtest** (#3753, #3726 F5, #3803 stale SPY): unchanged since 12-06. RECOMMEND_NEW_TRACK (see P4).

## Diminishing returns (P6)

**Mechanical heuristic: 0 flags. PASS.**
- `screener`, last 5 (#3801, #3792, #3795, #3794, #3787): 0 keyword hits. The two refactors were linter-forced, not maintenance drift.
- `backtest-infra` / `experiments`, last 5 (#3814, #3813, #3811, #3808, #3807): 0 hits.
- `simulation`, last 2 (#3805 `[main-fix]`, #3791): 0 hits.
- `harness`, last 5 (#3779, #3778, #3733, #3706, #3701): 0 hits.

**Qualitative note:** `orchestrator-automation`'s only 30-day PRs are #3777 and #3576, both upkeep, and its subject workflow is disabled. KEEP_AS_INFO; park it (2nd ask).

## Capability gaps (P7)
- **Live-picks parity with the backtest** — mentioned in `weekly-snapshot` (MERGED row) and in the handoffs from 11-29 to 12-12; milestone: M6.1 / M6.5. Status: #3753 not started; #3803 SPY bars stale since 09-28. No weekly-picks file for **12-04** or **12-11** is on main; the newest is 11-27 (#3744). Recommend: ESCALATE_TO_MAINTAINER.
- **Scheduled ops lane is partly down.** The orchestrator, the daily summaries and the weekly perf / usage read (4 missed) are not running. The pacer, the deep scan and prune-candidates run again (#3789, #3797, #3798). Milestone: none, but this lane does the reconciling. Recommend: ESCALATE_TO_MAINTAINER.
- **#3736 dollar-volume builder** — mentioned in `data-foundations` and ≥8 handoffs; milestone: M5.3 / M7.0. Status: not started. Recommend: ESCALATE_TO_MAINTAINER.
- **#3775 BASFY bar repair** — mentioned in the registry and 4 handoffs; milestone: M5 data integrity. Status: unblocked, not started. Recommend: ESCALATE_TO_MAINTAINER (upgraded from KEEP_AS_INFO).
- **#3809 BucketAsymmetry sign-cancel [NEW]** — mentioned in the 12-09 and 12-12 handoffs and `experiments` (strategy_profile); milestone: M5.2 metrics. Status: open. Recommend: KEEP_AS_INFO.
- **`spy-only-reference` / `tuning-methods` disposition** — index only; milestone: M5.4 / M5.5. Status: never shipped / never started. Recommend: ESCALATE_TO_MAINTAINER.

**Resolved since the last report:** big-winner capture measurement (handoff item C) was built in #3814. Its validation run is pending in the private repo.

**Still parked by the user on 11-15:** `tuning` #1327, the `sweep-perf` flambda rebuild, `resistance-v2`, and `short-side-strategy` (a)/(c). KEEP_AS_INFO.

Follow-up accumulation: **47** open `- [ ]` items in `dev/status/`, down from 50. KEEP_AS_INFO.

## Recommendations
1. **File one docs-only reconcile PR.** The index has gone 28 days without a reconcile. The PR should cover:
   - the 8 contradicting index rows;
   - the `experiments` Status (reopen it, or move the profile-card work to `backtest-infra`);
   - `screener.md`'s 3 stale `PR OPEN` markers, plus booking #3784, #3787 and #3801;
   - booking #3791 and #3805 in `simulation.md`;
   - the 5th-cycle first Next Steps in `backtest-infra` and `data-foundations`;
   - the orchestrator disablement in `orchestrator-automation.md`.
2. **Decide whether to re-enable the GHA orchestrator** (2nd ask). If it stays off, a local session should run the missed weekly perf / usage read, and the `backtest-perf` and `orchestrator-automation` rows should be parked.
3. **Dispatch #3775** (BASFY repair; its sequencing condition is met) and **#3803** (SPY bars stale since 09-28, which feeds the BAH sweep and live picks).
4. **Dispatch or drop #3753 and #3736.** Both have been carried for ≥7 handoffs and demoted without a reason.
5. **Run the big-winner capture validation** (the #3813 plan step) on the scoring-axes arms before pre-registering the next experiment, as the 12-12 handoff intends.
6. **Record answers for the 5 dropped decisions:** composition-raw WIP, D1–D10, P4 walk cancel, branch deletion, W20. Each has a recommendation.
7. **Park or close `trade-audit`, `post-run-validation`, `spy-only-reference` and `tuning-methods`** (2nd ask; 12th ask for the last two). Decide `linter_coverage` and H-GATE-TWO-VERDICTS-ONE-SHA, or park their rows.
8. **Retire or revive `dev/decisions.md`** (212 days).

## Stats
- **21 PRs merged in last 7d** (12-07 → 12-12). By prefix:

  | prefix | PRs |
  |---|---:|
  | `backtest` | 4 |
  | `notes` | 4 |
  | `ops` | 4 |
  | `refactor` | 2 |
  | `plans` | 2 |
  | `simulation` | 1 |
  | `results` | 1 |
  | `fix` | 1 |
  | `experiment` | 1 |
  | `[main-fix]` | 1 |
- **184 PRs merged in last 30d.** 30 of them are `ops(budget)` records; none has been written since 11-28.
- 3 tracks active / 4 slowing / 14 stalled, out of 21 non-MERGED rows. Last report: 4 / 4 / 13. 4 of the stalled rows are user-parked.
- 6 `[info]` items carried ≥3 reconciles or handoffs. 3 resolved; 5 dropped without a recorded answer.
- 6 capability gaps flagged; 1 resolved.
- Ledger: **1 new entry** since 12-06, `2026-12-08-scoring-axes` (Reject). That makes 17 non-Accept entries in a row since 11-12.
- Findings registry: 10 `open`, 15 `fixed-behind-flag`, 29 `fixed` (+2: #3790, #3799), 8 `observation`; 16 rows with `guard none`.
- Stale artifacts:
  - `_index.md`: 28 days;
  - newest `dev/daily/` summary: 2026-11-15 (28 days);
  - newest weekly perf read: #3567, 11-09 (34 days);
  - newest weekly-picks summary on main: 11-27;
  - SPY bars: 2026-09-28;
  - `dev/decisions.md`: 212 days.
- **47** open `- [ ]` follow-ups in `dev/status/`.
- **Method note:**
  - `gh` was not used. PR facts come from merge-commit subjects on `main`, the handoffs of 12-05 to 12-12, `dev/experiments/_ledger/` and `dev/findings/registry.sexp`.
  - Attribution is by subject keyword and status-file citation:
    - `backtest:` profile-card PRs count under `backtest-infra`, though they are booked in `experiments.md`;
    - `refactor(strategy)` PRs and scoring-axes experiments count under `screener`;
    - #3791 and #3805 count under `simulation`.
  - 12-06 merges sit exactly at the 7-day boundary and were not counted in the 7-day totals.
