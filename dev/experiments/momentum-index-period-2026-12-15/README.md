# Momentum Index period (REF = 200 weekly bars, MI40 = 40): run kit

`PREREG.md` beside this file is the pre-registration. It fixes the following, and nothing here changes them:
- the cells and the build guard;
- validity (V6, MIWIRED) and liveness;
- the measures and the mechanism read;
- the decision rule, and what each outcome licenses.

This file covers how the run is launched and where its outputs go. Nothing has run yet. `chain.sh` is derived from
`../scoring-axes-akr-rerun-2026-12-07/chain.sh`. Issue #3831.

## Files

- `make_specs.sh` writes the 10 specs in `specs/`:
  - `mi-REF-k{0..4}.sexp`: the scoring-axes wave's `sa-S3-kK` (the record config at live size, pit-v13 top-3000 minus
    BASFY, Seeded tie order seed K, 26 years) with only its name and description changed;
  - `mi-MI40-k{0..4}.sexp`: REF plus `((macro_config ((indicator_thresholds ((momentum_period 40))))))` after the last
    override.

  The schedule lists stay where the wave's specs name them, `.sweep-output/scoring-axes/qlists/composition/`, which
  `chain.sh qlists` derives and checks against the basfy kit's `qlists.md5.txt`.
- `specs.md5.txt`: md5 of the five wave specs REF is copied from. `check` asserts they are unchanged.
- `chain.sh` runs one seed per cloud session, and has the dispatcher's `pack` and `card` steps.

## Launch (one cloud session per seed, K = 0..4)

All five sessions run at the same SC_SHA: the main commit at launch, which contains this kit (named in the launch
brief). A session aborts in the guards in any of these cases:
- its HEAD is not SC_SHA, or SC_SHA is not on `origin/main`;
- HEAD fails the build guard (PREREG "Build").

The session needs a `dayfine/trading-results` checkout at `../trading-results` (or `TR=<path>`) for `publish`. Pull
the image first, then detach, since a background task dies at 2 h:

```sh
git checkout <SC_SHA>
docker pull ghcr.io/dayfine/trading-ci:latest
mkdir -p .sweep-output/momentum-index-period
SC_SHA=<SC_SHA> setsid nohup sh dev/experiments/momentum-index-period-2026-12-15/chain.sh run K \
  >> .sweep-output/momentum-index-period/run.out 2>&1 < /dev/null &
```

Watch `.sweep-output/momentum-index-period/chain.log` for these lines:
- `MIWIRED k<K> preflight` (an `ABORT` there means the override did not reach the cache);
- `RESULT mi-REF-kK-s0` and `RESULT mi-MI40-kK-s0`;
- `REFNOTE` (description only);
- `PAIR`, `LIVE`, `MIWIRED` and `MACRODIFF`;
- `MOMENTUM-INDEX-PERIOD kK DONE`, or `ABORT`.

Then `sh dev/experiments/momentum-index-period-2026-12-15/chain.sh publish K` pushes:
- the private half to `dayfine/trading-results` main;
- the public half as one commit on top of SC_SHA, to branch `results/momentum-index-period-kK`.

It never force-pushes. The dispatcher opens the results PR from those branches.

**Session length.** The two cells of a seed run one after the other. The wave's S3 cells took 6,388–8,731 s (1.8–2.4 h).
Add the stage (~0.15 h, more if R2 retries), the build, two three-month preflights (~0.1–0.2 h), and the extracts, V6
and packprep (minutes). That gives about **4–5.5 h per session**. `CELL_TIMEOUT` (28,000 s) is 3.2× the slowest wave
cell. Brief each session to keep its Monitor and heartbeat alive for 6.5 h. A relaunch resumes: finished cells,
preflights, extracts and V6 logs are skipped.

The five sessions can also be started by RemoteTrigger or cloud scheduled tasks, one per seed. Each takes the block
above as its brief, with the same SC_SHA.

## Image

As in the akr kit: `IMG` defaults to `ghcr.io/dayfine/trading-ci:latest`, pulled at the first launch. `IMAGE_PIN`
records the Id after a session's first successful build, and a relaunch must run that Id. If the build fails, the
wave README's "Image" fallback applies unchanged: the published image plus the pinned `dayfine/matchers` packages.

## Subcommands

