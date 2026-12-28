# ad-splice-rescale A/B — result (#3834)

Pre-registration: `PREREG.md` in this directory at kit commit 566561310 on the #3835 branch
(`feat/backtest-ad-splice-rescale`); the kit (specs, `chain.sh`, `PREREG.md`, `README.md`) lands on main with #3835.
Runs: 5 Claude cloud sessions, one per seed, all at SC_SHA 56656131009a (#3835 branch with main 3dbe88571 merged in,
momentum_period 40 default), image `trading-ci@sha256:86a5159aa054`, warehouse v13pit-12710, 2000-01-01 → 2026-06-26,
pit-v13 top-3000 minus BASFY, initial cash 100k. Per-seed artifacts: `results/k0..k4/` (mark-free); price-bearing
files in the private results repo (`private-manifest.md5` per seed).

## Verdict: GATE-INERT (decision-rule row 1)

The rescale changes the Momentum Index after the 2020-02-10 join on every seed and never moves the macro trend, so
the two arms trade identically.

| seed | REF log NAV | RS log NAV | Δ_k | trades.csv | V6 | RSWIRED | MACRODIFF (trend) |
|---|---|---|---|---|---|---|---|
| k0 | 2.5312 | 2.5312 | 0 | identical | exit 0 | 369 same to join, 133/133 differ after | 0 of 1335 |
| k1 | 2.2669 | 2.2669 | 0 | identical | exit 0 | 359 same, 147/147 differ | 0 of 1335 |
| k2 | 1.9052 | 1.9052 | 0 | identical | exit 0 | 368 same, 138/138 differ | 0 of 1335 |
| k3 | 1.7831 | 1.7831 | 0 | identical | exit 0 | 383 same, 139/139 differ | 0 of 1335 |
| k4 | 1.9943 | 1.9943 | 0 | identical | exit 0 | 375 same, 139/139 differ | 0 of 1335 |

Sources: `results/kK/chain-kK.log` (`RESULT`, `PAIR`, `RSWIRED`, `MACRODIFF` lines), `asr-*-kK-s0-trades.md5.txt`,
`asr-RS-kK-s0.v6diff-REF.log`, `asr-RS-kK-s0-macrodiff.tsv` (header only: no differing Friday). Breadth state also
never differs (0 Fridays on every seed).

All five seeds are V6-valid and RSWIRED, so rows 2–5 are not reached. The seeds' median Δ is 0, ΔDD 0 pp, Δ_BW 0.

## Why

The rescale multiplies the synthetic 740-name A-D tail by one factor (3.87 at the default 504 calibration days) so it
joins the NYSE counts at one scale. The Momentum Index's vote is its **sign** (`momentum_vote` reads > 0 / < 0). A
positive factor never changes the sign of a mean of the scaled series past the window in which both sources mix, and
on this history the mixed window (the 40 weekly bars after 2020-02-10) did not straddle zero in a way that flipped the
vote: on 0 post-join decision dates do RS and REF have opposite signs (of 133, 147, 138, 139, 139 dates). Both arms cross zero 4–6 times in 2022–24, on the same dates, because a positive factor scales both sides of zero alike once the 40-bar window holds only synthetic bars. Inside the mixed window, the only place a flip could happen, the closest approach to zero is 2020-11-13 at REF 81.7 vs RS 279.3 (k1–k4); the overall closest post-join value is 2023-11-03 at REF 1.3 vs RS 4.8. Source: `asr-*-kK-s0-mival.tsv`. #3835's own macro dump predicted exactly this (0 trend changes); the run confirms it on the full strategy at K=5.

## Tripwire against the momentum-index run

REF here is the record spec at the momentum_period 40 default. Its `trades.csv` md5 equals the #3831 run's MI40 arm on
all five seeds (`../momentum-index-period-2026-12-15/results/kK/mi-MI40-kK-s0-trades.md5.txt`), on a different build
(56656131009a vs bc36b7803) and image. So main's changes since 12-16 (OCaml 5.4.1, the picks/watchlist work, the
default flip itself) leave the strategy path unchanged, and the MI40 record band is reproduced: log NAV 2.531 / 2.267
/ 1.905 / 1.783 / 1.994, median 1.994.

## What it licenses (PREREG § "What each outcome licenses")

GATE-INERT licenses a flip proposal as a **user decision item**, and nothing more here:
- Enabling `ad_splice_rescale` is free on end-value grounds over 2000–2026-06 and is a data-correctness call only.
- The live weekly picks read the synthetic tail every week (`snapshot_macro.ml`), where the rescale changes the index's
  magnitude even though it moved no trend on this history; a future sign flip near zero could differ.
- No default changes in this PR. A flip is its own PR under `dev/rules/config-default-blast-radius.md`, after #3835
  merges; #3835's `do-not-merge` label is lifted only on the user's decision.

Not produced: the per-cell trade-audit review reports. The kit's `chain.sh` still points at the pre-#3842 path of
`trade_audit_report_bin.exe`, so that step failed in all five sessions; with identical trades it cannot change the
verdict. The path is fixed on the #3835 branch before the kit is reused.

Not reported: the A-D line signal half of PREREG check M1b (only the Momentum Index half was computed), and the
`pack REF` / `pack RS` review packs, which were not run because the trades are identical on every seed.
