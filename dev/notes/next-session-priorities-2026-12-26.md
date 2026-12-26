# Next-session priorities, 2026-12-26

Supersedes `next-session-priorities-2026-12-25.md` (its backlog still stands where repeated below).

## Done since 12-25

- **#3883 screens settled:** all five book-rule questions are no-build (#3886, #3888, #3890, #3892, #3893).
- **#3883 code defect 1:** the macro check never knew the index's previous stage. Default-off flag
  `index_prior_stage_from_bars` (#3894) and the 26-year A/B kit (#3895) are merged. The flag moves the market trend on
  123 Fridays but the long gate on only 11 (10 closed, 1 opened).
- **Weekly picks for 12-18 and 12-24** regenerated and published at `354c52025`. Four faults were fixed on the way:
  refused downloads counted as missing names, so 12-18 first ran on a third of the prices (#3896); the shorts list
  cut to 100 names before dropping those without a structural stop (#3897); a Thursday list replayed Thursdays, not
  Fridays, for its standing tickets (#3898).
- **Checks asked for on 12-20 pass** (#3849, #3850): the 12-24 shorts run carries UNM as an open short and its watchlist
  follows UNM, JPM, ZION, USB and AMP. None of the five triggered. UNM is marked invalidated because it
  touched its planned stop on 12-24 before the entry filled; its order stays open. The banks' "invalidated" is an
  artefact, see Next item 3.

## Next

1. **Launch the five 26-year A/B sessions** (kit `dev/experiments/index-prior-stage-*`, one per seed, 4.5-5.5 h each).
   Blocked on 12-26: cloud tasks cannot be created while the session is on Remote Control. Briefs are local:
   `~/.config/trading-briefs/brief-ips-k{0..4}.md`, pinned to `a26f78fb6`. Check for `results/index-prior-stage-*`
   branches first. When reading: one shared 2023-10 trade is worth about 0.20 log per seed, right at the HARM line, so
   report each seed beside it, and give the analyst `ADDENDUM-1.md`.
2. **Holiday-week tickets:** the replay skips a Friday the market was closed, so a ticket first placed on the 12-24 list
   never shows as open later. 2027-01-01 is also a Friday. Decide whether live lists should replay such a week on its
   last trading day (`screen_holiday_friday_weeks` is the strategy's own, default-off, version).
3. **Watchlist status of skipped names:** a name skipped for a fallback stop gets a stop 4 % from its trigger, which can
   already be on the wrong side of the price. JPM, AMP, USB and ZION were marked invalidated on the first trading day
   for that reason, so the status says nothing about the setup. Judge such rows without a stop, or against a
   structural level.
4. **Private shorts report:** the rendered report shows only five shorts, and its skipped-names table has no limit (about
   280 rows now). Both are in `render_weekly_report`.
5. **#3883 defects 2 and 3:** lifecycle returns on raw closes; the sector band hard-wired in `macro_inputs.ml`. Also,
   `macro_dump` silently reads the uncleaned local breadth copy when `--breadth-data-dir` is omitted.
6. **Quiz-chart test set**, parallelism stage 0 (`dev/plans/domains-parallelism-2026-12-20.md`), OCaml 5.5 (#3847, from
   12-27), #3868 short time-exit screen.
7. Housekeeping: 35 open issues against a cap of 20, status-file reconcile, reorg 1.5+.

## Correction to the 12-21 note

Skipped short candidates did **not** keep falling. The table's returns are signed for the short side, so the negative
4, 8 and 12-week medians mean those stocks rose. The typical name on the short list shows no edge.

## Decisions waiting (deferred to 11:00 PT)

None.
