# Next-session priorities, 2026-12-05

Supersedes `next-session-priorities-2026-11-30.md`. Written 12-05 23:20Z. Main is green at a13137761 (#3777);
#3780 (2983bfa89, experiment kit only) merged after it.

## In flight

**Score-floor-2 BASFY-quarantine rerun (k3, k4)**: kit #3780, SC_SHA 2983bfa89, image pinned to
`trading-ci@sha256:11be20ea9dd4`. Two one-shot cloud routines, ~6–6.5 h each:

| seed | routine | fires |
|---|---|---|
| k3 | trig_011VYSZQvKiv4B3YUnn7JRTc | 23:15Z |
| k4 | trig_016UUumQW19uCe2wHRXqSAAd | 23:30Z |

- Each runs S3, then QCHECK (no BASFY; identical to the original cell before the first Friday BASFY could matter;
  source guard on `trading/` == e74bc1681), then F85 and F86. Each pushes `results/score-floor-2-basfy-kK`.
- A source-guard abort means a `trading/` change merged first (e.g. the #3775 bar repair): hold such merges until both
  sessions are past preflight. If the pinned image digest cannot be pulled, only the user may approve `IMAGE_WAIVE`.
- When both are in: collect into #3776 as the QC rework commit (`fix(review): address QC rework iteration 1
  (#3776)`): F86's row recomputed with rerun k3/k4 (originals for k0–k2), axis line rewritten, §2 replaced by the full
  pack read (session scratchpad `sf2-packs-full-read.md`, to be carried into RESULTS.md), §1.1 wording fixed
  ("SKIP (done)", not "re-passed"; the column holds cell start times). Then qc-results at the new tip.

**Experiment privatize (user decision 12-05)**: data files ≥ 1000 lines under `dev/experiments/` live only in
trading-results at the same path; the public dir keeps `private-manifest.md5`. No history rewrite.

- #3778 (tool `experiment_privatize.sh`, `*.md5` in the results-only lane, docs): QC structural rework 1 pushed
  (093fb949d), CI green, structural re-review running; behavioral next.
- #3779 (the migration: 436 files, 2.66 M lines from 40 dirs; trading-results e0c15e9) is stacked on it. Retarget
  #3779 to main BEFORE merging #3778 with `--delete-branch` (deleting a stacked base closes the child). Then QC on #3779.

## Done since 11-30

- Gate-before-cap K=5: HARM −0.76, 0/5 (#3758). Score floor ≥95/≥96: HARM (#3772).
- Score floor ≥85/86/90/91 (#3773 kit, #3776 read, provisional): F85 −0.437 (0/5), F90 −0.437, F91 −0.531 HARM; F86
  −0.147 (1/5) pending the BASFY rerun, whose bound could move it to HARM. Every floor ≥85 drops the sub-85 reopen
  re-admissions (12 of 41 doublers); a floor filters recipes, it does not grade quality.
- Issues: #3774 (r2_bars pull-dir retry/resume), #3775 (BASFY 2017-10-06 bad print, kind/finding).
- #3777 `[main-fix]`: the fastexit gate test's dated fixtures moved to 2099 (time bomb).

## Next (P0 → P2)

1. **P0:** collect the BASFY rerun and finish #3776 (above).
2. **P0:** land #3778 → #3779.
3. **P1: #3775** bar repair + registry row, only after both rerun sessions pass preflight.
4. **P1:** carried from 11-30: #3753 picks macro parity; #3736 dollar-volume builder.
5. **P2:** add `TRADES-PRIVATE.md` and `experiment_privatize.sh` to the CLAUDE.md on-demand table; #3774; review-pack
   cosmetics (duplicated seed colours, clipped overlap card, "95.00–95.00" label, Top-5/net % outliers).

## Decisions waiting (for the user, raise once after 11:00 PT)

- **Delete the remote branches `results/gate-before-cap-k0..k4`?** Recommend yes; their content is merged in #3758.
- **W20 rerun:** recommend accept CLOSE.
- Carried from 11-30: pit-v13 `composition-raw` WIP branch; universe-depth defects D1–D10 as issues (recommend yes).
