# Scoring axes: the three AKR-hit cells rerun on the dividend fix (pre-registration addendum)

This addendum is committed with its run kit, before any of its cells runs. Nothing below changes after the first result.
It amends `../scoring-axes-2026-12-07/PREREG.md` (committed at 6a2048f4a, #3788; "the PREREG" below) only where it says
so. The arms' configs, the cells' specs, the tripwire values, the measures, V6, liveness, the decision rules and the
multiplicity note are the PREREG's, unchanged.

## Why

Issue #3790. `Dividend_crediting` credited `quantity × unadjusted_amount` with no plausibility check. The vendor's AKR
`dividends.csv` row for 2005-06-28 carries an unadjusted amount of 12,700.23529 per share on a stock that closed near
$18 that day (the true dividend is about $0.17). Three wave cells held AKR from 2005-05-25 to 2005-09-26 and were
credited phantom cash on 2005-06-28:

| cell | AKR shares | credited | log NAV at the end | S3 at the same seed |
|---|---:|---:|---:|---:|
| sa-T2-k3 | 663 | $8,420,256 | 5.8155 | 1.8957 |
| sa-T4-k4 | 540 | $6,858,127 | 5.4668 | 2.1120 |
| sa-T2-k4 | 587 | $7,455,038 | 5.4739 | 2.1120 |

NAV went from about $151k to $8.57M in one day (sa-T2-k3). Those three Δ_k are not measurements of the arms. The fix,
PR #3791, adds `dividend_max_price_fraction` (default 0.5): a dividend amount above that fraction of the held symbol's
mark is skipped and counted. A read-only scan of the 33 wave cells found no other cell that held any symbol across a
row the fix skips, so the other 30 cells are unaffected and are not rerun.

## What changes

1. **Three cells are rerun:** `sa-T2-k3`, `sa-T4-k4`, `sa-T2-k4`. Each session first reruns its seed's control
   (`sa-S3-k3`, `sa-S3-k4`) as the tripwire. That makes two sessions: k3 = [S3, T2] and k4 = [S3, T4, T2].
2. **Same specs, lists and data.** Every cell reads the wave's own spec file from `../scoring-axes-2026-12-07/specs/`,
   checked byte for byte against `specs.md5.txt` and against the wave's SC_SHA 328be0825. The lists are the same
   BASFY-free lists, derived the same way into the same directory and checked against the basfy kit's `qlists.md5.txt`.
   The data stage is the wave's v13 stage: warehouse `v13pit-12710`, `corpact-2026-11-23`, bars `data-20261123`. The
   fix is on at its default. No spec sets `dividend_max_price_fraction`.
3. **Build.**
   - SC_SHA is the main commit at launch. It must contain this kit and #3791: HEAD must declare
     `dividend_max_price_fraction : float`.
   - **Source guard:** since 328be0825, the only commit that may touch `trading/` is the one whose subject ends
     "(#3791)". So HEAD's `trading/` differs from the wave's build only by #3791's diff.
   - Any other `trading/` commit aborts the launch unless `SRC_ALLOW` names it, on the user's word only. The launch
     brief then records why. The tripwire is then the only build check for that commit.
4. **Image:** `ghcr.io/dayfine/trading-ci:latest` at launch, not the wave's digest (`sha256:11be20ea9dd4`). The build
   changed, so a digest pin buys nothing the source guard and the tripwire do not already give. As in the wave, the
   image Id is pinned after a session's first successful build, and all of that session's cells run on it.

## Tripwire (hard gate, unchanged in value)

The rerun `sa-S3-kK` trades.csv md5 must equal the wave's committed `sa-S3-kK` md5:
- k3: `0711f5e307c9dbe38cb2ba9b3054cc2d`;
- k4: `14295077f76471d3763ad786a99351f7`.

These are also the basfy rerun's `sf2q-S3-kK` md5s, and `chain.sh check` asserts the two agree. S3 never held a symbol
across a row the fix skips, so a match proves the fix is a no-op for such a cell, on this build, image and stage. A
mismatch stops the session before any arm cell runs. `TRIPWIRE_WAIVE` works as in the PREREG: on the user's word only,
and the seed is invalid unless the cause is traced.

## AKRCHECK: one more check on each rerun cell

After each arm cell, `chain.sh` compares the cell with the wave's original of the same spec. The originals are read
from `dayfine/trading-results`, and `orig.md5.txt` pins their `trades.csv` and `equity_curve.csv`. Before 2005-06-28,
the two runs saw the same inputs and state, so they must agree there. From 2005-06-28 on, the original's phantom cash
changes its sizing and everything after. **PASS** requires all of the following.

1. **Prefix identity before 2005-06-28.**
   - Every position opened before 2005-06-28 is identical on its entry columns: symbol, side, entry date, entry price,
     quantity, entry stop, entry stage, volume ratio, initial stop distance, score at entry, `position_id` and anchor.
     The lists are the same, so `position_id` is kept.
   - Every round trip closed before 2005-06-28 is identical in full.
   - Every `equity_curve.csv` row dated before 2005-06-28 is identical.
   - None of the three compared sets is empty.
2. **The AKR trade:** the rerun has exactly one AKR trade entered 2005-05-25, and its `dividends_received` is below
   $100. AKR's 2005-09-28 row also exceeds the cap, so 0 is expected whenever the position exits before then.

Trades entered before the cut but closed after it are compared on their entries only. Their exits can follow the
changed book, through laggard rotation for example. AKR's own exit is one of them.

A FAIL makes that cell invalid unless its cause is traced. The session goes on to its next arm. The seed then drops
from that arm's read, and the PREREG's four-valid-seed clause applies. `chain.sh` writes `<cell>.akrcheck.log` (public:
dates, counts and the two AKR dividend figures). The check was exercised offline on the original artifacts (README
"Checked").

## The verdict, T2 and T4

The verdict uses the reruns in place of the three corrupted cells:
- **T2:** k0–k2 from the wave's original cells, k3 and k4 from the reruns.
- **T4:** k0–k3 from the wave's original cells, k4 from the rerun.

Each Δ_k is the PREREG's paired ln(NAV_arm / NAV_S3) at the same seed. On k3/k4 the rerun S3 is the wave's S3 byte for
byte (tripwire), so pairing against either is the same number. V6 and liveness on k3/k4 use the rerun pair, which
`chain.sh` computes in-session.

The wave's rules are unchanged:
- the do-no-harm table;
- the tie-structure cap: an arm whose across-seed SD exceeds 1.5× S3's is capped at INCONCLUSIVE on the return
  clauses. The SD is computed over the five seeds as defined above;
- INVALID when an arm has fewer than 4 valid seeds;
- the floor clause, the trace test and the bar walk.

The earlier fixed seed-count reading also stands: with exactly 4 valid seeds, NO-HARM's "at most 3/5 negative" becomes
"at most 2/4 negative".

**Nothing else is re-read.** The S3, RC, RG and RL13 rows, and T2 and T4 on the seeds not rerun, stand on the wave's
cells as run. If any T2 or T4 figure was already computed from the corrupted cells, it is void, and the row is written
from the cells above.

## The originals are kept

The three corrupted cells stay where the wave published them, as evidence of defect #3790:
- private half: `dayfine/trading-results`, `dev/experiments/scoring-axes-2026-12-07/results/kK/`, pinned by
  `orig.md5.txt`;
- public half: branches `results/scoring-axes-k3` and `results/scoring-axes-k4`.

They are not deleted or overwritten. The reruns publish under this kit's own path
(`dev/experiments/scoring-axes-akr-rerun-2026-12-07/results/kK/`) and branches (`results/scoring-axes-akr-kK`). The
cell names stay `sa-<ARM>-kK-s0`, because the specs are the wave's files.

## Expectations (motivation only; none of this enters the rule)

- Both tripwires match. The fix touches only dividend rows above half the mark, and S3 met none of them.
- The rerun T2 / T4 cells land in the range of the wave's other arms on the same seed: log NAV near 1.5–2.3, not 5.5.
  They are new paths after 2005-06-28, though, not a bounded correction of the originals: without the phantom cash,
  sizing from that date on is the normal NAV's.
- The first differing entry comes soon after the cut (the next placed entry after 2005-06-28).
