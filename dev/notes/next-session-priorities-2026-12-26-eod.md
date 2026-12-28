# Next-session priorities, 2026-12-26 (end of day)

Supersedes `next-session-priorities-2026-12-26.md`; its "Done" list and its correction to the 12-21 note still stand.
Main CI was green at `0104f8a76`. Open PR: #3907 only (`do-not-merge`).

## New: a backtest universe built with live's rules

The user approved this on 12-26. The backtest uses one top-3000 list a year (May 31). Live rebuilds weekly: close at
least $5, at least $1M average daily dollar volume, REITs and preferreds excluded, no size cap. The plan is month-end
lists for 2000-2026 from live's own program (`build_eligible_universe_runner.exe`), read through `universe_schedule`.

**Decision rule, fixed before any 26-year result:** if the data checks pass, this becomes the new baseline whether
returns go up or down. The reason is matching live, not a better number. No name is ever added by hand.

**Stage 1, done locally** (June 2025 to June 2026, one seed, a wiring check and not evidence about returns):

- The lists work unchanged in `universe_schedule`. By May 2026 a third of live-rule names are not on the yearly list.
- The question that started this was why AXTI is never bought. The list is not the only reason: with AXTI forced onto
  every weekly list, `trades.csv` is byte-identical. When its Stage 2 was fresh (June-July 2025) it ranked 46-272
  against a cap of 20. By its first live-eligible Friday (10-03) it was 14 weeks into Stage 2, against a limit of 4. Its
  best later rank was 37. On 12 of the 13 Fridays when only rank cut it, it also had no structural stop.
- Do not loosen those rules for one stock. Checking stops before the cap was already HARM over 26 years (#3758).
- Total return: yearly -3.1 %, month-end -8.3 %, weekly -11.2 %. One year on one path does not rank the lists.
- `scenario_runner.exe --emit-candidates` gives the drop reason per name per Friday; `trade_audit.sexp` does not.

**Stage 2, in progress.** Local files are in `/Users/difan/Projects/trading-1/.sweep-output/live-rule-universe/`:
`lists/`, `monthends.txt`, `lists.log`, `counts.txt`, and `diagnostic/` (stage 1 scripts and specs).

1. **Confirm the list build finished:** 319 lists expected; 234 existed at 23:34 PT. `counts.txt` is written last. To
   fill gaps, run `one_list.sh <lists dir> <date>` for each missing date.
2. **Check the lists:** counts by year (a $1M floor was stricter in 2000), renamed tickers listed twice, and price-data
   gaps. Model: `dev/scripts/build_monthly_universe_warehouse.sh` (its alias maps and twin scan). The store edit that
   ends `SGP_old1` on 2009-11-03 was still in place on 12-26.
3. **Write the pre-registration and kit**, with the decision rule above: 5 seeds over 26 years against the current
   record. The price warehouse must cover every name on any list. The kit goes through the normal PR gates.
4. **Launch on cloud** after it merges.

## Next

1. **Launch the index previous-stage runs** (kit `dev/experiments/index-prior-stage-*`). They are ready and do not depend
   on the universe work. Remote Control, which blocked them, was disconnected at the end of 12-26. No
   `results/index-prior-stage-*` branch existed then; check again before launching. Five sessions side by side, 4.5-5.5 h
   each, from `~/.config/trading-briefs/brief-ips-k{0..4}.md`, pinned to `a26f78fb6`. When reading: one shared 2023-10
   trade is worth about 0.20 log per seed, right at the HARM line, so report each seed beside it, and give the analyst
   `ADDENDUM-1.md`.
2. **Stage 2 above.**
3. **Read new `experiment/proposed` issues.** #3906 (half-size tickets) had no author reply on 12-26. If the answer adds
   nothing to arm SC of `path-stability-2026-10-23`, close it and #3907.
4. **First Saturday picks with the 12-26 fixes:** a ticket first placed on the 12-24 list should show as open, and JPM,
   AMP, USB and ZION should no longer be marked invalidated.
5. **OCaml 5.5** (#3847, from 12-27), then parallelism stage 0 (`dev/plans/domains-parallelism-2026-12-20.md`).
6. **Small leftovers:** the shorts report's skipped-names table has no limit; `macro_dump` silently reads the uncleaned
   local breadth copy when `--breadth-data-dir` is omitted; the report renderer crashes on `-long-limit 0`; no test covers
   how strict the proposal checker is without its executable.
7. **Backlog:** quiz-chart test set, #3868, more than 30 open issues against a cap of 20, status-file reconcile, reorg 1.5+.

## Decisions waiting (deferred to 11:00 PT)

- **Delete five leftover folders from the faulty picks runs?** `dev/data/partial-weekly-picks-2026-12-*` in the main
  checkout, 1.5 GB. The lists were regenerated and published, so deleting is recommended; it cannot be undone.
