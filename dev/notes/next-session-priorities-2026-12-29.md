# Next-session priorities, 2026-12-29

Supersedes `next-session-priorities-2026-12-28-eod.md`.

## What changed

- **Forward track on the new baseline started** (user, 12-28). `live-rule-afdefa549` runs beside the control `record-484ae7c99`, both
  from 2026-07-03. First run to 12-24: median return -0.3 % against -4.1 % for the control and -0.8 % for SPY. July to December is
  not a blind test for the new track. The first quarter nobody has seen is January to March 2027.
- **Weekly picks clean-up built** (user, 12-28; #3932). The script deletes its price snapshot after publishing. Sharing the
  shorts run's snapshot was dropped as unnecessary. First real use is the next Saturday run: check that no `warehouse` directory is
  left under `dev/data/weekly-picks-*`.
- **No-trend fake-market test: PASS** (user, 12-28; #3939, `dev/experiments/no-trend-market-2026-12-28/RESULT.md`). Forty markets
  without trends: mean -5.9 % over ten years, interval -12.3 % to +1.6 %. It does not test split, dividend or delisting code, or
  faults in real data.
- **Weekly picks against the backtest, first count** (#3942, `dev/weekly-picks/parity.sh`, now a step of every forward run). July to
  December the picks share 74 % of shortlisted names with the new track and 60 % with the control. Two backtest seeds share 88 %
  and 91 %. Two causes found:
  - the picks broke score ties without the screen date and the backtest with it (#3940);
  - the 2026-07-31 list was built without sector ratings and passed validation (#3941; cause unknown, regenerates correctly now).

- **Weekly picks now read ten years of prices** (#3950, closes #3949). They had loaded prices from 2024-06-01 only, while overhead
  resistance looks back 520 weeks. Over the 26 lists from July, buy tickets differ in 4 weeks (2 out, 3 in); market state and
  sectors never. Published lists are kept, with a note in `dev/weekly-picks/README.md`. A list takes about 19 minutes instead of
  about 4, so Saturday's three profiles need roughly an hour and a half.
- **Follow-ups merged:** missing sector funds are named and flagged (#3944, #3941 closed), generator practice seed and trend defaults
  (#3945, #3946, #3947), token report reads live session logs (#3948; a log broken mid-file still stops it, #3823 open).

## Next

0. **After the Saturday 2027-01-02 09:00 picks run** (first on ten-year prices, and 2027-01-01 is a holiday, so it uses 12-31): check it
   finished, that the lists look sane, and that no `warehouse` directory is left under `dev/data/weekly-picks-*`. The job switches
   `~/Projects/trading-1` to `origin/main` and stops if an untracked file there is already on main; six such copies were removed
   on 12-29. Check `git -C ~/Projects/trading-1 status` on Friday.
1. **Small test gaps from #3950's review:** all three highs are equal on the last day of every `compute_last_day` test series, so
   swapping the 130- and 260-week columns passes; `test_live_resistance_sketch` checks one histogram cell only.
2. **Rest of the picks gap:** score differences on 09-18 and 10-23 are not traced; the short price history (#3949) is a candidate, not checked. The market state differs from the new track on
   11-06, 11-13 and 11-27; the index previous-stage flag is the likely reason, not checked.
3. **Generator:** `-seed` still defaults to 0, a reserved seed (#3947's review).
4. **Capture-section reference list.** Section G of the profile card still uses the old record's big winners. Rebuild it from
   warehouse `live-rule-13158` and the month-end lists before the next arm is read.
5. **Mark the record in the observatory tables.** `surface.tsv` and `drift.tsv` (branch `observatory/lane-results`) hold rows measured
   against the old record with nothing on the row to say so.
6. **Known list faults:** the checklist in #3239, each fixed by a rule on every list, then a new pre-registration and rerun.

## Decisions waiting (raise after 11:00 PT, once, together)

- **Is the strategy still fine to trade?** The 13 December answer rested on the old record's +859 %. The new baseline returned 431 to
  574 % over the same 26 years against 701 % for SPY with dividends, with drawdowns of 30 to 35 % against about 57 % for the index in
  2007-09. The case for it is now smaller losses, not higher returns. Recommended: keep tracking it forward and size it as a
  lower-risk holding, not as an index beater.
- **Planted big winners,** the next step of the fake-market plan: count how many planted winners the strategy catches and which rule
  drops the rest. Recommended.

## Know before touching

- Creating cloud tasks is refused while the session is on Remote Control; turning it back on needs Claude in front on the Mac.
- The bad-price pass is thin (3.81 to 4.30 % against 5 %). Repeat the walk on any rerun.
- The observatory lane takes about 23 h for one arm with its baseline seeds on the 15 GB cloud machine, and the changed lane has not
  yet done a full cloud run.
- `dev/scripts/budget_local_record.sh` can be run while other sessions are active since #3948.