- Host only, no docker or network:
  - `dry-run [K]`: derives the lists, runs the spec and list checks, and prints the plan;
  - `check K`, `lists` and `qlists`;
  - the extracts `entries`, `nss`, `cascade` and `mival` of one `trade_audit.sexp`;
  - `macrodiff REF_MACRO MI40_MACRO` of two `macro_trend.sexp`.
- Session steps: `run K`, `stage v13`, `collect K` and `publish K`.
- Dispatcher, after all five publishes (needs TR, and `DATA`, a bar store with SPY and GSPC.INDX, default `data/`):
  - `pack REF` and `pack MI40`, then `sh dev/scripts/review_pack_render.sh --site .sweep-output/momentum-index-period/review-<ARM>/site`;
  - `card`: `strategy_profile_bin` over both arms × k0..k4, `--reference REF`, `--monsters` = the v13pit-12710
    breakout list from TR (md5 checked). It writes `card/` (with tickers: commit to trading-results
    `$EXP/card/`) and `card-public/` (`--no-tickers`: commit to `$EXP/card/` in the results PR).

  The packs and the card are looked at (`dev/rules/backtest-result-review.md`) before the read is written.

`run K` order:
1. lock, image pull (first launch), and the guards: SC_SHA, NEED, the build guard and the image Id;
2. the list checks and qlists, the spec checks, the build, the image pin, the v13 stage (pulls retried), and the list
   checks again;
3. the preflight of both cells (three months): cash, the live-size lines, MI40's line in MI40 only, union 9,582, loads
   9,597, absent exactly DNGFF, HLAN, MDFI and SYNI; then **MIWIRED preflight (hard gate)**;
4. **REF, REFNOTE (description only), then MI40**;
5. the extracts (`entries.tsv`, `nss.tsv`, `cascade.tsv`, `mival.tsv`), V6 (MI40 vs REF), `LIVE`, `MIWIRED`,
   `MACRODIFF` (`macrodiff.tsv`), packprep, and collect.

## What differs from the akr kit

- **Cells:** REF and MI40 on all five seeds, from this kit's own specs (`make_specs.sh`). REF is the wave's S3 below its
  name and description.
- **No tripwire, no originals, no AKRCHECK, no source guard.** Both arms share one build per seed (PREREG "Build").
  REFNOTE logs REF against the wave's committed S3 md5 as description only.
- **Build guard:** `flag_guards` checks the momentum plumbing on HEAD in place of the B1–B4 and #3791 declarations.
  NEED is the wave's plus 6a2048f4a and 2baf85e63.
- **New:**
  - `mival` and MIWIRED (preflight gate and full-cell check);
  - `macrodiff` and the `MACRODIFF` line;
  - `card` (section G).
- **`publish`** pushes to `results/momentum-index-period-kK`. **`pack`** reads only this kit's cells.
- **Kept unchanged:**
  - the SC_SHA guard, lock, image pull and pin;
  - the R2 retry, stage, qlists and the pit-v13 list checks;
  - preflight, `run_cell` and `CELL_TIMEOUT`;
  - the entries, nss and cascade extracts;
  - V6, `LIVE`, packprep and collect.

## Outputs

Per cell:
- **Public**, on branch `results/momentum-index-period-kK` at `results/kK/` here, then a results PR:
  - `actual.sexp`, `summary.sexp`, `params.sexp`, `nss.tsv`, `mival.tsv` and `absent.txt`;
  - MI40's `macrodiff.tsv`;
  - the `trades.csv` md5, `.rss`, and the validator and V6 logs;
  - `chain-kK.log` and `private-manifest.md5`.
- **Private**, `dayfine/trading-results` at the same path:
  - `trades.csv`, `equity_curve.csv`, `open_positions.csv`, `final_prices.csv`, `splits.csv` and
    `force_liquidations.sexp`;
  - validator reports and cell logs;
  - `entries.tsv`, `cascade.tsv` and `macro_trend.sexp` (1,000 lines or more);
  - the review-pack inputs (`trade_audit_report.md/.html`, `trade_audit.sexp.gz`).
- **Not kept:** `trade_audit.sexp` uncompressed.

## Checked by the kit's author, and not

