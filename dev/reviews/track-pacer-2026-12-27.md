# Track Pacer Report — 2026-12-27

## Summary
- Tracks audited: 50 index rows (unchanged). Cadence was checked on the 21 non-MERGED rows: 20 IN_PROGRESS plus `tuning-methods` (PENDING). The 29 MERGED rows are exempt.
- Active (≥1 PR last 7d): 4 index rows (`harness`, `backtest-infra`, `screener`, `data-foundations`). Two more bodies of work were active but sit under MERGED rows: weekly picks (`weekly-snapshot`) and macro research (`experiments`).
- Slowing (7–30d since last PR): 2 (`simulation`, `orchestrator-automation`)
- Stalled (>30d): 15 (same set as 12-20). 4 of them are parked by the user's 11-15 decision.
- [info] items needing decision: 6
- Capability gaps flagged: 4. 3 resolved since the last report (#3831 read, #3851 read, #3834 A/B).

**Headline 1: the research queue moved this week.**
- The momentum A/B (#3831), 4 days overdue on 12-20, was read: #3872 INCONCLUSIVE (ledger `2026-12-16-momentum-index-period`). The default then flipped to the book's 40 weeks on faithfulness grounds (#3874), with golden re-pins #3875 and #3876 and ledger entry #3878.
- #3834 A-D splice rescale: GATE-INERT on 5/5 seeds (#3879, ledger `2026-12-22-ad-splice-rescale`). Merged default-off on the user's call (#3835).
- #3851 candidate lifecycle: 26y read landed (#3863).
- The chart audit (#3882) spawned umbrella #3883. All five book-rule screens came back no-build (#3886, #3888, #3890, #3892, #3893), and code defects 1–3 were fixed (#3894, #3903).
- Two 26y kits are merged but not launched: index previous stage (#3895) and the live-rule universe A/B (#3911). Both are blocked on cloud launch (Remote Control).

**Headline 2: the status reconcile is now in its 7th week.**
- `_index.md` was last touched 11-15 (#3641), **42 days** ago.
- The 12-20 → 12-26-eod handoffs (6 of them) all list "status-file reconcile" under housekeeping. It has been carried since 12-13, so ≥9 carries.
- Not one of the 11 contradicting rows flagged on 12-20 has been fixed.
- This week's bookings are equally sparse:
  - 0 of the 9 weekly-picks PRs are booked in `weekly-snapshot.md`.
  - #3872, #3874, #3886–#3893 and #3903 are not booked in `experiments.md`. Only #3879, #3835 and #3894 are.
  - #3870 and #3905 are not booked in `harness.md` (dated 11-16).
  - #3863 is not booked in `decision-audit.md`.
  - #3910 is not booked in `data-foundations.md`.

**Headline 3: the live-picks path is shaking out bugs on real runs.**
- 9 weekly-picks PRs merged in 7 days: 8 `fix(weekly-picks)` (#3869, #3896–#3898, #3900–#3902, #3904) plus publish #3899.
- The 12-18 list first ran on about a third of the prices (#3896).
- The 12-20 checks (#3849, #3850) passed on the 12-24 run.
- No list has been regenerated with #3900–#3904 yet. The 12-26-eod handoff makes that the first Saturday check.

## Active tracks (≥1 PR last 7d)
- **weekly-snapshot** (row says MERGED) — 9 PRs (8 fixes + publish #3899). Theme: live-picks correctness.
  - Downloads: 429 retry (#3896).
  - Shorts list cap and report: #3897, #3902, #3904.
  - Holiday-week standing tickets: #3898, #3901.
  - False "invalidated" marks: #3900.
  - Shorts note: #3869.
- **experiments** (row says MERGED; it is the de facto booking for macro research) — about 14 PRs. Theme: Momentum Index and the #3883 book-rule screens.
  - #3872, #3873, #3874, #3875, #3876, #3878: momentum read, 40-week flip, golden re-pins, ledger.
  - #3879 and #3835: A-D splice rescale A/B and its default-off merge.
  - #3886, #3888, #3889, #3890, #3891: #3883 screens.
  - #3894 and #3903: #3883 code defects.
- **backtest-infra** — 3 PRs: #3861 (observatory queue for #3851), #3895 (index previous-stage kit), #3911 (live-rule universe kit). Theme: experiment kits.
- **screener** — 2 PRs: #3892 (entry distance above the 30-week MA, no build) and #3893 (book reference: Momentum Index rules, base length, entry distance). Theme: #3883 book-faithfulness screens. Attribution is by subject: entry-distance and base-length are screener cascade rules.
- **harness** — 2 PRs plus 3 rules PRs: #3870 (milestone counter / team report contract) and #3905 (experiment-proposal template, checker, intake rule). Rules: #3880, #3881, #3884 (book-as-authority now points at the local text + chart pack).
- **data-foundations [revived]** — 1 PR: #3910, the true-dollar basis for the eligible-universe gate. The live-rule universe programme was approved by the user on 12-26 (12-26-eod handoff). It was 7 days from stalling. Not booked in the status file.
- **decision-audit** (row says MERGED) — 1 PR: #3863, the 26y lifecycle summaries. It closes #3851.

**Exempt or unbooked work:**
- 4 `ops` PRs: #3860 (pacer), #3865 (BAH sweep), #3866 (deep scan), #3867 (prune candidates).
- 1 `chore`: #3864, the opam update.
- 7 notes / handoffs: #3862, #3871, #3877, #3885, #3887, #3908, #3909.
- 1 doc: #3882, the chart audit.

## Slowing tracks (7–30d since last PR)
- **simulation** — last simulation PR #3805 was 18 days ago (12-09).
  - #3894 touched `simulation.md` but did not change its `Last updated` (still 11-02, 6th cycle).
  - #3791 and #3805 are still unbooked.
  - Recommendation: KEEP_AS_INFO.
- **orchestrator-automation** — last PR #3777 was 22 days ago (12-05). **It stalls next week (01-04).**
  - The GHA orchestrator has been off since 11-28. No handoff since 12-13 mentions re-enabling it.
  - Recommendation: ESCALATE_TO_MAINTAINER (4th ask). Park the row, or re-enable the orchestrator.

## Stalled tracks (>30d since last PR)
- **cleanup** — last PR #3630 at 2026-11-15 (42 days).
  - Its `linter_coverage` policy item has been open since 10-20.
  - Structural cleanup now runs through the reorg (also stalled at 4/99 tasks; see P4).
  - Recommendation: ESCALATE_TO_MAINTAINER. Fold it into the reorg or park it.
- **backtest-perf** — last PR #3567 at 2026-11-09 (48 days).
  - The weekly perf / usage / issue read has missed 6 Sundays (11-16 → 12-21).
  - The open-issue count is now ">30 against a cap of 20" (12-26-eod), which is exactly what that read is meant to catch.
  - Recommendation: ESCALATE_TO_MAINTAINER (4th ask).
- **trade-audit** — #3526 at 2026-11-04 (53 days). Reason: the ratings `position_id` join was never dispatched. KEEP_AS_INFO; park it.
- **post-run-validation** — #3500 at 2026-11-02 (55 days). Reason: only the #3420 verify items remain. ESCALATE_TO_MAINTAINER (4th ask): close it.
- **short-side-strategy** — #3502 at 2026-11-02 (55 days). Reason: user-parked on 11-15. Short work is watch-only inside weekly picks (#3897, #3902). The 12-26 correction says the short list "shows no edge". KEEP_AS_INFO.
- **stage-accuracy** — #2450 at 2026-08-20 (129 days). Reason: data-gated.
  - The 12-25 handoff's "quiz-chart test set" (labelled ch. 2–3 charts for the stage classifier) is new stage-accuracy work that is not booked here.
  - KEEP_AS_INFO. Book the quiz set here if it starts.
- **resistance-v2** — #2145, 2026-07-28 (152 days). Reason: user-parked. KEEP_AS_INFO.
- **tuning** — #2113, 2026-07-27 (153 days). Reason: user-parked. KEEP_AS_INFO.
- **extension-stop** — #1960, 2026-07-14 (166 days). Reason: R3 flip is human-gated. KEEP_AS_INFO.
- **floor-quality** — #1913, 2026-07-10 (170 days). Reason: maintainer LOCAL. KEEP_AS_INFO.
- **rolling-start-lens** — ~#1648, 2026-06-18 (192 days). Reason: LOCAL / data-gated. KEEP_AS_INFO.
- **cash-floor-correctness** — #1582, 2026-06-14 (196 days). Reason: NS2 human-gated, NS4 data-gated. KEEP_AS_INFO.
- **sweep-perf** — #1574, 2026-06-13 (197 days). Its parked item (flambda rebuild of the Docker container) is moot since #3843. ESCALATE_TO_MAINTAINER (2nd ask): close it.
- **spy-only-reference** — #1438, 2026-06-03 (207 days). Reason: never dispatched. ESCALATE_TO_MAINTAINER (14th ask).
- **tuning-methods** (PENDING) — no PR ever; the file is dated 2026-05-24 (217 days). ESCALATE_TO_MAINTAINER (14th ask).

## Next Steps staleness (P2)
- **`_index.md` (index-wide)** — 42 days old. All 11 rows flagged on 12-20 still contradict main, plus 3 new ones:
  - **[NEW]** `experiments`: the row says MERGED / "—", and the file's Next Steps say "None. Track WRAPPED". Yet 14 macro-research PRs landed this week, and `experiments.md` `## Completed` is being appended to (#3894, #3899).
  - **[NEW]** `data-foundations`: "next: arm ATB.curated for live universe build". The live universe work that actually shipped is #3910 (true-dollar gate) plus a 319-list month-end build in progress.
  - **[NEW]** `decision-audit`: "next: matured weekly counterfactual". #3851 was closed by #3863.
  - Still wrong from 12-20:
    - `screener`: "read the K=5 cloud runs (#3608)". Done by #3621 on 11-14 (6th cycle).
    - `weekly-snapshot`: "Closed 2026-11-15".
    - Also still wrong: `backtest-infra`, `simulation`, `harness`, `orchestrator-automation`, `sweep-perf`.
- **backtest-infra** — the first Next Step is still "[2026-09-14] PIT top-3000 universe migration — in flight locally" (7th cycle). Steps 1–6 merged in September.
- **data-foundations** — the first Next Step is the #3388 paired 26y read "after merge", which was done in #3489 on 10-31 (7th cycle).
- **experiments** — the first Next Step is "None. Track WRAPPED". Two kits are pending launch (#3895, #3911) and #3883 stays open for the A/B.
- **harness** — dated 11-16 (4th cycle). Unbooked: #3778, #3779, #3843, #3844, #3848, #3857, #3870, #3905.
- **screener** — the 3 stale `PR OPEN` markers are still there (#3785, #3754, #3677, all merged; 4th cycle).

## [info] items needing decision (P3)

Counts come from the handoffs (12-20 → 12-26-eod). There have been no daily summaries since 11-15.

- **Status reconcile PR** — listed in every handoff 12-13 → 12-26-eod (≥9 carries) and in 3 pacer reports. It is docs-only and needs a dispatch, not a decision. Recommended action: ESCALATE_TO_MAINTAINER.
- **#3809 BucketAsymmetry sign-cancel, #3803 SPY bars, #3821 breadth end-date, #3823 budget-record blocker** — each named explicitly in the 12-08/12-13 → 12-22 handoffs. From 12-25 on they appear only as "carried backlog still stands", with no decision recorded.
  - #3809 and #3803: 7 handoffs.
  - #3821 and #3823: 6 and 5 handoffs.
  - Recommended action: ESCALATE_TO_MAINTAINER. Triage these four in the same pass as the issue-cap cleanup (">30 open against 20").
- **Re-enable the GHA orchestrator?** Off since 11-28; 4th pacer ask; no handoff mentions it. Recommended action: ESCALATE_TO_MAINTAINER.
- **#3736 dollar-volume builder and #3775 BASFY repair.**
  - #3736 was last named 12-22. #3910 (true-dollar gate) may supersede it, but nothing records that.
  - #3775 was last named 12-13.
  - Recommended action: ESCALATE_TO_MAINTAINER. Close or keep each.
- **`linter_coverage` policy** (cleanup, since 10-20) and **H-GATE-TWO-VERDICTS-ONE-SHA** (harness, since 09-28). Neither appears in any handoff. Recommended action: ESCALATE_TO_MAINTAINER.
- **#3906 / #3907 half-size tickets** — waiting on the proposal author since 12-26. 2 handoffs, under the threshold. KEEP_AS_INFO. The handoff already says to close both if the answer adds nothing to arm SC.

**Resolved since the last report:**
- #3831: read (#3872), flipped to 40 weeks (#3874).
- #3851: read (#3863).
- #3834 / #3835: A/B GATE-INERT, merged default-off on the user's 12-25 call.
- #3849 / #3850: verified on the 12-24 run.

## Tracks without owner (P4)
- No index row was created in the last 14 days, and every non-MERGED row has an owner. **PASS** on the check as written.
- Live programmes with no live row:
  - **Live-rule backtest universe** (approved 12-26; #3910, #3911; stage 2 in progress locally). It fits `data-foundations` (owner feat-data), whose row should name it. Recommend: KEEP_AS_INFO, but book it there.
  - **Live picks / candidate tracking** (9 PRs this week): booked under the MERGED `weekly-snapshot`. Recommend: reopen it as IN_PROGRESS, or RECOMMEND_NEW_TRACK (4th ask).
  - **Macro / #3883 book-faithfulness research**: booked under the MERGED `experiments`. Recommend: reopen `experiments`, or point the work at `screener` / `stage-accuracy`.
  - **Codebase reorg** (plan `dev/plans/codebase-reorg-2026-12-15.md`): 4/99 tasks done, no PR since #3842 on 12-16 (11 days). Recommend: RECOMMEND_NEW_TRACK (2nd ask). "reorg 1.5+" is carried in 6 handoffs.

## Recurring discussion topics (P5)

`dev/decisions.md` was last modified 2026-05-15 (**226 days**), so P5 cannot run as specified. Recommend: ESCALATE_TO_MAINTAINER (14th ask: retire it or revive it). Read instead from the handoffs and PRs:

- **Live vs backtest universe.** It appears in:
  - the 12-15 decision that live keeps its own rule;
  - the 12-15 overlap measurement (0.33–0.41);
  - the 12-26 AXTI investigation;
  - the 12-26 approval of month-end live-rule lists;
  - #3910 and #3911.

  This is now an approved programme with a pre-fixed decision rule: if the data checks pass, it becomes the baseline whatever the return. Largely RESOLVED in direction. KEEP_AS_INFO.
- **Macro signal faithfulness.** It appears in:
  - #3831 / #3874 (MI40);
  - #3834 (splice, inert);
  - #3882 / #3883 (chart audit, 5 no-build screens, 3 defects fixed);
  - #3894 / #3895 (index previous stage, A/B pending).

  Converging; one A/B left. KEEP_AS_INFO.
- **Shorts.** It appears in #3897, #3902, #3904, the 12-26 "no edge" correction and #3868 (short time-exit screen, carried 5 handoffs). Watch-only. KEEP_AS_INFO. Decide whether #3868 is still worth running given the "no edge" reading.
- **Toolchain / parallelism.** OCaml 5.5 (#3847) is eligible from today. Parallelism stage 0 has been carried since 12-20. KEEP_AS_INFO.

## Diminishing returns (P6)

**Mechanical heuristic: 0 flags. PASS.**

| track | last 5 PRs checked | keyword hits |
|---|---|---:|
| `harness` | #3905, #3870, #3857, #3848, #3844 | 0 |
| `backtest-infra` | #3911, #3895, #3861, #3833, #3832 | 0 |
| `screener` | #3892, #3893, #3801, #3787, #3785 | 0 |
| `data-foundations` | #3910 + 4 older | 0 |
| `weekly-snapshot` | #3904, #3902, #3901, #3900, #3898 | 0 |

**Qualitative notes:**
- `weekly-snapshot`: 8 of its last 9 PRs are `fix(...)`. That is live-path defect discovery on real Friday runs, not a track winding down. KEEP_AS_INFO.
- `experiments`: 2 golden re-pins (#3875, #3876) followed the MI40 default flip, as a default change requires. Not a maintenance drift.

## Capability gaps (P7)
- **Two 26y kits merged, not launched** — index previous stage (#3895, pinned `a26f78fb6`) and live-rule universe (#3911, stage 2 list build at 234/319 on 12-26). Mentioned in `experiments.md` and the 12-26 / 12-26-eod handoffs. Milestone: M5 macro / M6 live parity.
  - Status: blocked on cloud task creation while Remote Control was connected.
  - Recommend: ESCALATE_TO_MAINTAINER. Launch the index runs, which have no dependency, now.
- **Scheduled ops lane is partly down.** Off or not running:
  - orchestrator (since 11-28);
  - daily summaries (since 11-15);
  - budget records (since 11-29; #3823);
  - weekly perf / issue read (6 missed).

  The open-issue count is now 50 % over cap. Running: pacer, deep scan, prune candidates, BAH sweep. Recommend: ESCALATE_TO_MAINTAINER.
- **#3803 SPY bars stale since 2026-09-28** — 7 handoffs. Milestone: M6 live picks / BAH benchmark. Status: not started. Recommend: ESCALATE_TO_MAINTAINER.
- **`spy-only-reference` / `tuning-methods` disposition** — index only. Milestone: M5.4 / M5.5. Status: never shipped / never started. Recommend: ESCALATE_TO_MAINTAINER.

**Resolved since the last report:**
- #3851 lifecycle read (#3863).
- Momentum A/B read (#3872).
- Forward evidence on the traded pool: partly addressed. The live-rule universe A/B (#3911) puts the backtest on live's rules. The forward-track picks arm itself is still not re-listed.

Follow-up accumulation: **50** open `- [ ]` items in `dev/status/` (47 on 12-20). KEEP_AS_INFO.

## Recommendations
1. **Dispatch the docs-only status reconcile.** It has been carried 9+ times and the index is 42 days old. Scope:
   - reopen `weekly-snapshot` and `experiments`, or add live-picks and macro-research rows;
   - add a `codebase-reorg` row;
   - book #3910 / #3911 and the live-rule programme in `data-foundations`;
   - fix the 14 contradicting index rows;
   - book this week's unbooked PRs (listed in Headline 2);
   - clear the 7th-cycle first Next Steps in `backtest-infra` and `data-foundations`, and the 3 `PR OPEN` markers in `screener.md`;
   - close `sweep-perf` and `post-run-validation`.
2. **Launch the index previous-stage cloud runs** (#3895). They have no dependency, and the 12-26-eod handoff makes this item 1.
3. **Finish live-rule universe stage 2:** the remaining lists, list checks, then pre-registration. The decision rule is already fixed.
4. **Run one issue-triage pass** (>30 open vs a cap of 20) covering #3803, #3809, #3821, #3823, #3736, #3775 and #3868. Record close / keep for each.
5. **Decide the GHA orchestrator** (4th ask). If it stays off, run the weekly perf / usage / issue read locally (6 missed) and unblock budget records (#3823).
6. **Regenerate one weekly list on current main** to exercise #3900–#3904 before the next Friday.
7. **Park or close** `trade-audit`, `cleanup`, `spy-only-reference` and `tuning-methods`. Decide `linter_coverage` and H-GATE-TWO-VERDICTS-ONE-SHA.
8. **Retire or revive `dev/decisions.md`** (226 days).

## Stats
- **49 PRs merged in last 7d** (12-20 12:40 PT → 12-27). By prefix:

  | prefix | PRs |
  |---|---:|
  | `fix` (weekly-picks 8, macro #3874, backtest #3903, base-length #3891) | 11 |
  | `docs` | 8 |
  | `experiment(s)` | 8 |
  | `notes` | 4 |
  | `ops` | 4 |
  | `rules` | 3 |
  | `harness` | 2 |
  | `feat` | 2 |
  | `golden(s)` | 2 |
  | `results` / `screen` / `ledger` | 3 |
  | `strategy` | 1 |
  | `chore` | 1 |

  Total: 49.
- **140 PRs merged in last 30d.**
- Index rows: 4 active / 2 slowing / 15 stalled, out of 21 non-MERGED rows (last report: 2 / 4 / 15). 4 of the stalled rows are user-parked. 2 MERGED rows (`weekly-snapshot`, `experiments`) carried most of the week's work.
- 6 `[info]` items carried ≥3 handoffs; 4 resolved this week.
- 4 capability gaps flagged; 3 resolved.
- Ledger: **2 new entries** since 12-20, both Inconclusive: `2026-12-16-momentum-index-period` and `2026-12-22-ad-splice-rescale`.
- Stale artifacts:
  - `_index.md`: 42 days;
  - newest `dev/daily/`: 2026-11-15;
  - newest weekly perf read: #3567, 11-09 (48 days);
  - newest budget record: `local-2026-11-29`;
  - SPY bars: 2026-09-28;
  - `dev/decisions.md`: 226 days.
- **50** open `- [ ]` follow-ups in `dev/status/`.
- **Method note:** `gh` is not installed in this environment. PR facts come from merge-commit subjects on `main`, the 12-20 → 12-26-eod handoffs, `dev/experiments/_ledger/` and `git log -- dev/status/`.
  - Attribution is by subject keyword and status-file citation.
  - `weekly-picks` PRs count under `weekly-snapshot`.
  - Macro and #3883 PRs count under `experiments`, except #3892 and #3893, which count under `screener`.
  - Kits count under `backtest-infra`.
  - #3910 counts under `data-foundations`.
