---
name: project_recovery_reentry_gap
description: "Recovery re-entry gap 10-02/03: local-range anchor (ia4/13/26) DILUTES 6/6 (5d + 5r, every salt); investor 2009 gap = No_structural_stop skips, not unfilled tickets; filled recovery entries whipsaw; far graded tops exist in every year (base-bounded anchor = global lever, do not build); 2025 lag = picks not cash"
metadata:
  node_type: memory
  type: project
  originSessionId: 13438ee6-bde6-4f74-839d-eef43a46dd35
  modified: 2026-10-04T02:28:06.190Z
---

**Problem (user 10-02, T1 5d pack "amazingly flat"):** 2008–09 equity flat; gate reopened 2009-05-08; T1 placed 116 tickets May–Aug 2009, none filled (median 60 % above close, anchor = 8–60-week max high = pre-crash peak). Investor preset (`tp-i-5d`) 0 entries May–Aug 2009 at every salt.

**Experiment `dev/experiments/entry-anchor-recovery-2026-10-02/`** (pre-reg b0025fff1, rules 1–8; `entry_anchor_local_range_weeks` 4/13/26 vs investor null, 5d + 5r, 3 salts, build main 10-02, pinned `sweep-anchor`). **Dilutes 6/6 (final 01:57 PT 10-03).** 5d: null Calmar 0.23 / DD 14; ia4 −0.11 / 25; ia13 −0.13 / 25; ia26 −0.02…−0.06 / 20. 5r: null 0.241 / 0.095 / 0.240 (DD 22); ia4 −0.03 / DD 41; ia13 0.01–0.03 / 33–34; ia26 0.02 / 29. V6 exit 0 on all 18 pairs; nulls byte-identical to 09-29 at all 6 cells. Trades +25…+57 %, stop share flat, median hold 41→55–66 d. Rule 6 → **no phase 2, no ledger entry** (rule 8).

