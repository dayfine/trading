# Score floor 2, BASFY quarantined on k3 / k4 (pre-registration addendum)

This addendum is committed with its run kit, before any of its cells runs. Nothing below changes after the first result.
It amends `../score-floor-2-2026-12-01/PREREG.md` (committed at e74bc1681, #3773; "the PREREG" below) only where it says
so. The arms' configs, the decision rule, the measures, V6, liveness and the multiplicity note are the PREREG's,
unchanged.

## Why

The bar store has a one-bar bad print for BASFY on 2017-10-06: 0.25× the prior close, reversed the next day (#3775). The
record control S3 holds BASFY on seeds k3 and k4 (decided 2017-08-25, filled 2017-09-08 at 7.49 % / 7.68 % of NAV) and is
stopped out on that bar at −74 %, so S3's NAV carries a fake loss of about 5.5–5.7 % on both seeds. F85 holds the same
position on k3 and k4. F86 does not hold it on either seed, so F86's Δ on k3/k4 is biased upward by S3's fake loss.

The PREREG's bar-walk clause (PREREG "Decision rule", carrying `../score-floor-2026-12-01/PREREG.md` "Bar walk" word for
word) says a D-side defect gets a bounding check, and "only if the bound could move that arm out of its verdict row are
the affected seeds rerun with the name quarantined (same rules) before the verdict is written". qc-results on #3776
found that the bound reaches F86's HARM line: at the clean path's high close, F86 k4 becomes −0.2004 and F86's median
becomes −0.2004 with 5/5 negative. So the clause applies: k3 and k4 are rerun with BASFY quarantined.

## What changes

1. **BASFY is quarantined on k3 and k4 only.** Each rerun cell is the original cell's spec with every
   `universe_schedule` list replaced by the same pit-v13 list minus BASFY's one entry. BASFY is in 20 of the 27 lists
   (2001–13, 2015–20, 2022); the other 7 are byte copies. `chain.sh qlists` derives the lists at run time and checks each
   one against `qlists.md5.txt`. Nothing else in any spec changes: overrides, floor line, tie seed, period, cash, stage
   and build are the original cells'. The union the runner loads drops from 9,583 to 9,582 names (loads 9,598 → 9,597).
   - **Why a list edit.** No exclusion knob exists in the strategy or the runner. A spec's schedule is the only
     membership input, and it gates the screener's candidate set and nothing else: the macro gate and sector RS read
     indices and sector ETFs through a separate path, held positions never consult it, and the tie order hashes
     (seed, date, ticker) per name, so it is independent of who else is listed (`universe_schedule.mli`,
     `screener_ranking.ml`).
   - A name missing from every list is never staged, never screened, never bought and never held. The four
     `pit-v13/quarantine.txt` names (DNGFF, HLAN, MDFI, SYNI) are untradeable by a different route: they stay in the
     lists, but the warehouse has no bars for them, so they never load (the preflight expects them absent). Both routes
     give the outcome "quarantined, as DNGFF, HLAN, MDFI and SYNI were" (`../universe-depth-rerun-2026-11-26/PREREG.md`
     A2) needs: the name is never loaded.
   - No strategy, simulator or data change.
2. **Cells: S3, F85 and F86 on k3 and k4, six in all** (`sf2q-<arm>-kK`). F90 and F91 are not rerun; see "Arms not
   rerun" below.
3. **The build tripwire is replaced.** The quarantined S3 cannot match the udr-S3 md5 by design. Three checks take its
   place:
   - **Source guard.** HEAD's `trading/` must equal e74bc1681's (`git diff --quiet e74bc1681 HEAD -- trading/`). Every
     cell is built from the source whose S3 matched the tripwire on all five seeds.
   - **Image.** The image is pinned by digest to the original run's (`sha256:11be20ea9dd4`). Running another image needs
     `IMAGE_WAIVE`, on the user's word only.
   - **QCHECK** (below), on every rerun cell against the same arm's original cell. On S3 it is a hard gate before the F
     cells.

## QCHECK: the check that replaces the tripwire

A quarantined cell may differ from its original only in trades that involve BASFY or that follow from its absence. The
originals are the same arm's cells of the first run, as published to `dayfine/trading-results`. `orig.md5.txt` pins
each one's `trade_audit.sexp.gz`, `trades.csv` and `equity_curve.csv`.

**BASFY's effect does not start in 2017.** In every arm's original audit, on both seeds, BASFY sits in the screener's
top-20 list from 2002-02-01, skipped `No_structural_stop`. In S3:
- k3: 2002-02-01, 2006-03-31, 2008-04-18, 2010-07-30, 2010-10-08 and 2012-09-07;
- k4: the same dates with 2006-03-24 in place of 2006-03-31, plus 2012-09-14.

The F arms share these Fridays except 2012-09-14, and F91 also lacks 2010-07-30.

Without BASFY, the 21st name joins the list on each of those Fridays, and it can be bought. So "identical trades before
2017-08-25" is not the right test. The check is:

1. **The quarantine held.** BASFY does not appear in the cell's audit, its `trades.csv` or its open positions.
2. **Where the original met BASFY.**
   - B = the Fridays on which BASFY is in the original's cascade decision list (`cascade_summaries`, every top-N
     candidate with its outcome).
   - Bp = the first Friday on which it was placed (2017-08-25 in S3 and F85; none in F86).
   - Ef = the original's BASFY fill (2017-09-08 in S3 and F85).
