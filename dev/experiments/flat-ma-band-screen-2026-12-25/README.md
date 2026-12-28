# Flat-MA band screen (#3883, D1 and D2)

**Reading: do not prioritise a build of either band.**

Our stage classifier calls the 30-week MA declining when its four-week slope is below −0.5 %, and flat up to +0.5 %.
The book treats a slightly dipping MA as flat (D1) and starts Stage 3 when the MA loses its upward angle (D2)
(`docs/design/weinstein-book-reference.md` §1, §5.2, §6.1). Would moving either edge be worth an A/B?

- **D1, the lower edge: no.** It changes no stop on a held long. It moves the entry score on 6 %† of entries, mostly
  by removing the fresh-breakout credit the chart audit hoped it would restore, and opens 7 to 11† of 1,323 Fridays to
  longs. For shorts, which are off in the record config, waiting for a steeper MA changes the outcome by −0.13 to
  +0.27 percentage points (pp), well inside the error.
- **D2, the upper edge: no.** Stage 3 does come late, but calling it earlier saves little. A 1.0 % edge is worth +0.01
  to +0.05† in log account value over 26 years (0.05 to 0.2 % a year), too small for an affordable A/B to confirm.
  At 1.5 % and 2.0 % it loses unless all freed cash earns the book's average return.

This is a read-only screen. It can advise against a build or ask for an A/B; it cannot reject either idea, and it does
not measure portfolio return. Numbers marked † come from `extra.sh`, the rest from `screen.sh`. All tables are in
`summary/`. To rebuild them, run `screen.sh`, then `extra.sh`; the header of each lists its private inputs.

## Data and status

- **Not pre-registered.** Bands, thresholds and horizons were chosen while exploring, so a good-looking split is a
  hypothesis.
- **Long side.** Five seeds of the record config, top-3000 point-in-time, 2000-01 to 2026-06: arm REF of
  `../ad-splice-rescale-2026-12-22/` (private; md5s of every
  input except the daily price store are in `private-manifest.md5`). Of 2,970 closed trades, 2,797 are
  simulated, 161 are left out for a price-basis mismatch and 12 have no bars (`tighten_sim_coverage.txt`). The seeds
  share many trades, so unique counts are shown.
- **Short side.** Five shorts-on seeds, arm sho-1 of `../candidate-lifecycle-26y-2026-12-21/` (build d7697dec5,
  private). Listed-short tables use seed 0, and most of those names were never traded. Returns are side-adjusted
  (positive = the short gained), at fixed horizons, with no stop or cost.
- **Slope check.** The recomputed slope is within 0.05 pp of the audit on 3,516 of 3,536 entries (`validation.tsv`).
- **Not looked at.** The charts #3883 names (NEM 1986, Alcoa 1973, Dow 1986) predate this 2000–2026 window. The screen
  tests the band's effect on our trades, not those charts.

## D1: what the lower edge changes

A held long tightens its stop in Stage 3 or 4 and, inside Stage 2, on a flat or declining MA (`_should_tighten_long`,
`weinstein_stops.ml:94`). Calling a shallow dip flat gives Stage 3 instead of Stage 4 (`_classify_new_stage`,
`stage.ml:163`), and both tighten. The lower edge therefore reaches longs only through the entry score, the index vote
and the sector rating. (It would also tighten held shorts earlier; not screened.)

| Channel | Moving the edge from −0.5 % to −1.0 % | Source |
|---|---|---|
| Held-long stop | No change. 15 of 294 tightenings had a slope between −1.0 and −0.5 %, none between −1.5 and −1.0 %; the code tightens these either way | `tighten_events.tsv` |
| Entry score | 175 of 3,536 audited entries lose 15 points and 40 gain 15†. All 175 lose the Stage 1-to-2 credit because the dip now reads as Stage 3†. Filled ones average −0.9 % and −9.1 %† | `entry_score_replay.tsv`, `entry_score_why.tsv` |
| Index vote | 7 Bearish Fridays open to longs, 11 if the global indices move too†: about 3 to 5 more fills per seed in 26 years | `index_band_trend.tsv`, `fills_by_regime.tsv` |
| Sector rating | 173 sector-weeks open and 99 close, of 10,938† | `sector_band_rating.tsv` |

