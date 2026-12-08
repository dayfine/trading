# Track Pacer Report — 2026-12-06

## Summary
- Tracks audited: 50 index rows. Cadence was run on the 21 non-MERGED rows: 20 IN_PROGRESS, plus `tuning-methods`, which is PENDING. The 29 MERGED rows are exempt.
  - The 11-15 report had 25 non-MERGED rows. #3641 applied the user's 11-15 decision: it closed `arc-readiness`, `rename-twin-dedup`, `support-floor-stops` and `weekly-snapshot`, and parked `tuning`, `sweep-perf`, `resistance-v2` and `short-side-strategy`.
- Active (≥1 PR last 7d): 4
- Slowing (7–30d since last PR): 4
- Stalled (>30d): 13. 4 are parked by the user's 11-15 decision and 2 are newly stalled.
- [info] items needing decision: 5. 3 handoff items have been carried for ≥3 handoffs, and 2 standing index items are unchanged since 11-15.
- Capability gaps flagged: 7. 4 resolved since the last report.

**Headline 1: the scheduled automation lane has been down for three weeks, and nothing reconciles the index.**
- **Orchestrator:** it failed every run from 11-15 on `ANTHROPIC_API_KEY` "Credit balance is too low", and was disabled on 11-28 with the user's OK (handoff 11-29).
  - The newest `dev/daily/` summary is 2026-11-15.
  - 36 `ops(budget)` records in 30 days logged $0.0000 runs (11-16 → 11-28).
