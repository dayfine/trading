---
name: project-candidate-tracking-weekly
description: USER 12-20 "do all 3": candidates followed week to week — short standing tickets #3852, watchlist #3853, backtest lifecycle #3854, shorts weekly profile #3855; 26y read DONE #3863: placed shorts fade after ~4w
metadata:
  type: project
  modified: 2026-12-20T12:13:16.105Z
---
User 2026-12-20 asked to follow a screened candidate (e.g. UNM short) over several weeks, live and in backtests, to validate it. All merged 12-20:

- #3852: weekly standing-ticket table carries short sell-stop tickets (simulator's Short_ticket_policy rules) when `enable_short_side` is on.
- #3853: weekly report watchlist (last 8 weeks of listed/skipped names; Triggered / Invalidated / Waiting / Dropped+reason), prior records staged per profile by trading-results commit time.
- #3854: `decision_audit --lifecycle-csv/--lifecycle-summary-csv` (episodes, proxy trigger = later high above listing-week high, 4/8/12w returns).
- #3855: `WEEKLY_PROFILE=shorts` = record + enable_short_side + max_short_candidates 100. The record lists only the top-10 shorts and the record-would-skip gate empties them (12-18: 0 listed, 72 beyond the cap).

26y lifecycle read (#3863, merged 12-21, sho-1 lane d7697dec5, 5 seeds S + shorts-on, proxy levels, no stops/costs): placed longs +1.4/+1.5/+2.2 % at 4/8/12w beat skipped longs +0.5/+1.1/+1.4; skipped shorts negative every horizon and seed (-1.0/-2.1/-1.3; returns are SIDE-ADJUSTED, so the names ROSE and the shorts would have LOST: the short screen has no edge at the median. Corrected 12-25; first told the user "right direction", wrong); placed shorts +2.8 % at 4w, ~0 at 8w, -0.4/-3.4 % from trigger at 8/12w (n 33-41 triggered per seed). Shorts-on vs S paired median D_end -0.076 log. Reading, not verdict; a ~4w time exit for shorts is the untested idea. S cells reproduce vsb-1 band exactly. #3858: shorts summary still says "report-only". Check the 12-26 Saturday run for UNM carried forward.

**Why:** the user wants to see how a setup develops before trusting it, not a one-week list.
**How to apply:** read the watchlist and standing tickets in each Saturday report; for verdicts, use the lifecycle CSVs from a broad 26y run, never sp500. Related [[project-shorts-liveness-dead]], [[project-picks-2026-scoreboard]].
