# Candidate lifecycle on the 26y top-3000 record config, with and without shorts (#3851)

A reading, not a verdict. It describes what the screen's listed candidates did after they were listed; it does not
judge the short side or any mechanism.

## What was run

- **Lane.** Observatory lane arm `sho-1` at `d7697dec543ae7788a9b82501ae41c4c86192a9b` (`d7697dec5`), run in a Claude
  cloud session on 2026-12-20/21. Cells `obs-S-k0..k4` (the record config) and `obs-sho-1-k0..k4` (the record plus
  `((enable_short_side true)) ((screening_config ((max_short_candidates 100))))`, the weekly shorts profile of #3855).
  All 10 cells were run at this SHA; none was reused from trading-results.
- **Data stage.** Warehouse `v12wk-9236` (top-3000 PIT), corporate actions `corpact-2026-10-27`, bars `data-20261102`;
  preflight `n_symbols=9200 absent=1`. Window 2000-01 to 2026-06-26.
- **Lane checks.** V6 passed on k0-k4 against S; sho-1 is live (its `trades.csv` differs from S on 5 of 5 seeds); the
  lane's own read was median D_end -0.0758, flag `none`, and the arm is `done@d7697dec5` (branch
  `observatory/lane-results`). This reading is independent of that check.
- **Lifecycle.** `decision_audit_bin.exe --audit <cell>-trade_audit.sexp --snapshot-dir <warehouse>
  --lifecycle-csv ... --lifecycle-summary-csv ...` (#3854), built at the same SHA in the CI image, on each of the 10
  kept trade audits. All 10 ran to exit 0; no audit was missing. The kept audits are 187M in total (`du -sh`, 15-16 MB
  per S cell, 23-24 MB per sho-1 cell); they stay on the session host and are not published.

## Files

- Here: `obs-<arm>-k<K>-s0-lifecycle-summary.csv`, 10 files: side x first-outcome counts, median weeks to trigger and
  median forward returns. No prices.
- Private, `dayfine/trading-results` at `2a79dca`, `dev/experiments/observatory/lifecycle/d7697dec5/`: per cell, the
  per-candidate `*-lifecycle.csv` (one row per listing episode, with the trigger and invalidation levels) and
  `*-lifecycle-report.md`.

## Definitions (from `candidate_lifecycle.mli`)

- An **episode** is a run of consecutive screening Fridays on which a `(symbol, side)` is listed by the entry walk.
  The **first outcome** is what the walk did on the first of them: `placed`, or the skip reason.
- **Levels are a proxy shared by every class**, read off the weekly bar of the first listing: a long triggers on a
  later weekly high at or above that bar's high and is invalidated by a later weekly close below its low; a short
  mirrors both. They are not the strategy's own entry and stop levels.
- An episode ends **triggered**, **invalidated**, **dropped** (left the list with neither) or **still listed**.
- **Forward returns are side-adjusted**: a short's sign is mirrored, so a positive number is a gain for the side
  listed. `list +Nw` is from the first listing Friday, `trig +Nw` from the trigger week's close (triggered episodes
  only). No costs, no stops, overlapping windows.
- Candidates the cascade cut before the top-N are not in the audit and not covered.

## Per arm: side x first outcome (median across the 5 seeds)

Counts are the median of the per-seed counts, so a row's columns need not add up to its `n`. Returns are the median
across seeds of each seed's median, in percent. `seeds` is the number of seeds in which the row appears.

### S (record, longs only)

| side | first outcome | seeds | n | triggered | invalidated | dropped | still listed | weeks to trigger | list +4w | list +8w | list +12w | trig +4w | trig +8w | trig +12w |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| long | Insufficient_cash | 5 | 240 | 116 | 44 | 80 | 0 | 1.0 | +0.78 | +1.30 | +2.92 | +0.70 | +2.10 | +2.16 |
| long | No_structural_stop | 5 | 14656 | 9422 | 1924 | 3314 | 10 | 1.0 | +0.48 | +1.06 | +1.41 | +0.43 | +0.83 | +1.18 |
| long | Share_class_held | 1 | 1 | 0 | 1 | 0 | 0 |  | -3.80 | -4.77 | -1.62 |  |  |  |
| long | Sized_to_zero | 5 | 115 | 57 | 19 | 38 | 0 | 1.0 | +1.39 | -0.06 | -1.79 | +0.73 | +0.76 | +1.43 |
| long | placed | 5 | 483 | 261 | 69 | 159 | 0 | 1.0 | +1.41 | +1.50 | +2.23 | +1.16 | +1.31 | +2.13 |

