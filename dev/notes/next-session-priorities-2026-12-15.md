# Next-session priorities, 2026-12-15

Supersedes `next-session-priorities-2026-12-13.md`. Written 12-15 ~01:50 PT. No open PRs from this session.

## Decided (user)

- 12-13: the record config is fine to trade; keep improving it (forward track + improvement lane gated by card
  section G, plan #3816).
- 12-15: live weekly picks keep their own universe rule (price >= $5, 30-day ADV >= $1M, rebuilt each Friday).
  The backtest stays on the yearly PIT top-3000. #3825 closed with the measured gap recorded on it.

## Done since 12-13

- **2026 picks on one build (#3824).** All 50 Fridays 2026-01-02..12-11 regenerated on 6ce8cfbde, record profile,
  superseding the four earlier builds. Full records in the private repo (`dev/weekly-picks/6ce8cfbde/`).
- **Picks scoreboard** (private, `dev/experiments/picks-scoreboard-2026-12-14/`, rule committed first). 940 listed
  longs, 49 actionable; filled actionable picks median about -10 % vs GSPC in both halves; no out-of-sample
  (July onward) doubler yet. Rerun `score.sh` on new bars each Saturday.
- **Parity, picks vs simulator** (same experiment dir). Of 31 forward-test buys: 15 on the same Friday list,
  12 outside its top 20, 3 under $5, 1 not eligible. 8 of 27 fills came from orders placed 1+ weeks earlier.
- **Standing tickets in the weekly report (#3826).** The report now lists earlier-week orders the simulator would
  still hold open (52-week rest, the simulator's cancel rules, Extended included). Live from the 12-19 run; adds
  ~10-18 min.
- **Universe measurement** (private, `dev/forward-track/record-484ae7c99/universe-rule-2026-12-14/`). Forward run
  on the picks' universe: same-seed overlap of bought names 0.33-0.41 vs 0.92-0.96 within one arm; same mean
  return; about 2x the seed spread; the $5 floor removes 3 fills. Most of the gap is ~900 small names (mostly
  Financials) outside the top-3000 taking top-20 slots.

## Next

1. **Saturday 12-19:** first live run with #3820 and #3826. Check `tail -3 ~/Library/Logs/trading-weekly-picks.log`,
   the breadth step, the macro read against the forward kit, and the standing-tickets section. Rescore the
   scoreboard.
2. **Forward track on the traded pool.** Since live keeps its own universe, the 26-year record describes a
   different pool from the one traded. Add a picks-universe arm to the quarterly forward run (the 12-14
   measurement already shows how), so the forward evidence covers what is actually traded. Plan-sized change to
   the #3816 plan before the end-of-March run.
3. Status reconcile (pacer #3815), #3809, #3803, #3821, #3823 (blocks the daily spend record).

## Decisions waiting (deferred to 11:00 PT)

None.
