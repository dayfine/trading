# Next-session priorities — 2026-12-07

Supersedes `next-session-priorities-2026-11-30.md`.

## State

- Main green at 328be0825 before #3792 (results-only kit, merged as c849d16f5).
- Merged since 11-30: #3757, #3776, #3778, #3779 (privatize), #3782 (scoring review note + book §4.8), #3783 (scoring-axes
  plan), #3784–#3787 (flags B1–B4, all default-off), #3788 (scoring-axes kit), #3792 (AKR rerun kit).

## Scoring-axes wave — ran 12-06/07, all 33 cells done

Branches `results/scoring-axes-k0..k4` (public) + trading-results c988d4d..e44669b (private). All 5 tripwires MATCH, every arm
LIVE on every seed. Review packs S3 / RC / RG / RL13 built and rendered locally (worktree `~/Projects/wt/trading-1-sa-results`,
`.sweep-output/scoring-axes/review-*`). Dispatcher's preliminary deltas vs S3 (log NAV), not the formal read:

| arm | k0 | k1 | k2 | k3 | k4 | prelim |
|---|---|---|---|---|---|---|
| RC | −0.62 | −0.47 | −0.34 | +0.01 | −0.03 | HARM-shaped (4/5 neg) |
| RG | −0.25 | +0.01 | −0.30 | −0.21 | +0.01 | INCONCLUSIVE-shaped |
| RL13 | −0.65 | −0.61 | −0.24 | −0.45 | −0.01 | HARM-shaped (5/5 neg) |
| T4 | −0.23 | −0.58 | −0.23 | +0.20 | (corrupt) | wait for rerun |
| T2 | −0.23 | −0.29 | −0.08 | (corrupt) | (corrupt) | wait for rerun |

T2 max drawdown is below S3 on every clean seed (27 vs 43, 28 vs 38, 28 vs 32 %): a possible drawdown lever worth a look
once the rerun is in.

**Corrupt cells (#3790).** T2-k3, T2-k4, T4-k4 held AKR 2005-05-25 → 09-26; vendor `dividends.csv` row 2005-06-28
`unadjusted_amount 12700.23529` (true ~0.17) was credited as cash: +$6.9–8.4M in one day, log NAV 5.47–5.82. Same defect
class: HNZ 2006 dividends 100x (hit stale-e-cap arm C, all 5 seeds, ~$170k; arm was HARM anyway, verdict stands). Store
scan: 1,506 rows > 50 % of price on 451 symbols, most real specials. No other wave cell crossed a row the fix skips.

## In flight

1. **PR #3791** — dividend plausibility guard (`dividend_max_price_fraction`, default 0.5, skips and counts). CI green at
   0b305aa0. qc-structural NEEDS_REWORK (A3: the `Entry_stop_check.check_fn` alias is unrelated scope). Rework cap reached
   (two red-CI reworks) → **parked for the user**, see below.
2. **AKR rerun** — kit `dev/experiments/scoring-axes-akr-rerun-2026-12-07/` (merged #3792). Two cloud sessions after #3791
   merges: k3 = S3 tripwire + T2; k4 = S3 tripwire + T4 + T2 (~4.5 h / ~6.3 h). Its source guard allows only the #3791
   commit under `trading/` since 328be0825; launch right after #3791 merges. Option (b) below needs `SRC_ALLOW` (user's word).
3. **Then** — packs for T4 / T2, `results-analyst` reads the whole wave (pre-registered do-no-harm rule, tie-structure cap),
   results PR (commit or cite the "no other cell crossed a skipped row" scan, per qc-results), qc-results, ledger + memory.

## Decisions waiting (deferred to 11:00 PT)

1. **#3791 qc-structural A3.** The PR's one new field pushed `weinstein_strategy.mli` past 300 signature lines (it sat at
   exactly 300 after #3787); the alias is the extraction that brought it back.
   - (a) **Recommended:** accept the alias as in scope (linter-forced extraction, code-health-discipline) and re-run
     qc-structural with that context (needs a tip-moving commit). Fastest path to the rerun.
   - (b) Land the alias as its own refactor PR first, then drop those hunks from #3791. Cleaner history; adds a PR cycle and
     the rerun kit then needs `SRC_ALLOW` for the refactor commit.
2. **P4 narrow-stop-first walk cancel** (from the scoring review): keep the cancel (recommended) — record-trip doublers ≈ 0
   log vs pool-monster flag +0.13–0.41 log on only 11 monsters.
3. **Delete remote branches `results/gate-before-cap-k0..k4`** — recommended yes (results merged in #3758).
4. **W20 rerun** — recommended accept CLOSE.

## Queued

- SPY bars stale (last 2026-09-28): refresh.
- #3775 BASFY bar repair + registry row; #3774, #3753, #3736.
- #3776 nits (§4.3 percentile method, NLC wording); `fix` opam bump.
- QC follow-ups: #3785 (friday_trace_rules text, report_shared tie note, Friday_selection edge validation, short-side tier
  test); #3784 ("ten fields" docstring); #3786 (real-run sum check covers post-screen rows only); #3787 (weekly report clamp).
- #3791 follow-up: the guard skips some real liquidation payouts (AABA, ACTA, SPAC trusts; 255 rows between 0.5 and 0.75 of
  price) — bounded under-credit, worth a note in #3239.
- CLAUDE.md on-demand table: add `TRADES-PRIVATE.md` and `experiment_privatize.sh`.