### sho-1 (record plus shorts)

| side | first outcome | seeds | n | triggered | invalidated | dropped | still listed | weeks to trigger | list +4w | list +8w | list +12w | trig +4w | trig +8w | trig +12w |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| long | Insufficient_cash | 5 | 237 | 113 | 45 | 80 | 0 | 1.0 | +0.79 | +1.13 | +3.21 | +0.46 | +2.01 | +2.16 |
| long | No_structural_stop | 5 | 14659 | 9426 | 1921 | 3313 | 10 | 1.0 | +0.48 | +1.06 | +1.42 | +0.43 | +0.84 | +1.19 |
| long | Sized_to_zero | 5 | 114 | 56 | 19 | 38 | 0 | 1.0 | +1.39 | +0.01 | -1.79 | +0.68 | +0.76 | +1.43 |
| long | placed | 5 | 488 | 263 | 68 | 161 | 0 | 1.0 | +1.40 | +1.50 | +2.11 | +1.16 | +1.32 | +2.12 |
| short | Insufficient_cash | 5 | 26 | 11 | 7 | 9 | 0 | 1.0 | -4.23 | -2.51 | -0.26 | +1.04 | -3.01 | +1.72 |
| short | No_structural_stop | 5 | 8642 | 5555 | 1388 | 1697 | 0 | 1.0 | -0.97 | -2.00 | -1.25 | -1.24 | -1.84 | -1.51 |
| short | Short_notional_cap | 5 | 619 | 285 | 174 | 156 | 0 | 1.0 | -0.97 | -3.00 | -2.75 | -0.97 | -4.67 | -1.98 |
| short | Sized_to_zero | 5 | 248 | 122 | 51 | 76 | 0 | 1.0 | +0.36 | +0.68 | +1.17 | +1.80 | -4.99 | -1.86 |
| short | placed | 5 | 63 | 36 | 8 | 22 | 0 | 1.0 | +2.81 | -0.00 | +1.85 | +2.70 | -0.40 | -3.44 |

Median weeks to trigger is 1.0 in every row of every seed: under the proxy levels, an episode that triggers mostly
does so on the next weekly bar.

## Placed and skipped: median across seeds, with the per-seed min..max

`skipped` pools every skip reason of a side, computed from the private per-candidate files (the summary CSVs give the
medians per reason only). Returns in percent.

| arm | side | class | n | triggered | invalidated | dropped | list +4w | list +8w | list +12w | trig +4w | trig +8w | trig +12w |
|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| S | long | placed | 483 (479..500) | 261 (254..265) | 69 (65..72) | 159 (148..163) | +1.41 (+0.94..+1.61) | +1.50 (+1.21..+1.60) | +2.22 (+1.71..+2.79) | +1.16 (+0.60..+1.24) | +1.31 (+0.23..+1.40) | +2.12 (+1.46..+2.20) |
| S | long | skipped | 15005 (14987..15052) | 9596 (9576..9627) | 1987 (1952..1997) | 3433 (3398..3455) | +0.49 (+0.47..+0.51) | +1.06 (+1.00..+1.15) | +1.43 (+1.39..+1.49) | +0.44 (+0.43..+0.46) | +0.86 (+0.79..+0.89) | +1.18 (+1.17..+1.22) |
| sho-1 | long | placed | 488 (480..499) | 263 (257..269) | 68 (66..73) | 161 (144..163) | +1.40 (+0.92..+1.64) | +1.51 (+1.12..+1.66) | +2.11 (+1.75..+2.85) | +1.16 (+0.63..+1.30) | +1.32 (+0.30..+1.36) | +2.12 (+1.60..+2.20) |
| sho-1 | long | skipped | 15003 (14990..15048) | 9593 (9578..9619) | 1985 (1952..1997) | 3434 (3403..3451) | +0.49 (+0.47..+0.51) | +1.06 (+1.00..+1.14) | +1.43 (+1.39..+1.50) | +0.44 (+0.43..+0.46) | +0.86 (+0.79..+0.89) | +1.18 (+1.17..+1.23) |
| sho-1 | short | placed | 63 (63..75) | 36 (33..41) | 8 (7..12) | 22 (20..24) | +2.81 (+1.50..+4.10) | -0.00 (-0.40..+0.84) | +1.85 (-0.10..+2.04) | +2.70 (-0.35..+3.77) | -0.40 (-0.65..-0.16) | -3.44 (-4.04..-1.29) |
| sho-1 | short | skipped | 9531 (9515..9541) | 5971 (5951..5988) | 1621 (1605..1628) | 1940 (1922..1962) | -0.97 (-0.98..-0.94) | -2.05 (-2.07..-2.04) | -1.31 (-1.39..-1.30) | -1.16 (-1.23..-1.03) | -1.98 (-2.13..-1.98) | -1.55 (-1.68..-1.51) |