- **Lint and dry run.**
  - `sh -n`, `dash -n` and `shellcheck -s sh -S warning` are clean on `chain.sh` and `make_specs.sh`.
  - `sh chain.sh dry-run` passes for all five seeds. It shows the derived lists matching `qlists.md5.txt`, the five
    wave specs matching `specs.md5.txt`, REF equal to the wave's S3 below the header, MI40 equal to REF plus its line,
    and union/loads 9,582/9,597.
  - `make_specs.sh` reproduces the committed specs.
- **`check 0` aborts** on each of:
  - MI40 with `momentum_period 41`;
  - REF with a changed seed;
  - MI40 without its line;
  - REF carrying the MI40 line;
  - MI40 with the line in place of the hold line.
- **The build guard's eight patterns** each match `origin/main` at 824c32c9c, and every NEED commit is an ancestor of
  it.
- **The plumbing** was traced by grep (PREREG "Why"). The kit does not run an OCaml test of the merged config: MIWIRED
  is the run-time check.
- **The extracts on real artifacts** (the wave's k0 cells from trading-results):
  - `mival` on `sa-S3-k0` and `sa-RL13-k0` gives 479 and 483 decision dates;
  - `mival_cmp` gives 354 shared dates with 0 differing (same macro inputs), and 160 differing after a perturbation of
    one value in three;
  - `macrodiff` of S3 vs RL13 gives no rows (the macro reading is portfolio-independent), and one row for a copy with
    one Friday's trend changed.
- **Not exercised:** anything that needs the cloud stage or a build (R2, build, preflight, cells, V6, packprep,
  collect, publish, `pack`, `card`), and `flock` (not on macOS).

## Result

**INCONCLUSIVE (row 5).** `momentum_period` stays 200 and stays an axis. MI40, the book's 200-day index, costs a median
−0.113 log (4/5 seeds negative; about −11 % of end NAV, −0.4 pp a year), and the cost is one episode: the 40-week NYSE
A-D mean was positive through 2001–02, so MI40 opened the gate in a bear that REF's four-year mean kept shut.

Validity: rule `PREREG.md` at bc36b7803, unchanged; ten cells at bc36b7803 on one image (sha256:5f1044e66a5a), top-3000
pit-v13 minus BASFY, no sp500 cell; REF's trades.csv equals the wave's `sa-S3-kK` on all seeds. k0–k4: V6 `agree`, exit
0 (`*.v6diff-REF.log`); MIWIRED differs on 4/4 preflight dates and every shared entry date (`chain-kK.log`); MACRODIFF
95 of 1,335 Fridays, one set on all seeds (`*-macrodiff.tsv`, one md5). A duplicate launch of all five seeds on
2026-12-22 at 69f47e0cf reproduced REF-k1's trades.csv md5 (cloud session log only, not committed); it is not used here.

| seed | ln end REF / MI40 | Δ_k | ΔDD_k pp | Δ_BW (2000–03 part) | Δ_rest | M3 in / out |
|---|---|---:|---:|---:|---:|---|
| k0 | 2.642 / 2.531 | −0.111 | +0.84 | −0.115 (−0.115) | +0.004 | −0.114 / +0.003 |
| k1 | 2.259 / 2.267 | +0.008 | −0.49 | −0.077 (−0.101) | +0.085 | −0.071 / +0.078 |
| k2 | 2.028 / 1.905 | −0.123 | −0.86 | −0.091 (−0.112) | −0.032 | −0.099 / −0.024 |
| k3 | 1.896 / 1.783 | −0.113 | −0.79 | −0.114 (−0.130) | +0.001 | −0.121 / +0.009 |
| k4 | 2.112 / 1.994 | −0.118 | −0.69 | −0.091 (−0.134) | −0.027 | −0.122 / +0.004 |
| median | 2.112 / 1.994 | **−0.113** | −0.69 | −0.091 | +0.001 | −0.114 / +0.004 |

ln end and max DD: `RESULT` lines, `chain-kK.log`. Δ_BW, Δ_rest and M3 (log-gap change inside the 23 MACRODIFF
episodes plus 13 weeks each, vs outside): private `mi-{REF,MI40}-kK-s0-equity_curve.csv` in trading-results
(md5s in `evidence-manifest.md5`).

**Rows in order.** 1 GATE-INERT/INVALID: no. 2 HARM: no (−0.113 > −0.20; 4/5 negative holds). 3 PASS: no. 4 NO-HARM:
no (−0.113 < −0.10; 4/5 negative > 3/5; ΔDD −0.69 ≤ +3 pp and Δ_BW −0.091 ≥ −0.10 hold, the latter narrowly). 5:
**INCONCLUSIVE**; the trace test, section-G cap and bar walk cannot move it (G reads `Redraw`: MI40 26.2 caught vs 26.0,
t 1.00, Jaccard 0.96, `card/card.md`). Noise floor: all |Δ_k| < 0.20, but M3 puts 80–108 % of Δ inside the MACRODIFF
spans on k0, k2, k3, k4; k1's +0.008 is untraced (−0.071 in, +0.078 out) and reads as no effect.

### Why
- **Where the gate moved (M1).** 67 of 95 Fridays fall in 8 episodes, 2001-01-12 → 2003-04-25, all opening the gate
  (Bearish → Neutral 48, Neutral → Bullish 19). The 40-week index is < 0 on all 16 decision dates of 2000 (counts are the union over seeds), like REF's,
  and > 0 on all 29 of 2001–02, where REF's, still carrying 1997–2000, is ≤ 0 on all 7 (`mival.tsv`). On MI40's
  Neutral 2001 entries Index Stage, NH-NL and Global vote Bearish, A-D Line ("diverging bullishly") and Momentum
  Bullish: 0.4, Neutral; REF's Bearish momentum vote leaves the same tape at 0.2, Bearish (private `trade_audit`).
  The other 28 Fridays (2007–08, 2009, 2015–16, 2022–23) all close the gate.
- **Tops (M2).** First Bearish Friday identical at every top: 2000 +6 weeks (SPY −6.5 %), 2007 +6 (−7.9 %), 2018 +9
  (−10.3 %), 2022 +6 (−9.1 %), 2025 +7 (−12.9 %), 2020 never. First Bullish after the trough identical except 2003
  (MI40 a week earlier) and 2009 (a week later). Private `macro_trend.sexp`; SPY close from the pack
  (`pack-data/spy_price.json` in trading-results).
- **What the opened Fridays did (M3).** On them MI40 was 28.1 % invested vs 9.1 % (median, marked; 27.8 vs 28.4 % on
  the other 28). It placed 23–29 more longs in 2001–02 per seed and dropped none of REF's (private `entries.tsv`). The
  19–23 extra round trips decided before 2003 had 2–4 winners, best +13.9 %, no doubler, Σw (P&L ÷ NAV at entry)
  −0.090 to −0.122, against a 2000–03 gap change of −0.101 to −0.134; shared trades' Σw agree to 0.0001. Fifteen
  recur on all five seeds (their w sums to −0.084 per seed). Card B, 2000–02: −10.2 % vs REF's +3.9 % (index −49.1 %).
- **Then the books re-synchronise.** Gap at end-2002 −0.127/−0.113/−0.124/−0.142/−0.146. Ln by era (median, REF/MI40):
  2000–08 0.371/0.246, 2009–16 1.062/1.062, 2017–26 0.755/0.785. Δ_BW with 2000–03 left out: median +0.021 (2007–09
  out −0.102, 2022–23 out −0.116). Description only: Δ net of 2000–02 is +0.016/+0.121/+0.001/+0.029/+0.028.
- **The rest is single trades.** Later episodes lean MI40 (2008 +0.009 on four seeds, 2022 up to +0.033; a 2022-09-16
  REF entry, −14.6 %, w −0.011, was blocked by MI40's Bearish read). k1's 2024 +0.10 is not the gate: a ticket both
  arms placed on 2023-08-18 filled in 9 of 10 cells (+300 %, w +0.27 in MI40-k1); REF-k1 was 1.5 % short of cash at the
  fill and the ticket died. k0's 2018 −0.068 has no MACRODIFF Friday (nine MI40-only placements, mostly stopped).
- **Exposure by regime and period** (Friday-marked % invested, median REF/MI40, pack `kK_nav.json`): 2000–08 Bullish
  62.7/59.1, Neutral 30.7/38.5, Bearish 15.9/20.4; 2009–16 63.8/63.5, 55.6/60.3, 24.5/24.0; 2017–26 66.5/66.5,
  40.8/38.9, 20.6/20.3. Inside BW 21.0/24.1, outside 67.0/66.9.

### How it fits
- Confirms `project_breadth_fix_ad_frozen` (`../breadth-fix-rb1-2026-10-11/README.md`): the NYSE A-D line "diverged
  bullishly" in 2001 and buying it cost ~0.10 log. The fast index doubles that vote in the same episode, at the same
  size; refined: in 2007–08 it is the counterweight (MI40 stricter, +0.009). Also confirms the gate as the bear brake
  (`project_gate_before_cap_run`) and `project_edge_is_the_fat_tail` (`Redraw`, no doubler among the added trades).
  k1's sign is one ticket death (`project_ticket_dies_on_cash_shortfall` G2, still live).
- Contradicts the prior's mechanism (MI40 stricter in bull chop, costly in post-bear ramps): that side exists, 28
  Fridays, small and slightly helpful. The cost came from the other side, on NYSE counts the prior's screen never read.

### What it implies
- **Default:** 200 stays (row 5: default and axis stay; the faithfulness call goes to the user with this bound).
- **§2.3 (separate PR):** the strategy's index averages 200 weekly bars (~4 years), not the book's 200 days. The book's
  version measured −0.113 log median, 4/5 negative, 2000–26, all from 2001–02, and moves no top call (M2) and no tail
  (G): a measured deviation resting on one episode, not evidence that the slow index is better.
- **Options (the user's):** (a) keep 200 and record the deviation; (b) flip as a units fix and accept ≈ −0.11 log
  (blast-radius goldens; moves the weekly picks' macro, `snapshot_macro.ml`; not licensed by this run); (c) first
  replay both indexes over 2001–02 on a second breadth source, to split period from NYSE input; (d) stop here
  (macro-gate dials are not return levers at this capacity).

### Calibration
One history and one macro trace under five seeds; 15 identical added trades make the 4/5 one episode reproduced
(n ≈ 1). It can say that on 2000–26, with this A-D input, the book's index opens the gate on 67 Fridays of the 2001–02
bear and the added trades lose on every seed, and that otherwise the arms differ by single-trade redraws, call tops the
same and catch the same tail. It cannot say MI40 is worse in general, out of sample or after 2026-06-26 (the 2026 top
is outside); 2020 on rests on synthetic breadth. Not computed: measure 6 (cascade by regime), NSS beyond k0.

### Review-pack look
Both packs (`review-{REF,MI40}/render/`, local; nav and years data in trading-results `pack-data/`) were read
before this section was written. Overview: REF +1,304 % (k0), CAGR 10.5 %, max DD −43.0 %, 572 trades; MI40 +1,157 %,
10.0 %, −43.9 %, 597. The eras-vs-SPY line is the reading in one sentence: REF built 1.00 → 1.69× SPY over 2000–02,
MI40 1.00 → 1.49×. After 2002 the era factors agree to within about ±0.07 log on k0 (2015–19 is k0's traced 2018
−0.068; 2025–26 is an untraced +0.06 redraw), and MI40's extra "eroded 2021–22" era is a ±15 % threshold cut (gap
change −0.011), not an MI40 effect. The macro-gate strip shows the 2001–02 Bearish block thinned in MI40 and nothing
else visibly different. The eroded items common to both packs (2003–05 cash through rebounds, 2009, 2015–19) carry
near-identical numbers; REF's 2025–26 item and MI40's 2021–22 item are the era cuts above. The concentrated-gain item
(2021 peak, open gain in two names) is shared.

### Defects
- The kit's `private-manifest.md5` omits `equity_curve.csv` (6,899 lines); `evidence-manifest.md5` here lists it and
  every other private file the reading cites.
- Pack: SPY scaled to $1M against a $100k NAV (#3760, `dev/lib/review_pack/index.html:143`; REF `part-2.png` axis
  ends 0.17 where the text says 1.74×); MI40 parts 6–14 and 23–28 blank or partly blank, 23–25 identical (#3762);
  MI40 k0 "Concentrated gains at NAV peak 2000-12-28: n/a for 1 position", not traced.
- Entry ticket killed by a 1.5 % cash shortfall (G2) set k1's sign (private `mi-REF-k1-s0.log`); 35–45 per cell.
