# Weekly picks backfill on 694cbbc60: before / after (issue #3726)

Every Friday from 2026-08-21 to 2026-11-27 was regenerated with `dev/weekly-picks/weekly.sh` on
`694cbbc60`. That version includes #3746 (the candidate stop is now placed by the backtest entry
walk's own check) and #3747 (candidates the record would not place move to an unsized "Screened,
record would skip" section). The record profile ran for all 15 Fridays. The live-size profile ran
for 2026-11-27, the only Friday with a published live-size summary. Each row compares the run with
the most recent earlier published run for that Friday (the "supersedes" column). Old summaries are
left as they were. This file has counts only; the per-symbol detail with prices is in the private
`dayfine/trading-results` repo at `dev/weekly-picks/694cbbc60/backfill-comparison-detail.txt`.

**Summary.** In the 11 Fridays with a Bullish or Neutral tape, 210 longs had tickets before and
15 have them now (0 to 3 a week). 262 of the 264 skipped candidates fail the record's
`require_structural_stop` gate ("fallback stop"): with `stop_anchor_at_entry_base`, a structural
stop more than 15 % below entry is re-anchored to the buffer and so stops being structural. That
is why no candidate is skipped for width, and it confirms the scoping note on #3726 that the live
list mostly named stocks the backtest would not buy. Of the old tickets whose symbol is still
screened, 78 of 147 now carry a different stop. None of the old tickets had a stop on the wrong
side of entry; the 7 old wrong-side rows were all sized to 0 shares, and those `stop_side`
validator errors are now gone (7 errors before, 0 after).

## Per Friday

Columns: old / new where both are given. "Sized" means listed with more than 0 shares. "Skipped"
is the new "Screened, record would skip" section, longs and shorts together, split by reason.
"Stop changed" counts old sized tickets whose symbol appears in the new run (listed or skipped)
with a different stop, out of those found. "Old wrong-side" counts old sized tickets with a long
stop at or above entry (short: at or below), with all old listed rows in brackets.

