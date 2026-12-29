# Prune candidates -- 2026-12-29

Verified compression worklist. This report PROPOSES rows for human review;
it deletes nothing. See dev/scripts/prune_candidates.sh header for method.

## Checker 1 -- superseded priorities docs

Newest (kept): `dev/notes/next-session-priorities-2026-12-28.md`

Candidates: 74 files, 6135 total lines (cited-elsewhere and excluded: 25).

| file | lines |
|---|---:|
| dev/notes/next-session-priorities-2026-06-02-PM2.md | 163 |
| dev/notes/next-session-priorities-2026-06-03.md | 132 |
| dev/notes/next-session-priorities-2026-06-21.md | 79 |
| dev/notes/next-session-priorities-2026-06-22-EOD.md | 96 |
| dev/notes/next-session-priorities-2026-06-22.md | 102 |
| dev/notes/next-session-priorities-2026-06-27.md | 153 |
| dev/notes/next-session-priorities-2026-07-08.md | 129 |
| dev/notes/next-session-priorities-2026-08-21-am.md | 72 |
| dev/notes/next-session-priorities-2026-08-22-eod.md | 121 |
| dev/notes/next-session-priorities-2026-08-24-eod.md | 88 |
| dev/notes/next-session-priorities-2026-08-24.md | 59 |
| dev/notes/next-session-priorities-2026-08-25-post-overnight.md | 77 |
| dev/notes/next-session-priorities-2026-08-25.md | 69 |
| dev/notes/next-session-priorities-2026-08-27.md | 84 |
| dev/notes/next-session-priorities-2026-08-31.md | 86 |
| dev/notes/next-session-priorities-2026-09-01.md | 73 |
| dev/notes/next-session-priorities-2026-09-04.md | 146 |
| dev/notes/next-session-priorities-2026-09-05.md | 167 |
| dev/notes/next-session-priorities-2026-09-07.md | 148 |
| dev/notes/next-session-priorities-2026-09-08.md | 32 |
| dev/notes/next-session-priorities-2026-09-09.md | 33 |
| dev/notes/next-session-priorities-2026-09-10.md | 33 |
| dev/notes/next-session-priorities-2026-09-13.md | 128 |
| dev/notes/next-session-priorities-2026-09-15.md | 67 |
| dev/notes/next-session-priorities-2026-09-16.md | 95 |
| dev/notes/next-session-priorities-2026-09-17.md | 93 |
| dev/notes/next-session-priorities-2026-09-20.md | 114 |
| dev/notes/next-session-priorities-2026-09-21.md | 61 |
| dev/notes/next-session-priorities-2026-09-22.md | 75 |
| dev/notes/next-session-priorities-2026-09-23.md | 66 |
| dev/notes/next-session-priorities-2026-09-24.md | 154 |
| dev/notes/next-session-priorities-2026-09-26.md | 71 |
| dev/notes/next-session-priorities-2026-09-27.md | 58 |
| dev/notes/next-session-priorities-2026-10-03.md | 479 |
| dev/notes/next-session-priorities-2026-10-04.md | 123 |
| dev/notes/next-session-priorities-2026-10-11.md | 56 |
| dev/notes/next-session-priorities-2026-10-12.md | 62 |
| dev/notes/next-session-priorities-2026-11-02.md | 63 |
| dev/notes/next-session-priorities-2026-11-05.md | 45 |
| dev/notes/next-session-priorities-2026-11-08.md | 43 |
| dev/notes/next-session-priorities-2026-11-10.md | 55 |
| dev/notes/next-session-priorities-2026-11-11.md | 56 |
| dev/notes/next-session-priorities-2026-11-13-eod.md | 82 |
| dev/notes/next-session-priorities-2026-11-13.md | 100 |
| dev/notes/next-session-priorities-2026-11-14-eod.md | 75 |
| dev/notes/next-session-priorities-2026-11-14.md | 122 |
| dev/notes/next-session-priorities-2026-11-15-eod.md | 82 |
| dev/notes/next-session-priorities-2026-11-15.md | 70 |
| dev/notes/next-session-priorities-2026-11-16.md | 75 |
| dev/notes/next-session-priorities-2026-11-17-am.md | 92 |
| dev/notes/next-session-priorities-2026-11-17.md | 94 |
| dev/notes/next-session-priorities-2026-11-18.md | 70 |
| dev/notes/next-session-priorities-2026-11-23-eod.md | 60 |
| dev/notes/next-session-priorities-2026-11-23.md | 77 |
| dev/notes/next-session-priorities-2026-11-24.md | 62 |
| dev/notes/next-session-priorities-2026-11-25.md | 50 |
| dev/notes/next-session-priorities-2026-11-29.md | 80 |
| dev/notes/next-session-priorities-2026-11-30.md | 61 |
| dev/notes/next-session-priorities-2026-12-05.md | 55 |
| dev/notes/next-session-priorities-2026-12-07.md | 66 |
| dev/notes/next-session-priorities-2026-12-08.md | 50 |
| dev/notes/next-session-priorities-2026-12-09.md | 46 |
| dev/notes/next-session-priorities-2026-12-12.md | 34 |
| dev/notes/next-session-priorities-2026-12-13.md | 42 |
| dev/notes/next-session-priorities-2026-12-15-eod.md | 55 |
| dev/notes/next-session-priorities-2026-12-15.md | 42 |
| dev/notes/next-session-priorities-2026-12-16.md | 33 |
| dev/notes/next-session-priorities-2026-12-20.md | 53 |
| dev/notes/next-session-priorities-2026-12-21.md | 34 |
| dev/notes/next-session-priorities-2026-12-22.md | 36 |
| dev/notes/next-session-priorities-2026-12-25.md | 42 |
| dev/notes/next-session-priorities-2026-12-26-eod.md | 60 |
| dev/notes/next-session-priorities-2026-12-26.md | 54 |
| dev/notes/next-session-priorities-2026-12-27.md | 75 |