**Shorts.** Of 9,523 listed shorts, 2,289 (24 %) had a slope between −1.5 and −0.5 % (`shorts_by_slope.tsv`). The test
is whether to short at listing or wait for a steeper MA; one that never steepens within 13 weeks counts as zero.

| Wait until slope ≤ | Gain from waiting, 4 weeks (leave-one-year-out; SE†) | 12 weeks |
|---|---|---|
| −1.0 % | +0.27 pp (−0.39 to 0.86; 0.85) | +0.25 pp (−0.03 to 0.59; 0.65) |
| −1.5 % | +0.26 pp (0.04 to 0.72; 0.72) | −0.06 pp (−0.36 to 0.41; 0.67) |
| −2.0 % | −0.13 pp (−0.41 to 0.25; 0.64) | +0.15 pp (−0.16 to 0.90; 0.71) |

Nothing separates from zero; the design would see about 1.8 to 2.4 pp† (`short_wait_policy.tsv`,
`short_wait_clustered.tsv`).

One comparison leans the book's way. Against steeper shorts listed in the same week, the shallowest ones (−1.0 to
−0.5 %) gain 1.43 pp less over 12 weeks (SE 0.55) and 1.00 pp less over 8 (SE 0.41)† (`short_same_week.tsv`). Those are
the only two of nine overlapping comparisons past two standard errors, and the 12-week one falls to 1.7 when each week
counts equally; the 8-week one falls to 1.1. The shorts actually placed in that band do not show the gap: they gained
7.3, 5.0 and 11.2 % at 4, 8 and 12 weeks (clipped means over the 11 different trades among 37 placed across five
seeds)† (`placed_short_unique.tsv`). The same-week gap is also small in money terms, about 0.01 log per seed over
26 years.

## D2: what an earlier Stage 3 call does to held longs

Only the trigger changes: the stop tightens on the first day the four-week slope is at or below T. Differences are pp of
position against a simulated T = 0.5 % control. Of the control's 241 tightenings, 227 are in the real audit, 205 on the
same day. Its exits differ from the real ones by more than 1 pp on 17 trades (6 unique), −118 pp in total†
(`control_vs_audit.tsv`). Only 11 of the 211 trades changed at T = 1.0 are affected; without them that row's sum is still
+25 pp and its middle estimate +0.030 log, positive in all five seeds. The sign of the pp sum is uncertain for another
reason: leaving out one year moves it from −30 to 165, and two seeds lose.

| T | Changed trades (unique) | p10 / median / p90, pp | Better | Sum, pp (leave-one-year-out) | Losing seeds | Δ log, freed cash idle† | Earns average only when the book is full† | Always earns average† |
|---|---|---|---|---|---|---|---|---|
| 0.75 % | 99 (34) | −5.3 / 0.9 / 3.8 | 80 % | −34 (−58 to 19) | 4 | −0.005 | +0.005 | +0.007 |
| 1.0 % | 211 (70) | −9.4 / 0.7 / 6.0 | 62 % | 49 (−30 to 165) | 2 | +0.012 | +0.034 | +0.052 |
| 1.5 % | 497 (159) | −10.1 / 0.7 / 6.3 | 59 % | −1,051 (−1,183 to −373) | 5 | −0.154 | −0.034 | +0.008 |
| 2.0 % | 808 (252) | −11.4 / 0.6 / 6.5 | 55 % | −1,853 (−2,009 to −1,051) | 5 | −0.283 | −0.062 | +0.015 |

(`earlier_tightening.tsv`; last three columns `freed_cash.tsv`, per seed over 26.5 years.)

- **Freed cash.** The simulation leaves it idle, so the last three columns bracket it. "Full" means more than 60 %
  invested against a 70 % cap, so another average position would not fit; that holds on 57 to 85 % of the freed days.
  The book averages 54 % invested: 63 % in Bullish, 45 % in Neutral and 21 % in Bearish weeks, and from 35 % (2000–04)
  to 72 % (2010–14) by period† (`invested_share.tsv`).
- **Shape.** The typical changed trade gains 0.6 to 0.9 pp. The loss at T = 1.5 is three trades: −1,000 of −1,051 pp†
  (`tighten_robustness.tsv`).
- **Excluded trades.** Putting the 161 back gives +74, −1,193 and −1,914 pp at T = 1.0, 1.5 and 2.0†
  (`tighten_with_excluded.tsv`): same reading.