3. **The first Friday on which the placed decisions differ (Fm).** Take the original's lists with BASFY deleted and
   this cell's lists, and keep only placed entries. Fm is the first Friday on which the two differ.
4. **PASS** requires all of the following.
   - **The difference is BASFY's.** Fm is a B Friday, or falls on or after Bp. From Bp on, the books differ because the
     original holds a BASFY ticket.
   - **Everything before E0 is identical, where E0 is the earlier of Fm and Ef.**
     - every `equity_curve.csv` row dated before E0;
     - every round trip closed before E0;
     - the entry of every position opened before E0: symbol, side, entry date, entry price and quantity.
     - `position_id` is excluded. Its counter is global and also advances on skipped candidates, so it shifts when a
       list changes even if no trade does. On the original cells, S3 and F86 have identical early trips with different
       ids.
   - **No Fm and no Ef.** For example, F86 if the 21st names were never bought. Then every round trip, ids aside, and
     the whole equity curve must equal the original's.

Any difference before E0 is not explained by BASFY's absence. At that point the state and inputs are identical, so a
difference means build, image, stage or nondeterminism drift. That is exactly what the tripwire was for.
- **S3 fails QCHECK:** the session stops before any F cell. `QCHECK_WAIVE` works as `TRIPWIRE_WAIVE` did: on the user's
  word only, and the seed is invalid unless the cause is traced.
- **An F arm fails QCHECK:** that arm's seed is invalid. The PREREG's four-valid-seed clause then applies to that arm.
  If both of an arm's rerun seeds fail, the arm is INVALID.

QCHECK writes `<cell>.qcheck.log` (public: dates and counts only). The log records Fm and its cause, E0, the counts
compared, the first differing decision-list Friday (description) and the number of differing round trips. It was
exercised offline on the original artifacts (README "Checked").

## The verdict, per arm

The verdict uses the rerun cells for k3 and k4 and the original cells for k0–k2. Every Δ_k is the PREREG's paired
ln(NAV_F / NAV_S3) at the same seed and in the same universe:
- k0–k2: `sf2-F` vs `sf2-S3`, as already read;
- k3, k4: `sf2q-F` vs `sf2q-S3`.

The PASS / HARM / INCONCLUSIVE table, the ΔDD and Δ_BW clauses, V6 (a V6-failing rerun pair drops that seed), liveness
(≥ 30 differing placed longs, rerun pairs for k3/k4), the trace test and the floor clause are the PREREG's, applied to
these five pairs.
- **F86:** the row is written from these five pairs.
- **F85:** its row is restated the same way.
  - F85 held BASFY on both seeds, so its original k3/k4 Δs carry the defect on both sides.
  - k0–k2 (−0.437, −0.593, −0.383) fix the median at ≤ −0.383.
  - The 4/5-negative clause still depends on k3/k4, so the row is re-measured rather than assumed.
- **Measures 1–8 and the added descriptions:** restated for F85 and F86 on the same basis.
- **Neighbouring-floor descriptions:**
  - ln(F86/F85) on k3/k4 comes from the rerun.
  - ln(F90/F86) and ln(F91/F90) on k3/k4 stay on the original cells. Neither F86, F90 nor F91 held BASFY there.

If the bar walk of a rerun cell's cohorts finds a further confirmed defect, the PREREG's clause applies to it as written:
a bound, and a rerun only if the bound could move the row.

## Arms not rerun: F90 and F91

Their rows stand on the original cells. Each Δ_k pairs an F cell and an S3 cell of the same universe. The only BASFY
position in those pairs is S3's fake −74 % exit. That defect lowers S3, so it raises F90's and F91's Δ on k3/k4.
Correcting it can only push those Δs further below zero. Their rows are HARM on medians that k3/k4 cannot reach:
- F90: k0–k2 are −0.617, −0.437 and −0.477, so the median is ≤ −0.437 for any k3/k4.
- F91: k0–k2 are −0.898, −0.566 and −0.531, so the median is ≤ −0.531.
- Both: the 4/5-negative clause is met by their original k3/k4 Δs, which the correction lowers further.

The bound therefore cannot move either row, and the clause does not call for a rerun. Rerunning them would cost two more
cells per session (about 3.5–4 h). It would only re-measure path noise from the 21st-name substitutions on the 2002–12
Fridays, which the PREREG's rule does not ask for.

## Expectations (motivation only; none of this enters the rule)

- **S3 k3/k4 should rise.** The fake exit costs about 5.5–5.7 % of NAV in 2017, compounded to the end. The read's
  bound gives F86's median −0.186 at a flat clean exit and −0.2004 at the high close. A rerun is a new path, though, not
  the bound: the freed cash buys other names. F86's row can land on either side of −0.20.
- **F85's Δ on k3/k4 should change little.** Both of its sides lose the same ticket.
- **Fm is most likely 2017-08-25 in S3 and F85.** On BASFY's skip Fridays, the 21st names are themselves most likely
  skipped: 94 % of the top-20 decisions in S3 k3's audit are `No_structural_stop` skips. That is a guess about the
  path, not a requirement; QCHECK allows any B Friday.