The seed (`tiebreak_seed`) changes which candidates are placed, not which are listed, so the skipped pools are almost
the same episodes in every seed and their narrow ranges are not five independent measurements. The placed rows are
where the seeds differ.

## Reading

**sho-1 short side against its long side.**

- The short list is about two thirds the size of the long list (about 9,600 short episodes per seed against about
  15,500 long), and far fewer shorts are placed: 63 to 75 per seed against 480 to 499 longs. Of the placed tickets,
  59 to 70 shorts and 404 to 421 longs per seed filled.
- Most short candidates are skipped for `No_structural_stop` (about 8,640), then `Short_notional_cap` (about 620) and
  `Sized_to_zero` (about 250).
- Under the proxy levels the two sides develop at similar rates: of skipped episodes, 63 % of shorts and 64 % of
  longs trigger; 17 % of shorts and 13 % of longs are invalidated. Of placed episodes, 57 % of shorts (36 of 63) and
  54 % of longs (263 of 488) trigger.
- The forward returns differ in sign. Skipped long candidates have a positive median at every horizon (+0.49 %,
  +1.06 %, +1.43 % from listing). Skipped short candidates have a negative median at every horizon (-0.97 %, -2.05 %,
  -1.31 % from listing; -1.16 %, -1.98 %, -1.55 % from trigger), in every seed: the median listed short candidate rose
  over the next 4 to 12 weeks.
- Placed shorts are mixed and thin. From listing the median is +2.81 % at 4 weeks (+1.50..+4.10 across seeds), about
  zero at 8 weeks (-0.40..+0.84) and +1.85 % at 12 weeks (-0.10..+2.04). From the trigger it is +2.70 % at 4 weeks
  (-0.35..+3.77), then negative at 8 weeks (-0.40 %, -0.65..-0.16) and at 12 weeks (-3.44 %, -4.04..-1.29) in every
  seed. Each of these medians rests on 33 to 41 triggered episodes per seed.
- So the placed shorts sit above the skipped shorts at 4 weeks and from listing, the opposite of where the skipped
  pool sits, but the gain is not held from the trigger at 8 and 12 weeks.

**sho-1 against S on the long side.**

- The long side is unchanged by turning shorts on. Skipped longs match to the second decimal (S +0.49 / +1.06 /
  +1.43 %, sho-1 the same), and placed longs are within a few basis points (S +1.41 / +1.50 / +2.22 % from listing
  over 483 episodes; sho-1 +1.40 / +1.51 / +2.11 % over 488), with overlapping per-seed ranges.
- In both arms placed longs sit above skipped longs at every horizon, from listing and from trigger.
- `Insufficient_cash` longs are slightly fewer in sho-1 (median 237 against 240), a difference inside the per-seed
  spread.

## What this does not show

- The levels are a proxy, the returns ignore costs, stops and borrow, and windows overlap; a forward-return median is
  not a P&L. The arm's realised result is in the lane read above, not here.
- 63 to 75 placed shorts per seed over 26 years is a small sample, and the five seeds share most of them.
- One window, one universe, one data stage.