- **The existing deceleration flag** (`stage2_late.ml`) is worse as a trigger: −0.44, −0.20 and −0.10 log on the same
  three assumptions†.
- **Applying the edge to entries too** would block the 381 of 2,970 fills with a slope below 1.0 %, or 629 below 1.5 %
  (`long_entries_by_slope.tsv`). They average 2.8 % and 3.3 % by band, against 1.7 to 7.9 % for steeper ones†
  (`long_entries_unclipped.tsv`), so D2 would have to be an exit-only setting.

## Why

1. **A slope level cannot tell a trend that is starting from one that is ending.** Breakouts often begin with a slow MA.
   At T = 1.5, 48 % of the armed trades had entered at or below the threshold and 52 % armed within 10 trading days of
   entry; for the control it is 11 % and 20 %† (`tighten_arming.tsv`).
2. **The cost falls on the fat tail.** A few long winners make the return, and a tight stop early in the trend removes
   some of them.
3. **The MA lags price at every threshold.** On the same 89 late-arming trades, T = 1.0 fires 28 trading days earlier
   and T = 1.5 fires 40 days earlier, yet the open gain is 24.0 % and 26.4 % against 24.2 %. Average peaks before arming
   were 50 to 61 %†, so most of the give-back has already happened.
4. **The last correction low sets the exit, not the trigger date.** At T = 1.0, 304 of 515 armed trades exit just as
   under the control†.
5. **For shorts, a steeper MA is mostly a later price.** Waiting for −1.0 % avoids the 116 of 997 that never steepen
   (−11.6 % at four weeks) but enters the other 881 later, for 0.6 % instead of 1.8 % (`short_wait_groups.tsv`). The two
   cancel.

Traces (private inputs, no names):

- *Cut at birth.* Entered with a slope just under 1.5 %. At T = 1.5 the stop tightens the next day and sells within
  about a week, near break-even. The real trade ran for over a year to a large gain.
- *Cut in the first pause.* Two trades whose MA slowed some weeks after entry. T = 1.5 sells both at a small loss, seven
  to nine months before the real exit at a large gain. With the first trace, these are the three trades behind the
  T = 1.5 loss.
- *No effect.* A mature winner, tightened on different days at T = 1.0, 1.5 and 2.0. All three sell on the same day at
  the same price, two days before the real exit, because the same correction low sets the stop.

## The eight checks

| Check | Answer |
|---|---|
| 1. Estimand | Change in trade P&L under an earlier trigger, not portfolio return. For shorts, fixed-horizon returns without exits |
| 2. Distribution | Percentiles, share better, unique trades and per-seed counts above |
| 3. Magnitude | Best case 0.05 log over 26 years, 0.2 % a year |
| 4. Selection | Bands chosen after looking. Three trades carry the T = 1.5 loss. Listed shorts are mostly names the strategy skipped. Excluded trades skew to winners (mean 8.4 % against 3.7 %†), but restoring them changes nothing |
| 5. Surface | Four upper edges, up to three lower edges. T = 1.0 is a lone high point: 0.75 % is near zero and 1.5 % is negative |
| 6. Paired | Per trade against the control; per listing and per week for shorts |
| 7. Power | A five-seed A/B detects about 0.14 to 0.19 log (paired seed SD 0.11 to 0.15 on a six-year window, `dev/agent-memory/project_path_stability_seeded_noise.md`). Seeing 0.05 would take about 40 to 70 seeds |
| 8. Validator parity | Not applicable, no backtest arms. Any A/B must pass `validator_diff -check V6` |

## How it fits what we know

- Confirms `project_edge_is_the_fat_tail`: an earlier exit helps most changed trades and hurts the few that matter. No
  ledger entry had tested `slope_threshold`.
- `_ledger/2026-06-06-late-stage2-stop-tighten-grid` rejected the deceleration flag as a stop trigger, but on sp500
  universes only. The top-3000 reading above points the same way, so `project_stage_late_flag_discarded`, which proposed
  using the flag on held positions, gains no support.