| Friday | profile | supersedes | macro | sized longs | sized shorts | skipped | wrong side | no daily bar | fallback stop | width | stop changed / found | old wrong-side | validator errors/warnings |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 2026-08-21 | record | `89a08b1fe` | Bullish / Bullish | 19 / 0 | 0 / 0 | 20 | 0 | 0 | 20 | 0 | 9 / 18 | 0 (1) | 1/1 / 0/0 |
| 2026-08-28 | record | `89a08b1fe` | Bullish / Bullish | 20 / 2 | 0 / 0 | 18 | 0 | 0 | 18 | 0 | 9 / 19 | 0 (0) | 0/0 / 0/0 |
| 2026-09-04 | record | `89a08b1fe` | Bullish / Bullish | 19 / 1 | 0 / 0 | 19 | 0 | 0 | 19 | 0 | 10 / 18 | 0 (1) | 1/1 / 0/0 |
| 2026-09-11 | record | `89a08b1fe` | Bullish / Bullish | 18 / 1 | 0 / 0 | 19 | 0 | 0 | 19 | 0 | 14 / 17 | 0 (2) | 2/0 / 0/0 |
| 2026-09-18 | record | `89a08b1fe` | Bullish / Bullish | 20 / 1 | 0 / 0 | 19 | 0 | 0 | 19 | 0 | 12 / 16 | 0 (0) | 0/3 / 0/0 |
| 2026-09-25 | record | `89a08b1fe` | Bullish / Bullish | 20 / 2 | 0 / 0 | 18 | 2 | 0 | 16 | 0 | 3 / 6 | 0 (0) | 0/4 / 0/0 |
| 2026-10-02 | record | `89a08b1fe` | Bullish / Bullish | 17 / 3 | 0 / 0 | 17 | 0 | 0 | 17 | 0 | 3 / 5 | 0 (0) | 0/2 / 0/0 |
| 2026-10-09 | record | `89a08b1fe` | Bullish / Bullish | 20 / 2 | 0 / 0 | 18 | 0 | 0 | 18 | 0 | 2 / 5 | 0 (0) | 0/1 / 0/0 |
| 2026-10-16 | record | `89a08b1fe` | Bullish / Bullish | 18 / 1 | 0 / 0 | 19 | 0 | 0 | 19 | 0 | 6 / 13 | 0 (2) | 2/4 / 0/0 |
| 2026-10-23 | record | `89a08b1fe` | Bullish / Bullish | 19 / 1 | 0 / 0 | 19 | 0 | 0 | 19 | 0 | 6 / 15 | 0 (1) | 1/1 / 0/0 |
| 2026-10-30 | record | `89a08b1fe` | Neutral / Neutral | 20 / 1 | 0 / 0 | 29 | 0 | 0 | 29 | 0 | 4 / 15 | 0 (0) | 0/3 / 0/0 |
| 2026-11-06 | record | `89a08b1fe` | Bearish / Bearish | 0 / 0 | 0 / 0 | 10 | 0 | 0 | 10 | 0 | 0 / 0 | 0 (0) | 0/0 / 0/0 |
| 2026-11-13 | record | `89a08b1fe` | Bearish / Bearish | 0 / 0 | 0 / 0 | 9 | 0 | 0 | 9 | 0 | 0 / 0 | 0 (0) | 0/1 / 0/1 |
| 2026-11-20 | record | `7a1251992` | Bearish / Bearish | 0 / 0 | 0 / 0 | 10 | 0 | 0 | 10 | 0 | 0 / 0 | 0 (0) | 0/0 / 0/0 |
| 2026-11-27 | record | `58fe00bc5` | Bearish / Bearish | 0 / 0 | 0 / 0 | 10 | 0 | 0 | 10 | 0 | 0 / 0 | 0 (0) | 0/0 / 0/0 |
| 2026-11-27 | live-size | `58fe00bc5` | Bearish / Bearish | 0 / 0 | 0 / 0 | 10 | 0 | 0 | 10 | 0 | 0 / 0 | 0 (0) | 0/0 / 0/0 |
| **total** | | | | **210 / 15** | **0 / 0** | **264** | **2** | **0** | **262** | **0** | **78 / 147** | **0 (7)** | **7/21 / 0/1** |

## Reading the rows

- **Shorts.** Shorts were never sized (the record config sets `enable_short_side false`). The
  skip gate treats them like longs, so on 10-30 and the four Bearish Fridays nearly all of the 10
  listed shorts move to the skip section as fallback stops: 1 of 10 is still listed on 11-13 and
  none on the other weeks. On 10-30 the 29 skips are 19 longs and 10 shorts.
- **Slots are not refilled.** The 20-candidate cap is applied before the skip gate, so a Friday's
  sized list is what is left of the top 20, even when many more eligible candidates sit beyond the
  cap (177 on 09-25).
- **Wrong side.** The 2 wrong-side skips (09-25) are longs whose placed stop sits at or above
  entry; neither was a wrong-side row before. Of the 7 old wrong-side rows, 4 now get a placed
  stop below entry and are skipped as fallback stops, and 3 are no longer screened.
- **Not only #3746 and #3747.** `89a08b1fe` (08-21 to 11-13) is older than the screen changes
  #3661, #3677 (One_basis virgin supply), #3725 and #3731, and its bars come from the 2026-11-16
  refresh; this run used the 2026-11-28 bars. That changes which symbols are screened: only 5 or 6
  of the 20 old longs are still screened on 09-25, 10-02 and 10-09, compared with 13 to 19 on the
  other Bullish weeks. The 11-20 and 11-27 rows reuse the earlier run's own universe and warehouse.
  For 11-27 the only code changes are #3746 and #3747, so that row is a clean before/after.
- **Validator.** The 7 old errors were all `stop_side` on extended longs sized to 0 shares. The
  one warning left (11-13) is a known `split_in_window` warning (#2133).
