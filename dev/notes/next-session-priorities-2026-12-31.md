# Next session priorities, 2026-12-31

Replaces `next-session-priorities-2026-12-30.md` for the plan. That note still holds for the baseline, the forward tracks and
the smaller follow-ups it lists.

## P0: launch the sector-label run (#3964)

The question: how much do missing sector labels tilt the baseline towards companies that survived? The label rule (#3976) and the run
kit with its pass rules (#3977) are merged. Nothing has run yet.

- **SC_SHA:** `e4c045138b5c05ce9f3b9d1c0126d9fab30e4d3a`. No strategy code changed since the baseline cells (`1c9369011`).
- **Lists:** `live-rule-lists-2026-12-30-labels` in the private bucket, 318 files, verified.
- **Briefs:** local, one per seed, filled in with SC_SHA: `~/.config/trading-briefs/brief-slr-k0.md` to `k4.md`. Attach trading-results
  as a second source at launch.
- **Expected:** 2 to 3 h per session; the baseline cells themselves took 1.2 to 1.5 h.
- **After:** `results-analyst`, then a results PR with `qc-results`. If the data checks pass, the LAB cells become the baseline whichever
  way returns go.

## Decisions waiting (deferred to 11:00 PT)

**When to launch the five runs.** The week's quota is at 85 %, with the last 15 % kept for managing work, and resets around 2-3 January.
Launching needs Remote Control off for the session that does it.

- Wait for the reset (recommended): nothing else depends on this result yet.
- Launch before it: an answer about two days sooner, paid from the reserve that also covers Saturday's picks and any repair to main.

## Then

1. **Saturday 2 January, 09:00 PT:** the weekly picks job runs by itself. Check the list by hand: eligible count, ticket dates, known names.
2. **Before any forward track sets `LABELS`:** test the step in `live_lists.sh` that moves the labelled lists into `clean/`. Today the
   check stays green if that line is deleted (review of #3976).
3. **After the reset:** bring `dev/status/_index.md` up to date (`dev/reviews/track-pacer-2026-12-27.md` lists the wrong rows).
4. **Before the next forward quarter:** refresh split and dividend records with `fetch_corporate_actions.exe -refresh`.
