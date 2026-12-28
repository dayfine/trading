# Weinstein chart audit — does the code read his charts the way he does? (2026-12-24)

Request (user, 2026-12-24): go through the book's chart examples and check that the codebase makes the same
decisions and recognises the same patterns, to the extent the data is isomorphic.

Sources: the local chart pack (`~/Downloads/Books/weinstein/figures/`, 259 crops, built with scanfigs; see
`dev/rules/book-as-authority.md`). Each chart was read into a structured record (lesson, ticker and window, stages,
signals, MA, base/resistance, volume, stop, RS). The records and the filled `charts.md` "shows" column stay local
with the book. This note paraphrases; it quotes no chart and no passage beyond a few words.

Code side: origin/main `8dea50e1b` defaults (stage, volume, resistance, stops, macro, screener) plus the record
config overrides in `dev/weekly-picks/record-config-overrides.sexp`.

## Method

1. **Read every chart** (ch. 1–10, 259 crops; 3-32 is a bad crop and 3-11 has no image).
2. **Compare rules.** For each lesson, find the code rule that implements it and mark it aligned, divergent or not
   modelled.
3. **Replay.** Run `analysis/scripts/stage_chart` over every chart whose instrument we have bars for (22 windows: GT,
   MRK, ACU, ASA, PHI, HAL, IBM ×3, WMT, AA, TXN, XRX, NEM, IP, and four Dow windows using `GSPC.INDX` as the proxy),
   starting two years early for the MA warm-up. Compare our stage-transition dates with the stages and signals he
   marks.
4. **Momentum Index replay.** Recompute the book's 200-day Momentum Index and our 40-weekly-bar version from
   `data/breadth/nyse_{advn,decln}.csv` (1965–2020), and compare zero crossings with the signals the book dates.