**Why (transferable):**
1. The lever is global, the problem post-crash: nearer highs trigger in every market; 5d ia4 pre-2009 24 entries −$140k vs null 15 for −$32k (−$84k in Jun–Jul 2007 with the gate Bullish); 5r ia4 194 trades vs 126.
2. **Investor preset mechanism ≠ T1's.** Investor placed 2 tickets May–Aug 2009; the cascade admitted top-20 weekly, then `require_structural_stop` skipped them (`No_structural_stop`: no correction low within 15 % below a ticket sitting at the pre-crash high → fallback stop → skip). ia4 moved the ticket down, floor came in range, 25 tickets. Funnel: 599 entries of ~10,900 top-20 candidates over 26y (5.5 %); 10,263 structural-stop skips vs 231 cash skips.
3. **Filled recovery entries whipsaw:** ia4 s0 25 entries May–Sep 2009, 11 stop exits, 10 losers at −13.8…−16.4 % (6 in the Jun–Jul 2009 pullback, 2 in mid-May, 2 in October; 13–15 % structural stops); winners (EBAY +32, AWI +31) left by laggard rotation; net ≈ 0. Caps any anchor fix.
4. **Per-episode (26y investor s0, 19 reopens after ≥ 8 closed weeks):** caught 2003 (+21.6 vs SPY +13.8, 15 entries/26w), 2012-08, 2020 (+25.2 vs +16.8); missed 2009 (0 entries/13w, −1.5 vs +16.4), 2019 (2, −0.5 vs +5.1), 2022-11 (0, −1.3 vs +5.3); 2010-10 lagged; **2025-05 invested and lagged** (12 entries/13w, −8.0 vs +14.5, −$379k). Now a pack signal (PR #3086 "Gate reopen episodes").
5. **Base-bounded anchor screen (`anchor-position-screen.md`): do not build.** Skipped candidates' graded top / close ≥ 1.20 in 9–47 % of cases in EVERY year (2017 9 %, 2009 44 %, 2000 47 %); ~half of structural-stop skips are within 10 % of the top. Far anchors are not post-crash-specific → any anchor move is global.
6. **2025 = picks, not cash, not path:** 21 of 22 entries identical in s1/s2; picks' 26-wk forward return median +4.7 % (10/22 negative) vs SPY +14.5 %; stops mostly right (TNXP/APPF/WBTN/UPWK/BALY kept falling), two cut names rallied (AIP +122 %, AD +15 %). Same shape as 2018–23 melt-up lag. **Refined 10-03 (PR #3107, `dev/experiments/selection-2025-screen-2026-10-03/`, 26-wk fwd from each decision date):** SPY +9.4 % vs equal-weight PIT top-3000 +6.4 % (narrow tape, ~¼ of the 11.9 pp pick gap) vs skipped alternatives +6.1 % (ranker pool = universe, no edge either way) vs picks −2.5 % (bootstrap P≈0.07–0.08, chance at n=24). → no-build for selection-side levers on the 2025 shape; only the tape part is attributable, and its levers are benchmark/construction (equal-weight benchmark, size tilt), not ranking.
7. Narrow structural stops (< 6 %) net +$598k/+$562k (s0/s1, 67–69 trades): NOT a lever.

**Forward:** entry-timing levers for the recovery are exhausted at the ticket level (N-week high dilutes; base-bounded is global; the faithful rule "prefer other candidates" is what sits out). Remaining directions need a user decision: `entry_ticket_macro_suspend` arm (free, small expected effect), shorts liveness pair (RAN 10-03: dead, 0 fills, [[project_shorts_liveness_dead]]), selection in narrow rallies (2025 shape). SPY sleeve stays user-declined.

Links: [[project_investor_preset_broad]], [[project_trader_preset_matrix]], [[feedback_exposure_vs_market_condition]], [[feedback_render_and_look_at_review_pack]], [[project_melt_up_lag_anatomy]], [[project_barbell_on_stocks]].

**Record (10-03 02:40 PT):** results PR #3091 (results-only, qc-results); pack signal PR #3086 (rebased on #3088, `reopenFlag` + node pins). Packs: null 5d NYShFM3TRXvyegVTauQn6v, ia4 5d PzeAqL84oVE2RpT34qUfmm, null 5r KwEZgHBhucZTNcLWGLAq5W, ia4 5r M99rgdTgY1JDEfGeGyRJy8. The ia4 5d pack reads "invested and lagged 2009-05 (19 entries, −0.2 % vs +16.4 %)": live in the recovery and still 16.6 pp behind.

**10-05 extension (26y deep-dive):** the same re-entry lag after V-bottoms explains the worst years vs SPY — 2019, 2023, 2025 (and 2009, 2016): the macro gate lags the turn, then 12–17 Bullish weeks with ZERO tickets because ~97 % of admitted candidates skip `No_structural_stop` (post-crash correction low > 15 % below E). 2023/2025 add a narrow mega-cap tape (top-50 by $-vol +40 / +26 % vs equal-weight +21 / +14 %). 2020 is the counter-example (gate never Bearish, book stayed invested). See [[project_sim_price_only_accounting]].

**10-18 refinement (dated picks, #3328):** NSS is mostly "no floor at all", not "floor too far". The Window_extreme scan anchors on the newest 90-bar high and needs a ≥ 8 % low after it, so a name at or within days of a fresh high has none. In a random 1,514 s0 skips: 29.6 % had the high on the decision day, 38.5 % less than 8 % pullback since, 31.9 % a floor more than 15 % away. Placed tickets are post-high pullbacks (high a median 8 bars earlier, 9.9 % deep). See [[project_fresh_eyes_dated_picks]].

**12-10 ramp-conditional look (read-only, gate-funnel #3631 S-k0 pool_outcomes, pre-#3677 build, one seed; phase from that run's macro_trend: "ramp" = first 13 Bullish weeks after any non-Bullish week).** Admitted rows skipped `No_structural_stop`: ramp n=4,498, doublers 7.2 %, median ride +0.2 %, win 50 % vs mature bull (27+ wk) n=9,086, 4.8 %, −2.7 %, 42 %; funded ramp 10.2 % (n=98), funded mature 5.1 %. Ramp NSS doublers spread over V-bottoms (2020 80, 2025 45, 2023 43, 2009 39, 2003 27). Marked exposure in ramp weeks ~51 % (profile card). → the 11-29 MA-fallback CLOSE was unconditional; a ramp-only MA-fallback stop is the one untested cut (needs MA-pass subset + whipsaw check vs 10-02 recovery-entry losses). Raised to user 12-10.

**12-12 ramp-only MA-fallback screen: CLOSE** (trading-results `ramp-ma-fallback-screen-2026-12-12/`, prereg dab1b0d, result 91db596).
Ramp NSS rows passing a 30w-WMA×0.99 stop inside the 15 % gate double 3.8 % (episodes) vs funded 6.5 % (0.58x, rule <0.8x);
same as mature-bull passers (3.7 %). The 12-10 ramp doubler rate (7.2 %) sits in names 25-40 %+ above the MA (28-29 % doubled),
which no structural stop admits inside 15 %. **How to apply:** ramp conditioning does not rescue the MA stop; the ramp edge is a
stop-width/sizing question on extended leaders (see [[project-max-stop-filters-structural-stops]]), not a missing-stop one. Don't re-screen MA stops.
