# Next-session priorities, 2026-12-21

Supersedes `next-session-priorities-2026-12-20.md` (its backlog still stands).

## Done since 12-20

- **#3863 candidate lifecycle, 26y** (closes #3851). Record cells reproduced the vsb-1 band exactly. Placed longs beat
  skipped longs at 4/8/12 weeks. Shorts it skipped would have lost at the median (-1.0 / -2.1 / -1.3 % at 4 / 8 / 12 w,
  positive = the short gained). Placed shorts were +2.8 % at 4 w and about 0 at 8 w from listing; from their trigger
  they were -0.4 % at 8 w and -3.4 % at 12 w (63-75 placed per seed, 33-41 triggered). Shorts-on cost ~0.08 log per seed.
  *Corrected 2026-12-26: this line first said the skipped short candidates "kept falling", a sign misread.*
- **#3868 filed**: a time exit for placed shorts, screen-first on the private lifecycle CSVs. Nothing built.
- **#3869** (closes #3858): the public summary's shorts line follows the profile's `enable_short_side`.

## In flight

- **#3831 Momentum Index A/B: the run already happened on 12-16** (all five seeds published to
  `results/momentum-index-period-k0..k4` at bc36b7803); nobody opened the results PR. Five duplicate cloud sessions were
  launched 12-22 02:44Z at 69f47e0cf (trig_016jZ…, trig_01Aqx…, trig_01Jt3…, trig_01PGo…, trig_01Jzq…). They are a free
  reproduction check (k1 REF matched the 12-16 trades md5 exactly) and their publish to the existing branches is expected
  to be refused. Ignore their output unless one disagrees with 12-16.
- Results PR for #3831 from the 12-16 branches: public card done (dot-com 2000-02: REF +3.9 % vs MI40 −10.2 %); packs,
  results-analyst reading, qc-results to follow. Headline median Δ −0.111 log, 4/5 negative: neither HARM (≤ −0.20)
  nor NO-HARM (≥ −0.10, ≤ 3/5 negative) on the PREREG table, so INCONCLUSIVE unless the analyst finds otherwise.

## Next

1. Merge the #3831 results PR; record the `momentum_period` decision in `weinstein-book-reference.md` §2.3.
2. #3834 A/B (unblocks #3835, held `do-not-merge`).
3. Saturday 12-26 picks check: shorts profile lists UNM as a resting short (#3849); watchlist carries UNM and
   JPM/ZION/USB/AMP (#3850); the shorts summary says "Shorts are on"; `~/Library/Logs/trading-weekly-picks.log` clean.
4. Domains Stage 0 (`dev/plans/domains-parallelism-2026-12-20.md`) after #3831 is read.
5. After 12-27: OCaml 5.5 (#3847).
6. Carried: triage #3834/#3831/#3823/#3821/#3736, status reconcile, reorg 1.5+, #3809, #3803.
