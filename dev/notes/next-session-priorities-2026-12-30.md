# Next session priorities, 2026-12-30

Follows `next-session-priorities-2026-12-29-eod.md`, whose items 1 to 3 have moved as below. Its items 4 and 5 are still open.

## Running now

**Symbol-change rerun, five seeds on cloud** (#3957, kit `dev/experiments/symbol-change-rerun-2026-12-30/`, commit `1c9369011`).
Launched 10:29 PT. At 11:20 PT all five had passed every data check and both preflights, and were in the first 26-year cell (VOL).
Expected to finish around 16:00 to 16:30 PT.

| seed | session |
|---|---|
| k0 | https://claude.ai/code/session_013VUubiSVt64cv8FCjzbmW6 |
| k1 | https://claude.ai/code/session_013VUubhppXWzTDMimVJxzUv |
| k2 | https://claude.ai/code/session_013VUubhq1SPaM6n7NRE2wpV |
| k3 | https://claude.ai/code/session_013VUubiU39aoBfU4ZW6sNdK |
| k4 | https://claude.ai/code/session_013VUubgSYoSSfLjbunZXszi |

- Read a run with `RemoteTrigger get_run_log` and the same id with `cse_` in place of `session_`. `list_events` does not find these.
- Each session publishes `results/symbol-change-rerun-k<N>` here and its price-bearing half to the private results repo.
- The publish check was a dry run with nothing to send. It shows access, not that a real push works.
- A relaunch needs Remote Control off on the user's Mac.

## Next

1. **When five result branches exist:** `chain.sh pack` and `chain.sh card`, a `results-analyst` read against `PREREG.md`, a
   results-only PR, `qc-results`. If the data checks pass, re-pin the baseline, whether returns go up or down (user rule). Then update
   the #3957 registry row and close the issue. Count REN as failed only if no `RESULT scr-REN` line follows the last `REN FAILED`
   line in the log.
2. **Sector labels for delisted companies** (#3964). SEC industry codes, matched by company name, label 91.1 % of delisted list
   tickers (2.2 % before) and 94.0 % of live ones (86.8 % before). They agree with our existing label on 85 of 97 stocks checked.
   Nothing uses them yet. Still to do: a plan, the labels applied by one rule to every list, coverage reported when lists are built,
   then a pre-registered five-seed run. Wait for item 1, so the two changes stay separate.
3. **Stage age of held stocks** (#3963). Counted on one older real seed: 46 wrong refusals, of which 6 would have reached that week's
   top 20, against 576 trades. Low priority: a default-off flag and a logged reason, no five-seed run of its own.
4. **After the Saturday 2027-01-02 09:00 PT picks run:** check that it finished, the lists look sane, and no `warehouse` folder is
   left under `dev/data/weekly-picks-*`.
5. **Test gaps** left by the reviews of #3967, #3968 and #3969, for one small PR:
   - the list rule's blank-sector assertion cannot fail, and leaving out `drops-twin.txt` passes;
   - the `standing.txt` line in `live_lists.sh` is untested;
   - nothing tests `later.moving_days > 0` in the detector.

## Quota

77 % of the week used at 11:30 PT, resets in 3.5 days. One agent at a time and no batch model runs until then.

## Decisions waiting

None. Already raised and unanswered, do not press: whether the 13 December "fine to trade" still stands on the new baseline.

## Know before touching

- The working copies of the SEC codes and labels are on the user's Mac in `.sweep-output/sector-labels/` of the main checkout. The
  matcher there is scratch Perl; what lands in the repo must be OCaml or shell.
- The SEC gives only a company's latest industry code, so a company that changed business carries its later label throughout.
- The user's contact address for the SEC stays out of this repo.
