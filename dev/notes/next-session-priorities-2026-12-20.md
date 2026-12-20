# Next-session priorities, 2026-12-20

Supersedes `next-session-priorities-2026-12-16.md` (its backlog still stands; this adds the OCaml upgrade and the
candidate-tracking work).

## Decided (user, 12-19 / 12-20)

- **OCaml 5.4.1, goal = OCaml 5 multicore parallelism.** Eio for Async: declined (Async is only in the data
  fetchers). 5.5 is #3847, not before 12-27.
- **Track candidates week to week, live and backtest** ("do all 3"): short tickets carried forward (#3849),
  a watchlist section (#3850), a backtest candidate lifecycle (#3851).
- Shorts: no new short program; the user only wants to see what the screen produces.
- Leave GamePilot worktrees alone.

## Done

- **#3848 OCaml 5.3.0 -> 5.4.1.** CI image, `native_env_setup.sh` (`OCAML_VERSION`, refuses a switch on another
  compiler), Codex cloud pins the 5.4.1 image digest, `cc_linter` labelled-tuple fix. Goldens passed on 5.4.1.
  Local `trading-native` rebuilt on 5.4.1. **#3857**: CI back on `trading-ci:latest` (now 5.4.1).
  Branches cut before 4ab8220df fail locally in `cc_linter` until rebased.
- **#3856 plan: Fork_pool -> domains** (`dev/plans/domains-parallelism-2026-12-20.md`). Stage 0 is a stdlib
  `Domain_pool` + benchmark; stage 1 fixes the shared mutable state (id counters, a `lazy` salt, `Daily_panels`
  LRU, ta-lib reentrancy).
- **#3855 shorts weekly-picks profile.** `WEEKLY_PROFILE=shorts` = record + `enable_short_side true` +
  `max_short_candidates 100` (the record's top-10 short list is emptied by the record-would-skip gate: 12-18 listed
  0). The local Saturday wrapper (`~/.local/bin/trading-weekly-picks.sh`) runs it as a third profile.
- **#3854 candidate lifecycle** in the decision audit (`--lifecycle-csv`, `--lifecycle-summary-csv`); its tests
  caught a real first-row-wins bug.
- **#3846** 12-18 picks merged; the Saturday wrapper now raises `ulimit -n` (launchd's 256 broke the native
  generator) and picks summaries main lacks.
- **Docker Desktop**: already uninstalled.
- Local UNM watch: launchd job `com.difan.trading-watch` (Mon-Fri 15:30 PT), list in
  `~/.config/trading-watch/watch.tsv` (UNM low/close below 67, high above 84, close above 87).

## Open

- **#3852** short tickets in the standing-ticket table, and **#3853** watchlist section: in the gate loop, both on
  their last rework round. After both merge, the **12-26 Saturday run** should show UNM (and the 12-18 bank
  near-misses JPM/ZION/USB/AMP) carried forward: #3849 / #3850 after-merge items.
- **#3851 after-merge reading is blocked**: the only local post-#3139 record audit (vsb-1) covers 2019-2021 and its
  warehouse is on the cloud host. Next: a record-config top-3000 26y backtest with the trade audit, plus a shorts-on
  arm, then `decision_audit --lifecycle-*` where the warehouse lives (cloud by default).
- **#3858** shorts-profile summary still says "Shorts are report-only".
- **#3835** ad_splice_rescale: hold (`do-not-merge`) until the #3834 A/B runs.
- Carried: #3831 Momentum Index 200 days vs weeks A/B (best next research item), reorg 1.5+, `launch_sweep.sh` /
  `sweep_disk_watcher.sh` docker-only, #3821, status reconcile, #3809, #3803, #3823.

## Decisions waiting (deferred to 11:00 PT)

- **Launch the #3851 26y record + shorts-on lifecycle runs on cloud?** Two arms, several hours each. They give the
  first measured answer to "do the screen's candidates develop into the setup, and what do they return?".
  Recommendation: yes, after #3852/#3853 merge.
- **Stage 0 of the domains plan** (`Domain_pool` + benchmark, no call-site change): start now or after #3831?
  Recommendation: after #3831; the plan itself expects little speed gain over fork for minutes-long jobs.
