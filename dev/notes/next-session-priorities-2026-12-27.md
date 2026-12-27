# Next-session priorities, 2026-12-27

Supersedes `next-session-priorities-2026-12-26-eod.md`. Main CI was green at `197493956`; #3911 merged after that as
`8eb345220`. Open PR besides this note: #3907 (`do-not-merge`).

## Next

1. **Watch the five live-rule-universe runs** (launched 12-27, chains started about 04:28 PT; expected 5-6.5 h per seed).
   - Kit: `dev/experiments/live-rule-universe-2026-12-27`, pinned to `8eb34522009c131cf4f09c68f7104d8978737e99`. Each seed
     publishes to `results/live-rule-universe-k{0..4}`.
   - Sessions: [k0](https://claude.ai/code/session_013VUubfoAFUfbja6EkA9Puz),
     [k1](https://claude.ai/code/session_013VUubevYyKPuSD8eMXn9HR),
     [k2](https://claude.ai/code/session_013VUubgfAKvrsrAbuAMRKR9),
     [k3](https://claude.ai/code/session_013VUubekj8bkQYSuZnvMREG),
     [k4](https://claude.ai/code/session_013VUubfPfPAp5QCtAQkgWEV).
   - **k2 and k3 cannot publish yet:** auto mode refused their `add_repo`. The user has to send each one "You may add
     dayfine/trading-results with push access." The backtests run without it, but the results stay in the sandbox until then.
   - Creating cloud tasks is refused while the launching session is on Remote Control.
2. **Index previous-stage A/B: read and merged (#3914), INCONCLUSIVE.** Median log difference -0.105, 5/5 seeds negative,
   median drawdown unchanged. The whole loss is one trade (MMYT, listed 2023-10-06) that the flag never buys. The flag
   stays off. What remains is the decision below.
3. **Read the live-rule A/B** when its five seeds publish. The user's rule: if the data checks pass, the live-rule lists
   become the baseline whether returns rise or fall. The 5 % line on defective trades in the bar walk is the
   dispatcher's own choice, not the user's.
4. **#3906 / #3907 (half-size tickets):** the accept was withdrawn, since arm SC already ended lower on 6 of 6 seeds.
   Close both if nothing new is posted.
5. **First Saturday picks with the 12-26 fixes:** a ticket first placed on the 12-24 list should show as open, and JPM,
   AMP, USB and ZION should no longer be marked invalidated.
6. **OCaml 5.5** (#3847), then parallelism stage 0 (`dev/plans/domains-parallelism-2026-12-20.md`).

## Decisions waiting (deferred to 11:00 PT)

- **Index previous-stage flag (#3883 defect 1).** Options: (a) keep it off; (b) turn it on as it is and accept the measured
  cost; (c) correct both halves together, the previous stage and the Stage 3 index vote, which the code counts as Bearish and
  the book calls caution (needs a new default-off field and a pre-registration); (d) stop work on it.

## Check in the live-rule read

- **The control arm differs from the older A/B's control.** k2 has nearly the same return (572 %) but a worst drawdown of
  25.65 % against 31.25 %; k4 returned 567 % against 635 %. The runs read different warehouses (`live-rule-13158` against
  `v13pit-12710`), and #3903 changed `macro_inputs.ml` between the two builds. Find the cause from the k2 equity curve
  before trusting the comparison.

## Done on 12-27

- **The month-end lists were rebuilt.** The first build applied the $1M volume floor to split-adjusted volume, which uses
  future information; #3910 fixed the builder. 318 cleaned lists are in R2 as `live-rule-lists-2026-12-27b`. The
  earlier `live-rule-lists-2026-12-27` still holds duplicates: do not use it.
- **Cleaning dropped** 207 foreign or futures series mislabelled as NYSE stocks, 86,879 duplicate-ticker entries, and
  smaller groups of bad price series. Rules, counts and known leftovers are in the kit's `PREREG.md`.
- **Warehouse** `live-rule-13158` (13,158 names, 26,319 files) is in R2 and verified against the local copy in
  `.sweep-output/live-rule-universe/wh/out` in the main checkout. Both arms read it.
- **Kit #3911** passed its results review at the final commit and merged.
- 86 local `splits.csv` files each gained one row dated 2026-10-01 or later. Backup:
  `.sweep-output/live-rule-universe/splits-backup-2026-12-27/`.
- The five `partial-weekly-picks-2026-12-*` folders were deleted, as the user approved.

## Found, not acted on

- **The record trades some mislabelled series too:** 7-12 of about 600 trades per seed are in names a rough test flags,
  worth between -0.1 % and +5 % of total trade profit. What those trades crowded out was not measured.
- **The backtest enforces no sector count limit.** `max_sector_concentration` (5) is read only by the
  `backtest/optimal` diagnostic, and `max_unknown_sector_positions` (2) is read nowhere, although
  `dev/notes/data-gaps.md` and `dev/notes/sector-data-plan.md` say the cap of 2 is implemented. No issue is filed.
- **Duplicate tickers may affect the record's lists and the live picks:** some warrants carry the common stock's
  volume, and AZN is an off-exchange series while AZN_old is the NYSE one.
- `~/Projects/wt` plus GamePilot was about 33 GB, over the 30 GB budget. Most worktrees there are GamePilot's, which are
  not this project's to remove.

## Carried over

- Small leftovers: the shorts report's skipped-names table has no limit; `macro_dump` silently reads the uncleaned local
  breadth copy when `--breadth-data-dir` is omitted; the report renderer crashes on `-long-limit 0`; no test covers how
  strict the proposal checker is without its executable.
- Backlog: quiz-chart test set, #3868, more than 30 open issues against a cap of 20, status-file reconcile, reorg 1.5+.
