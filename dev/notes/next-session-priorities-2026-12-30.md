# Next session priorities, 2026-12-30

Follows `next-session-priorities-2026-12-29-eod.md`, whose items 1 to 3 have moved as below. Its items 4 and 5 are still open.

## Done since the morning

- **New baseline** (#3972 results, #3973 switch, #3957 closed): `dev/experiments/record-live-rule-2026-12-30/`. The month-end lists now
  follow a renamed company to its new ticker, and `true_dollar_volume` is on. All data checks passed on five seeds: faulty trades are
  0.65 to 0.96 % of results, against a 5 % limit. Returns 415 to 585 %, median 575 %, drawdown 33 to 39 %; SPY with dividends 701 %.
  The median change from the old baseline, +0.044 log, is inside seed noise, and one stock (NKLA) decides most of it.
- **New forward track** `live-rule-9168dddd7` on that baseline; the two older tracks keep running as controls. Its first run, to 23 December
  (#3974), is identical to the 12-28 track in every trade on all five seeds: median -0.3 %, SPY -0.8 %. First unseen quarter:
  January to March 2027.
- Open PRs handled: #3913, #3921, #3927, #3928 merged, #3926 closed (repeat of last week's table, tracked in #3803).

## Next

1. **Sector labels for delisted companies** (#3964). SEC industry codes, matched by company name, label 91.1 % of delisted list
   tickers (2.2 % before) and 94.0 % of live ones (86.8 % before). They agree with our existing label on 85 of 97 stocks checked.
   Nothing uses them yet. Still to do: a plan, the labels applied by one rule to every list, coverage reported when lists are built,
   then a pre-registered five-seed run against the new baseline. Launching it needs Remote Control off on the user's Mac.
2. **Stage age of held stocks** (#3963). Counted on one older real seed: 46 wrong refusals, of which 6 would have reached that week's
   top 20, against 576 trades. Low priority: a default-off flag and a logged reason, no five-seed run of its own.
3. **After the Saturday 2027-01-02 09:00 PT picks run:** check that it finished, the lists look sane, and no `warehouse` folder is
   left under `dev/data/weekly-picks-*`.
4. **Test gaps** left by the reviews of #3967, #3968 and #3969, for one small PR:
   - the list rule's blank-sector assertion cannot fail, and leaving out `drops-twin.txt` passes;
   - the `standing.txt` line in `live_lists.sh` is untested;
   - nothing tests `later.moving_days > 0` in the detector;
   - from #3973: `lane.sh`'s check for leftover test bars is skipped when an old output folder is reused.
5. **Status files** are stale: `dev/status/_index.md` dates from 15 November and at least 14 rows are wrong
   (`dev/reviews/track-pacer-2026-12-27.md`). Docs only; after the quota resets.
6. **Smaller leads from the rerun:** defects listed in its RESULT.md §7 have no issues yet; the rebuilt episode list for the profile
   card is noted on #3140.

## Quota

81 % of the week used at 15:55 PT, resets in 3.3 days, with 15 % reserved for managing. One agent at a time and no batch model runs until then.

## Decisions waiting

None. Already raised and unanswered, do not press: whether the 13 December "fine to trade" still stands on the new baseline.

## Know before touching

- The working copies of the SEC codes and labels are on the user's Mac in `.sweep-output/sector-labels/` of the main checkout. The
  matcher there is scratch Perl; what lands in the repo must be OCaml or shell.
- The SEC gives only a company's latest industry code, so a company that changed business carries its later label throughout.
- The user's contact address for the SEC stays out of this repo.
