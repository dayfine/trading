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
  touched its planned stop on 12-24 before the entry filled; its order stays open. The banks' "invalidated" was an
  artefact, fixed in #3900.
- **Weekly-picks follow-ups, all merged:** skipped names are no longer judged on a stop that comes from no chart level
  (#3900); orders placed from a holiday-week list carry over (#3901); the shorts report lists every short (#3902) and its
  heading says so correctly (#3904). No weekly list has been regenerated with these yet.
- **#3883 code defects 2 and 3** (#3903): forward returns are split-free, and the sector stage uses the configured
  slope band. #3883 stays open for the index previous-stage A/B only.
- **Experiment proposals** (#3905): another agent fills in `.github/ISSUE_TEMPLATE/experiment-proposal.md`; intake and
  scheduling follow `dev/rules/experiment-proposals.md`. The first one, #3906 (half-size tickets), waits on its
  author: a 7 % ceiling was already run (arm SC of `path-stability-2026-10-23`) and lost in 6 of 6 seeds.

## Next

1. **Launch the cloud runs.** Blocked on 12-26: cloud tasks cannot be created while the session is on Remote Control.
   - **Index previous stage** (kit `dev/experiments/index-prior-stage-*`): five sessions side by side, one per seed,
     4.5-5.5 h each. Briefs are local: `~/.config/trading-briefs/brief-ips-k{0..4}.md`, pinned to `a26f78fb6`. Check for
     `results/index-prior-stage-*` branches first. When reading: one shared 2023-10 trade is worth about 0.20 log per
     seed, right at the HARM line, so report each seed beside it, and give the analyst `ADDENDUM-1.md`.
   - **`half-ticket`** (#3906) is not ready to launch: the acceptance was withdrawn, and its queue row (#3907) carries
     `do-not-merge`. Decide again when the author answers; close both if the answer adds nothing to arm SC.
2. **Read new `experiment/proposed` issues** at session start.
3. **First Saturday picks with the fixes above:** check that a ticket first placed on the 12-24 list shows as open, and
   that JPM, AMP, USB and ZION are no longer marked invalidated.
4. **Small leftovers:** the shorts report's skipped-names table has no limit (about 280 rows); `macro_dump` silently
   reads the uncleaned local breadth copy when `--breadth-data-dir` is omitted; the report renderer crashes on
   `-long-limit 0`; no test covers how strict the proposal checker is without its executable.
5. **Quiz-chart test set**, parallelism stage 0 (`dev/plans/domains-parallelism-2026-12-20.md`), OCaml 5.5 (#3847, from
   12-27), #3868 short time-exit screen.
6. Housekeeping: more than 30 open issues against a cap of 20, status-file reconcile, reorg 1.5+.

## Correction to the 12-21 note

Skipped short candidates did **not** keep falling. The table's returns are signed for the short side, so the negative
4, 8 and 12-week medians mean those stocks rose. The typical name on the short list shows no edge.

## Decisions waiting (deferred to 11:00 PT)

None.