- **Track pacer:** no report for 11-22 or 11-29. This is the first report since #3635.
- **Weekly perf / usage review:** the newest is #3567 (11-09). The 11-16, 11-23 and 11-30 reviews did not run.
- **Deep health scan:** it ran on 11-10 and then on 12-01 (#3770, merged 12-05). The 12-01 run worked because the key was deleted on 11-29 and the workflow fell back to OAuth.
- **`_index.md`:** it was last touched 11-15 (#3641), 21 days ago. Six rows now contradict their files (P2).

**Headline 2: the selection programme is still the only active strategy work, and it is still finding no lever.**
- 7 ledger entries since 11-15:
  - 0 Accept;
  - 4 Inconclusive: virgin-supply correctness, nav-scale, universe-depth, universe-depth rerun;
  - 3 Reject: gate-before-cap, score floor ≥95/96, score floor ≥85–91.
- Over the 11-12 → 12-01 run of screens that makes **16 entries and 0 Accept**.
- The one default change in the period was a correctness flip, not a performance promotion: `virgin_supply_basis` became `One_basis` (#3666, then #3677, user decision 11-17).
- The next wave, scoring axes (#3783, B2/B3/B4/E0 built in #3784–#3787, kit #3788), first runs offline pre-screens P1–P4 that can only cancel arms. That is the right shape after a run like this.

**Headline 3: the live-picks parity work happens under a closed track.**
- `weekly-snapshot` is MERGED in the index ("Closed 2026-11-15: no next step queued").
- Its file has since taken three #3726 entries: #3731 on 11-26, then #3746 and #3747 on 11-29.
- Still open on parity:
  - #3753, the picks macro parity;
  - #3726's remaining F5, the screen-time volume waiver.
- The 13-Friday picks gap flagged last report is resolved:
  - #3647 and #3749 backfilled 08-21..11-27;
  - #3694 and #3744 published the 11-20 and 11-27 summaries.

## Active tracks (≥1 PR last 7d)
- **screener** — 15 PRs. Theme: the selection / tail-admission programme.
  - Builds: #3754 (`cap_longs_after_stop_gate`, default-off), #3784 (B2, RS-flat points), #3785 (B4, score tiers) and #3787 (B3, RS trend lookback).
  - Experiments: #3755 and #3758 (gate-before-cap, Reject), #3769 and #3772 (score floor, Reject), #3773, #3776 and #3780 (score-floor-2, provisional HARM plus the F86 rerun), and #3788 (scoring-axes kit).
  - Notes and plans: #3767, #3782, #3783.
- **backtest-infra** — 1 PR: #3786 (E0, score components in `candidates.sexp` and `trade_audit.sexp`). The file was updated 12-06.
- **harness** — 2 PRs: #3778 (`experiment_privatize.sh`) and #3779 (436 data tables moved to trading-results). Theme: price-bearing data out of the public repo. Neither is booked in `harness.md` (P2).
- **orchestrator-automation** — 1 PR: #3777, a `[main-fix]` that moved the fastexit gate test's dated fixtures to 2099 (a time bomb). It is maintenance, and the track's actual subject, the GHA orchestrator, is disabled.

**Exempt or unbooked work this week:**
- **universe-depth rerun:** #3751 (11-29, INCONCLUSIVE). No track; it reads the pit-v13 lists.
- **Ops:** #3770 (deep scan), #3771 (prune candidates), #3757 (opam chore), #3781 (handoff).

## Slowing tracks (7–30d since last PR)
- **data-foundations** — last PR #3734 was 9 days ago (11-27).
  - Theme: pit-v13 repair: #3727 (twin dedupe), #3734 (top-3000 nested inside top-4000), #3730 (split-corpus bars moved to trading-results).
  - #3736 (dollar-volume builder) is carried as P1 in three handoffs (P3).
  - Recommendation: KEEP_AS_INFO.
- **cleanup** — last PR #3630 was 21 days ago (11-15). Theme: the `screener.ml` split.
  - Its only next task is the `linter_coverage` test-file policy decision, open since 10-20 (P3).
  - Recommendation: ESCALATE_TO_MAINTAINER. Decide the policy or park the row.
- **backtest-perf** — last PR #3567 was 27 days ago (11-09). Theme: the weekly perf / issue / usage read.
  - Three weekly reads have been missed since (Headline 1).
  - **It stalls next week.**
  - Recommendation: ESCALATE_TO_MAINTAINER. Run the 12-07 read, or decide whether it moves to a local session while GHA is off.
- **simulation** — last PR #3557 was 28 days ago (11-08). Theme: #3535 cloud corporate-action staging.
  - #3697 (scenario `initial_cash`, 11-23) is simulation-adjacent, but it is booked in `backtest-infra`.
  - **It stalls next week.**
  - Recommendation: KEEP_AS_INFO. Refresh or park it (P2).

## Stalled tracks (>30d since last PR)
- **trade-audit [NEW]** — last PR #3526 at 2026-11-04 (32 days).
  - Reason: the ratings `position_id` join has not been dispatched.
  - #3786 filled the audit's `score_components` fields under `backtest-infra`, not this row.
  - Recommendation: KEEP_AS_INFO. Park it with a named blocker, as #3641 did for four rows.
- **post-run-validation [NEW]** — last PR #3500 at 2026-11-02 (34 days).
  - Reason: only #3420's `[after-merge]` verify items remain, and the header is still dated 09-20.
  - Recommendation: ESCALATE_TO_MAINTAINER. Close it once the verify items are run, or fold them into an issue.
- **short-side-strategy** — last PR #3502 at 2026-11-02 (34 days). Reason: parked by the user on 11-15, waiting on the close-out (a)/(c) decision. Recommendation: KEEP_AS_INFO.
- **stage-accuracy** — last PR #2450 at 2026-08-20 (108 days). Reason: the broad-universe WF-CV is data-gated. Recommendation: KEEP_AS_INFO.
- **resistance-v2** — last PR #2145 at 2026-07-28 (131 days). Reason: parked by the user on 11-15 (#3527 grade basis; the WF-CV is LOCAL). Recommendation: KEEP_AS_INFO.
- **tuning** — last PR #2113 at 2026-07-27 (132 days). Reason: parked by the user on 11-15 (the #1327 enable-commit). Recommendation: KEEP_AS_INFO.
- **extension-stop** — last PR #1960 at 2026-07-14 (145 days). Reason: the R3 flip is human-gated. Recommendation: KEEP_AS_INFO.
- **floor-quality** — last PR #1913 at 2026-07-10 (149 days). Reason: deep-warehouse work, maintainer LOCAL. Recommendation: KEEP_AS_INFO.
- **rolling-start-lens** — last PR ~#1648 at 2026-06-18 (171 days). Reason: LOCAL and data-gated. Recommendation: KEEP_AS_INFO.
- **cash-floor-correctness** — last PR #1582 at 2026-06-14 (175 days). Reason: NS2 is human-gated and NS4 is data-gated. Recommendation: KEEP_AS_INFO.
- **sweep-perf** — last PR #1574 at 2026-06-13 (176 days). Reason: parked by the user on 11-15 (the local flambda rebuild). Recommendation: KEEP_AS_INFO.
- **spy-only-reference** — last PR #1438 at 2026-06-03 (186 days).
  - Reason: it was never dispatched, and the 11-15 decision did not cover it.
  - Recommendation: ESCALATE_TO_MAINTAINER (11th ask). Close it or park it.
- **tuning-methods** (PENDING) — no PR ever; the file is dated 2026-05-24 (196 days).
  - The 11-15 decision did not cover it.
  - Recommendation: ESCALATE_TO_MAINTAINER (11th ask). Close it or park it.

## Next Steps staleness (P2)
- **`_index.md` (index-wide) [NEW]** — not touched since 11-15. These rows contradict their files or main:
  - `screener`: still "next: read the K=5 cloud runs (#3608)", which was done by #3621 on 11-14 (3rd cycle).
  - `backtest-infra`: still "11-15: #3634 obs reader". The file records #3697 and #3786.
  - `weekly-snapshot`: MERGED / "no next step queued", but the file has the #3726 entries from 11-26 and 11-29.
  - `data-foundations`: still "asset-type blocklist MERGED (#1939)". The file records the pit-v13 repair from 11-26.
  - `harness`: still "11-02: #3508".
  - `orchestrator-automation`: does not say the GHA orchestrator has been disabled since 11-28.
- **screener [NEW]** — `screener.md` (12-06) has **3 stale `PR OPEN` markers**, all of them merged:
  - #3785 (merged 12-06);
  - #3754 (merged 11-30);
  - #3677 (merged 11-18).

  The file's own tripwire (`grep -n 'PR OPEN'`) catches this. #3784 (B2) and #3787 (B3) are booked in no status file.
- **backtest-infra** — the first Next Step is still "[2026-09-14] PIT top-3000 universe migration — in flight locally". Steps 1–6 merged in September (4th cycle).
- **data-foundations** — the first Next Step is still "the paired 26y read … runs after merge". It was read in #3489 on 10-31 (4th cycle). The file was touched on 11-26 and 11-27, but the list was not reconciled.
- **orchestrator-automation** — the file is dated 09-04. Not recorded:
  - #3576;
  - the 11-15 → 11-28 credit failures;
  - the 11-28 disablement;
  - the 11-29 key deletion, with the OAuth fallback.

  Recommend recording how to re-enable it (`gh workflow enable orchestrator.yml`).
- **harness** — dated 11-16. #3701, #3706, #3733, #3778 and #3779 are not booked.
- **simulation** — dated 11-02 (3rd cycle).
- **post-run-validation** and **backtest-perf** — the headers are dated 09-20 and 09-22 (3rd cycle).

## [info] items needing decision (P3)

There are no daily summaries after 11-15, so the counts below come from the "Decisions waiting" and "Next" sections of the handoffs of 11-29, 11-30 and 12-05. `_index.md` carries no `[info]` tags.

- **pit-v13 `composition-raw` WIP**: keep, land or drop the local branch `backup/pit-v13-composition-raw-wip-2026-11-28`. Carried since 2026-11-29, 3 handoffs. Recommended action: ESCALATE_TO_MAINTAINER.
- **File universe-depth analyst defects D1–D10 as issues**: they are still unfiled; the recommendation is yes, one issue per class. Carried since 2026-11-29, 3 handoffs. Recommended action: ESCALATE_TO_MAINTAINER.
- **#3736 dollar-volume builder**: P1 in all three handoffs and never dispatched. Carried since 2026-11-29, 3 handoffs. Recommended action: ESCALATE_TO_MAINTAINER. Dispatch it or demote it.
- **H-GATE-TWO-VERDICTS-ONE-SHA**: still the harness index row's next task. Open since 2026-09-28, with no reconcile since 11-15. Recommended action: ESCALATE_TO_MAINTAINER.
- **`linter_coverage` test-file policy**: still the cleanup index row's only next task. Open since 2026-10-20. Recommended action: ESCALATE_TO_MAINTAINER.
- **Re-enable the GHA orchestrator? [NEW, 1 handoff]** No decision has been recorded since the 11-28 disablement. Now that `ANTHROPIC_API_KEY` is gone, a run would bill the plan through OAuth. KEEP_AS_INFO. It gates whether anything reconciles the index (P2).

**Resolved since the last report:**
- The `ANTHROPIC_API_KEY` balance: the key was deleted on 11-29, and the OAuth fallback worked for the 12-01 deep scan (#3770).
- Picks cap-before-gate: answered by gate-before-cap Reject (#3758), so the picks keep matching the backtest.
- 11-14 Q3, whether the orchestrator may take local items: moot while it is off.
- The 8 escalated rows of 11-15: decided by #3641.

**Dropped from the handoffs without a recorded answer** (last seen 11-30):
- `Entry_walk` export widening (recommend keep);
- the backtest wrong-side guard (recommend skip);
- `TRADING_RESULTS_READ_TOKEN` (recommend defer);
- the matchers pre-rewrite bundle deletion.

The 11-15 items "#3527/#2973 split-basis disposition" and "deep-scan R1/R3 scope" have not been asked again since the summaries stopped.

## Tracks without owner (P4)
- No index row was created in the last 14 days, and every non-MERGED row has an owner. **PASS** on the check as written.
- Programmes with work and no live row:
  - **Live-picks parity (#3726, #3753)**: the work is booked in the MERGED `weekly-snapshot` file. Recommend: RECOMMEND_NEW_TRACK, or reopen `weekly-snapshot` as IN_PROGRESS (owner: dayfine LOCAL + feat-weinstein).
  - **Scoring axes (#3783, B1–B4 / E0–E4)**: split between `screener` and `backtest-infra`. That is acceptable; it needs no row of its own if `screener.md` books B2/B3. KEEP_AS_INFO.
  - **Split-basis cluster (#2973)**: carried (see P7). KEEP_AS_INFO.

## Recurring discussion topics (P5)

`dev/decisions.md` was last modified 2026-05-15 (**205 days**), so P5 cannot run as specified. Recommend: ESCALATE_TO_MAINTAINER (11th ask: retire it or revive it). Read instead from the handoffs, the ledger and the results PRs:

- **The shortlist is cut before the stop gate.** It appears in:
  - the universe-depth rerun (#3751): "depth displaces because the shortlist is cut before the stop gate";
  - the multi-Friday screen (11-30 handoff): 10 buyable top-20 names against 346 anywhere;
  - gate-before-cap (#3758, Reject);
  - the picks cap question (11-29);
  - score floors (#3772, #3776): "a floor filters recipes, it does not grade quality".

  RESOLVED as a mechanism question: every arm that moved the cut failed. KEEP_AS_INFO. The scoring-axes plan already lists these as closed.
- **Live picks diverge from the backtest.** It appears in:
  - #3726 (stop parity: 0–2 of 20 tickets would pass the record's gates);
  - #3753 (macro reads the index only; Bearish against the backtest's Neutral on 6 of 10 reopen dates);
  - F5 (volume waiver).

  Two PRs merged and two items remain. RECOMMEND_NEW_TRACK (see P4).
- **Data-quality findings in the PIT lists and bars.** They appear in:
  - #3727 and #3734 (pit-v13 dedupe and nesting);
  - #3775 (BASFY 2017-10-06 bad print, `kind/finding`);
  - D1–D10 (MDS splice, SWAY ticker reuse);
  - #3774 (r2 pull retry).

  KEEP_AS_INFO. The #3775 repair is sequenced after the rerun preflight.
- **Price-bearing data moved to private storage.** It appears in #3673, #3675, #3678, #3680, #3701, #3730, #3778 and #3779. The mechanism landed: `experiment_privatize.sh` and `private-manifest.md5`. RESOLVED. The 12-05 handoff P2 still owes the CLAUDE.md on-demand table row.
- **Split basis (#2973).** Progress since 11-15:
  - #3661 (failed-breakout gate, one basis);
  - #3666 and #3677 (virgin test and supply grade, one basis, now the default).

  6 `(issue 2973)` rows are still `open` in `dev/findings/registry.sexp`. KEEP_AS_INFO.

## Diminishing returns (P6)

**Mechanical heuristic: 0 flags. PASS.**
- `screener`, last 5 (#3787, #3785, #3784, #3754, #3677): 0 hits.
- `harness`, last 5 (#3778, #3733, #3706, #3701, #3692): 0 hits.
- `backtest-infra`, last 5 (#3786, #3697, #3626, #3625, #3634): 0 hits.
- `orchestrator-automation`: last 2 are #3777 (`[main-fix]`) and #3576. 0 keyword hits, but both are upkeep.

**Qualitative note (KEEP_AS_INFO):**
- `orchestrator-automation`'s only PRs in 30 days are a CI time-bomb fix and an auth secret, and its subject workflow is disabled.
- Recommend parking the row with "GHA orchestrator disabled 11-28; re-enable is a user decision". That would match how #3641 handled the other user-gated rows.

## Capability gaps (P7)
- **Live-picks parity with the backtest [NEW framing]** — mentioned in `weekly-snapshot` (MERGED row, live file) and in the 11-29, 11-30 and 12-05 handoffs; milestone: M6.1 / M6.5. Status: #3746 and #3747 merged, #3753 (macro parity) not started, #3726 F5 open. Recommend: ESCALATE_TO_MAINTAINER (give it a live row).
- **Scheduled ops lane down** — this covers the orchestrator, pacer (11-22, 11-29), weekly perf / usage review (3 weeks) and the 11-17 / 11-24 deep scans. Milestone: none, but this lane is what notices stale index rows and lost decisions. Status: not restarted. Recommend: ESCALATE_TO_MAINTAINER.
- **#3736 dollar-volume builder** — mentioned in `data-foundations` (via #3735) and in three handoffs; milestone: M5.3 / M7.0. Status: not started. Recommend: ESCALATE_TO_MAINTAINER.
- **Split-basis cluster (#2973) has no row** — mentioned in the registry, `resistance-v2` (parked), `short-side-strategy` (parked) and `screener`; milestone: M6.4. Status: partly fixed (#3661, #3666, #3677), 6 rows still open. Recommend: KEEP_AS_INFO (downgraded from ESCALATE, since fixes are landing).
- **#3775 BASFY bar repair plus registry row** — mentioned in the 12-05 handoff and registry; milestone: M5 data integrity. Status: waiting on the k3/k4 rerun preflight. Recommend: KEEP_AS_INFO.
- **Parked by the user on 11-15** — `tuning` #1327, the `sweep-perf` flambda rebuild, `resistance-v2` bundle certification and the `short-side-strategy` close-out (a)/(c). Milestone: M7 / M5.4. Status: parked. Recommend: KEEP_AS_INFO.
- **`spy-only-reference` / `tuning-methods` disposition** — mentioned in the index; milestone: M5.4 / M5.5. Status: never shipped / never started. Recommend: ESCALATE_TO_MAINTAINER.

**Resolved since the last report:**
- **Weekly live-picks staleness** (13 Fridays): fixed by #3647, #3749, #3694 and #3744. No picks file for **2026-12-04** is on main yet; KEEP_AS_INFO, since it may still be in the local launchd run.
- **Axis observatory P2**: #3634 (`obs_read.sh`), #3637 (`lane.sh`), and lanes #3642, #3648, #3658, #3667, #3671.
- **The 8 escalated rows of 11-15**: closed or parked in #3641.
- **`ANTHROPIC_API_KEY` credit failure**: the key was deleted and the OAuth fallback works (#3770).

Follow-up accumulation: **50** open `- [ ]` items in `dev/status/`, up from 47. KEEP_AS_INFO.

## Recommendations
1. **Decide whether to re-enable the GHA orchestrator** now that it would run on OAuth. Until it is re-enabled, a local session has to do the weekly perf / usage review (3 missed) and the index reconcile (21 days stale).
2. **File one docs-only reconcile PR** that covers:
   - the 6 contradicting index rows;
   - `screener.md`'s 3 stale `PR OPEN` markers and the unbooked #3784 / #3787;
   - the first Next Steps of `backtest-infra` and `data-foundations` (4th cycle);
   - the orchestrator disablement in `orchestrator-automation.md`;
   - #3778 / #3779 in `harness.md`.
3. **Reopen `weekly-snapshot`, or open a `live-picks-parity` row**, for #3753 and #3726 F5. Then dispatch #3753 (ready-for-agent, P1 in two handoffs).
4. **Decide the three items carried for 3 handoffs:** the pit-v13 `composition-raw` WIP, filing D1–D10, and dispatching or demoting #3736.
5. **Decide the two standing index next tasks** that only the maintainer can unblock: `linter_coverage` (cleanup) and H-GATE-TWO-VERDICTS-ONE-SHA (harness). Otherwise park both rows.
6. **Park or close `trade-audit`, `post-run-validation`, `spy-only-reference` and `tuning-methods`**, the same way #3641 parked four rows.
7. **Record answers for the dropped 11-29/30 decisions:** `Entry_walk` widening, the wrong-side guard, `TRADING_RESULTS_READ_TOKEN`, and the matchers bundle. Each has a recommendation, so taking it costs nothing.
8. **Retire or revive `dev/decisions.md`** (205 days).

## Stats
- **27 PRs merged in last 7d** (11-29 → 12-06). By prefix:

  | prefix | PRs |
  |---|---:|
  | `experiment` / `experiments` | 9 |
  | `notes` / `docs` | 6 |
  | `screener` | 2 |
  | `ops` | 2 |
  | `strategy` | 1 |
  | `feat` | 1 |
  | `backtest` | 1 |
  | `harness` | 1 |
  | `plans` | 1 |
  | `results` | 1 |
  | `chore` | 1 |
  | `[main-fix]` | 1 |
- **217 PRs merged in last 30d.** 36 of them are `ops(budget)` records. Weekly totals since the last report: about 34 / 40 / 27.
- 4 tracks active / 4 slowing / 13 stalled, out of 21 non-MERGED rows. Last report: 7 / 6 / 12 of 25. 4 of the stalled rows are user-parked.
- 5 `[info]` items carried ≥3 reconciles or handoffs. 4 resolved; 4 dropped without a recorded answer.
- 7 capability gaps flagged; 4 resolved.
- Ledger: **7 new entries** since 11-15 (0 Accept, 4 Inconclusive, 3 Reject). The newest is `2026-12-01-score-floor-2` (Reject; F86 rerun pending, #3776).
- Findings registry: 10 `open`, 15 `fixed-behind-flag`, 27 `fixed`, 8 `observation`; 16 rows with `guard none`.
- Stale artifacts:
  - newest `dev/daily/` summary: **2026-11-15** (21 days);
  - `_index.md`: 21 days;
  - newest weekly perf read: #3567, 11-09 (27 days);
  - `DEEP_RESULTS.md`: 2026-07-29 (130 days);
  - `dev/decisions.md`: 205 days;
  - newest weekly-picks file on main: 2026-11-27 (12-04 absent).
- **50** open `- [ ]` follow-ups in `dev/status/`.
- **Method note:**
  - `gh` is not available in this environment. PR facts come from merge-commit subjects on `main`, the handoffs of 11-29, 11-30 and 12-05, `dev/budget/`, `dev/experiments/_ledger/` and `dev/findings/registry.sexp`.
  - Attribution is by subject keyword and status-file citation:
    - the selection-programme experiments and #3754 / #3787 count under `screener`, as `screener.md` books #3754;
    - #3777 counts under `orchestrator-automation`;
    - #3778 / #3779 count under `harness`.
  - The orchestrator and pacer outages are inferred from the handoffs and missing artifacts, not from workflow run logs.
