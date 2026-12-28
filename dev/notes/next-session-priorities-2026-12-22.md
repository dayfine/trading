# Next-session priorities, 2026-12-22

Supersedes `next-session-priorities-2026-12-21.md` (its carried backlog still stands).

## Done since 12-21

- **#3831 Momentum Index A/B read** (#3872 results, #3873 wording): INCONCLUSIVE, median Δ −0.113 log, 4/5 negative;
  67 of the 95 differing Fridays fall in 2001-02, where the 40-week mean opened the gate.
- **USER 12-22: "200d -- just follow the book faithfully".** #3874 flips `momentum_period` 200 → 40 weekly bars (the
  book's 200 days) and records the old units bug in `weinstein-book-reference.md` §2.3. Closes #3831.
- **Goldens re-pinned for the flip:** #3874 (6-year lifecycle test), #3875 (custom-universe armed-e and top-500),
  #3876 (nightly sp500-2010-2026: ret 1344 → 869 %, sortino 0.71 → 0.60, calmar 0.23 → 0.19; red on 3dbe88571).
- **Duplicate-run slip:** the A/B had run on 12-16 without a results PR; five sessions re-ran it 12-22. Their
  overwrite of private files in trading-results was reverted (3739828). Lesson in memory: check
  `git ls-remote origin 'refs/heads/results/<kit>-*'` before launching any kit.

## In flight

- **#3876** (15y golden re-pin): CI, then qc-structural and qc-behavioral.
- **#3834 A/B kit** (`dev/experiments/ad-splice-rescale-2026-12-22/`), built on the #3835 branch (main merged in at
  b03dde908). Arms REF (defaults, MI40) vs RS (REF + `ad_splice_rescale`), 5 seeds, 26y top-3000. Launch on cloud
  once the dry run passes; about 5 h per seed in parallel.

## Next

1. Launch the #3834 A/B; read it; then decide #3835 (remove `do-not-merge` only on the user's call).
2. Saturday 12-26 picks check: first run with MI40; shorts profile lists UNM as a resting short (#3849); watchlist
   carries UNM and JPM/ZION/USB/AMP (#3850); "Shorts are on"; `~/Library/Logs/trading-weekly-picks.log` clean.
3. Domains Stage 0 (`dev/plans/domains-parallelism-2026-12-20.md`), now unblocked.
4. After 12-27: OCaml 5.5 (#3847).
5. Carried: #3868 short time-exit screen, triage #3834/#3823/#3821/#3736, status reconcile, reorg 1.5+, #3809, #3803.

## Decisions waiting (deferred to 11:00 PT)

- Delete the two public branches `results/momentum-index-period-k0-rerun-69f47e0cf` and `-k3-rerun-69f47e0cf` left by
  the duplicate run? Recommend yes (the 12-16 branches hold the cited results).