Replay caveats: prices are split/dividend adjusted, so compare dates and shapes, not levels. Old adjusted prices
are tiny (AA 1973 ≈ 1.5) and stored to two decimals, which quantises the 4-week slope in steps of ~0.6 %; the Dow is
replayed through the S&P 500. Delisted 1980s names (Telex, Western Union, Cannon, Harrah's, Mexico Fund…) have no
bars and are covered by the rule comparison only.

## Headline

The core reads line up: Stage 2 entries land in the same month as his breakout arrows on most replayable charts,
final Stage 4 breaks land within ~1 month of his sell points, and our breadth data reproduces his Momentum Index
almost exactly. The divergences are in the **thresholds around a flat MA** and in **several book rules the code
does not model at all**.

## Replay: our stage dates vs his marked stages

| Chart | His read | Ours (`stage_chart`) | Verdict |
|---|---|---|---|
| 2-3 IP | Stage 2 from ~1986-01 | S2 1985-12-13 | aligned (weeks early) |
| 4-13 MRK | breakout late 1985, MA flat-to-rising | S3→S2 1985-11-08 | aligned; base labelled S3 (prior stage was S2) |
| 9-9 TXN | buy early 1987-01 | S2 1986-12-19 | aligned |
| 6-25 WMT | stop-out late 1986 (MA flat), rebuy early 1987 | S3 1986-09, S4 1986-10; S2 1986-12-12 | aligned |
| 4-9 GT | breakout ~1986-10, pullback, continuation | S2 09-05, S3 09-26, S2 10-10 | aligned within ~1 month; S2→S3→S2 whipsaw |
| 1-21 NEM | buy ~1986-07/08 on breakout | S2 06-13, **S4 07-18**, S1 08-08, S2 08-29 | **diverges**: a spurious Stage 4 on a flat MA, Stage 2 ~4–6 weeks late |
| 6-13 HAL | Stage 3 ~1980-10..1981-03, sell 1981-03/04 | S3 1981-03-20, S4 1981-04-24 | S4 aligned; **S3 ~5 months late** |
| 6-18 IBM | Stage 3 1972-09..1973-04, sell 1973-04/05 | S3/S4 1972-10, S1 12, S2 1973-01, S3 05, S4 06 | final break aligned; **flips S4→S1→S2 inside his top** |
| 9-10 XRX | 7-month top 1987-03..09, break early 1987-10 | S2 through the top, S3 1987-10 | break aligned; top not seen as S3 |
| 7-9 AA | **rejected** shorts: MA flat/rising when price dipped below | **S4 1973-03-02..04-06** | **diverges**: we label the dip Stage 4 |
| 7-15 Dow 1971–74 | market Stage 4 from the 1973-02 break; 1973-10 rally failed | S3 1973-02, S4 1973-04; S1 09, **S2 10**, S4 11 | break aligned; **failed rally read as Stage 2** |
| 8-1 Dow 1984–87 | above MA 1984-08, Stage 2 1985; late-1986 dip under a rising MA = no signal; sell 1987-10 | S2 1984-08; **S3 1986-09, S4 1986-10**, S1, S2 11; S3 1987-10 | entries/exit aligned; **the "no signal" dip reads as Stage 4** |

Pattern behind every "diverges" row: **a flat MA that dips 0.5–1.3 % over four weeks.** Our classifier calls a 4-week
slope below −0.5 % "declining" and, with price below the MA, Stage 4. He reads the same MA as flat, so the stock
stays in its base or top (or there is "no signal" at all). The same thing in reverse makes Stage 3 late on HAL: his
Stage 3 starts when the MA *loses its upward angle*, ours only once the slope falls inside ±0.5 %.

Consequences in the strategy, all unmeasured so far:

- **Long side:** a spurious Stage 4 inside a base resets the stage history, so the real breakout becomes S1→S2
  later than his arrow (NEM: our Stage 2 week, 1986-08-29, came ~4 weeks after the breakout he marks and ~7 % above it).
- **Short side:** a book-rejected dip can satisfy our short entry (Stage 4 within 4 weeks + Bearish macro). AA in
  March 1973 had both — the Dow had broken in February — so the code would have shorted the case he uses to teach
  *not* shorting.
- **Macro gate:** the index stage carries weight 3 of 10 in the macro vote. The 1986 dip and the 1973 failed rally
  flip it the wrong way for a few weeks each.

## Rule comparison (lesson → code)

**Aligned**

- 30-week MA (Mansfield-weighted) as the stage instrument; four stages; buy only in Stage 2.
- No buy below a declining MA (Western Union 3-9, Cannon 3-10): `reject_declining_ma_long_entry` on in the record
  config.
- Breakdowns need no volume (ch. 2, 7): short entries take no volume gate.
- Trailing stop below the last correction low and the MA, never lowered (ch. 6 ladders on 6-3..6-11).
- RS rising while still below zero is acceptable at a breakout (Bethlehem 2-2); the screener rejects only
  Negative_declining.
- Short buy-stop above the prior rally peak (ch. 7); our +4 % sits inside his trader range.
- Momentum Index: 200-day net-advances average with zero-line signals (below).

**Divergent (book number ≠ code number)**

| # | Book (from the charts) | Code default | Charts |
|---|---|---|---|
| D1 | MA "declining" means a visible downslope; small dips on a flat MA are base/top behaviour | slope < −0.5 % over 4 weeks = declining | 1-21, 7-9, 8-1, 6-18 (replay) |
| D2 | Stage 3 begins when the MA loses its upward angle | slope inside ±0.5 % | 6-13 (replay) |
| D3 | Breakout volume ≥ 2× the prior-4-week average, in the breakout week (or a ≥ 2× build-up with a rise on the break); heavy examples 4–10× | Adequate at ≥ 1.5×, measured on the biggest week of the last 8, not necessarily the breakout week | 3-1, 2-2, 3-24, 1-18, 2-12, 4-x |
| D4 | Initial stop ⅛ below the base / prior correction low and under the round number; typical risk 8–12 % | lowest low after the 90-day high (≥ 8 % correction) −4 %, round-number nudge; fallback entry −4 % | ch. 6 examples, 1-6 |
| D5 | Fill limit ¼ point above the trigger (liquid) or ½ (thin) | StopLimit at +2 % | 1-6, text ch. 3 |
| D6 | Short trailing: ignore rallies under ~7–10 % | no short-specific rally filter | ch. 7 |

**Not modelled**

| # | Book rule | Where in the charts |
|---|---|---|
| N1 | Base length matters: the big winners come out of 1–2½-year bases; 15–20-week bases are lesser | 1-3, 2-12, 3-2, 4-x winners vs downgrades |
| N2 | Breakout position: within ~0–15 % above a flat or just-turning MA (continuations up to ~20 %) | 1-20, 1-21, 2-11, 3-4, 3-16, 3-20 |
| N3 | RS divergence: a new price high with RS below its prior peak is a warning; a continuation buy wants RS at a new high | 3-25, ch. 4 |
| N4 | RS crossing zero as a strong confirmation (up at good breakouts, down at or before breakdowns) | 1-18, 1-20, 1-21, 2-10, 3-18, 3-23, 3-24, 1-22, 3-12, 3-14, 3-28 |
| N5 | Momentum Index rules 2–4: a crossing after a long, deep excursion is meaningful; hovering near zero and popping across is not | ch. 8 text, 8-10 |
| N6 | Real NYSE new highs − new lows read by slope divergence over 3–8 months | 8-11 (code uses a price-derived proxy) |
| N7 | Foreign markets lead the US by 1–3 months | 8-12..8-18 (`global` list empty by default) |
| N8 | Head-and-shoulders bottoms and tops; neckline break as trigger; 2A−B downside target | 4-20..4-22, 4-24, 7-26, 7-28 |
| N9 | Overhead resistance: supply 10–22 % above the breakout downgrades it; resistance 18–24 months old is weaker | ch. 4 |
| N10 | Support 15–20 % below a short entry stalls the decline (the short-side mirror of N9) | ch. 7; the UNM case on 12-18 |
| N11 | Group veto: a weak group overrides a decent chart | 3-30 (McDonald & Co) |

N8–N11 overlap work already in the code (resistance grading, `sector` gating with `sector_etfs = []` in the
backtest) but not the chart-level rules as stated.

## Momentum Index replay (breadth data 1965–2020)

- **Level check.** On 1987-11-11 the book prints −63; our daily 200-day average from the committed NYSE files gives
  −61.4. The book puts the MI peak in mid-1986; ours peaks on 1986-07-03.
- **Signals the book dates** vs our 40-weekly-bar zero crossings:

| Book signal | Ours (weekly 40) | Lag |
|---|---|---|
| sell early 1969 | DOWN 1969-02-20 | aligned |
| buy Jan 1971 | UP 1971-01-22 | aligned |
| sell early 1972 | DOWN 1971-10-08, whipsaws May–Sep 1972 | ~3 months early, noisy |
| buy Apr 1967 | UP 1967-04-28 | aligned |
| buy early 1975 | UP 1975-04-18, whipsaw, UP 1975-05-09 | ~2–3 months late |
| sell spring 1981 | DOWN 1981-04-24 | aligned |
| buy Aug 1982 | UP 1982-10-08 (daily 200: 1982-10-07) | ~2 months late in both: a data difference, not the weekly approximation |
| sell Jan 1984 | DOWN 1983-12-16 / 1984-01-20 | aligned |
| buy Jan 1985 | UP 1985-01-11 | aligned |
| negative before the 1987-10-19 crash | DOWN 1987-10-16 | aligned |

Seven of ten land within a month; none are wrong-signed. The weekly approximation adds extra whipsaws near zero
(1986-12 → 1987-06 crosses six times), which is exactly the case the book's rules 2–4 discount (N5).

## What this suggests (no verdicts — each is a screen first)

Per `dev/rules/mechanism-validation-rigor.md`, none of this is a build call. Ordered by how cheaply it can be
measured:

1. **D1/D2, the flat-MA band.** Count, on the 26y record run, how often a held long or an admitted short sits in a
   Stage 4 or Stage 3 call whose 4-week slope is within ±1.5 %, and what those trades returned. A wider band or a
   two-sided slope rule is a spine-safe dial (stage classification stays MA-based).
2. **D3, volume.** Strong-only (≥ 2×) and breakout-week measurement are both config-expressible. The at-fill
   variant already exists default-off (`volume_confirm_at_fill`).
3. **N2/N1, breakout position and base length.** Both are screens on existing trade audits (entry distance above the
   MA; weeks in Stage 1 before the S1→S2 week).
4. **N5, Momentum Index crossing quality.** Duration/depth filter on the zero crossing; small, macro-only.
5. **D4, the initial stop.** The stop-anchor surface has been screened heavily (`project_stop_anchor_surface_is_dds`,
   `project_floor_after_breakout_pattern`); ⅛-below-the-low is close to the floor variants already closed. Low
   priority.

The quiz charts in ch. 2–3 (12 + 5, with stage labels and breakout prices in the answers) are not in the figure
index; extracting them would add a labelled test set for the stage classifier.