## Checker 2 -- orphaned experiment dirs

Candidates: 23 dirs, 288 total files (uncited AND untouched >= 30 days).

| dir | files | age (days) | last touched |
|---|---:|---:|---|
| dev/experiments/adv-scaling-extent-2026-11-27 | 10 | 32 | 2026-11-27 |
| dev/experiments/candidate-universe-acceptance-2026-08-13 | 3 | 138 | 2026-08-13 |
| dev/experiments/candidate-universe-payoff-2026-08-13 | 7 | 134 | 2026-08-17 |
| dev/experiments/clock26-golden-ab-2026-08-19 | 5 | 132 | 2026-08-19 |
| dev/experiments/decision-grading-first-report-2026-06-18 | 3 | 194 | 2026-06-18 |
| dev/experiments/decision-grading-phase5-2026-06-18 | 3 | 194 | 2026-06-18 |
| dev/experiments/decision-walk-rk-2026-11-06 | 27 | 42 | 2026-11-17 |
| dev/experiments/diagnostics-fullsize-2026-05-28 | 6 | 42 | 2026-11-17 |
| dev/experiments/entry-cap-horizon-2026-08-19 | 6 | 132 | 2026-08-19 |
| dev/experiments/fuzz-startdate-canonical-full | 13 | 241 | 2026-05-02 |
| dev/experiments/ladder-v4-grid-2026-08-15 | 9 | 134 | 2026-08-17 |
| dev/experiments/macro-suspend-investor-2026-10-04 | 99 | 42 | 2026-11-17 |
| dev/experiments/nearfloor-26y-salts-2026-08-13 | 3 | 138 | 2026-08-13 |
| dev/experiments/p0-screens-2026-06-20 | 11 | 192 | 2026-06-20 |
| dev/experiments/path-seed-salt-distribution-2026-08-12 | 1 | 138 | 2026-08-13 |
| dev/experiments/rep-trade-audit-2026-08-26 | 17 | 125 | 2026-08-26 |
| dev/experiments/rolling-start-matrix-t3k-1998-2026 | 3 | 194 | 2026-06-18 |
| dev/experiments/rolling-start-matrix-t3k-2000-2026 | 2 | 195 | 2026-06-17 |
| dev/experiments/rolling-start-matrix-t3k-2011-2026 | 3 | 195 | 2026-06-17 |
| dev/experiments/rt-freshness-seeded-2026-08-20 | 11 | 43 | 2026-11-16 |
| dev/experiments/selection-2025-screen-2026-10-03 | 6 | 87 | 2026-10-03 |
| dev/experiments/short-only-liveness-2026-10-04 | 28 | 42 | 2026-11-17 |
| dev/experiments/spy-benchmark-26y-2026-10-04 | 12 | 42 | 2026-11-17 |

## Checker 3 -- Rule-4 flag eligibility

Flags with a ledger REJECT: 20 (eligible: 5, not eligible: 14, needs classification: 1).

| flag | eligibility | total specs | live specs | live .ml assignments |
|---|---|---:|---:|---:|
| cap_longs_after_stop_gate | ELIGIBLE | 12 | 0 | 0 |
| catastrophic_stop_pct | NOT ELIGIBLE | 619 | 79 | 0 |
| deteriorating_blocks_longs | NOT ELIGIBLE | 6 | 0 | 1 |
| enable_continuation_buys | NOT ELIGIBLE (classified KEEP-AXIS) | 51 | 0 | 0 |
| enable_entry_ticket_rescreen | NOT ELIGIBLE | 135 | 25 | 0 |
| enable_laggard_rotation | NOT ELIGIBLE | 1717 | 173 | 0 |
| enable_late_stage2_stop_tighten | NOT ELIGIBLE (classified KEEP-AXIS) | 7 | 0 | 0 |
| enable_rs_positive_declining | ELIGIBLE | 12 | 0 | 0 |
| enable_slow_grind_short_gate | NOT ELIGIBLE | 23 | 7 | 1 |
| enable_stage3_force_exit | NOT ELIGIBLE | 942 | 172 | 0 |
| entry_cap_stop_gate_on_uncapped | ELIGIBLE | 13 | 0 | 0 |
| fast_v_arm_on_rate_alone | NOT ELIGIBLE | 22 | 13 | 0 |
| index_stage_veto_blocks_longs | NOT ELIGIBLE | 6 | 0 | 2 |
| neutral_blocks_longs | NOT ELIGIBLE | 1 | 0 | 1 |
| reject_declining_ma_long_entry | NOT ELIGIBLE | 1408 | 72 | 0 |
| require_structural_stop | NOT ELIGIBLE | 794 | 2 | 2 |
| share_class_gate_covers_shorts | ELIGIBLE | 9 | 0 | 0 |
| short_cancel_on_non_bearish | NEEDS-CLASSIFICATION | 5 | 0 | 0 |
| short_min_price_on_order_price | ELIGIBLE | 9 | 0 | 0 |
| virgin_crossing_readmission | NOT ELIGIBLE | 23 | 18 | 2 |

