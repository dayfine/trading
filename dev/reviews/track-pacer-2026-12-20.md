# Track Pacer Report — 2026-12-20

## Summary
- Tracks audited: 50 index rows (unchanged). Cadence was checked on the 21 non-MERGED rows: 20 IN_PROGRESS, plus `tuning-methods` (PENDING). The 29 MERGED rows are exempt.
- Active (≥1 PR last 7d): 2 index rows (`harness`, `backtest-infra`). Three more bodies of work were active but have no live row: `weekly-snapshot` (MERGED), `decision-audit` (MERGED), and the codebase reorg (no row).
- Slowing (7–30d since last PR): 4 (`screener`, `simulation`, `orchestrator-automation`, `data-foundations`)
- Stalled (>30d): 15. `cleanup` is newly stalled, as predicted on 12-13. 4 of the 15 are parked by the user's 11-15 decision.
- [info] items needing decision: 7
- Capability gaps flagged: 6. 1 resolved since the last report (#3753 picks macro parity, closed by #3820).

**Headline 1: most of this week's work is invisible to the index.**
- 33 PRs merged in the week. Only 8 of them belong to an IN_PROGRESS index row (`harness` 4, `backtest-infra` 4).
- The largest stream is live weekly picks: 9 PRs (#3817, #3818, #3820, #3824, #3826, #3846, #3852, #3853, #3855). It is booked in `weekly-snapshot.md`, whose Status is `MERGED`. This was raised on 12-06 and 12-13; this is the 3rd ask.
- `decision-audit` (MERGED) shipped #3854, the candidate lifecycle lens, and it has a live after-merge item (#3851).
- The codebase reorg (#3836–#3842) has a plan and tracker (`dev/plans/codebase-reorg-2026-12-15.md`): 4 tasks ticked, 95 open. It has no status file and no index row.

**Headline 2: the status reconcile has now been carried for 5 handoffs and is still undone.**
- `_index.md` was last touched 11-15 (#3641), **35 days** ago.
- The reconcile is listed as an open item in the 12-13, 12-15, 12-16 and 12-20 handoffs (the 12-20 one says "status reconcile"), and in the 12-13 pacer report.
- Not one of the 8 index rows flagged on 12-13 has been corrected.

**Headline 3: the programme has turned toward live trading. The research verdict queue is empty.**
- The user decided on 12-13 that the record config is fine to trade. Since then the work has been:
  - forward track (#3816, #3819);
  - picks parity (#3820, #3826);
  - candidate tracking (#3852, #3853, #3854);
  - shorts watch profile (#3855);
  - toolchain: native (#3843, #3844) and OCaml 5.4.1 (#3848, #3857).
- No new ledger entry has landed since `2026-12-08-scoring-axes`.
- The momentum-index A/B (#3831, kit #3832) launched 12-15 and was expected DONE on 12-16. Neither a results PR nor a ledger entry is on main, and the 12-20 handoff still lists #3831 as "best next research item".

## Active tracks (≥1 PR last 7d)
- **weekly-snapshot** (row says MERGED) — 9 PRs. Theme: live picks parity and candidate tracking.
  - #3820: macro from the backtest's inputs; closes #3753.
  - #3826: standing tickets.
  - #3852: short tickets carried forward (#3849).
  - #3853: watchlist (#3850).
  - #3855: shorts watch profile.
  - #3817, #3818, #3824, #3846: picks summaries. The 12-18 summary is on main, so the 12-13 "no picks since 11-27" gap is closed.
- **harness** — 4 PRs. Theme: toolchain.
  - #3843 and #3844: native macOS toolchain; Docker becomes optional.
  - #3848: OCaml 5.3.0 → 5.4.1.
  - #3857: CI back on `trading-ci:latest`.
  - Plan #3856 (domains parallelism) is the next stage.
  - None of these is booked in `harness.md`, which is dated 11-16 (P2).
- **backtest-infra** (booked in `experiments.md`) — 4 PRs.
  - #3816: forward-track plan; #3819: its kit.
  - #3832: momentum A/B kit.
  - #3833: `macro_dump`.
  - Only #3833 is booked: `experiments.md`, last updated 12-15.
- **decision-audit** (row says MERGED) — 1 PR: #3854, the candidate lifecycle lens. Its after-merge read (#3851) is blocked; see P7.
- **codebase reorg** (no row) — 4 PRs plus 2 plans.
  - Plans: #3836, #3837.
  - Moves: #3838 (1.1), #3840 (1.2), #3841 (1.3), #3842 (1.4).
  - All four moves are pure moves, by design.

**Exempt or unbooked work:** 3 `ops` PRs (#3815 the 12-13 pacer, #3829 deep scan, #3830 prune candidates) and 5 handoff notes (#3822, #3827, #3839, #3845, #3859).

## Slowing tracks (7–30d since last PR)
- **screener** — last PR #3801 was 12 days ago (12-08). Theme: the scoring-axes K=5 verdict (Reject).
  - The 12-15 macro screens (ADL early warning, NH-NL, weights; all CLOSE) ran in the private repo and are booked nowhere public.
  - Recommendation: KEEP_AS_INFO. Selection research is paused by choice, and macro research now runs through #3831.
- **simulation** — last PR #3805 was 11 days ago (12-09), a `[main-fix]`.
  - The file is dated 11-02, and #3791 and #3805 are unbooked (5th cycle).
  - Recommendation: KEEP_AS_INFO.
- **orchestrator-automation** — last PR #3777 was 15 days ago (12-05). The subject workflow has been disabled since 11-28.
  - Recommendation: ESCALATE_TO_MAINTAINER (3rd ask). Re-enable it, or park the row.
- **data-foundations** — last PR #3734 was 23 days ago (11-27). **It stalls next week.**
  - #3736 (dollar-volume builder) and #3775 (BASFY repair) dropped out of the handoffs after 12-13 with no recorded answer.
  - The 12-15 decision that live picks keep their own universe rule (price ≥ $5, ADV ≥ $1M) may make #3736 moot.
  - Recommendation: ESCALATE_TO_MAINTAINER. Record whether #3736 and #3775 are dropped.

## Stalled tracks (>30d since last PR)
- **cleanup [NEW]** — last PR #3630 at 2026-11-15 (35 days).
  - Its only next task, the `linter_coverage` test-file policy, has been open since 10-20.
  - The reorg programme now does the structural cleanup, but it is not booked here.
  - Recommendation: ESCALATE_TO_MAINTAINER. Decide the policy and park the row, or fold the row into the reorg.
- **backtest-perf** — last PR #3567 at 2026-11-09 (41 days).
  - The weekly perf / issue / usage read has missed 5 Sundays: 11-16, 11-23, 11-30, 12-07, 12-14.
  - #3838 touched the status file, but only to fix paths.
  - Recommendation: ESCALATE_TO_MAINTAINER (3rd ask).
- **trade-audit** — last PR #3526 at 2026-11-04 (46 days). Reason: the ratings `position_id` join was never dispatched. Recommendation: KEEP_AS_INFO; park it.
- **post-run-validation** — last PR #3500 at 2026-11-02 (48 days). Reason: only the #3420 verify items remain. Recommendation: ESCALATE_TO_MAINTAINER (3rd ask): close it.
- **short-side-strategy** — last PR #3502 at 2026-11-02 (48 days). Reason: user-parked on 11-15. The 12-20 handoff confirms "no new short program". Short work now lands in weekly picks (#3852, #3855). Recommendation: KEEP_AS_INFO.
- **stage-accuracy** — last PR #2450 at 2026-08-20 (122 days). Reason: data-gated. KEEP_AS_INFO.
- **resistance-v2** — #2145, 2026-07-28 (145 days). Reason: user-parked. KEEP_AS_INFO.
- **tuning** — #2113, 2026-07-27 (146 days). Reason: user-parked. KEEP_AS_INFO.
- **extension-stop** — #1960, 2026-07-14 (159 days). Reason: R3 flip is human-gated. KEEP_AS_INFO.
- **floor-quality** — #1913, 2026-07-10 (163 days). Reason: maintainer LOCAL. KEEP_AS_INFO.
- **rolling-start-lens** — ~#1648, 2026-06-18 (185 days). Reason: LOCAL / data-gated. KEEP_AS_INFO.
- **cash-floor-correctness** — #1582, 2026-06-14 (189 days). Reason: NS2 human-gated, NS4 data-gated. KEEP_AS_INFO.
- **sweep-perf** — #1574, 2026-06-13 (190 days). Reason: user-parked. KEEP_AS_INFO.
  - Its parked item, the flambda rebuild of the local container, is moot now that Docker is uninstalled (#3843; 12-20 handoff). Recommend closing the row.
- **spy-only-reference** — #1438, 2026-06-03 (200 days). Reason: never dispatched. Recommendation: ESCALATE_TO_MAINTAINER (13th ask).
- **tuning-methods** (PENDING) — no PR ever; the file is dated 2026-05-24 (210 days). Recommendation: ESCALATE_TO_MAINTAINER (13th ask).

## Next Steps staleness (P2)
- **`_index.md` (index-wide)** — 35 days old. All 8 rows flagged on 12-13 still contradict their files, plus 3 more:
  - Still wrong from 12-13:
    - `screener`: "read the K=5 cloud runs (#3608)", which was done by #3621 on 11-14 (5th cycle).
    - `backtest-infra`: "11-15: #3634".
    - `experiments`: MERGED.
    - `simulation`, `weekly-snapshot`, `data-foundations`, `harness`, `orchestrator-automation`.
  - **[NEW]** `weekly-snapshot`: "Closed 2026-11-15: no next step queued". In fact 9 PRs merged this week, and #3849/#3850 verification is due on 12-26.
  - **[NEW]** `decision-audit`: "next: matured weekly counterfactual". Not mentioned: #3854 and the blocked #3851 read.
  - **[NEW]** `sweep-perf`: its parked item is moot (see above).
- **harness** — dated 11-16 (3rd cycle). Unbooked: #3778, #3779, #3843, #3844, #3848, #3857.
- **weekly-snapshot** — the body is current (updated by #3852 and #3853), but the Status is `MERGED`.
- **backtest-infra** — the first Next Step is still "[2026-09-14] PIT top-3000 universe migration — in flight locally" (6th cycle). Steps 1–6 merged in September.
- **data-foundations** — the first Next Step is "the paired 26y read … runs after merge". That was done in #3489 on 10-31 (6th cycle).
- **screener** — the 3 stale `PR OPEN` markers are still there (#3785, #3754, #3677, all merged; 3rd cycle).
- **simulation** — dated 11-02 (5th cycle). **orchestrator-automation** — dated 09-05 (3rd cycle; the 11-28 disablement is unrecorded).

## [info] items needing decision (P3)

Counts come from the handoffs (12-12 → 12-20), because there have been no daily summaries since 11-15.

- **Status reconcile PR** — carried in 12-13, 12-15, 12-16 and 12-20, plus the 12-13 pacer: ≥5 carries. Recommended action: ESCALATE_TO_MAINTAINER. It is docs-only and needs no decision, only a dispatch.
- **#3809 BucketAsymmetry sign-cancel** — carried 12-09 → 12-20 (6 handoffs). Recommended action: ESCALATE_TO_MAINTAINER.
- **#3821 participation breadth ends 2026-08-17** — carried 12-13 → 12-20 (5 handoffs). It is display-only. Recommended action: ESCALATE_TO_MAINTAINER, to decide it or close it as display-only.
- **#3803 SPY bar refresh** — carried 12-08 → 12-20 (6 handoffs). #3828 was closed on 12-15 without a fix. Recommended action: ESCALATE_TO_MAINTAINER.
- **#3823 (blocks the daily spend record)** — carried 12-15, 12-16 and 12-20. No `ops(budget)` record has landed since 11-28. Recommended action: ESCALATE_TO_MAINTAINER.
- **Re-enable the GHA orchestrator?** Off since 11-28. This is the 3rd pacer ask, and no handoff mentions it. Recommended action: ESCALATE_TO_MAINTAINER.
- **`linter_coverage` policy** (cleanup, since 10-20) and **H-GATE-TWO-VERDICTS-ONE-SHA** (harness, since 09-28). Recommended action: ESCALATE_TO_MAINTAINER.

**Resolved since the last report:**
- #3753 picks macro parity: closed by #3820.
- Docker uninstall: done (12-20).
- #3835 third rework: the 12-20 handoff records a hold until the #3834 A/B runs, so it is decided.

**Dropped without a recorded answer:**
- #3736 and #3775: last listed 12-13.
- Adding a picks-universe arm to the forward track (12-15 "Next" item 2): absent from 12-16 and 12-20.
- The 5 items already listed as dropped on 12-13.

## Tracks without owner (P4)
- No index row was created in the last 14 days, and every non-MERGED row has an owner. **PASS** on the check as written.
- Live programmes with no live row:
  - **Codebase reorg** (plan 12-15, 4/99 tasks, 4 PRs): no status file, no row. Recommend: RECOMMEND_NEW_TRACK. Suggested owner: dayfine (LOCAL lead) + code-health / harness-maintainer worker.
  - **Live picks / candidate tracking** (#3820–#3855, #3849–#3851): booked in MERGED `weekly-snapshot` and `decision-audit`. Recommend: reopen `weekly-snapshot` as IN_PROGRESS, or RECOMMEND_NEW_TRACK (3rd ask).
  - **Forward track** (#3816, #3819; next run at end of March): booked nowhere public. Fold it into the same row.
  - **OCaml 5 domains parallelism** (plan #3856): falls under `harness`. KEEP_AS_INFO.

## Recurring discussion topics (P5)

`dev/decisions.md` was last modified 2026-05-15 (**219 days**), so P5 cannot run as specified. Recommend: ESCALATE_TO_MAINTAINER (13th ask: retire it or revive it). Read instead from the handoffs and PRs:

- **Live picks vs the backtest pool.** It appears in:
  - #3820 (macro parity, resolved);
  - #3826 (standing tickets);
  - the 12-15 decision that live keeps its own universe;
  - the 12-15 universe measurement (bought-name overlap 0.33–0.41);
  - #3852 / #3853.

  The mechanisms are largely RESOLVED. The open part is that the forward evidence covers the top-3000 pool, not the traded pool. Recommend: KEEP_AS_INFO, and reinstate the picks-universe forward arm before the end-of-March run.
- **Macro / breadth signal quality.** It appears in:
  - the 12-13 frozen-breadth find (A-D ended 06-22);
  - #3821;
  - #3833 `macro_dump`;
  - the 12-15 macro screens (all CLOSE);
  - #3834 / #3835 (splice scale);
  - #3831 (Momentum Index votes bullish every Friday since 2003, as built).

  This is the live research thread. Recommend: KEEP_AS_INFO. Read #3831 first.
- **Shorts.** It appears in #3849, #3852, #3855, #3858, and the 12-20 decision "no new short program". RESOLVED as watch-only. KEEP_AS_INFO.
- **Toolchain / parallelism.** It appears in #3843, #3844, #3848 and #3856 (OCaml 5.5 is #3847, not before 12-27). RESOLVED for now. KEEP_AS_INFO.

## Diminishing returns (P6)

**Mechanical heuristic: 0 flags. PASS.**
- `weekly-snapshot`, last 5 (#3853, #3852, #3855, #3826, #3820): 0 keyword hits.
- `harness`, last 5 (#3857, #3848, #3844, #3843, #3779): 0 hits.
- `backtest-infra` / `experiments`, last 5 (#3833, #3832, #3819, #3814, #3813): 0 hits.

**Qualitative note:** the reorg PRs (#3838, #3840, #3841, #3842) are all "pure move" by design. That is a deliberate maintenance programme, not a feature track winding down. KEEP_AS_INFO. Watch the pace: 4 of ~99 tasks done in 5 days, with ~60 `[judgement]` tasks gated on the lead.

## Capability gaps (P7)
- **#3851 lifecycle reading** — mentioned in `decision-audit` and the 12-20 handoff; milestone: M6 (live review) / M5.2 metrics.
  - Status: code merged (#3854), but the after-merge read is blocked. The only local post-#3139 audit covers 2019–2021, and the warehouse is on the cloud host.
  - A 2-arm 26y cloud run is a parked decision in the 12-20 handoff.
  - Recommend: ESCALATE_TO_MAINTAINER, to take the parked decision.
- **Momentum A/B (#3831) result unread** — mentioned in the 12-15-eod and 12-20 handoffs; milestone: M5 macro.
  - Status: the run was expected done 12-16; no results PR and no ledger entry.
  - Recommend: ESCALATE_TO_MAINTAINER. Collect it, then `results-analyst` and `qc-results`, per the 12-15-eod plan.
- **Scheduled ops lane is partly down** — milestone: none, but this lane does the reconciling.
  - Not running: orchestrator, daily summaries, `ops(budget)` records (none since 11-28; #3823), and the weekly perf read (5 missed).
  - Running: the pacer, deep scan and prune-candidates (#3815, #3829, #3830).
  - Recommend: ESCALATE_TO_MAINTAINER.
- **#3803 SPY bars stale since 2026-09-28** — mentioned in 6 handoffs; milestone: M6 live picks / BAH benchmark. Status: not started. Recommend: ESCALATE_TO_MAINTAINER.
- **Forward evidence on the traded pool** — mentioned in the 12-15 handoff and plan #3816; milestone: M6.
  - Status: not started; dropped from the handoffs after 12-15.
  - Deadline: the end-of-March forward run.
  - Recommend: KEEP_AS_INFO, re-list it.
- **`spy-only-reference` / `tuning-methods` disposition** — index only; milestone: M5.4 / M5.5. Status: never shipped / never started. Recommend: ESCALATE_TO_MAINTAINER.

**Resolved since the last report:**
- Live picks macro parity (#3820).
- Missing weekly-picks files: 12-04, 12-11 and 12-18 are on main (#3817, #3818, #3846); all 2026 Fridays were regenerated in #3824.

**Still parked by the user on 11-15:** `tuning` #1327, `sweep-perf` (now moot), `resistance-v2`, and `short-side-strategy` (a)/(c).

Follow-up accumulation: **47** open `- [ ]` items in `dev/status/`, unchanged. KEEP_AS_INFO.

## Recommendations
1. **Dispatch the docs-only status reconcile.** It has been carried for 5 handoffs and the index is 35 days old. Scope:
   - reopen `weekly-snapshot` (or create a live-picks row covering the forward track and #3849–#3851);
   - add a `codebase-reorg` status file and index row;
   - fix the 11 contradicting index rows;
   - book #3843/#3844/#3848/#3857 in `harness.md`, and #3791/#3805 in `simulation.md`;
   - clear the 6th-cycle first Next Steps in `backtest-infra` and `data-foundations`, and the 3 stale `PR OPEN` markers in `screener.md`;
   - close `sweep-perf`.
2. **Collect and read the momentum A/B (#3831).** It is 4 days past its expected finish, and it is the only research verdict in flight.
3. **Decide the #3851 cloud lifecycle runs** (parked in the 12-20 handoff; recommendation: yes, after the 12-26 Saturday run verifies #3849/#3850).
4. **Decide the GHA orchestrator** (3rd ask). If it stays off, run the weekly perf / usage read locally (5 missed), and fix #3823 so budget records resume.
5. **Dispatch #3803** (SPY bars, 6 handoffs). Record a drop or keep for #3736 and #3775 in light of the 12-15 universe decision.
6. **Re-list the picks-universe forward arm** so it is planned before the end-of-March run.
7. **Park or close** `trade-audit`, `post-run-validation`, `cleanup`, `spy-only-reference` and `tuning-methods`. Decide `linter_coverage` and H-GATE-TWO-VERDICTS-ONE-SHA.
8. **Retire or revive `dev/decisions.md`** (219 days).

## Stats
- **33 PRs merged in last 7d** (12-13 → 12-20). By prefix:

  | prefix | PRs |
  |---|---:|
  | weekly picks (`weekly-picks`, `picks`, `snapshot-gen`, `docs(weekly-picks)`) | 9 |
  | `notes` | 5 |
  | `harness` | 4 |
  | `reorg` | 4 |
  | `plans` | 4 |
  | `ops` | 3 |
  | `experiments` | 2 |
  | `backtest` | 1 |
  | `decision-audit` | 1 |
- **139 PRs merged in last 30d.** 20 of them are `ops(budget)` records, all dated ≤ 11-28.
- Index rows: 2 active / 4 slowing / 15 stalled, out of 21 non-MERGED rows (last report: 3 / 4 / 14). 4 of the stalled rows are user-parked. The 3 live bodies of work outside the index are listed in P4.
- 7 `[info]` items carried ≥3 handoffs. 3 resolved; 3 more dropped without a recorded answer.
- 6 capability gaps flagged; 2 resolved.
- Ledger: **0 new entries** since 12-13. The newest is `2026-12-08-scoring-axes`.
- Findings registry: 10 `open`, 15 `fixed-behind-flag`, 29 `fixed`, 8 `observation`; 16 rows with `guard none`. Unchanged.
- Stale artifacts:
  - `_index.md`: 35 days;
  - newest `dev/daily/`: 2026-11-15;
  - newest weekly perf read: #3567, 11-09 (41 days);
  - newest budget record: 11-28;
  - SPY bars: 2026-09-28;
  - `dev/decisions.md`: 219 days.
- **47** open `- [ ]` follow-ups in `dev/status/`.
- **Method note:** `gh` was not used. PR facts come from merge-commit subjects on `main`, the 12-13 → 12-20 handoffs, `dev/experiments/_ledger/` and `dev/findings/registry.sexp`.
  - Attribution is by subject keyword and status-file citation.
  - `experiments` and `backtest` PRs count under `backtest-infra`.
  - Weekly-picks PRs count under `weekly-snapshot`.
  - `reorg` and the reorg `plans` count under the reorg programme.