- Agrees with `_ledger/2026-10-13-short-setup-map` and `2026-10-13-short-wide-top`: chart shape adds little to shorts.
- **Contradicts the chart audit** (`dev/notes/weinstein-chart-audit-2026-12-24.md` l.55-63) on chart 1-21, where it
  blames the lower edge for a late Stage 2. Stage 2 starts on a rising MA whatever came before, so the lower edge cannot
  move that date. The label differences the audit found are real; they cost little in this strategy.

## What it implies next

Options; the choice is the user's.

1. **Stop here on D1 and D2** and keep `slope_threshold` at 0.5 %. The numbers support this.
2. If D2 is ever built: exit-only, near 1.0 %, and not on trades in their first weeks. The gain depends on where that cut
   is put: 0.002 to 0.014 log for trades armed more than 20 trading days after entry, 0.021 to 0.023 at 40 days, 0.011 to 0.012 at
   60† (`tighten_maturity.tsv`).
3. A lever on give-back would have to act on price, because the MA is late at every threshold. It faces the fat-tail
   prior.
4. Settle defect 2 below before any new work on shorts.
5. D3, N1, N2 and N5 of #3883 are untouched by this result.

## Strongest reason this could be wrong

T = 1.0 is positive however freed cash is treated. The middle estimate, +0.034 log, is positive in all five seeds (0.019
to 0.053) and survives leaving out any one year (0.020 or more) or any one trade (0.021 or more). Moving the "full" line
between 55 and 70 % keeps it at 0.031 to 0.036† (`freed_cash.tsv`).

The advice stands for four reasons. It is about 0.13 % a year. It is the best of four values picked after the fact, with
neighbours at +0.005 and −0.034. Its size swings with the entry-age cut (0.002 to 0.023 log, idle
or redeployed, at 20 to 60 days), and even the best of those is about 0.1 % a year. Confirming it would take roughly
80 to 150 seeds.

Second, the same-week gap on shallow shorts may be real as a ranking rule, though not as a waiting rule.

## Defects found

Code and notes:

1. `weinstein_strategy_macro.ml:12`: the index's prior stage is looked up but never stored, so it is always empty.
   Passing it would change the macro trend on 121 of 1,323 Fridays, 103 of them Bullish to Neutral†
   (`index_band_trend.tsv`). `snapshot_macro.mli` calls this intended; `dev/status/simulation.md:695` says the prior
   stage is passed. No issue or registry row found.
2. `counterfactual.ml:95`, `post_exit.ml:70`: lifecycle forward returns use raw closes, so splits and dividends count as
   price moves. Listed shorts look better by 0.21, 0.33 and 0.60 pp at 4, 8 and 12 weeks† (`short_return_basis.tsv`),
   and the tenth percentile of the shallowest placed shorts at 8 weeks moves from −57 % to −15 % once adjusted. This
   affects `shorts_by_slope.tsv` (corrected: `shorts_by_slope_adjusted.tsv`†) and
   `../candidate-lifecycle-26y-2026-12-21/`. The waiting and same-week tables use adjusted closes.
3. `macro_inputs.ml:100,104,181,185`: the sector band is hard-wired, so a `slope_threshold` override never reaches it.
   The chart audit (l.111) says the sector gate is off in the backtest; `runner.ml:201` switches it on, and all 2,366
   audited ratings replay† (`sector_band_rating.tsv`).

This screen (none changes the reading):

4. `tighten_sim.awk:11`: the 10 % price filter also drops real moves; 82 of the 161 excluded rows have both fills inside
   the day's range† (`excluded_rows.tsv`).
5. `tighten_sim.awk:13-17`: arms on any slope ≤ T without checking it had been steeper, and never on the entry day. The
   stop is 0.99 × the low since the peak close, a stand-in for the real correction low; 23 uncut trades at T = 1.5 really
   sold above it† (`tighten_arming.tsv`).
6. `dist.awk:4`: clipping at ±60 hides the fat tail. Entries at 3 to 5 % slope average 2.5 % clipped and 7.9 %
   unclipped† (`long_entries_unclipped.tsv`).
7. `screen.sh:50-53`: placed shorts pool five seeds that share trades, and slope bands compare different weeks.
8. `short_retime.awk:12-13`: includes 7 listings with a slope above −0.5 %, five-bar steps drift off Fridays, and other
   entry gates are not re-checked.
9. Line 1 of `tighten_sim.awk` and `short_retime.awk` is copied from `slope.awk` and describes the wrong output.
