# Long cap after the stop gate (pre-registration)

This file is committed with the run kit, before any cell runs. Nothing below changes after the first result.

## Question

The screener cuts the ranked long list to `max_buy_candidates` (20) **before** the entry walk's stop checks
(`require_structural_stop`, the 15 % width gate, wrong side). Most of the 20 then skip, so on many Fridays the book
buys 0–3 names while lower-ranked names with a valid structural stop are never looked at. Does applying the cap
**after** the stop gate (the walk takes the first 20 stop-passing longs in rank order) change 26-year return?

The lever is `cap_longs_after_stop_gate` (default false; PR #3754, merged at 5fd37382a). It changes which
longs reach sizing; ranking, stops, sizing, cash and exits are unchanged. With the flag off the strategy is
bit-identical to main before the PR (the S3 tripwire below checks this on all five seeds).

## Evidence before this run (why it is worth ten cells)

- Gate funnel (#3631, 11-15): 95 % of top-20 slots never fund, mostly `No_structural_stop`; the buyable share rises
  down the ranking (2 % in the top 20 to 13 % past rank 200). The "beyond the cap" gain sat on empty-book Fridays
  near Bearish reads. Verdict then: PARK.
- Cap 40 (#3667, 11-17): median D_end −0.451, loss concentrated in 2000–02, 2008 and 2022–23 (bear and reopen
  windows), where the arm bought about twice as many names. Cap 40 is not this lever (it widens the pre-gate cut;
  this one keeps 20 post-gate), but it shares the risk: more buys in a weak tape.
- Multi-Friday screen (11-29/30, private trading-results `dev/experiments/screen-multi-friday-2026-11-29/`,
  rule `PLAN-reopen.md` written first): on 11 mid-bull Fridays the top 20 held 10 buyable names in total against 346
  buyable anywhere; the first 5 buyable by rank doubled about as often as all screened names (8.5 vs 7.7 %) with a
  worse median ride (−5.2 vs −1.8 %). On the 4 reopen Fridays with candidates, the first 5 buyable doubled 25 % vs
  9.6 % (16 fills, 4 doublers) and rode +3.2 vs −4.0 %: rule PROCEED. Thin, and only the screen's view.

## Data, universe and config

As `../universe-depth-rerun-2026-11-26/` arm S3, unchanged: record spec `rk-kK` (26 years, 2000-01-01 → 2026-06-26,
`tiebreak_seed` K), `initial_cash` 100,000, the live-size lines of `dev/weekly-picks/live-size-overrides.sexp`
appended last, the repaired pit-v13 top-3000 schedule (`pit-v13/composition.md5` md5
`140ae53e42ab75d812ebbe4350fd5688`), warehouse `v13pit-12710`, `corpact-2026-11-23`, bars `data-20261123`. One build.

## Arms (2 × K = 5 seeds = 10 cells)

| arm | spec | difference |
|---|---|---|
| S3 | `gbc-S3-kK` = `udr-S3-kK` below the header | none (control, re-run at this build) |
| C3 | `gbc-C3-kK` | S3 plus `((cap_longs_after_stop_gate true))` appended last |

`make_specs.sh` writes both; the C3 body equals S3's plus that one line.

## Tripwire and validity

- **Build tripwire (all seeds):** each `gbc-S3-kK` `trades.csv` md5 must equal the committed
  `../universe-depth-rerun-2026-11-26/results/kK/udr-S3-kK-s0-trades.md5.txt`. Those md5s were produced at
  e7412f20c (the universe-depth rerun's SC_SHA). Strategy changes since then that a mismatch could come from:
  #3746 (42ef1a77e, the entry walk's stop check exported for the picks; meant to be behaviour-preserving for the
  backtest) and #3754 (5fd37382a, this flag; default off). A mismatch on any seed stops that session: no C3 cell,
  no read. `chain.sh`'s `TRIPWIRE_WAIVE` escape exists for diagnosis only, is set only on the user's word, and a
  waived seed counts as invalid for this read unless the mismatch is traced to a cause that cannot touch either arm
  (for example a trades.csv formatting change), recorded before any C3 number is looked at.
- **V6** on every C3 vs S3 pair at the same seed. A V6-failing seed is dropped; < 4 valid seeds = INVALID.
- **Liveness:** C3 is live on a seed when it places at least 30 long entries that S3 does not (joined on symbol and
  decision date in the two entries.tsv files); C3 is live if that holds on ≥ 3 of 5 seeds. The LIVE count measures divergence,
  path effects included; it is never quoted as how often the lever acts (the cohort-A count on Fridays when S3
  placed no long is that measure).

**Validity outcomes.**
- **DEAD** (liveness fails): no paired read. It is recorded as "the cap after the stop gate rarely changes a
  decision at this config", the line closes keep-as-axis, and the live-picks P1 question is answered "keep the
  picks matching the backtest".
- **INVALID** (tripwire mismatch not waived as above, or fewer than 4 valid seeds): no read. The cause is diagnosed
  and the affected seeds rerun with the same specs and rules; the rerun replaces them. If the mismatch traces to a real
  behaviour change at this build (a rerun would reproduce it), the route is a written addendum, committed before any
  C3 cell runs, that re-bases the tripwire on the new control or stops the run.
- **Four valid seeds:** the seed-count clauses scale to the valid seeds: "≥ 4/5 positive (negative)" becomes
  "4/4", "≥ 3 of 5" (liveness, trace) becomes "≥ 3 of 4", and medians are over the four.

## What is measured (per arm, median over seeds; whole run and 2000–08 / 2009–16 / 2017–26)

1. ln(final / initial).
2. Max drawdown and Ulcer index.
3. Placed long entries per year; funded doublers (≥ +100 %); win rate and median return per round trip.
4. Bear-and-reopen windows **BW** = 2000-01-01→2003-06-30, 2007-10-01→2009-12-31, 2022-01-01→2023-12-31 (the
   windows where cap 40 lost): per seed, Δ_BW = sum over the three windows of the change in ln(NAV_C3/NAV_S3) from
   window start to window end; and the same outside BW (Δ_rest).
5. Entries made on Fridays when S3 held no long position (empty-book Fridays), C3 vs S3, and their summed NAV %.
6. `No_structural_stop` skips per year (both arms; C3 walks more names, so it records more).

## Decision rule

Paired Δ = ln(C3_final / S3_final) at the same seed.

| verdict | condition |
|---|---|
| PASS | median Δ ≥ +0.20, ≥ 4/5 positive, median ΔDD ≤ +3 pp, and median Δ_BW ≥ −0.10 |
| PAYS-WITH-RISK | median Δ ≥ +0.20, ≥ 4/5 positive, and (median ΔDD > +3 pp or median Δ_BW < −0.10) |
| HARM | median Δ ≤ −0.20, ≥ 4/5 negative |
| INCONCLUSIVE | anything else |
| DEAD / INVALID | liveness fails / tripwire mismatch / < 4 valid seeds |

- **PASS:** the next step is the confirmation in A1 before any default or live-picks change.
- **PAYS-WITH-RISK:** no default change; the read names where the cost sits (BW or DD) and goes to the user.
- **INCONCLUSIVE:** the cap-after-gate line closes as a backtest lever, keep-as-axis (the flag stays, default off);
  the live-picks P1 question (`dev/notes/next-session-priorities-2026-11-29.md`) is answered "keep the picks
  matching the backtest".
- **HARM:** close, do-not-revive without a new mechanism argument; record that the cap acts as a brake.
- Δ_BW is also reported with each of the three windows left out in turn (description, not a clause).

A Δ inside the 0.45-log single-cell floor that is not traced to the lever's own trades is reported as no effect
(description only: it moves no count or median the rule uses).
**Trace test** (one conversion, fixed now):
- Per round trip r of arm X, w_r = realized P&L of r ÷ arm X's NAV on r's entry date (equity curve), a fraction.
- Cohort A = C3's long round trips whose (symbol, decision date) is not a placed S3 entry; cohort D (displaced) =
  S3's long round trips whose (symbol, decision date) is not a placed C3 entry. Joined via position_id to
  entries.tsv.
- Net_k = Σ_A w − Σ_D w. Seed k is **traced** when Δ_k > 0 and Net_k ≥ 0.5 × Δ_k, with Δ_k the log ratio as defined above (no
  conversion; Σ w over round trips is, to first order, a log-scale sum).
- The trace passes when at least 3 seeds are traced (3 of 4 with four valid seeds), whatever the number of
  positive seeds. Netting the displaced cohort is what lets the test fail: an arm-only gross sum alone is positive even on
  seeds where Δ < 0 (universe-depth rerun RESULTS §1.7).
- Limitation, stated now: both cohorts also hold trades that differ only because the capital path moved (rotation,
  cash), not because of the cap; netting removes them only approximately. Positions still open at the end are counted at
  the final mark (w = unrealized P&L ÷ NAV at entry) in their cohort. The analyst reports how many of cohort
  A's entries came on Fridays when S3 placed no long, as the part most directly attributable to the lever.
- The analyst walks the 5 largest-w names of cohort A against the bars.

If the threshold is met but the trace fails, the verdict is INCONCLUSIVE. A confirmed bar defect
in one of those 5 caps the verdict at INCONCLUSIVE and quarantines the name (rerun of the affected seeds only, same
rules), as `../universe-depth-rerun-2026-11-26/PREREG.md` A2.

**A1. Confirmation for a PASS.** C3 vs S3 with K=5 new seeds (k5–k9) from two fresh starts to the same end date:
2009-03-02 and 2017-01-03, each judged on its own with the rule above (the Δ_BW clause applies to the BW windows
inside each period). The confirmation passes only if both starts PASS or PAYS-WITH-RISK. A1 is a confirmation of
this run, not the promotion grid: both starts overlap the 26-year window and use the same universe family, so a
default flip would still need `dev/rules/promotion-confirmation.md`'s grid (including a second broad universe).

## Known confounds, stated in advance

- **The cap also moves past the entry-assembly gates** (qc-behavioral on the flag PR): declining-MA (the record sets
  `reject_declining_ma_long_entry true`), liquidity, recency and delisted. Today a top-20 long dropped there still
  costs a slot; under C3 it does not. So C3 recovers slots lost to those gates as well as to the stop gate, and the
  read credits "cap after the pre-walk gates", not the stop gate alone. Measure 3's placed entries are split by
  whether S3 would have dropped the name at assembly or at the stop gate where the artifacts allow; otherwise this
  is stated, not separated.
- **One market history**; ≥ 4/5 is a consistency check, not a significance test.
- **Cash-bound weeks:** when the book is invested, the cap rarely binds (744 of 1,099 open Fridays held 6+ positions
  in #3631); the lever acts mostly on empty or thin books, so its effect is concentrated in few windows.
- **Same-history overlap with cap 40:** cap 40's loss windows define BW; that is a choice made before this run, not
  fitted to it.
- **Walk cost:** C3 runs the stop check on more names per Friday; runtime is reported, not judged.
- **Power** (per-pair SD near 0.29 log from the universe-depth runs): K=5 shows the PASS shape about 6 % of the time
  at a true effect of 0, 43 % at +0.20, 68 % at +0.30. Context, not a change to the rule.

## Run plan

Cloud sessions, one per seed (S3 tripwire + C3), on the stage above, with `chain.sh` derived from
`../universe-depth-rerun-2026-11-26/chain.sh`. Price-bearing outputs to `dayfine/trading-results`; mark-free summaries
here. Review pack built and looked at before the read. Read by `results-analyst`, reviewed by `qc-results`.
