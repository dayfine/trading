# Status: data-foundations

## Last updated: 2026-12-30

## Status
IN_PROGRESS

## Completed
<<<<<<< HEAD
- [x] **2026-12-30 — symbol-change scan command (#3957, plan step 2).** `symbol_change_scan.exe` in
  `trading/backtest/snapshot_warehouse/symbol_change_scan/` runs the detector over a CSV store and writes one row
  per ticker change, with the first day a list may use the successor (`history_from`).
  The list rule and the rerun are the next steps.
  Verify: `symbol_change_scan.exe -csv-data-dir DIR -output-path FILE`; `test_symbol_change_candidates` and
  `test_symbol_change_store_scan` in CI.
- [x] **2026-12-30 — symbol-change detector (#3957, plan step 1).** `symbol_change_detector` in
  `trading/backtest/snapshot_warehouse/` finds a frozen ticker, judges a candidate successor and picks one among
  several.
=======
- [x] **2026-12-30 — symbol-change detector (#3957, plan step 1).** `symbol_change_detector` in
  `trading/backtest/snapshot_warehouse/` finds a frozen ticker, judges a candidate successor and picks one among
  several. No caller yet: the scan command, the list rule and the rerun are the next steps.
>>>>>>> origin/main
  Verify: `test_symbol_change_detector`, `test_symbol_change_rules` and `test_symbol_change_history` in CI.
- [x] **2026-12-29 — planted winners and a rising index for the test market (plan #3952, step 1).**
  `fair_winners` draws the winners and placebo windows; `generate_fair_market.exe -index-drift 0.12 -winners`
  makes the market and writes `planted.csv` with every stock's window. With both off a seed's output is unchanged
  (digests in `test_fair_market_store`).
  Verify: `generate_fair_market.exe -seed 1000 -continuous-extremes -index-drift 0.12 -winners -output-dir D`.
- [x] **2026-12-28 — no-trend ("fair game") test market generator (plan #3933).**
  `analysis/data/synthetic/lib/fair_market*.ml` + `fair_day`, `fair_shock`;
  `generate_fair_market.exe` writes one market a seed as a ready
  `TRADING_DATA_DIR` (500 stocks x 13 years: 11 s, 97 MB),
  `check_fair_market.exe` runs the self-checks and exits 1 on failure.
  The run uses `-continuous-extremes` (plan amendment 1), because highs and
  lows read off 78 points make a stop filled at its trigger about 0.18 % too
  kind.
  Verify: `generate_fair_market.exe -seed 1000 -output-dir D`, then
  `check_fair_market.exe -market-dir D`.
- [x] **2026-11-26 — pit-v13 lists re-nested; nesting check (#3732 QC on #3727).**
  `repair.sh` gains a nesting step: a top-4000-Y twin cell whose dropped leg
  stays in top-3000-Y keeps that leg instead (72 rows flipped), so every
  top-3000-Y is inside top-4000-Y again (71 name-years were not). top-3000
  lists unchanged; `composition.md5` `140ae53e…`; U4 schedule union 12,221.
  `pit_twin_cooccur_check.sh` checks nesting from pit-v13 on. Finding, not
  fixed: the true-dollar basis mis-scales files whose volume is restated
  for some splits only (twin ADVs differ by split factors; README).
- [x] **2026-11-26 — split-corpus bars private + md5-checked bar fetch (#3676, after #3701).**
  The 10 EODHD `trading/test_data/split_corpus/<case>/bars.csv` moved to
  dayfine/trading-results (commit 7594576, now `dev/test_bars.pin`) with
  `trading/test_data/test-bars.md5` (1,295 bar files). `fetch_test_bars.sh`
  checks every md5 after extraction; `no_tracked_bars_check.sh` also fails on
  a tracked split-corpus `bars.csv`; workflows prefer a read-only
  `TRADING_RESULTS_READ_TOKEN` secret over `BOT_GITHUB_TOKEN`. Verify:
  `sh trading/devtools/checks/fetch_test_bars_test.sh` and
  `sh trading/devtools/checks/no_tracked_bars_check_test.sh`.
- [x] **2026-11-25 — pit-v13 rename-twin repair + cross-vintage twin check (#3721 D1, #3713).**
  `dev/experiments/v13-twin-repair-2026-11-25/repair.sh` re-applies the
  pit-v12 drops whose legs were both back in a same-year v13 list (918 rows)
  and the new pairs a whole-union v13 scan confirmed (1,107 rows; 163 pairs
  v12 never named, evidence in `results/new-pairs.txt`), to both top-3000 and
  top-4000; `pit-v13/twin-drops.txt` 15,592 → 17,617 rows; `composition.md5`
  regenerated. `pit_twin_cooccur_check.sh` now loops over every `pit-vN`
  vintage and also fails when an earlier vintage's pair has both legs in a
  same-year list (fails on pre-repair v13 with 920 cells, passes after).
  Verify: `sh trading/devtools/checks/pit_twin_cooccur_check.sh`.
- [x] **2026-10-30 — monthly builder applies twin drops per window (#3388 follow-up).**
  `build_monthly_universe_warehouse.sh` `map_yearly_drops` now applies a
  `pit-v12/twin-drops.txt` `top-3000-Y` row only to the monthly lists dated in
  [Y-05-31, Y+1-05-31), from its original pair (`via=` leg), chain-resolved per
  monthly list; top-1000 rows are not read; a survivor cycle aborts `post`.
  Checked on the host against the real file: the 28 pre-#3475 yearly lists,
  taken as May 31 monthly lists, reproduce `pit-v12/composition/` byte for byte
  and the mapped rows equal the yearly `top-3000` rows. Verify:
  `sh trading/devtools/checks/build_monthly_twin_window_check.sh` (fixture
  `fixtures/monthly_twin_window/`: May 31 equality, MEE kept after its twin
  window, mid-window chain) and `build_monthly_universe_guard_smoke.sh`.
- [x] **2026-10-29 — full pit-v12 rename-twin dedupe (#3388).**
  `dev/experiments/twin-dedupe-26y-2026-10-29/apply-full-dedupe.sh` applies the
  v12 twin scan's full proposal: `drops.txt` filtered against
  `exclude-pairs.txt` (the 6 BML-P rows out, 784 rows), survivor chains
  resolved per list (67 rows re-pointed, `via=`), 779 new rows = 713 entries
  removed from 54 lists, `pit-v12/twin-drops.txt` rewritten with all 784 rows,
  `pit-v12/composition.md5` regenerated (27 scheduled lists `51fba79e…` →
  `369b988f…`, union 9,222 → 9,185). Verify:
  `sh trading/devtools/checks/pit_twin_cooccur_check.sh` (784 drops hold); a
  second run of the script applies nothing. The paired 26y read (dd vs cur,
  seeds 0–2) is pre-registered in that directory's README and `chain.sh`.
- [x] **2026-10-25 — monthly top-3000 lists + warehouse build script (arm SM
  prerequisite 3; PRs #3429, #3430, full build 2026-10-26).** `dev/scripts/build_monthly_universe_warehouse.sh`
  (resumable phases preflight / lists / post / twinscan / install / warehouse /
  verify) builds the month-end lists 1999-05-31 → 2025-12-31 on the pit-v12
  inputs, applies pit-v12's alias maps and twin drops (a confirmed pair's
  dropped leg leaves every monthly list holding both legs, whatever the
  window), drops monthly-only and ungoverned both-legs-yearly twin pairs with
  the scan's evidence (`pit-v12-monthly/twin-drops-monthly.txt`), checks every May 31 list against pit-v12
  byte for byte, writes the dated `universe_schedule`, and builds a chunked
  warehouse with the chain's set-equality check. The lists (~130 MB) are
  gitignored; the committed `composition{,-raw}.md5` pin them and install
  aborts on a mismatch. Pinned by
  `trading/devtools/checks/build_monthly_universe_guard_smoke.sh` (dry
  harness of the list-side helpers and of every abort guard: `pin_md5`,
  `check_may31` with its 27-list count, `report_unhandled`, `check_drops_hold`,
  the verify set checks including `.weekly`, smoke-then-full list resume, and
  the warehouse build stamp) and `test_build_composition_universes_runner`
  (new `summary_lines`, non-leap February, first-differing-line report). List
  markers are bound to their bounds and inputs, the raw lists must be exactly
  the requested month ends, and chunk markers and `$OUT` are reused only under
  the same build stamp (set, chunk size, window, exceptions, run tree). Full build 2026-10-26 at 888f25017:
  320 lists, all 27 May 31 lists byte-identical to pit-v12; 107 twin pairs -> 1,003
  list rows dropped (7 re-pointed through a rename chain by PR #3430,
  `via=`; the BML-P preferred series excluded), no ungoverned co-occurrence;
  warehouse VERIFY OK, 10,125 symbols, 3.6 GB (chains: `EXPECT_WH=10125`,
  `EXPECT_ABSENT=1`). Wall: lists ~4 h (35–46 s per list), twin scan 8 min,
  warehouse 5 chunks 1h40m. The md5 files and the drop evidence are committed;
  the twin-scan cache is keyed on the scanner bytes and `MIN_SHARED`.
- [x] **2026-10-25 — month-end anchors on the composition list builder (arm
  SM prerequisites 1 + 2, `dev/experiments/floor-nearest-2026-10-25/README.md`
  §"Arm SM"; #3427).** `build_composition_universes_runner --month-ends
  FROM,TO` (default off) builds at every calendar month end in the range and
  writes `top-N-YYYY-MM-DD.sexp`; the default yearly May 31 path and its
  file names are unchanged (`Build_composition_universes_runner_lib.schedule`).
  Pinned by `test_build_composition_universes_runner.ml` (month-end
  enumeration incl. leap Feb, file names, flag parsing, and the month-end
  May 31 file byte-equal to the yearly one). Reproduction check
  `dev/scripts/pit_v12_month_end_repro_check.sh` (in the container) rebuilds
  each May 31 through `--month-ends`, applies pit-v12's alias maps and
  twin-drops, and `cmp`s against `pit-v12/composition/`. Not done here:
  prerequisite 3 (warehouse over the monthly union), and how the per-list
  #3391 twin-drops map onto monthly lists.
- [x] **2026-10-11 — NYSE A-D breadth fixture gap 2000-2016 (#3238, PR
  open).** `trading/test_data/breadth/nyse_{advn,decln}.csv` replaced with the
  full Unicorn archive (1965-03-01 → 2020-02-14, 13,872 rows; every prior
  2017+ row identical). `Ad_bars.load` now also fills interior Unicorn holes
  wider than `default_max_interior_gap_days` (7) from Synthetic; new pure
  `Ad_bars.gaps` / `gaps_in_window`; `Runner` warns on stderr per breadth gap
  > 14 calendar days inside `[warmup_start, end_date]`. Pinned by
  `test_ad_bars_fixture.ml`. [after-merge, dispatcher] paired 26y rb1 read
  (full vs old breadth, V6-gated).
- [x] **2026-10-07 — reject detected splits that are vendor cash dividends,
  default off (#3173).** New lib
  `analysis/data/storage/csv/split_dividend_guard/` (`Split_dividend_guard`):
  a detected split on bar d is dropped when `dividends.csv` has an ex-date
  within 2 bars (weekdays), `splits.csv` has no split within 2 bars, and
  `P/(P−D)` is within 0.01 of the detected factor. Missing / unreadable
  files keep the split and are counted. Applied in both consumers —
  `Split_handler` (simulator held-position step) and
  `Stops_split_runner.detect_split` (stop rescale + resting-ticket cancel,
  via `Bar_reader.with_split_guard`) — armed by config
  `split_dividend_guard` through `Panel_corporate_actions`. Verify:
  `dune runtest analysis/data/storage/csv/split_dividend_guard
  trading/simulation/test trading/weinstein/strategy/test`. After merge: the
  26y TR pair re-run should credit TDG/WING/BCH once.
- [x] **2026-10-03 — split detector raw-gap confirmation, default off
  (#3104).** `Split_detector.detect_split` gains
  `?raw_confirm_min_share`: a snapped factor is kept only if the raw close
  gap carries at least that share of its log-magnitude. Recommended rule:
  `~dividend_threshold:0.10 ~raw_confirm_min_share:0.5`, which rejects
  FUJIY 2020-09-28 / DHLGY 2025-05-06 and keeps real 3:2 / 2:1 / 1:10.
  Bar-store counts over the 26y PIT universe are in
  `dev/notes/split-detector-dividend-misfire-2026-10-03.md`. Default flip
  pending a paired golden run. Verify:
  `dune runtest analysis/data/types/test`.
- [x] **2026-07-12 — asset-type blocklist filter (CEF/trust/SPAC leak, W14;
  fix #3 of `dev/notes/visual-trade-audit-2026-07-12.md`).** EODHD's
  exchange-symbol-list `Type` field mislabels bond/equity CEFs and
  physical-bullion trusts as "Common Stock", so
  `Build_eligible_universe`'s equity-like filter admitted them — FTHY
  (bond CEF) surfaced as a top-7 live pick; PHYS/PSLV (bullion trusts)
  and ~50 CEFs leaked. Added a new pure module
  `analysis/data/universe/lib/asset_type_blocklist.{ml,mli}`: a
  symbol→`category` (`Bond_cef | Equity_cef | Bullion_trust | Spac`)
  blocklist that drops mislabelled instruments independent of the wrong
  vendor `Type`. Membership from three interchangeable sources —
  `curated` (embedded checked-in seed, 22 tickers), `load ~path` (sexp
  file), or `of_entries` (the feed point for a future `General::Type`
  fundamentals enrichment; `union` merges). Wired into
  `Build_eligible_universe.config` as a new
  `asset_type_blocklist : Asset_type_blocklist.t [@sexp.default empty]`
  field applied before the composition policy; **default `empty` in both
  `default_config` and `spec_config` keeps the build bit-identical**
  (experiment-flag-discipline R1) — arming live with `curated` is a
  separate decision. SPAC coverage intentionally minimal (ephemeral
  tickers → follow-up: heuristic/fundamentals gate). Tests: 16 in
  `test/test_asset_type_blocklist.ml` (find/is_blocked/case-insensitive,
  dup-last-wins, sorted entries, union precedence, curated blocks
  FTHY/PHYS/PSLV, load from committed fixture
  `test/data/asset_type_blocklist_sample.sexp`, missing-file error,
  sexp round-trip) + 2 wiring tests in `test/test_build_eligible_universe.ml`
  (armed blocklist drops FTHY; empty blocklist is a no-op). Verify:
  `dune build && dune runtest analysis/data/universe/`. PR:
  `feat/universe-asset-type-filter`.
- [x] **2026-06-29 — eligible-universe staleness guard (issue #1783).**
  `Build_eligible_universe`'s active filter dropped any symbol whose
  last bar was even one trading day stale (`data_end_date < date`),
  silently shrinking a screen when a partial data refresh lagged.
  Added a configurable `max_staleness_trading_days : int`
  (default `0` = bit-identical to prior behaviour) to
  `Build_eligible_universe.config`: the end-date gate now also keeps a
  symbol whose last bar is within that many *trading days* (weekdays;
  holidays not modelled) of `date`. Added a `staleness_report`
  (count + ticker sample of symbols dropped specifically for staleness)
  returned by the new `build_with_staleness_report`; `build` delegates
  to it (snapshot identical). `build_eligible_universe_runner` gained a
  `-max-staleness-trading-days` flag and prints
  `[eligible-universe] N symbols excluded for staleness (sample: …)`
  when N > 0. Lives in
  `analysis/data/universe/lib/build_eligible_universe.{ml,mli}` +
  `analysis/data/universe/bin/build_eligible_universe_runner{,_lib}.{ml,mli}`.
  Verify: `dune runtest analysis/data/universe/` (3 new tests:
  default-0 excludes a 1-day-stale symbol = parity; tolerance=2 keeps
  symbols ≤2 trading days stale; report counts + samples the
  staleness-excluded set). PR: `feat/eligible-universe-staleness-guard`.
  Linter rework (2026-06-29): extracted the freshness primitives +
  `staleness_report` into a sibling `staleness.{ml,mli}` to clear the
  file-length (304→283) + nesting linters; behaviour unchanged.

## Blocking Refactors
- **2026-05-16 Option B pivot — IWV scrape becomes the primary
  survivorship-correct source.** Phase 1.1 (EODHD Fundamentals
  `HistoricalTickerComponents` on `GSPC.INDX`) FAILED verification per
  PR #1106 — our EODHD subscription is the EOD-only tier; the
  Fundamentals endpoint returns HTTP 403 across every variant probed
  (including bulk + historical-market-cap with explicit denial
  messages). Tier upgrade ($59.99/mo Fundamentals Data Feed or
  €99.99/mo All-In-One) rejected per the Option B decision.
  Phase 1.4 (DIY iShares IWV scrape, 2006-present) was promoted to
  primary path: URL pattern verified working HTTP 200 across the full
  2006-09-29 → 2026-05-08 range with byte-identical line-10 headers
  per PR #1108. Phase 1.1 is parked indefinitely. Full reasoning in
  `dev/notes/vendor-comparison-historical-universe-2026-05-16.md`.

  Phase 1.1 verification checklist — outcome. **PARKED: these are not
  dispatchable work items.** They are the closed-out checklist of a
  phase that FAILED verification and was parked indefinitely by the
  2026-05-16 Option B pivot (`dev/decisions.md` §Direction Changes).
  Reviving any of them requires first purchasing an EODHD tier upgrade,
  which that decision explicitly rejected — so they are gated on a
  human commercial decision, not on engineering work. Checkbox syntax
  was deliberately removed on 2026-07-27 so the orchestrator's Step 2a
  blocking-refactor scan stops re-reporting them as open work every run
  (five consecutive runs skipped them by judgement).
  - **DONE** Confirm current EODHD plan tier includes Fundamentals —
    **FAIL** (EOD-only tier; HTTP 403 across 10 URL variants per PR
    #1106).
  - **PARKED** Spot-check 5 known SP500 events (LEH 2008-09-15 / KODK
    2009-12 / FB 2013-12-23 / TSLA 2020-12-21 / GE 2018-06-26) —
    **NOT_RUN** (blocked on tier 403).
  - **PARKED** Confirm `IsDelisted` symbols include OHLCV history in our
    existing EODHD price subscription — **NOT_RUN** (blocked on tier
    403).
  - **PARKED** Verify the JSON path: `HistoricalTickerComponents` vs
    `Components` — **NOT_RUN** (blocked on tier 403; vendor public
    docs hedge between the two shapes per
    `dev/notes/phase1.1-eodhd-verification-2026-05-16.md` §"Schema
    caveat").

- Historical record: Phase 1.1 had previously been BLOCKED on Norgate
  signup (`dev/notes/phase1.1-1996-membership-blocker-2026-05-15.md` —
  Wikipedia-only path insufficient pre-2010); re-scoped 2026-05-16
  morning to EODHD Fundamentals, then FAILED-and-parked 2026-05-16
  evening per the Option B pivot above.

## Notes

**2026-05-23 full-pool 2019 baseline landed.** Cell-E on the full
3000-symbol `top-3000-2019.sexp` composition pool for 2019-2023
measured +32.37% / Sharpe 0.37 / MaxDD 32.48% / 278 trades. Compared
to the cap-weighted 500-name slice (+78.34% on top-500-2019.sexp),
the full-pool result decomposes the +65 pp top-500-vs-random-sample
gap into ~30% "size-weighted universe is richer" and ~70% true
selection-bias premium. Supersedes the n=5 random-sample reference
in `dev/notes/random-universe-sweep-2026-05-18.md` as the correct
null for the cap-weighted-slice survivor-bias question. Scenario at
`trading/test_data/backtest_scenarios/goldens-custom-universe-scenarios/weinstein-2019-full-pool.sexp`
(tagged `;; perf-tier: research`, NOT a CI regression cell); full
writeup at `dev/notes/full-2019-pool-baseline-2026-05-23.md`.

**2026-05-16 vendor-landscape pointers added.** Beyond the Phase 1.4 IWV
work (point-in-time Russell membership), see
`dev/notes/deep-history-data-pointers-2026-05-16.md` for the broader
vendor catalog covering deep-history (Shiller 1871, Kenneth French 1926),
free cross-check (Stooq, Tiingo), and commodities (World Bank Pink Sheet,
datahub.io). **Shillerdata ingest DONE 2026-05-17 (PR #1140) + Shiller
validator DONE 2026-05-17 + Kenneth French 5-Industry daily ingest DONE
2026-05-17.** Tier 1 deep-history infrastructure is in place; next
non-Norgate candidate is the Stooq cross-check (manifest-Phase-1
gated) or extending Kenneth French to the 49-industry / factor
datasets when synthesis is in scope. Companion memory:
`memory/reference_deep_history_data_sources.md`.

**2026-05-15 strategic pivot — track elevated to P0.** Per
`dev/notes/next-session-priorities-2026-05-15.md`, broader-universe +
longer-horizon survivorship-correct data is now the load-bearing
prerequisite for the next round of strategy work. Two cross-window
inversions in one week (M5.5 axis-2 PR #1086 + continuation combined
PR #1095) confirmed Cell E is locally near-optimal on the levers it
exposes; the limiting factor is what the optimizer is looking at. New
Phase 1 work below:

1. **SP500 PI membership via EODHD Fundamentals (2000-present) +
   optional fja05680 tail (1996-1999)** — **PARKED 2026-05-16**
   after verification FAILED (PR #1106; subscription tier does not
   include Fundamentals, tier upgrade rejected per Option B). Source
   was `/api/fundamentals/GSPC.INDX?historical=1` exposing
   `HistoricalTickerComponents`. Phase 1.4 (IWV scrape) is now the
   primary path and strictly contains SP500 in its Russell 3000
   universe. Authority:
   `dev/notes/vendor-comparison-historical-universe-2026-05-16.md` +
   `dev/notes/phase1.1-eodhd-verification-2026-05-16.md`.
2. **[x] `broad-3000-2010-01-01.sexp` cohort** — DONE 2026-05-15
   (PR #1103). 3000-symbol Pinned-shape universe sourced
   alphabetically from `data/sectors.csv` via new
   `trading/trading/backtest/scenarios/pick_broad_3000_universe/pick_broad_3000.exe`.
   No bar-coverage pre-filter (per
   `memory/project_broad_universe_semantics.md`). Per-symbol
   delisting awareness flows through `Daily_price.active_through`
   (PR #1076 / #1094) and is opted in via `enable_pi_filter = true`
   (PR #1089). Caveat: this is NOT a true Russell 3000 historical
   reconstitution — the committed sectors.csv is a 2026-04-14
   snapshot, so the membership list is forward-looking-biased.
   Header in the emitted sexp documents this. True PI-aware
   reconstitution is now tracked as Phase 1.4 below (IWV scrape).
3. **Survivorship-correct re-pin of `goldens-sp500-historical/sp500-2010-2026.sexp`** —
   replace current pinned baseline (measured on survivorship-biased
   data per #1076's hypothesis) with one where PI filter is ON by
   default.
4. **Russell 3000 true historical reconstitution via DIY iShares IWV
   scrape** — **IN_PROGRESS, PRIMARY PATH** (added 2026-05-16; URL
   pattern verified 2026-05-16 per PR #1108). Pure HTTP GET against
   `https://www.ishares.com/us/products/239714/ishares-russell-3000-etf/1467271812596.ajax?fileType=csv&fileName=IWV_holdings&dataType=fund&asOfDate=YYYYMMDD`;
   no auth; CSV per `asOfDate`; tenure inferred by diffing
   consecutive snapshots (entry = first appearance, exit = first
   disappearance). Coverage 2006-09-29 → present (cadence:
   quarterly through 2008-12, monthly through 2012-04, daily
   thereafter). Sentinel for unavailable dates is HTTP 200 + 4585-
   byte template with `Fund Holdings as of,"-"` on line 2 — must
   parse line 2, not status code. Implementation in OCaml `cohttp` —
   no Python dependency; `talsan/ishares` is a reference doc only,
   not a runtime dep. ~3,550 snapshots × ~430 KB ≈ 1.5 GB raw
   uncompressed; ~3 hr backfill at 2s polite spacing. Replaces the
   sectors.csv proxy used by PR #1103 and replaces the parked
   Phase 1.1. Next step: plan-first dispatch to `feat-data`.
   Authority:
   `dev/notes/vendor-comparison-historical-universe-2026-05-16.md`
   §Option 1 + `dev/notes/phase1.4-iwv-url-probe-2026-05-16.md`.

Owner: feat-data. Status flipped READY_FOR_REVIEW → IN_PROGRESS on
the strategic pivot (2026-05-15), re-confirmed IN_PROGRESS on the
2026-05-16 vendor pivot, and re-confirmed IN_PROGRESS again on the
2026-05-16 Option B pivot — Phase 1.4 (IWV scrape) is now the
load-bearing item.

**Prior notes retained below.**

M5.3 streaming Phases A + A.1 + B + C + D + E + F.1 all merged (#779/#786/#781/#782/#790/#791/#793); Phase B writer perf fix O(N²)→O(N) merged (#792). **F.2 default-flip COMPLETE 2026-05-03** (#797/#800/#802 — snapshot mode is now the canonical runtime path). **Wiki+EODHD PR-A/B/C/D MERGED** (#803/#808/#809/#813). **F.3.a sub-sequence COMPLETE 2026-05-04** (#825/#827/#828/#829). **F.3.b–F.3.e ALL MERGED 2026-05-04..06** (#833 b-1, #837 c-1, #842 d-1, #861/#864 #848 forward fix, #866 b-2/c-2/d-2 caller migration, #868/#869 e-1/e-2 type relocation + `Bar_reader.of_panels` deletion, #875/#876/#877 e-3 stack — `Bar_panels.{ml,mli}` DELETED; sp500-2019-2023 baseline bit-equal 58.34%/81 across the stack). **M5.3 streaming Phase F COMPLETE.**

**Synth-v1 — block bootstrap — MERGED 2026-05-02 (#755).** **Synth-v2 — HMM + GARCH — MERGED 2026-05-02 (#775).** **Synth-v3 — multi-symbol factor model — MERGED 2026-05-11 (#1028)** (`factor_model.{ml,mli}` + `synth_v3.{ml,mli}` + `generate_synth_v3.exe` CLI; 44 new tests passing; cross-sectional avg pairwise correlation in [0.3, 0.7] target band; 500-sym × 80yr universe smoke-tested via the CLI). **EODHD multi-market expansion MERGED 2026-05-02 (#772)** — LSE/TSE/ASX/HKEX/TSX symbol resolution.

**15y memory-cliff fixes MERGED 2026-05-08** — three parallel fixes from `dev/notes/15y-memory-cliff-2026-05-08.md`: Fix A (#992 dedupe `Daily_panels` LRU caches), Fix B (#993 skinny `step_result.portfolio` projection), Fix C (#988 stream `csv_snapshot_builder` per-symbol); root-cause investigation (#987); split-day-adjustment investigation (#998). Combined with simulator-side #1024 (Closed-positions prune) the 15y wall dropped 5h → 13.6 min (~22×).

**2026-05-16 Option B pivot:** Norgate retired (Windows-only); EODHD
Fundamentals path FAILED at verification (PR #1106) and parked. New
Phase 1 surface = DIY iShares IWV scrape (Russell 3000 2006-present)
as primary, with optional fja05680 static seed (SP500 1996-1999)
deferred. Owner authorized: feat-data per `dev/decisions.md`
2026-05-03 §"Agent scope" and 2026-05-16 §"Option B pivot — IWV
scrape as primary, EODHD Fundamentals retired".

Track created 2026-05-02 to absorb M5.3 (scale infra: streaming + Norgate) + M7.0 (data foundations: Norgate, multi-market, synthetic). Plans: `dev/plans/m5-experiments-roadmap-2026-05-02.md` + `dev/plans/m7-data-and-tuning-2026-05-02.md`. Authority: `docs/design/weinstein-trading-system-v2.md` §7 sub-milestones M5.3 + M7.0 (added 2026-05-02).

## Interface stable
NO

## Blocked on
- **Nothing blocking.** Phase 1.4 (DIY iShares IWV scrape) is the
  primary path and needs no vendor signup, no subscription, no
  Python — it's straight OCaml `cohttp` work against a verified
  public endpoint (PR #1108). Next step is a plan-first dispatch to
  `feat-data` against `analysis/data/sources/ishares/`.
- **Local IP Akamai cooldown (2026-05-16 transient):** If local
  egress IP is still blocked, use the GHA-runner workflow as an
  IP-independent alternative: `.github/workflows/iwv-scrape-once.yml`.
  GHA runner uses a different egress IP from GitHub's range (not
  previously flagged by iShares WAF). Dispatch:
  `gh workflow run iwv-scrape-once.yml -f from_date=2006-09-29 -f until_date=2026-05-16`.
  Full instructions in
  `dev/notes/iwv-scrape-akamai-block-2026-05-16.md` §"GHA-runner workflow".
- Phase 1.1 (EODHD Fundamentals) is parked — would need a tier
  upgrade ($60/mo) to revive; not pursued per Option B.
- Norgate ingest retired 2026-05-16 (Windows-only client; see
  vendor-comparison doc). Synth ladder rungs (v1, v2, v3) all
  shipped; EODHD multi-market shipped (#772).

## Scope

### Track 1 — Historical universe ingestion (Option B pivot, 2026-05-16)

**Option B pivot 2026-05-16:** Phase 1.1 (EODHD Fundamentals)
FAILED verification (PR #1106) — our subscription is EOD-only,
Fundamentals returns HTTP 403. Tier upgrade rejected. Phase 1.4
(DIY iShares IWV scrape, 2006-present) is now the **primary
survivorship-correct source** — URL pattern verified working per
PR #1108. Russell 3000 strictly contains every SP500 name. Full
vendor comparison in
`dev/notes/vendor-comparison-historical-universe-2026-05-16.md`.

**SP500 (2000-present) via EODHD Fundamentals: PARKED**

| Item | Value |
|---|---|
| Vendor | EODHD Fundamentals Data Feed tier ($59.99/mo standalone) |
| Status | **PARKED 2026-05-16** — current EODHD subscription does NOT include Fundamentals; tier upgrade rejected per Option B |
| Reference | `dev/notes/phase1.1-eodhd-verification-2026-05-16.md` |

**Russell 3000 (2006-present) via DIY iShares IWV scrape: PRIMARY PATH (Phase 1.4)**

| Item | Value |
|---|---|
| Source | iShares.com per-date holdings CSV (no auth, no key) |
| Coverage | 2006-09-29 → present (verified PR #1108); cadence quarterly through 2008-12, monthly through 2012-04, daily thereafter |
| Universe | Russell 3000 (~3000 names; strictly contains every SP500 name) |
| Tenure | Inferred by diffing consecutive snapshots (entry = first appearance, exit = first disappearance) |
| URL pattern | `https://www.ishares.com/us/products/239714/ishares-russell-3000-etf/1467271812596.ajax?fileType=csv&fileName=IWV_holdings&dataType=fund&asOfDate=YYYYMMDD` |
| Header stability | Line 10 header byte-identical 2006-12-29 → 2026-05-08 (verified PR #1108) |
| Sentinel | Unavailable date returns HTTP 200 + 4585-byte template with `Fund Holdings as of,"-"` on line 2 — parse content, not status code |
| Sibling ETFs | IWB (Russell 1000) and IWM (Russell 2000) follow the same URL pattern with different product IDs |
| Storage | `dev/data/ishares/iwv/<YYYYMMDD>.csv` (gitignored — public website, cache locally, do not redistribute) |
| Volume | ~3,550 snapshots × ~430 KB ≈ 1.5 GB raw uncompressed |
| Backfill | ~3 hr at 2s polite spacing |

Likely new paths (subject to plan-first pass):
- `analysis/data/sources/ishares/lib/iwv_client.{ml,mli}` — `cohttp` GET + CSV decode (no Python)
- `analysis/data/sources/ishares/lib/membership_inference.{ml,mli}` — diff-based tenure reconstruction
- `analysis/data/sources/ishares/bin/build_russell_universe.ml` — backfill + emit `r3k-<as-of>.sexp`
- `analysis/data/sources/ishares/test/test_iwv_roundtrip.ml` + pinned snapshot fixtures

**1996–1999 SP500 tail (optional): `fja05680/sp500` static seed**

- Repo: `https://github.com/fja05680/sp500` (MIT). Pin a commit; ship
  `sp500_ticker_start_end.csv` under `analysis/data/sources/fja05680/data/`.
- Caveat: author flags "first ~5 years incomplete" — best-effort hobbyist
  source. Mark manifest entries `source=fja05680-best-effort`.

### Track 2 — EODHD multi-market expansion

5 markets to add (already paid in EODHD plan, just wire symbol resolution):
- LSE (London) — different regime structure
- TSE (Tokyo) — lost-decade test bed (1990–2020)
- ASX (Sydney) — commodity-heavy
- HKEX (Hong Kong) — China-policy-driven
- TSX (Toronto) — energy-heavy

Modifies: `analysis/data/sources/eodhd/lib/exchange_resolver.{ml,mli}` + `analysis/data/sources/eodhd/test/test_multi_market.ml`.

Per-market calendar handling. Currency tagging on bars.

### Track 3 — Synthetic data generator (4-stage ladder)

#### Synth-v1 — Stationary block bootstrap (FIRST PR, ~250 LOC)

User-confirmed: do v1 first.

`analysis/data/synthetic/lib/block_bootstrap.{ml,mli}` (new). Resample variable-length blocks (geometric distribution, mean ≈ 30 days) from real source. Preserves auto-correlation + vol clustering up to block-length scale.

Acceptance: 80yr synth from 32yr SPY; skew/kurt/autocorr_lag1 within ±10% of source; deterministic given seed.

#### Synth-v2 — HMM regime layer (FOLLOW-UP, ~800 LOC)

3 regimes (Bull/Bear/Crisis). Fit transition matrix + per-regime GARCH(1,1). Captures regime persistence.

#### Synth-v3 — Multi-symbol factor model (FOLLOW-UP, ~1000 LOC)

Single-factor: `r_i = β_i × r_market + ε_i` with idiosyncratic GARCH. Enables full strategy backtest on synthetic universe.

#### Synth-v4 — GARCH+jumps (OPTIONAL)

Bates jump-diffusion. Defer until v3 fails.

#### Skip GAN/VAE
Overkill at this stage.

### M5.3 — Daily-snapshot streaming (Option 2 hybrid-tier)

Per `dev/plans/daily-snapshot-streaming-2026-04-27.md`. ~3000 LOC across 5–8 PRs. Required for tier-4 release-gate at N≥5,000.

Status carries forward from `hybrid-tier` track — that track stays IN_PROGRESS until streaming lands.

## In Progress

(M5.3 streaming Phases A through F COMPLETE on main as of 2026-05-06.
Synth-v1/v2/v3 all MERGED. EODHD multi-market MERGED. 15y memory-cliff
fixes MERGED 2026-05-08. Only Norgate ingest remains — vendor-blocked.)

### READY_FOR_REVIEW — dollar volume on one basis + measurement (2026-10-06, #3136)

- [x] Basis lib `analysis/data/universe/lib/dollar_volume_basis.{ml,mli}`:
  true dollars = `close * volume / F(t)`, where F multiplies only the splits
  the raw close confirms (re-dated to the confirming bar, ±2-bar search) and
  whose stored volume is restated (3:1-or-larger splits checked). Bars above
  $200B/day are rejected and listed. Wired into
  `Build_from_individuals.config.dollar_volume` (default `legacy_config`, so
  the score is bit-identical to pre-#3136; a rebuild on today's store differs
  from the committed lists) and into the composition
  runner's `--true-dollar-volume` flag, which refuses the committed
  composition dir.
- [x] Measurement exe `analysis/data/universe/bin/dollar_volume_measurement.exe`
  (+ `dollar_volume_scan` / `dollar_volume_report`). Report:
  `dev/notes/dollar-volume-basis-measurement-2026-10-06.md`. The basis alone
  moves 2-4 % of the top-3000 per vintage (5-14 % of the top-1000 before 2014).
  Entry-gate ($1M) flips: 4-7 % of member-weeks 1998-2003, under 0.5 % after
  2014.
- Liquidity gate NOT changed: snapshot bars carry no split factors, so a fix
  needs a schema change (see the note).
- Open: the rebuild decision (user), and a currency/listing filter for the
  non-basis junk at the top of the lists (HSBA, SBER, LHC-UN).
- Verify: `dune runtest analysis/data/universe/test`.

### READY_FOR_REVIEW — EODHD dividends + splits bulk fetcher (2026-10-05, #3137 / #3136)

- `trading/analysis/data/storage/csv/corporate_actions/` (`csv.corporate_actions`):
  per-symbol `dividends.csv` (`ex_date,unadjusted_amount,adjusted_amount`)
  and `splits.csv` (`date,factor`) next to `data.csv`; typed reader/writer,
  header-only = fetched-empty, missing = `NotFound`, temp+rename writes.
- `trading/analysis/scripts/fetch_corporate_actions/` lib + bin
  `fetch_corporate_actions.exe` (`-api-key` / `$EODHD_API_KEY`, `-data-dir`,
  `-symbols-file`, `-limit`, `-refresh`, `-sleep-ms`, `-parallel`); default
  universe = every symbol dir holding `data.csv` (`_old` legs included; dir
  name is the EODHD code, `.` splits code/exchange like the price fetcher).
- `Eodhd.Dividends_endpoint.dividend` gains `unadjusted_amount` (EODHD
  `unadjustedValue`): `value` is split-adjusted and rounded to 5 dp, so
  #3137 crediting against raw prices must use the unadjusted column.
- Live `-limit 3` smoke (AAPL, KO, APC_old) OK. Full fetch: dispatcher, after merge.
- Verify: `dune runtest analysis/data/storage/csv/corporate_actions analysis/scripts/fetch_corporate_actions analysis/data/sources/eodhd`.

### READY_FOR_REVIEW — Eligibility-filter universe builder (live-universe) — 2026-06-14

- [x] **`Build_eligible_universe` — all-eligible (no top-N cap) current-dated
  universe builder** (`feat/eligible-universe`,
  `analysis/data/universe/lib/build_eligible_universe.{ml,mli}` + the two
  pure-helper exports on `build_from_individuals.{ml,mli}` +
  `bin/build_eligible_universe_runner{,_lib}.{ml,mli}` +
  `test/test_build_eligible_universe.ml`). Plan:
  `dev/plans/eligible-universe-builder-2026-06-14.md`.
  - **What it does:** sibling of `Build_from_individuals` (top-N by rank);
    instead emits **every** common-stock-like US listing passing absolute
    eligibility gates, equal-weighted, no size cap. Output is the same
    `Universe.Snapshot.t` shape the screener / scenario_runner consume
    (`method_ = Composition_from_individuals`; `size = K` survivors, NOT a
    cap; `aggregate_period_return = 0.0` for a live build).
  - **Pipeline:** active filter -> equity-like filter (drops ETF/MF/Fund/Bond/
    Index/etc.) -> eligibility gates (`min_price`, `min_avg_dollar_volume`,
    `min_window_bars`) -> `Composition_policy.apply` with `reit_policy=Exclude`,
    `exclude_preferred=true` (drops REIT + preferred; always-on dual-class
    dedup). Net survivors: Common + ADR + GDR clearing every gate.
  - **Reuse, no dup:** exposes `Build_from_individuals.avg_dollar_volume_for_bars`
    + `latest_close_for_bars` (pure helpers over a `bar list`, factored out of
    the existing private `_dollar_volume_score` — `build`'s behaviour
    unchanged); reuses `Composition_inputs` loaders, `Composition_bar_reader`,
    and `Composition_policy`.
  - **experiment-flag-discipline R2:** every gate is a config field.
    `default_config` is a keep-all no-op (`min_price=0.0`,
    `min_avg_dollar_volume=0.0`, `reit_policy=Include`,
    `exclude_preferred=false`); `spec_config` is the live-universe spec
    (`min_price=5.0`, `min_avg_dollar_volume=1_000_000.0`, `Exclude`, `true`).
  - **Tests (10, fixture-based, no network):** min_price boundary, min-ADV gate,
    min-window-bars gate, asset-type/junk filters (ETF/preferred/REIT dropped,
    common+ADR kept), no-size-cap (K in -> K out), equal-weight + total~1.0,
    default-config keep-all, empty-universe -> Failed_precondition, determinism,
    entry metadata.
  - **Runner:** `build_eligible_universe_runner.exe` — single-dash Core flags
    `-inventory-path -csv-data-dir -date -min-price -min-adv -output-path`.
    Builder-only here; the dispatcher runs it later on freshly-fetched data.
  - **Verify:** `dune build @fmt && dune build && dune runtest
    analysis/data/universe/`.

### READY_FOR_REVIEW — Composition-golden volume enrichment + track inventory.sexp (2026-06-14)

- [x] **Volume-only enrichment tool**
  (`feat/composition-volume-enrichment`,
  `analysis/data/universe/bin/enrich_composition_volume_runner{,_lib}.{ml,mli}`
  + `test/test_enrich_composition_volume_runner.ml`). Per
  `dev/notes/next-session-priorities-2026-06-14.md` §"Thread 1" + §2.
  Backfills the `avg_dollar_volume` field on the committed composition
  goldens **without re-ranking** — recomputes the trailing-window
  `avg(close*volume)` per non-synthetic entry via the new public
  `Build_from_individuals.avg_dollar_volume_for_symbol` (the *exact*
  same scorer the builder ranks by), injects only that field, and a
  per-file `composition_preserved` invariant guards that
  symbols/weights/sectors/order/synthetic flags + all snapshot-level
  fields stay bit-identical. Unlike a full
  `build_composition_universes_runner` rebuild (which drifts ~2.9% of
  symbols from bar-store movement → re-pins backtests), this is
  behaviour-neutral: no backtest reading these goldens changes.
  - **Verification:** ran on all 84 committed goldens
    (`--goldens-dir test_data/goldens-custom-universe/composition/
    --bars-root /workspaces/trading-1/data`); `composition_changed=0`;
    `git diff` on a sample golden shows only added `(avg_dollar_volume …)`
    tokens.
  - **Inventory tracked:** removed the `/data/*` gitignore exclusion for
    `data/inventory.sexp` and committed it (5.3 MB) — the committed
    goldens (and this enrichment recompute) are now regenerable from VC
    without an API key.
  - **⚠ Volume-magnitude flag (triage separately):** pre-2010 delisted
    symbols carry a `close` sentinel `999999.9999` in the bar CSVs (only
    `adjusted_close` is populated for that vintage), so their enriched
    `avg_dollar_volume` is `~close*volume ≈ 999999.9999 * volume` →
    spuriously huge (e.g. AKR 1998). This is a **bar-data quality issue**
    that the builder *already* produces identically (the enrichment
    faithfully matches it — it is NOT an enrichment bug). The ADR
    `$`-volume liquidity floor that consumes this field will mis-rank
    those tickers as max-liquidity. Fix belongs in the bar store or the
    scorer (use `adjusted_close` when `close` is sentinel), not here.

### READY_FOR_REVIEW — Universe-composition policy (P1, explicit flag-driven, additive) — 2026-06-11

- [x] **Explicit, flag-driven composition policy + drop report**
  (stacked PRs under `feat/universe-composition-policy-*`,
  `analysis/data/universe/`). Per
  `dev/notes/next-session-priorities-2026-06-11-PM.md` §P1 +
  `dev/plans/universe-composition-policy-2026-06-11.md`. Makes the
  universe-composition choices the PIT top-{500,1000,3000} builds
  implicitly bake in (dual-class, REIT, ADR, junk) **explicit** and
  applicable as a filter layer. **Every flag defaults to current
  behaviour** (data-layer analog of `experiment-flag-discipline.md`);
  a clean pool passes through bit-identical, so existing goldens are
  unaffected until a flag is flipped.
  - **PR-A** (`feat/universe-composition-policy-types`):
    `lib/composition_policy_types.{ml,mli}` (candidate / config /
    drop_reason / report types; `default_config` is the no-op) +
    `lib/dual_class.{ml,mli}` (`entity_key` maps a ticker to its
    economic entity via a curated known-pairs table
    GOOG/GOOGL, BRK-A/BRK-B, ... + a root-symbol class-suffix
    heuristic; limits documented). `test/test_dual_class.ml` (11
    tests).
  - **PR-B** (`feat/universe-composition-policy-filters`):
    `lib/composition_policy.{ml,mli}` — `apply` runs four filters in
    fixed order: dual-class dedup (always active, keeps higher-ranked
    class) → REIT include/exclude → ADR/GDR liquidity floor →
    preferred exclusion. Returns survivors + one `filter_report` per
    filter. `test/test_composition_policy.ml` (7 tests, incl.
    default-config pass-through).
  - **PR-C** (`feat/universe-composition-policy-cli`):
    `lib/composition_inputs.load_asset_type_lookup` (new; symbol →
    Asset_type from `symbol_types.sexp`),
    `lib/composition_policy_report.{ml,mli}` (snapshot → candidates +
    text report renderer), `bin/apply_composition_policy_runner_lib`
    + `bin/apply_composition_policy.exe` CLI (loads a snapshot +
    symbol_types, applies policy flags, writes filtered snapshot +
    drop report). `test/test_composition_policy_report.ml` (3) +
    `test/test_apply_composition_policy_runner.ml` (3).
  - Verify: `dune build && dune runtest analysis/data/universe/` —
    full suite green (composition-policy adds 24 tests). `dune build
    @fmt` clean; no Python; A2 boundary respected (all under
    `analysis/data/universe/`).
  - **Out of scope** (per the P1 brief): the weekly >1%-of-ADV
    screener liquidity gate (weinstein-side); re-running backtests on
    the policy universe (the P0/P2 rerun dependency).
  - **[x] P1'.1 — dollar volume now flows through the snapshot
    (DONE 2026-06-11, `feat/composition-dollar-volume`).** The ADR
    liquidity floor is **live when configured**: `Snapshot.entry`
    carries `avg_dollar_volume : float option [@sexp.option]`,
    `Build_from_individuals` populates it with the trailing-60-day avg
    `close × volume` it already computes for ranking, and
    `Composition_policy_report.candidates_of_snapshot` prefers the
    entry's own volume (precedence: explicit `?dollar_volume` map
    override → `entry.avg_dollar_volume` → `+inf`). Backward-compatible:
    `[@sexp.option]` means the 297 checked-in 4-field goldens decode to
    `None` and round-trip byte-identically (verified via full
    `dune runtest` + a dedicated decode test). Default-preserving:
    with `adr_min_dollar_volume = None` behaviour is bit-identical to
    today. Plan: `dev/plans/composition-dollar-volume-2026-06-11.md`.
    **Remaining follow-up (P1'.2, data-gated):** regenerating goldens
    with volumes populated + emitting the policy universe artifact via a
    bulk `apply_composition_policy.exe` run — needs the maintainer-local
    bar store.

### IN_PROGRESS — Cross-validation: composition vs Shiller (2026-05-17)

- [ ] `feat/cross-validation` — Final item of the bidirectional plan
  (`dev/plans/custom-universe-bidirectional-2026-05-17.md`). Per-year
  drift report comparing the Q2-A composition path's
  `aggregate_period_return` (top-500 dollar-volume goldens, 1998-2025)
  against Shiller's S&P composite total return for the matching
  May-anchored 1-year windows. Equal-weight-vs-cap-weight ballpark
  sanity check — methodology divergence is expected; only a bug or
  data-pipeline error would produce drift orders-of-magnitude beyond
  the equal-weight basis differential.
- Surface:
  - `analysis/data/universe/lib/cross_validation.{ml,mli}` — pure
    function: walks `[start_year..end_year]`, loads
    `composition/top-N-YYYY.sexp` (silent skip on missing year),
    computes Shiller window return via the exact formula used by
    `Build_from_index._anchor_return_from_shiller`
    (`((p_end + div_total) / p_start) - 1`, with `div_total` =
    sum of `dividend / 12` over in-window monthly observations).
    Emits a `report` with cells + mean / median / max-abs / worst-
    year stats. Markdown + sexp emitters.
  - `analysis/data/universe/bin/cross_validation_runner_lib.{ml,mli}`
    — testable orchestration; reuses
    `Build_synthetic_universes_runner_lib.parse_shiller_cache_csv` so
    both runners share one cache-format contract.
  - `analysis/data/universe/bin/cross_validation_runner.ml` — CLI
    wrapper. Flags: `-composition-dir -shiller-cache -size -start-year
    -end-year -out-sexp -out-markdown`.
  - `analysis/data/universe/test/test_cross_validation.ml` — 7 OUnit2
    tests: end-to-end with hand-built fixtures (two years, known
    drifts), missing-composition skip, missing-Shiller skip,
    statistics (mean / median / max-abs / worst-year), markdown
    formatter (header + rows), sexp round-trip, runner end-to-end
    through the cache-CSV parser + file writes.
  - `trading/test_data/cross-validation-composition-vs-shiller.sexp`
    — bulk run output, 28 cells (1998-2025).
  - `dev/sweep/cross-validation-composition-vs-shiller.md` — human-
    readable per-year drift table + summary.
- **Bulk-run result** (top-500, 1998-2025): mean drift +5.16 pp,
  median +5.48 pp, max-abs 22.53 pp at worst-year 2000 (dotcom peak,
  cap-weight dragged by mega-cap tech reversal — exactly the regime
  where equal-vs-cap divergence is largest). All sanity checks pass:
  2008 both negative (-32.17% / -30.63%), 2009 both positive (+28.19%
  / +23.98%), 1999-2000 both directionally consistent. Median +5 pp
  is consistent with the "equal-weight beats cap-weight" small-cap
  effect, and the magnitude is in the expected ballpark for a
  19-year-mean equal-vs-cap differential.
- All 7 new tests pass; full `analysis/data/universe/` suite has 40
  tests passing. `dune runtest devtools/checks/` clean (zero `^FAIL`).
  `dune build @fmt` clean. No new Python.

### BRK-B BAH benchmark (2026-05-17)

- [x] 5y golden + 15y golden + universe + e2e test + CI symbol pin
  added. Adds Berkshire Hathaway Class B (BRK-B) as an "active-value /
  smart-money" buy-and-hold benchmark alongside the existing
  passive-market BAH-SPY baseline. The BAH strategy
  (`Trading_strategy.Bah_benchmark_strategy`) was already symbol-
  parameterized via `config.symbol`; we just wired the canonical
  ticker through new golden scenario files.
- Surface:
  - `trading/test_data/backtest_scenarios/universes/brk-b-only.sexp` —
    one-symbol Pinned universe mirroring `universes/spy-only.sexp`.
  - `trading/test_data/backtest_scenarios/goldens-sp500/sp500-2019-2023-bah-brk-b.sexp` —
    5y companion to `sp500-2019-2023-bah-spy.sexp`. Same 2019-01-02 →
    2023-12-29 window, same starting cash, swapped symbol. Pinned
    +77.7 ± 2 pp closed-form total return (vs SPY +91.3 ± 2 pp);
    runner-actual final equity verified within ±0.05% via
    `test_bah_runner_e2e_brk_b_5y`.
  - `trading/test_data/backtest_scenarios/goldens-sp500-historical/sp500-2011-2026-bah-brk-b.sexp` —
    15y BAH-BRK-B starting **2011-01-03** (NOT 2010-01-01 like the
    SPY-active companion). BRK-B's only stock split was a 50-for-1 on
    2010-01-21; raw close jumped $3,476 → $72.72, and the BAH strategy
    reads raw close not adjusted close. A 2010-start window would
    produce a phantom 98% drawdown that does not reflect investor
    experience. The 15.3y post-split window is the longest
    split-clean BRK-B window pinnable against test_data. Closed-form
    pin: +491.3 ± 10 pp total return.
  - `trading/trading/backtest/test/test_bah_runner_e2e.ml` — extended
    with `test_bah_runner_e2e_brk_b_5y` test parallel; same data-
    presence guard as the SPY case (skips locally if BRK-B CSV
    missing, hard-fails in CI per the TRADING_IN_CONTAINER escalation
    added by #986).
  - `dev/scripts/prepare_ci_data.sh` — extended `EXTRA_SYMBOLS` to
    include `BRK-B` so CI postsubmit golden runs ship BRK-B bars
    alongside SPY.
- Verify:
  - `dune build && dune runtest trading/backtest/test/` — passes
    locally; the BRK-B e2e test pins final equity at $1,777,076 ±
    0.05%, exactly 1 entry trade, 0 round-trips.
  - `dune exec trading/backtest/scenarios/scenario_runner.exe -- --dir
    test_data/backtest_scenarios/goldens-sp500 --fixtures-root
    test_data/backtest_scenarios` — both bah-spy and bah-brk-b
    5y goldens pass.
- Scope boundary: a 30y BAH-BRK-B cell would require either /data
  mount at CI time (gates this on `prepare_ci_data.sh` extending to
  cover pre-2009 data) or a runner-side split-aware MtM path. Neither
  is in this PR's scope; the 15y post-split cell is the longest
  feasible window with the current raw-close BAH mechanics. BRK-B
  trading on NYSE began 1996-04-30 ($1,166 pre-split), so the
  theoretical-longest BAH window is ~30y but blocked on the split-
  handling work.
- Reference: BRK-B closed-form 5y return ≈ raw-close ratio 357.57 /
  202.80 - 1 = +76.32% (matches Yahoo Finance / Berkshire 2023 annual
  letter to within rounding); 15y CAGR ≈ 12.3%/yr (consistent with
  BRK's long-term ~10-13% returns).

### Custom-universe bidirectional Q2-A PR1 — shares-outstanding enrichment (2026-05-17)

- [x] Lib + bin + tests built. `Eodhd.Http_client.fundamentals` extended
  with `shares_outstanding : float` parsed from
  `SharesStats.SharesOutstanding` (NOT `General` — that field does not
  exist). Two-section filter (`General,SharesStats`) keeps the response
  small. Lib joins by filtering to positive shares + sorting by symbol
  ascending; bin walks the equity-like inventory and writes
  `data/shares_outstanding.sexp`.
- [ ] Bulk run NOT YET PRODUCED. The `/api/fundamentals/` endpoint
  requires an EODHD plan with the "Fundamentals API" add-on; the
  repo-local token returns HTTP 403 across all variants probed
  (consistent with the Phase 1.1 failure noted in §"Blocking Refactors"
  above). Production of `data/shares_outstanding.sexp` is gated on a
  plan upgrade or a swap to an alternate fundamentals source
  (Sharadar via Nasdaq Data Link, AlphaVantage, etc.). The bin handles
  this gracefully: 5 consecutive 403s abort the run to preserve API
  quota.
- Authority: `dev/plans/custom-universe-bidirectional-2026-05-17.md`
  §Q2-A PR1. Companion `.mli`:
  `trading/analysis/scripts/shares_outstanding_enrichment/lib/shares_outstanding_enrichment_lib.mli`.

### Weekly-start sweep tool — BAH-SPY entry-timing dispersion (2026-05-17)

- [x] Library + binary + tests built under
  `trading/trading/backtest/sweep_weekly_start/{lib,bin,test}/`. Lib
  exposes `run`, `run_one`, pure formatters (`format_sexp`,
  `format_markdown`), and pure aggregation (`mondays_in_window`,
  `summarize`). Binary `main.exe` is the CLI seam — accepts
  `--symbol`, `--init-cash`, `--years-back`, `--out-sexp`,
  `--out-markdown`, optional `--end-date` (reproducible testing),
  `--universe-path`, `--fixtures-root`, `--max-cells-in-md`.
- [x] Pure tests (8 cases) verify Monday enumeration, summary
  aggregation, markdown rendering (header + summary + table +
  downsampling + empty-cell notice), and sexp round-trip.
- [x] GHA workflow at `.github/workflows/weekly-start-sweep.yml`:
  Monday 14:00 UTC cron + `workflow_dispatch`. Runs the sweep, opens
  an advisory PR with the refreshed artefacts when they differ from
  main. Each run is a fresh snapshot — `end_date` floats with the run
  date.
- [x] Initial bulk run produced
  `trading/test_data/weekly-start-sweep-bah-spy.sexp` +
  `dev/sweep/weekly-start-sweep-bah-spy.md` covering the 3y trailing
  window from main's pinned end_date.
- **Pre-existing BAH-runner behavioural finding surfaced.** With the
  worktree's `test_data/` subset (SPY only — no GSPC.INDX, no sector
  ETFs), ~45% of cells return 0% (BAH never enters). With the full
  `/workspaces/trading-1/data/` mount, ~10% of cells still return 0%
  for reasons not explainable by Monday-vs-holiday or day-of-week
  alone; the same `start_date` fails standalone (not a cross-cell
  state pollution). The sweep tool faithfully reports the runner's
  output — this is a finding for `feat-weinstein` /
  `backtest-perf` to investigate. The tool design intentionally
  exposes this dispersion (that's exactly what "entry-timing
  dispersion" is meant to surface).
- Verify:
  ```bash
  docker exec -w /workspaces/trading-1/.claude/worktrees/<ws>/trading trading-1-dev \
    bash -c 'eval $(opam env) && dune runtest trading/backtest/sweep_weekly_start/'
  ```
  Re-run the sweep locally:
  ```bash
  docker exec -w /workspaces/trading-1/.claude/worktrees/<ws>/trading trading-1-dev bash -c '
    eval $(opam env)
    ./_build/default/trading/backtest/sweep_weekly_start/bin/main.exe \
      --symbol SPY --init-cash 100000 --years-back 3 \
      --fixtures-root /workspaces/trading-1/.claude/worktrees/<ws>/trading/test_data/backtest_scenarios \
      --out-sexp /workspaces/trading-1/.claude/worktrees/<ws>/trading/test_data/weekly-start-sweep-bah-spy.sexp \
      --out-markdown /workspaces/trading-1/.claude/worktrees/<ws>/dev/sweep/weekly-start-sweep-bah-spy.md'
  ```

### Merged (data-pipeline-automation track)

- **#819** — Automation PR 1/4: snapshot build checkpointing
  (`Snapshot_manifest.update_for_symbol` per-symbol atomic upsert + periodic
  `progress.sexp` emission from `build_snapshots.exe` via `--progress-every N`,
  plus `dev/scripts/build_broad_snapshot_incremental.sh` and
  `dev/scripts/check_snapshot_freshness.sh`). Plan:
  `dev/plans/data-pipeline-automation-2026-05-03.md` §"PR 1".
- **#820** — Automation PR 2/4: backtest progress checkpointing — extends
  `backtest_runner.exe` with `--progress-every N` so a tail-able
  `progress.sexp` is rewritten under the experiment output dir every N Friday
  cycles plus an unconditional final write. New `Backtest.Backtest_progress`
  module owns the accumulator + atomic-rename writer. Single-run mode only;
  baseline / smoke / fuzz modes ignore the flag. Resumability deferred per
  plan §"Open question 4". Plan §"PR 2 — backtest checkpointing".
- **#821** — Automation PR 3/4: ops-data dispatch entry-point + runbook
  — extends `.claude/agents/ops-data.md` with §"Snapshot corpus refresh"
  documenting inputs (`--universe`, `--output-dir`, `--max-wall`),
  three-step workflow (probe → wrapper → re-probe), and the resume
  contract under `--max-wall`-bounded dispatches. Adds
  `dev/notes/snapshot-corpus-runbook-2026-05-03.md` (canonical user-facing
  runbook with dispatch prompt template + outcome / failure-mode tables)
  and `dev/notes/snapshot-corpus-status.md` (lightweight per-dispatch
  ledger with `NOT_STARTED` / `PARTIAL` / `FRESH` / `STALE` states). No
  auto-cron yet — deferred to PR 4. Plan §"PR 3 — ops-data dispatch +
  runbook".
- **PR 4/4** (this session): local cron / launchd recipes — adds
  `dev/notes/local-automation-2026-05-03.md` covering (1) why local-only
  (corpus is gitignored, no GHA path), (2) macOS launchd recipe with a
  full `~/Library/LaunchAgents/com.dayfine.trading.snapshot-refresh.plist`
  example (3am daily; `--max-wall 30m`; `plutil -lint` + `launchctl
  load/list/kickstart/unload` cheatsheet), (3) Linux crontab one-liner
  for the same wrapper, (4) freshness pre-flight gate using
  `check_snapshot_freshness.sh --threshold-pct 5` to skip rebuild on
  already-fresh nights, (5) audit / monitoring via
  `snapshot-corpus-status.md` + an optional staleness-alert cron that
  posts to Slack/mail after 7+ days without refresh (recommendation:
  don't wire by default), (6) disable / full-rebuild recipes. Plan §"PR
  4 — local-cron / launchd recipes". This closes the
  data-pipeline-automation track.

### Merged (M5.3 streaming)

- **#779** — Phase A: snapshot schema + file format.
- **#786** — Phase A.1: OHLCV columns appended.
- **#781** — Phase B: offline pipeline + manifest + verifier.
- **#792** — Phase B writer perf fix (O(N²) → O(N) per symbol, 35× speedup).
- **#782** — Phase C: runtime layer (`Daily_panels.t` + `Snapshot_callbacks.t`).
- **#790** — Phase D: simulator wire-in behind `--snapshot-mode --snapshot-dir`.
- **#791** — Phase E: validation + tier-4 spike (parity-7sym fixture).
- **#793** — Phase F.1: deprecation marker on `Bar_panels.t`'s docstring.
- **#825/#827/#828/#829** — Phase F.3.a: `Bar_reader` migrated off `Bar_panels.t` (a-1 `of_in_memory_bars`, a-2 strategy test migrations, a-3 `Panel_runner` CSV → snapshot, a-4 delete `of_panels`). F.3.a-3's strategy-side flip was partially reverted 2026-05-04 (closes #843); the forward fix landed via #861/#864.
- **#833** — Phase F.3.b staged b-1: `Weekly_ma_cache.of_snapshot_views` parallel constructor.
- **#837** — Phase F.3.c staged c-1: `Panel_callbacks.*_of_snapshot_views` parallel constructors (8 callees).
- **#842** — Phase F.3.d staged d-1: `Macro_inputs.*_of_snapshot_views` parallel constructors (3 functions) + 5 parity tests pinning bit-equal output.
- **#861** — #848 forward fix PR1: `Snapshot_bar_views.{daily_view_for,low_window}` take a `~calendar` parameter and walk panel-style calendar columns; `_assemble_daily_bars` reads `Snapshot_schema.Open` instead of returning NaN. Closes the cell-by-cell parity gap.
- **#864** — #848 forward fix PR2: rewired `Panel_runner._setup_hybrid` to use `Bar_reader.of_snapshot_views` over the shared `Daily_panels.t`.
- **#866** — F.3.b-2 + c-2 + d-2 caller migration: `Weinstein_strategy._run_macro_only` + `_run_screen_after_macro` migrated off `Macro_inputs.{build_global_index_views, build_sector_map} ~bar_reader` onto the `*_of_snapshot_views ~cb` variants. New `Bar_reader.snapshot_callbacks` accessor.
- **#868** — F.3.e-1: relocate `weekly_view` / `daily_view` types to `Data_panel_snapshot.Panel_views` neutral hub; `Bar_panels` retains alias re-exports.
- **#869** — F.3.e-2: delete `Bar_reader.of_panels` + 4 `_panel_*` helpers (zero live callers).

### Merged (Synth-v3 — 2026-05-11)

- **#1028 — Synth-v3 multi-symbol factor model** (MERGED 2026-05-11; plan `dev/plans/synth-v3-multi-symbol-factor-2026-05-11.md`).
  - **factor_model** library — single-factor cross-section sampler. `loading_distribution` (β truncated normal), `idio_distribution` (per-symbol log-normal omega + shared α/β GARCH), `sample_betas`, `sample_idio_params`, `generate_symbol_returns`. 25 unit tests covering validation, sampling determinism, range/empirical-mean properties, and degenerate-β reproduction checks.
  - **synth_v3** orchestrator — pairs `Synth_v2` market with the factor model. `config` mirrors Synth-v2's shape; optional explicit `symbols` list with default `SYNTH_NNNN` naming. Seed cascade keeps market / β / idio-param / per-symbol streams independent (offsets 100k / 200k / 1M+i). 19 integration tests including the load-bearing cross-sectional acceptance test (50sym × 5_000bars avg pairwise corr in [0.3, 0.7], target ~0.5 per m7 plan).
  - **generate_synth_v3** CLI bin (writes one CSV per symbol under `--output-dir`) + nesting-linter refactor on `_log_returns_from_bars`, `_generate_validated`, `sample_idio_params`.

  Acceptance pinned in tests:
  - 500-sym × 80yr universe smoke-tested via the CLI (`-n-symbols 500 -target-days 20000`).
  - Cross-section avg pairwise correlation in target band.
  - Deterministic given seed; per-symbol streams independent; OHLC well-formed; calendar-aligned across symbols.

  Deferred to follow-up (out of feat-data scope):
  - Strategy-side end-to-end smoke run on the generated universe → Sharpe/MaxDD. The data side is done; the integration belongs in `feat-backtest`.
  - Real-cross-section calibration of β / idio params from EODHD history.

### Merged (15y memory-cliff fixes — 2026-05-08)

- **#987** — investigation: 15y SP500 memory cliff root cause (doc-only PR pinning the structural diagnosis to `dev/notes/15y-memory-cliff-2026-05-08.md`).
- **#988** — Fix C: stream `csv_snapshot_builder` per-symbol (avoid materializing the whole corpus in memory).
- **#992** — Fix A: dedupe `Daily_panels` LRU caches (one cache per process, not per-strategy).
- **#993** — Fix B: project `step_result.portfolio` to a skinny summary (drop the full `Trading_portfolio.Portfolio.t` from each retained step).
- **#998** — split-day adjustment investigation (root-causes the 15y split-day regression surfaced during 15y SP500 baseline pinning).

  Combined with simulator-side #1024 (Closed-positions prune), 15y wall dropped 5h → 13.6 min (~22×). See `dev/status/backtest-perf.md` for the simulator-side share.

### READY_FOR_REVIEW (Q2-A PR2 — dollar-volume composition builder + 1998-2026 goldens — 2026-05-17)

- **Composition library + runner + 87 goldens** (branch
  `feat/q2a-pr2-dollar-volume-composition`,
  `analysis/data/universe/`). Q2-A PR2 of
  `dev/plans/custom-universe-bidirectional-2026-05-17.md` — the
  bottom-up sibling of Q2-B PR2's synthesizer.
  - **Methodology pivot (documented in PR body + plan):** the
    original Q2-A PR2 design ranked by `current_shares ×
    historical_close` (market cap), but PR1's
    shares-outstanding artifact is gated on the EODHD Fundamentals
    tier 403. Rather than escalate to a paid fundamentals tier
    ($60-100/mo), PR2 pivots to rank by **trailing 60-day average
    daily dollar volume** (`close × volume`, unadjusted). Uses
    cached EODHD bars only — zero new data spend — and is a
    defensible Weinstein-universe proxy (weights liquidity rather
    than total cap; tradeable-position-size constraint is the one
    that actually binds at backtest-realistic slippage).
  - `lib/build_from_individuals.{ml,mli}` — pure ranker. Filters
    `data/inventory.sexp` for symbols active at `date`
    (`data_start_date ≤ date − 60d`, `data_end_date ≥ date`),
    drops non-equity-like via `data/symbol_types.sexp`
    (`Common_stock | Preferred_stock | ADR | GDR`), reads each
    survivor's `data/<L1>/<L2>/<symbol>/data.csv`, scores by
    trailing 60-day avg `close × volume` (drops symbols with < 30
    in-window bars), ranks descending, takes top-N. Uniform
    weights `1/N`; 1-year-forward `aggregate_period_return` from
    `adjusted_close` averaged equal-weight across surviving
    entries; sector via `sectors.csv` (empty when missing).
  - `lib/composition_inputs.{ml,mli}` — sexp/CSV loaders. The
    symbol-types loader walks the on-disk shape directly rather
    than depending on `asset_type_enrichment_lib` (separate
    dune-project with no `public_name`); equivalent algorithm,
    no cross-project boundary issue.
  - `lib/composition_bar_reader.{ml,mli}` — minimal CSV reader
    for EODHD bars; drops OHL to keep memory low across ~14k
    symbols × 29 years × ~60 bars/window.
  - `bin/build_composition_universes_runner_lib.{ml,mli}` —
    testable orchestration (mirrors Q2-B PR2's runner_lib
    contract: per-(year, size) skip-on-error, never raises).
  - `bin/build_composition_universes_runner.ml` — CLI flags
    `--bars-root --symbol-types --sectors-csv --inventory
    --out-dir --start-year --end-year --top-n`.
  - `test/test_build_from_individuals.ml` — 10 OUnit2 tests
    pinning the dollar-volume rank order, activity filter,
    min-window-bars filter, equity-like filter, 1-year forward
    aggregate-return, sector lookup, uniform weights /
    `total_weight = 1.0`, determinism, `size = 0` rejection, and
    insufficient-survivors error.
  - `test/test_build_composition_universes_runner.ml` — 3 OUnit2
    tests pinning runner orchestration (smoke,
    skip-on-insufficient-signal, multi-size-per-year).
  - `trading/test_data/goldens-custom-universe/composition/` —
    bulk goldens, **87 sexp snapshots** = 29 years (1998-2026) ×
    3 sizes (500 / 1000 / 3000). See PR body for bulk-run wall
    clock + sanity spot-checks.
  - All 13 new tests pass; full `analysis/data/universe/` suite
    has 33 tests passing. `dune runtest devtools/checks/` clean
    (zero `^FAIL`). `dune build @fmt` clean. No new Python.
    `build_from_individuals.ml` = 197 LOC,
    `composition_inputs.ml` = 117 LOC,
    `composition_bar_reader.ml` = 53 LOC — all under the 300 LOC
    file-length linter threshold without exception markers.
  - **Honest caveats:**
    1. **Dollar-volume ≠ market cap.** Cap ranking would rank Berkshire
       above an active mid-cap; dollar-volume favors liquidity.
       For Weinstein it's probably the right proxy, but downstream
       analyses that assume cap-weighting need to be flagged.
    2. **Unadjusted dollar-volume for scoring; adjusted_close for
       returns.** `close × volume` reflects the actual dollars
       traded at the time; `adjusted_close` is the right total-
       return basis. This split is intentional and pinned in the
       `.mli`.
    3. **Equal-weight forward return.** The aggregate is a simple
       mean over surviving entries' total returns, not cap-
       weighted. This matches the uniform `1/N` weighting in the
       snapshot entries.
    4. **Pre-2010 forward-looking-biased sectors.** `sectors.csv`
       is a 2026 snapshot; sector tags before 2010 reflect today's
       classification, not the era's. Same caveat as
       `broad-3000-2010-01-01.sexp` (PR #1103).

### READY_FOR_REVIEW (Q2-B PR2 — synthesizer runner + 1927-1997 decomposition goldens — 2026-05-17, PR #1164)

- **Runner CLI + library** (branch `feat/q2b-pr2-synthesizer-runner`,
  `analysis/data/universe/bin/`). Q2-B PR2 of
  `dev/plans/custom-universe-bidirectional-2026-05-17.md` — emits the
  bulk goldens that complete the bottom half of the bidirectional plan.
  - `bin/build_synthetic_universes_runner_lib.{ml,mli}` — testable
    orchestration library. Owns the cache-CSV parsers for the canonical
    Shiller (`period,sp_price,dividend,earnings,cpi,long_rate`) and
    Kenneth French (`block,date,Cnsmr,Manuf,HiTec,Hlth,Other`) on-disk
    formats (the format `fetch_*_history.exe` writes, NOT the
    upstream-mirror format the `_client.parse` functions consume).
    Drives a year × top-N loop calling
    `Universe.Build_from_index.build`; on `Ok` writes
    `{out_dir}/top-{top_n}-{year}.sexp` via `Snapshot.save`; on `Error`
    records the skip reason and continues — never raises.
  - `bin/build_synthetic_universes_runner.ml` — thin CLI wrapper. Flags:
    `-shiller-cache`, `-french-cache`, `-out-dir`, `-start-year`,
    `-end-year`, `-top-n`, `-rng-seed`.
  - `test/test_build_synthetic_universes_runner.ml` — 7 OUnit2 tests:
    end-to-end write, skip-on-missing-window, multi-size-per-year, plus
    4 cache-CSV-parser tests (header drift rejected, VW retained / EW
    dropped, optional-cell handling).
  - `trading/test_data/goldens-custom-universe/decomposition/` — **213
    sexp snapshots** = 71 years (1927-1997) × 3 sizes (500/1000/3000),
    ~28 MB total. Bulk run: 0 skipped, wall clock ~8 s.
  - **Calibration cross-checked** against raw Shiller data for 2 sample
    years (1929, 1987) — `aggregate_period_return` matches
    `(p_end + sum_div_in_window) / p_start - 1` to 15 digits. The 5
    historical-event audit (1929 crash, 1945 V-E day, 1973 oil crisis,
    1987 Black Monday, 1995 dotcom buildup) all surface domain-plausible
    aggregate returns (-4.8% / +28.3% / -11.2% / -12.1% / +25.2%).
  - All 20 universe tests pass. `dune runtest devtools/checks/` clean
    (zero `^FAIL`). `dune build @fmt` clean.
  - **Coverage caveat:** start year is 1927 (not 1926) because each
    snapshot needs 12 months forward of Shiller observations from the
    May-31 anchor; the earliest viable anchor is 1927-05-31 (window =
    1927-06-01 .. 1928-05-31). Shiller observations exist back to 1871,
    but the synthesis path is bounded by the French 5-industry start
    date 1926-07-01 anyway — the 1927-1997 range is the full viable
    span before EODHD takes over at 1998.

### READY_FOR_REVIEW (Q2-B PR1 — Snapshot type + decomposition builder — 2026-05-17)

- **`universe` library** (branch `feat/q2b-pr1-decomposition`,
  `analysis/data/universe/`). Q2-B PR1 of
  `dev/plans/custom-universe-bidirectional-2026-05-17.md` — lands the
  unified `Snapshot.t` type and the pre-1998 decomposition builder. Q2-A
  composition (parked on EODHD Fundamentals 403) will consume the same
  type when it unblocks.
  - `lib/snapshot.{ml,mli}` — `Snapshot.t` carries `date`, `method_`
    (variant: `Composition_from_individuals` or `Decomposition_from_index
    { anchor; factor_skeleton }`), `size`, `entries : entry list`,
    `aggregate_period_return`. `entry` is `{ symbol; weight; sector;
    synthetic }`. Anchor v1 = `` `Shiller_sp_composite ``; skeleton v1 =
    `` `French_5_industry ``. Sexp save/load round-trip via
    `Sexp.to_string_hum` + `t_of_sexp` (atomic temp-file + rename on
    save; `Failed_precondition` on decode error, `Internal` on filesystem
    error). `total_weight` exposed for well-formedness checks.
  - `lib/build_from_index.{ml,mli}` — pure decomposition builder. Splits
    `size` synthetics equally across the 5 French industries (Cnsmr,
    Manuf, HiTec, Hlth, Other; v1 simplification documented). For each
    industry: extracts the daily-return series from
    `Kenneth_french_client.daily_return.industry_returns` (percent →
    fraction), draws `per_industry_count` betas + GARCH idio-params from
    `Synthetic.Factor_model.default_loading_distribution` /
    `default_idio_distribution`, composes per-symbol log-returns via
    `Factor_model.generate_symbol_returns`. Compounds to period return,
    applies a single global multiplicative scalar to anchor the
    cap-weighted aggregate to Shiller's composite total return for the
    [date, date+365] window. Synthetic-symbol naming:
    `SYNTH_<industry>_<4-digit rank>`. Weights uniform `1/size`.
    Validation surfaces empty inputs / non-divisible-by-5 size as
    `Invalid_argument`; calibration drift beyond `epsilon` (default
    0.005) as `Failed_precondition`.
  - `test/test_snapshot.ml` — 4 OUnit2 tests: round-trip save/load,
    uniform-weight `total_weight = 1.0`, missing-file Internal error,
    garbage-sexp Failed_precondition.
  - `test/test_build_from_index.ml` — 9 OUnit2 tests: calibration
    anchors aggregate to 10% Shiller target within ε=0.005 (12-month
    fixture with p_start=100, p_end=110, zero dividends), size+entry
    count match config, equal-split industry distribution (10 per
    bucket at size=50), synthetic-symbol naming pinned for first three
    entries (`SYNTH_Cnsmr_0001/0002/0003`), `total_weight=1.0`, method
    carries anchor + skeleton tags, determinism across two builds with
    the same seed, `size mod 5 ≠ 0` rejected, empty-Shiller rejected.
  - All 13 tests pass. `dune build @fmt` clean. nesting-linter,
    fn-length, mli-coverage, magic-numbers, no-python all clean.
    `build_from_index.ml` = 268 LOC, `snapshot.ml` = 70 LOC — under the
    300 LOC file-length linter threshold without exception markers.
  - **Honest caveats (documented in .mli):** (1) Equal-weight industry
    allocation v1 — historical FF market-cap weights drift but the v1
    build splits equally across 5 buckets; phase-2 calibration TODO.
    (2) Pre-1962 NYSE-only universe — French covers 1926-, but firms
    were NYSE-only pre-1962; callers should consider a smaller `size`.
    (3) Synthetic names don't delist — aggregate stats are reliable,
    per-symbol persistence is fictional; strategies must consume
    aggregates not per-symbol P&L in deep-history mode. (4) 5-industry
    is coarse; 49-industry French portfolios reserved as the phase-2
    upgrade (`` `French_49_industry ``). (5) No pre-1926 mode in this PR
    — Shiller goes to 1871 but French starts 1926; single-factor mode
    out of scope.
  - **Deferred to Q2-B PR2:** goldens runner emitting 1926-1997 annual
    snapshots (72 reconstitution dates × annual cycle).

### READY_FOR_REVIEW (Stooq drift-check module — 2026-05-17)

- **`stooq` data source** (branch `feat/stooq-drift-check`,
  `analysis/data/sources/stooq/`). Independent integrity-audit module for
  the 41,575-symbol EODHD cache. Pairs naturally with manifest/hash-verify
  Phase 1 (PR #1142) — detects EODHD silent split-revisions (G14-class)
  and adjusted-close drift via a free second source. Authority:
  `dev/notes/deep-history-data-pointers-2026-05-16.md` §"Stooq cross-check
  design".
  - `lib/stooq_client.{ml,mli}` — pure CSV parser + URI builder. Output
    type `daily_observation = { date; open_; high; low; close; volume }`.
    Header pinned verbatim (`Date,Open,High,Low,Close,Volume`). Header
    drift / empty body / unparseable date or numeric all surface as
    `Status.error_invalid_argument`. URI builder lowercases symbol +
    appends `.us` suffix; optional apikey query param.
    `is_apikey_error_body` detects Stooq's plaintext apikey-required
    sentinel (HTTP 200 + body starting `Get your apikey:`).
  - `bin/stooq_curl_fetch.{ml,mli}` — curl-shellout HTTP fetcher mirroring
    PR #1137's pattern: tempfile-staged body via `curl -o` + status via
    `-w "%{http_code}"`, no `Cohttp_async` dependency.
  - `bin/stooq_drift_check_core.{ml,mli}` — pure drift pipeline. Pairs
    each EODHD bar with the Stooq observation for the same trading date,
    computes signed `rel_diff = (eodhd_adj_close - stooq_close) /
    stooq_close`, emits flagged-row list sorted by descending |rel_diff|
    + summary stats (n_compared, n_flagged, mean / max |rel_diff|).
    **Comparison fields:** Stooq `Close` (split-adjusted, NOT
    dividend-adjusted) vs EODHD `adjusted_close` (both split-AND-dividend
    adjusted) — chosen because comparing against EODHD `close_price`
    (raw, NOT split-adjusted) produces post-split-ratio false-positives
    (e.g. AAPL 4:1 split 2020-08-31 produces ~300% drift pre-split).
    Trade-off: ~1-2% structural drift per year from dividend adjustment
    is expected; the audit signal is sudden discontinuities, not the
    baseline level.
  - `bin/stooq_drift_check.exe` — single-symbol probe CLI. Flags:
    `-symbol SYM`, `-eodhd-cache-dir DIR`, `-apikey KEY` (or env
    `STOOQ_APIKEY`), `-threshold` (default 0.005 = 0.5%), `-stooq-csv
    PATH` (offline mode using a pre-fetched CSV — bypasses the apikey
    requirement). `Command.basic` (not `Command.async`) with
    `Thread_safe.block_on_async_exn` only for the actual curl fetch, so
    synchronous error paths flush stderr cleanly via `Stdlib.exit`.
  - `test/test_stooq_client.ml` + `test/data/stooq_aapl_sample.csv` —
    pinned 8-row AAPL fixture. 17 OUnit2 tests covering parse counts,
    row equality, source-order preservation, header drift / empty body /
    unparseable date / wrong column count / unparseable numeric error
    paths, UTF-8 BOM tolerance, `build_uri` lowercase + `.us` suffix +
    apikey appending, apikey-error sentinel detection (and negative
    check on real CSV body).
  - `test/test_stooq_drift_check_core.ml` — 11 OUnit2 tests on the pure
    drift pipeline: exact overlap → zero diff, signed direction
    (positive/negative), date-merge dropping stooq-only / eodhd-only
    dates, threshold flagging, empty rows, overlap-bound endpoints,
    flagged-rows descending sort, empty overlap, unmatched date counts,
    Markdown surface contains summary lines.
  - **Stooq API surprise (verified 2026-05-17):** the documented CSV
    endpoint `stooq.com/q/d/l/?s=<symbol>.us&i=d` now REQUIRES an apikey
    (free, captcha-gated via `stooq.com/q/d/?s=<symbol>.us&get_apikey`).
    Bare GETs return HTTP 200 with a `Get your apikey:` plaintext body
    that the parser must detect. The bulk-download path
    (`stooq.com/db/d/?b=d_us_txt`, 507 MB) is captcha-gated too. The
    CLI takes the apikey via `-apikey` flag or env `STOOQ_APIKEY`. Once
    a user-driven apikey signup happens, the CLI is ready to run live.
  - **Probe (live, 2026-05-17):**
    - Fixture mode: `./_build/.../stooq_drift_check.exe -symbol AAPL
      -eodhd-cache-dir test_data -stooq-csv
      analysis/data/sources/stooq/test/data/stooq_aapl_sample.csv` →
      5-day overlap (2020-01-02 → 2020-01-08), all 5 days flagged with
      structural drift ~3.58% (consistent across days — exactly the
      6-year cumulative dividend-adjustment delta expected; EODHD's
      adjusted_close compounds dividend reinvestments while Stooq does
      not). **AAPL baseline drift level: ~3.58% over ~6 years.** Sudden
      discontinuity beyond this baseline would indicate a split-revision
      bug.
    - Live mode (no apikey): clean exit 1 with hint pointing at
      `https://stooq.com/q/d/?s=aapl.us&get_apikey`.
    - Missing symbol: clean stderr message + exit 1.
  - Linters green: `dune build @fmt`, `no_python_check`,
    `fn_length_linter` (no functions > 50 LOC), `linter_magic_numbers`,
    `linter_mli_coverage`. ~415 source LOC (`.ml` + `.mli`: 159 lib +
    97 curl + 156 core + 130 cli). Tests ~310 LOC. Pinned fixture (8
    rows) excluded per PR-sizing rules.
  - Not consumed yet — pure data-source infrastructure under
    `analysis/`. Bulk-fetch across the full 41k EODHD cache and
    auto-driven detection over many symbols are deferred (Phase 2+).

### READY_FOR_REVIEW (CSV-manifest Phase 3 — reconcile-on-refetch diff log — 2026-05-17)

- **`Csv_storage_manifest.reconcile_on_save`** (branch
  `feat/manifest-phase3-reconcile`,
  `trading/analysis/data/storage/csv/lib/`). Closes the loop on the
  three-phase CSV-manifest stack (#1142 manifest writer, #1148 hash-verify
  on load, #1149 bulk-rehash CLI): when a refetch produces content that
  differs from what the prior manifest entry recorded, the new
  `reconcile_on_save` captures a structured diff entry under
  `<data-dir>/_reconcile_log/<YYYY-MM-DD>/<symbol>.sexp` **before** the
  manifest upsert overwrites the prior entry. Surfaces vendor revision
  drift, accidental overwrites, and upstream point-in-time changes that
  would otherwise be silent.
  - `csv_storage_manifest.{ml,mli}` (+182 LOC) — new types
    `reconcile_entry` and `reconcile_result = Reconciled _ | Unchanged`;
    new entry points `reconcile_log_path` (pure path) and
    `reconcile_on_save` (the wire-in). The diff schema records
    `reconcile_at`, `symbol`, `old_sha256` / `new_sha256`, `old_date_range`
    / `new_date_range`, `old_rows_count` / `new_rows_count`, and the
    caller-supplied `fetch_id`. Date sharding is UTC so log entries are
    stable across hosts.
  - `csv_storage.ml` (+4 LOC) — `save` now invokes `reconcile_on_save`
    between the CSV write and the manifest upsert. The reconcile pass is
    best-effort: any failure (manifest read, sha256, log-file write) logs
    a warning to stderr and surfaces as `Ok Unchanged`. The CSV write has
    already succeeded by the time reconcile runs, so a failed reconcile
    log must never block the save.
  - 5 new OUnit2 tests under `csv/test/test_csv_storage.ml`: refetch with
    byte-identical content writes no log; refetch with mutated content
    writes a per-symbol sexp under the right date shard with all fields
    populated; date-shard layout verified by listing the directory;
    first save (no prior entry) skips reconcile entirely; non-fatal
    failure path verified by planting a non-directory at the
    `_reconcile_log` mount point.
  - **Schema design note:** the plan
    `dev/plans/data-inventory-and-reproducibility-2026-05-02.md` reserves
    "Phase 3" for the fetch-log writer (JSONL) and "Phase 4" for a
    reconciliation tool. This PR implements the **inline** reconciliation
    half of Phase 4 (the part that lives in the save path itself) since
    Phase 2 (#1148) explicitly listed it as out-of-scope-deferred-to-Phase-3.
    The fetch-log writer remains a separate follow-up. Schema designed in
    the .mli docstring per the task brief.
  - Out-of-scope: querying / folding over the reconcile log (separate
    CLI); automatic alerting on reconcile entries; fetch-log JSONL writer.
  - Linters green: `dune build @fmt`, `no_python_check`,
    `fn_length_linter` (longest new function ≤ 12 LOC),
    `linter_magic_numbers`, `nesting_linter`. `dune runtest
    analysis/data/storage/csv` clean (30 tests, +5 new reconcile tests).
  - Sizing: 362 LOC total diff (105 in `csv_storage_manifest.ml`, 77 in
    `.mli`, 4 in `csv_storage.ml`, 175 in tests, 1 dune line). Plan:
    `dev/plans/data-inventory-and-reproducibility-2026-05-02.md` §Phase 4
    (inline reconciliation half).

### READY_FOR_REVIEW (CSV-manifest Phase 3 — bulk-rehash CLI — 2026-05-17)

- **`manifest_rehash` CLI** (branch `feat/manifest-bulk-rehash`,
  `trading/analysis/data/storage/manifest/bin/`). Closes the deployment
  gap left by Phase 2 (#1148): `Csv_storage.save` now writes manifest
  entries on every new save, but the ~41,575 symbols already in the
  cache predate that integration and so have no entries. This CLI walks
  the L1/L2-sharded data dir and bulk-populates missing manifest
  entries via `Csv.Csv_storage_manifest.update_for_save`.
  - `bin/manifest_rehash_lib.{ml,mli}` (library, ~130 + 50 LOC) holds
    the walker + per-CSV rehash logic. Split out from the executable
    so the end-to-end flow is unit-testable without spawning the exe.
  - `bin/manifest_rehash.{ml}` (executable, ~80 LOC) is the thin
    entry point — parses CLI flags (`-data-dir`, `-source`,
    `-endpoint-fmt`, `-dry-run`, `-only-missing`/`-all`) and calls
    `Manifest_rehash_lib.run`.
  - `test/test_manifest_rehash.ml` (~130 LOC, 3 OUnit2 cases): dry-run
    counts but writes nothing; rehash writes manifest entries with
    correct source/endpoint provenance; second-run-with-`-only-missing`
    skips already-rehashed symbols.
  - Probe (dry-run, 2026-05-17): `dune exec
    analysis/data/storage/manifest/bin/manifest_rehash.exe -- -data-dir
    /workspaces/trading-1/data -dry-run -only-missing` →
    `walked=41577 / present=0 / rehashed=41577 / failures=0`. Matches
    the expected baseline pre-deployment (Phase 2 wire-in does not
    backfill existing files).
  - Defaults: `-source EODHD`, `-endpoint-fmt /eod/%s` (printf-style;
    `%s` substituted with symbol). `-only-missing` is the default
    (idempotent re-runs).
  - Out-of-scope: actually running the rehash against the real cache —
    that's an ops invocation post-merge.
  - Linters green: `dune build @fmt`, `no_python_check`,
    `fn_length_linter` (longest new function ≤ 17 LOC),
    `linter_magic_numbers`. `dune runtest analysis/data/storage` clean
    (3 new rehash tests + 14 manifest + 25 csv + 12 metadata + 5
    interface = 59 total).
  - Sizing: ~263 LOC source (`.ml` + `.mli`) + ~130 LOC tests + dune
    edits. Plan:
    `dev/plans/data-inventory-and-reproducibility-2026-05-02.md` §Phase 3.

### READY_FOR_REVIEW (CSV-manifest Phase 2 — hash-verify on load — 2026-05-17)

- **`csv_storage` manifest integration** (branch `feat/csv-manifest-phase2`,
  `trading/analysis/data/storage/csv/`). Phase 2 of
  `dev/plans/data-inventory-and-reproducibility-2026-05-02.md`. Wires the
  Phase 1 manifest module (#1142) into `Csv_storage.save` + adds a new
  `load_with_verify` that consults the manifest's sha256.
  - `Csv_storage.save` now also writes/upserts a per-shard manifest entry
    at `<data-dir>/<L1>/<L2>/manifest.sexp` after every successful CSV
    write. New optional provenance params: `?source` (default
    `"unknown"`), `?endpoint`, `?vendor_revision_tag`, `?fetch_id`,
    `?api_key_id` — backward-compatible (all defaults are empty / sane).
    Manifest write failures are **non-fatal**: a warning is logged to
    stderr and `save` itself returns `Ok ()` so existing pipelines do not
    break when the sidecar cannot be updated.
  - `Csv_storage.load_with_verify : ?strictness:[ \`Strict | \`Warn | \`Off ]`
    is a new function (sibling to `get`) that reads the manifest entry
    and compares the on-disk file's MD5 against the recorded value.
    `\`Strict` returns `Error (Status.Internal ...)` on mismatch; `\`Warn`
    (default) logs and returns `Ok`; `\`Off` skips verification entirely.
    A missing manifest / missing entry is tolerated under all strictness
    settings — pre-Phase-2 data still loads.
  - `Csv_storage.shard_manifest_path` exposed as a public helper for
    callers (inspectors, bulk-rehash tools in Phase 3) that need to
    locate the manifest without re-implementing sharding.
  - `t` now carries `data_dir` + `symbol` in addition to `path` so the
    manifest extension can locate the shard sidecar. Existing `t` is
    abstract; the change is invisible to callers.
  - 8 new OUnit2 tests under `csv/test/test_csv_storage.ml` (Matchers
    library wired in): manifest entry written + sha256 matches CSV;
    save-twice upserts (not appends); round-trip `load_with_verify`;
    tampered file detected under `\`Strict` (Internal); tampered file
    tolerated under `\`Warn` + `\`Off`; missing manifest tolerated
    under `\`Strict` + `\`Warn`.
  - Out-of-scope (deferred to Phase 3): reconcile-on-refetch diff log;
    bulk-rehash CLI for the existing 41k cached symbols; cross-source
    dispatch (Shiller, Stooq, etc.).
  - Linters green: `dune build @fmt`, `no_python_check`,
    `fn_length_linter` (longest new function ≤ 24 LOC),
    `linter_magic_numbers`. `dune runtest analysis/data/storage` clean
    (25 csv tests + 14 manifest tests + 12 metadata tests + 5
    interface tests = 56 total).
  - Sizing: ~140 LOC added to `csv_storage.{ml,mli}` + ~30 LOC dune
    edits (libraries) + ~155 LOC new tests (status + plan + fixtures
    don't count). Plan:
    `dev/plans/data-inventory-and-reproducibility-2026-05-02.md` §Phase 2.
### READY_FOR_REVIEW (Shiller deep-history ingest — 2026-05-17)

- **`shiller` data source** (branch `feat/shiller-ingest`,
  `analysis/data/sources/shiller/`). Free monthly S&P composite series from
  Robert Shiller's dataset (1871-01 → present), ingested via the
  `datasets/s-and-p-500` GitHub mirror (auto-tracks Shiller's `ie_data.xls`;
  pure CSV — no spreadsheet parser needed). Companion authorities:
  `dev/notes/deep-history-data-pointers-2026-05-16.md` §"Shiller dataset" +
  `memory/reference_deep_history_data_sources.md`. Unlocks long-horizon
  S&P anchor for backtests + cross-validation against EODHD's adjusted-close
  construction.
  - `lib/shiller_client.{ml,mli}` — pure CSV parser + URI constant. Output
    type `monthly_observation = { period; sp_price; dividend; earnings;
    cpi; long_rate }` where the four fundamental columns are `float option`
    with sentinel `0.0` mapped to `None` (Shiller's typical 1-3 month
    fundamental-release lag emits zeros for the head of the series). Header
    pinned verbatim; drift surfaces as a structural `Status.error_invalid_argument`.
  - `bin/shiller_curl_fetch.{ml,mli}` — curl-shellout HTTP fetcher mirroring
    PR #1137's pattern: tempfile-staged body via `curl -o` + status via
    `-w "%{http_code}"`, no `Cohttp_async` dependency.
  - `bin/fetch_shiller_history.exe` — operator CLI; one flag (`-out PATH`)
    plus the fetch+parse+write pipeline. Emits a 6-column canonical CSV
    (`period,sp_price,dividend,earnings,cpi,long_rate`) with empty cells for
    `None` options. Cache target convention `dev/data/shiller/shiller-monthly-YYYYMMDD.csv`
    (gitignored under `dev/data/`).
  - `test/test_shiller_client.ml` + `test/data/shiller_sample.csv` — pinned
    8-row sample (3 head + 1 y2k + 1 covid + 3 sentinel-era tail). 15
    OUnit2 tests covering: parse counts, era-specific population, sentinel
    → None mapping, sub-1.0 long-rate boundary case (covid March 2020
    rate=0.87 must survive as `Some`, not become `None`), header drift /
    empty body / unparseable date / wrong column count / unparseable numeric
    error paths, UTF-8 BOM tolerance, URI shape.
  - Probe (live, 2026-05-17): `dune exec
    analysis/data/sources/shiller/bin/fetch_shiller_history.exe -- -out
    /tmp/shiller-test.csv` wrote 1865 observations from 1871-01-01 to
    2026-05-01 (155y × 12 ≈ 1860 expected; matches). Output well-formed;
    empty cells appear for the 2023-2026 fundamental-lag tail.
  - Linters green: `dune build @fmt`, `no_python_check`, `fn_length_linter`
    (longest function in lib = 27 LOC, all bin helpers ≤ 12 LOC). ~330
    source LOC (`.ml` + `.mli` 75 lib + 56 + 12 curl + 75 + 8 cli + dune
    boilerplate); 200 LOC tests. Fixture (8-row CSV) excluded per
    PR-sizing rules.
  - Not consumed yet — pure data-source infrastructure under `analysis/`.
    Strategy-side wire-up + adjusted-close cross-validation against EODHD
    are follow-ups (belong in `feat-backtest`).

### READY_FOR_REVIEW (Shiller → EODHD adjusted-close validator — 2026-05-17)

- **`shiller_validator` — Shiller vs EODHD `GSPC.INDX` cross-validator**
  (branch `feat/shiller-validator`,
  `trading/analysis/data/sources/shiller/bin/`). Pure cross-validation
  on top of PR #1140's Shiller ingest. Consumes the derived CSV from
  `fetch_shiller_history.exe` and EODHD's cached SP500 index (default
  `GSPC.INDX` under `data/G/X/GSPC.INDX/data.csv`), resamples daily →
  monthly (last trading day per calendar month), aligns on
  first-of-month, computes signed relative drift, and emits a Markdown
  report.
  - `bin/shiller_validator_core.{ml,mli}` (library) — pure pipeline:
    `resample_daily_to_monthly` / `build_drift_rows` / `compute_stats` /
    `build_report` / `format_markdown_report` /
    `parse_shiller_derived_csv` (consumes the 6-column derived CSV
    produced by `fetch_shiller_history.exe`).
  - `bin/shiller_validator.ml` (CLI exe) — wires the library to file IO
    with flags `-shiller-csv`, `-eodhd-cache-dir`, `-index-symbol`
    (default `GSPC.INDX`), `-threshold` (default `0.005` = 0.5%),
    `-top-n` (default 10), `-out` (default
    `dev/data/shiller/validation_report.md`). Missing EODHD cache →
    graceful no-overlap report (exit 0), not exit 1.
  - `test/test_shiller_validator.ml` — 14 OUnit2 tests across
    resampling (last-bar-per-month, empty input), drift computation
    (signed rel diff, overlap-only join), stats (threshold flagging,
    empty rows), pipeline (overlap, empty overlap, top-N ordering),
    Markdown rendering (anchors, empty-overlap surface), and
    derived-CSV parsing (empty optionals, header drift, empty body).
  - **Alignment caveat surfaced in `.mli` + Markdown report:**
    Shiller's monthly price is the *monthly average of daily closing
    prices* (per his `ie_data` documentation); the validator pairs
    each Shiller month with the *last trading day* of that calendar
    month in the EODHD cache. The two definitions diverge by 5-20% in
    high-volatility months (1929-1940, 1987-10, 2008-09, 2020-02)
    even when both sources are internally consistent. Persistent
    monotone drift in recent months would be the real vendor-revision
    signal; large bidirectional drift in volatile historical months is
    structural.
  - **Probe (live, 2026-05-17):** 1865-row Shiller series ×
    GSPC.INDX cache (1927-12 → 2026-04). 1,181 months compared in
    overlap. Mean |rel_diff| = 1.94%, max |rel_diff| = 20.36%, 971
    months flagged at 0.5% threshold. Top drift months cluster in
    1929-1940 + COVID era — consistent with the
    average-vs-month-end alignment caveat above, not vendor split
    drift. No EODHD adjusted-close revision detected.
  - `dune build && dune runtest analysis/data/sources/shiller/` clean;
    `dune build @fmt` clean; 14 new validator tests + 15 existing
    Shiller-client tests all pass.
  - Sizing: ~410 LOC (`.ml` + `.mli` validator-core 234 + 90 ml + cli
    87). Tests ~250 LOC. Pinned fixtures not added (validator-core is
    pure; CLI integration exercised by live probe).

### READY_FOR_REVIEW (Kenneth French Data Library ingest — 2026-05-17)

- **`kenneth_french` data source** (branch `feat/kenneth-french-ingest`,
  `analysis/data/sources/kenneth_french/`). Tier 1 deep-history anchor
  per `memory/reference_deep_history_data_sources.md`. Free CSV download
  from Kenneth French's data library (Dartmouth/Tuck); no auth; ZIP +
  CSV format. The 5-Industry Portfolios Daily dataset covers
  **1926-07-01 → present**, daily cadence (~100 years × 5 industries ×
  2 weighting schemes). Companion authority:
  `dev/notes/deep-history-data-pointers-2026-05-16.md` §"Tier 1 — 50-100y
  deep history". Unlocks the long-horizon factor-skeleton for the
  pre-2000 synthesis path (industry × size × value × momentum) per the
  Tier 1 synthesis methodology.
  - `lib/kenneth_french_client.{ml,mli}` — pure CSV parser + URI
    constant. Output types: `daily_return = { date; industry_returns :
    (string * float option) list }`, `series = { industries;
    observations }`, `parsed = { value_weighted; equal_weighted }`. The
    parser handles the two-block structure (Value-Weighted block first,
    then Equal-Weighted) — both blocks span the same date range and use
    identical industry columns; the parser validates industry-name
    equality between blocks. YYYYMMDD dates parsed manually (8-char
    slice). Sentinel values `-99.99` / `-999.99` map to `None` per the
    file's preamble. UTF-8 BOM + CRLF line endings tolerated. Header
    drift surfaces as `Status.error_invalid_argument`.
  - `bin/french_curl_fetch.{ml,mli}` — curl-shellout HTTP fetcher
    mirroring PRs #1137 (iShares) and #1141 (Shiller). Differs from
    shiller's variant in returning the staged tempfile path instead of
    the body string, because the Kenneth French response is a binary
    ZIP that needs to be passed to `unzip` next. Prophylactic
    browser-style `User-Agent` defends against future IIS WAF changes
    on the Dartmouth server (probe 2026-05-16 confirmed 200 without it
    but we include it defensively).
  - `bin/fetch_french_history.exe` — operator CLI; two flags
    (`-dataset SLUG`, `-out PATH`) plus the fetch → unzip → parse →
    write pipeline. Currently only `5-industry-daily` is supported;
    the slug-table structure is set up so follow-up datasets
    (`49-industry-daily`, `factors-daily`, etc.) can plug in without
    breaking the contract. ZIP unpack is `Sys_unix.command "unzip -o
    -q ..."` (shell-out, no opam Zip dep). Emits a 7-column canonical
    CSV (`block,date,Cnsmr,Manuf,HiTec,Hlth,Other`) with empty cells
    for `None` options. Cache target convention
    `dev/data/kenneth_french/<dataset>-YYYYMMDD.csv` (gitignored).
  - `test/test_kenneth_french_client.ml` +
    `test/data/french_5industry_sample.csv` — pinned ~25-line fixture
    covering both blocks (4 VW rows + 4 EW rows) + the canonical
    7-line preamble + trailing copyright line. One synthetic `-99.99`
    cell on the 2020-03-16 EW row exercises the sentinel → None path.
    18 OUnit2 tests covering: block extraction, industry-order
    pinning, VW/EW first-row pinned values, covid-era deeply-negative
    real values vs sentinel mapping, source ordering, missing
    VW/EW/industry-header / empty-body / whitespace-only /
    unparseable-date / wrong-column-count / unparseable-numeric error
    paths, industry-mismatch defensive check, UTF-8 BOM tolerance,
    CRLF line-ending tolerance, URI shape.
  - **Probe (live, 2026-05-17):** `dune exec
    analysis/data/sources/kenneth_french/bin/fetch_french_history.exe
    -- -dataset 5-industry-daily -out /tmp/french-test.csv` wrote
    **VW=26212 + EW=26212 observations to /tmp/french-test.csv (VW
    first 1926-07-01, last 2026-03-31)** — exactly the 99.75 years of
    daily coverage promised by the data library. Output CSV
    well-formed; no missing-data sentinels observed in the 5-Industry
    daily set.
  - Linters green: `dune build @fmt`, `no_python_check`,
    `fn_length_linter` (longest function in lib = 22 LOC; longest in
    bin = 24 LOC), `linter_magic_numbers`, `linter_mli_coverage`,
    `nesting_linter` (2496 functions within limits).
  - Sizing: 346 LOC lib (`.ml` 249 + `.mli` 97) + 284 LOC bin
    (`fetch` 177 + `curl` 57 + `curl.mli` 50) + 285 LOC tests.
    Pinned fixture (25-line CSV) + dune/opam boilerplate excluded
    per PR-sizing rules.
  - Not consumed yet — pure data-source infrastructure under
    `analysis/`. Synthesis-path wire-up (the Tier 1 use case —
    industry × size × value × momentum skeleton for pre-2000
    backtests) is a follow-up belonging in `feat-backtest` /
    `feat-weinstein` when synthesis is in scope.
  - Out of scope (deferred): 49-Industry daily portfolios (larger
    dataset, same parser pattern); Fama-French factors (separate
    ZIP, different schema); cross-validator EODHD-vs-French
    (Shiller-validator pattern; follow-up).

### Merged (Phase 1.4 IWV scraper stack — 2026-05-16)

All four PRs of the IWV scraper stack landed in a single session per
`dev/plans/iwv-scraper-2026-05-16.md`. The stack provides the tooling
to scrape iShares IWV holdings CSVs, infer point-in-time membership
by diffing snapshots, and emit a Pinned-shape Russell 3000 universe
sexp. **Next step is operational, not feature work:** an `ops-data`
session must run the actual ~3-hour backfill against ishares.com to
populate `dev/data/ishares/iwv/*.csv` and emit
`russell-3000-2006-2026.sexp`.

- **#1112 — Phase 1.4 PR-A — `ishares_holdings_client`** — pure CSV
  parser + URI builder under
  `trading/analysis/data/sources/ishares/lib/ishares_holdings_client.{ml,mli}`.
  `parse : string -> parse_outcome Status.status_or` returns
  `Parsed snapshot` (era-agnostic; preserves source order; preserves
  non-equity rows) or `No_data_sentinel` (line-2 `-` check).
  `build_uri : as_of:Date.t -> Uri.t` constructs the verified
  `IWV_holdings` URL. 4 pinned era fixtures (quarterly 2007-09-28,
  cutover 2012-04-30, modern 2020-06-01, sentinel) + 14 OUnit2 tests.
- **#1118 — Phase 1.4 PR-B — `ishares_membership_replay`** — pure
  tenure-replay layer under
  `trading/analysis/data/sources/ishares/lib/ishares_membership_replay.{ml,mli}`.
  Forward-scan with per-ticker `absent_streak` counter; threshold
  misses close the tenure at last-observed date; re-appearance opens
  a fresh tenure. 9 OUnit2 tests pinning all hysteresis edges.
- **#1120 — Phase 1.4 PR-C — `fetch_iwv_history.exe`** — resume-safe
  + polite IWV backfill CLI under
  `trading/analysis/data/sources/ishares/bin/`. Cache layout
  `<cache_dir>/YYYY-MM-DD.csv` + `.sentinel` markers. Cadence policies
  auto / daily / monthly / quarterly; auto pins quarter-ends pre-2009,
  month-ends through 2012-04, weekdays after. Atomic-rename writes
  via `.tmp` sibling. 17 OUnit2 tests on the lib (no live HTTP in CI).
- **#1122 — Phase 1.4 PR-D — `build_iwv_universe.exe`** — completes
  the stack. Reads cached snapshots, pipes through
  `Ishares_membership_replay.replay`, emits a Pinned-shape universe
  sexp matching `broad-3000-2010-01-01.sexp`. Equity + US-location
  filter in the lib (per-backtest policy). 14 OUnit2 tests including
  schema parity check.

### In Progress / READY_FOR_REVIEW

(none — all four IWV PRs merged this session)

### Historical README (pre-merge entries below; preserved for review traceability)

- **Phase 1.4 PR-D — `build_iwv_universe.exe` (READY_FOR_REVIEW
  2026-05-16, branch `feat/iwv-build-universe`).**
  - New CLI `trading/analysis/data/sources/ishares/bin/build_iwv_universe.{ml,dune}`
    + pure helper lib `build_iwv_universe_lib.{ml,mli}` — completes the
    IWV scraper stack (PR-A → PR-B → PR-C → PR-D). Reads the cached
    snapshot directory produced by PR-C's `fetch_iwv_history.exe`,
    pipes parsed snapshots through PR-B's
    `Ishares_membership_replay.replay`, and emits a point-in-time
    universe sexp matching the existing `broad-3000-2010-01-01.sexp`
    shape (PR #1103).
  - CLI flags: `--cache-root`, `--output`, `--start`, `--end`, `--as-of`,
    `--threshold-misses`. Defaults: `--start 2006-09-29`, `--end today`,
    `--as-of = --end`, `--threshold-misses 3`. All knobs routed through
    the lib's `run` entry point — no magic numbers.
  - Equity + US-location filter applied in the lib (per plan §2.3.3,
    NOT in the replay layer), exposed as `filter_config` so per-backtest
    policy can vary. Default drops `Asset Class != Equity` (futures hedges,
    cash) and `Location != United States` (pre-2012 cross-listings).
  - Sample fixture: 5 hand-curated snapshots × 9 tickers under
    `test/data/sample_history/2007-09-28.csv` through `2020-06-01.csv`.
    Covers: always-present (AAPL/MSFT/JNJ/IBM), single-miss survival
    (KODK absent in 1 of 5 → tenure stays open with threshold=3),
    confirmed removal via 3 misses (LEH only in 2007 → closed by snap 4,
    excluded from output), late-entry (TSLA/FB first seen 2012), futures
    filter (ESM6 dropped before replay).
  - 14 OUnit2 tests pass: cache-entry scanning (window filter; missing
    dir error), load_and_filter (default filter drops ESM6 → 7 equity
    tickers; no-filter keeps 8; full-window loads all 5 snapshots in
    ascending date order), build_universe (7 members at as_of=2020-06-01
    with full sexp shape pinned; mid-window pi-filter excludes pre-2012
    arrivals; threshold=1 closes KODK and re-opens with new
    sector_at_first), write_outcome_to_file (header comment + sexp body;
    sexp roundtrips via Sexp.of_string), run end-to-end pipeline,
    schema parity check vs `broad-3000-2010-01-01.sexp`.
  - Does NOT generate the actual `russell-3000-2006-2026.sexp` fixture —
    that requires running the full ~3 hour scrape against iShares;
    follow-up ops session ships the artifact. This PR ships the TOOL.
  - Linters green: `dune build @fmt`, `no_python_check`,
    `fn_length_linter` (all functions ≤ 25 LOC). 386 source LOC
    (`.ml` + `.mli` 86+185+115); 408 test LOC. Sample CSV fixtures
    (5 files, ~6 KB) excluded per PR-sizing rules. Plan:
    `dev/plans/iwv-scraper-2026-05-16.md` §PR-D.

- **Phase 1.4 PR-C — `fetch_iwv_history.exe` (READY_FOR_REVIEW
  2026-05-16, branch `feat/iwv-fetch-history`).**
  - New CLI `trading/analysis/data/sources/ishares/bin/fetch_iwv_history.{ml,dune}`
    + pure helper lib `fetch_iwv_history_lib.{ml,mli}`. Backfills the
    on-disk cache of iShares IWV holdings CSVs across a date window;
    resume-safe (skips already-cached + sentinel dates), polite (2 s
    default spacing), and `--dry-run`-capable.
  - Cache layout: `<cache_dir>/YYYY-MM-DD.csv` for data responses,
    `<cache_dir>/YYYY-MM-DD.sentinel` (one-byte marker) for the iShares
    no-data template. Atomic-rename writes via `.tmp` sibling guard
    against half-cached CSVs.
  - Cadence policies: `auto` (quarterly pre-2009 → monthly through
    2012-04-29 → weekly weekdays from 2012-04-30 per the Phase 1.4 URL
    probe), `daily`, `monthly`, `quarterly`. Era cutovers + polite-
    sleep default are named constants — no magic numbers.
  - 17 OUnit2 tests on the lib: cadence parsing (case/whitespace
    tolerance + reject unknown), enumeration across all four policies
    (daily skips weekends; monthly picks month-ends; quarterly picks
    Mar/Jun/Sep/Dec ends; auto handles the 2012-04-30 cutover and
    the quarterly→monthly→daily era transitions), plan classification
    over a mixed cache (cached / sentinel / fetch), zero-byte-CSV
    refetch fallback, no-resume mode, format_plan_summary, sentinel
    roundtrip, write_csv_body roundtrip, cache-dir mkdir_p.
  - No live HTTP tests (would hit ishares.com — rate-limit / flaky);
    hand-tested via `dry-run`. Linters green: `dune build @fmt`,
    `no_python_check`, `fn_length_linter`, `linter_magic_numbers`.
    ~450 LOC across `.ml` + `.mli` + `test.ml` (within PR-sizing cap).
    Plan: `dev/plans/iwv-scraper-2026-05-16.md` §PR-C.

- **Phase 1.4 PR-B — `ishares_membership_replay` (READY_FOR_REVIEW
  2026-05-16, branch `feat/iwv-membership-replay`).**
  - New module `trading/analysis/data/sources/ishares/lib/ishares_membership_replay.{ml,mli}`
    — pure tenure-replay layer. Consumes the forward-ordered
    `(Date.t * Ishares_holdings_client.snapshot)` stream from PR-A and
    emits one `tenure_record` per `(ticker)` observed.
  - `replay : ?index:string -> threshold_consecutive_misses:int -> _ list -> tenure_record list`.
    `tenure_record = { ticker; first_seen; last_seen; sector_at_first;
    index }`. Default `index = "IWV"`; the `threshold_consecutive_misses`
    knob defaults to 3 in callers (per plan §2.3.2) but is required-named
    in the lib to keep the policy explicit.
  - Algorithm: forward scan with a per-ticker `absent_streak` counter;
    threshold misses close the tenure at the last-observed date, and
    re-appearance opens a fresh tenure. Un-tickered escrow rows
    (`ticker = "-"`) are dropped; other vendor-specific filters
    (Asset Class, location) are intentionally deferred to the
    universe-builder CLI (PR-D) so per-backtest policy varies cleanly.
  - 9 OUnit2 tests pass: single snapshot, 2-snapshot overlap,
    single-miss-below-threshold preservation, 3-consecutive-miss
    closure-at-last-seen, era-mixing `sector_at_first` pinning,
    `threshold=1` collapse + re-open, un-tickered drop, empty input,
    custom `?index` plumbing.
  - Linters green: `dune build @fmt`, `no_python_check`,
    `fn_length_linter`. ~490 LOC across `.ml` + `.mli` + `test.ml`
    (under PR-sizing cap; status / plan / fixtures don't count). Plan:
    `dev/plans/iwv-scraper-2026-05-16.md` §PR-B.

- **Phase 1.4 PR-A — `ishares_holdings_client` (READY_FOR_REVIEW
  2026-05-16, branch `feat/iwv-holdings-client`).**
  - New module `trading/analysis/data/sources/ishares/lib/ishares_holdings_client.{ml,mli}`
    — pure CSV parser + URI builder. No HTTP, no Async; live fetch
    deferred to PR-C.
  - `parse : string -> parse_outcome Status.status_or` returns
    `Parsed snapshot` (era-agnostic; preserves source order; preserves
    non-equity rows) or `No_data_sentinel` (line-2 `-` check per Phase
    1.4 URL probe). Fails loudly on header drift, missing header,
    unparseable as-of, or wrong column count.
  - `build_uri : as_of:Date.t -> Uri.t` constructs the verified
    `IWV_holdings` URL with zero-padded YYYYMMDD `asOfDate`.
  - 4 pinned era fixtures under `test/data/` (quarterly 2007-09-28,
    cutover 2012-04-30, modern 2020-06-01, sentinel) — each truncated
    to 9 rows + provenance header (commit small samples per
    `dev/plans/iwv-scraper-2026-05-16.md` §6 risk #5).
  - 14 OUnit2 tests pass: per-era schema, sector quirks (empty vs
    populated), non-equity preservation, source-order preservation
    (descending in 2020 fixture), sentinel detection, three structural
    error paths, URI shape.
  - Linters green: `dune build @fmt`, `nesting_linter` (after
    refactoring three offenders), `no_python_check`, `fn_length_linter`.
  - ~540 LOC across `.ml` + `.mli` + `test.ml` (at PR-sizing cap;
    fixtures don't count). Plan: `dev/plans/iwv-scraper-2026-05-16.md`
    §PR-A.

- **[x] Phase 3 — `Daily_price.active_through` field**
  (`dev/notes/historical-universe-status-2026-05-13.md` §2 action item 1;
  original 2026-04-30 design phase 3).
  - Adds `active_through : Date.t option` to `Types.Daily_price.t`
    (`trading/analysis/data/types/lib/daily_price.{ml,mli}`) — typed
    delisted-date marker; default `None` = "still trading / unknown".
  - CSV round-trip (`trading/analysis/data/storage/csv/lib/{parser,csv_storage}.ml`):
    reader accepts both 7-column (legacy → `None`) and 8-column input;
    writer always emits the new column, empty cell when `None`.
  - EODHD `/api/eod` parser leaves `active_through = None` (the bar
    response carries no delisting marker — separate enrichment pass
    would attach it).
  - `Snapshot_bar_views` daily-price assembly preserves the field
    (snapshot has no delisting source today → `None`).
  - Mechanical update of 127 `Types.Daily_price.t` record literals
    across 74 files (test helpers + builders) to thread
    `active_through = None`.
  - Tests: 4 new unit tests in `analysis/data/types/test/test_daily_price.ml`
    (helper defaults to `None`, threads explicit dates, equality
    respects the field); 5 new round-trip tests in
    `analysis/data/storage/csv/test/` (both schemas + populated /
    unpopulated active_through). `dune runtest analysis/data/`,
    `dune runtest trading/backtest/`, `dune runtest analysis/weinstein/`,
    `dune runtest trading/weinstein/` all green — no golden drift.
  - A1 (qc-structural): touches a base type, will FLAG. Mitigation:
    change is strategy-agnostic broker-data-side; default `None` keeps
    every existing CSV / fixture loading unchanged → goldens bit-equal.
  - Natural follow-on: **Phase 5 — screener point-in-time filter**
    (`membership_at` callback in `Screener.screen` keyed on
    `active_through`). Highest-leverage gain once this lands.

### Pending

- **Phase 1.4 — Russell 3000 via IWV scrape (PRIMARY PATH) — TOOLING
  COMPLETE 2026-05-16.** URL pattern verified PR #1108; plan landed
  PR #1109 (`dev/plans/iwv-scraper-2026-05-16.md`, 4-PR stack); all
  four PRs merged this session:
  - **[x] PR-A `ishares_holdings_client`** — MERGED 2026-05-16 (#1112).
  - **[x] PR-B `ishares_membership_replay`** — MERGED 2026-05-16 (#1118).
  - **[x] PR-C `fetch_iwv_history.exe`** — MERGED 2026-05-16 (#1120).
  - **[x] PR-D `build_iwv_universe.exe`** — MERGED 2026-05-16 (#1122).
  Tooling shipped; **next action is operational**, not feature work.
  An `ops-data` session must run the ~3-hour backfill against
  ishares.com:
    1. `dune exec analysis/data/sources/ishares/bin/fetch_iwv_history.exe --
       --cache-dir dev/data/ishares/iwv --start 2006-09-29
       --end <today> --cadence auto --polite-spacing 2.0`
    2. `dune exec analysis/data/sources/ishares/bin/build_iwv_universe.exe --
       --cache-root dev/data/ishares/iwv
       --output trading/test_data/goldens-russell-3000-historical/russell-3000-2006-2026.sexp`
  No vendor signup; Linux/Mac OCaml native; zero marginal cost.
- **Phase 1.3 — Survivorship-correct re-pin** — deferred until 1.4
  lands (no longer downstream of the parked 1.1).
- **Phase 1.5 — fja05680 SP500 1996-1999 static seed** — deferred
  per the broader-first pivot.
- **Phase 5 — screener point-in-time filter** — independent of
  Phase 1 source; can run in parallel (~250-400 LOC per design
  note §4).

- **Phase 1.1 — PARKED** (SP500 PI via EODHD Fundamentals; failed
  verification PR #1106). Not actively scheduled; would require a
  tier upgrade to revive.

### Detail (kept for reference; all entries below are MERGED on main)

#### Phase F.1 — deprecation marker on `Bar_panels.t` (MERGED as #793)

Documents the retirement trajectory in `bar_panels.mli`'s top-level
docstring, naming the two follow-up sub-deliverables (F.2 default-flip +
F.3 deletion). No `[@@deprecated]` attribute (would warn at every
existing call site and break `-warn-error`). Runtime unchanged. PR diff
~25 LOC. Plan: `dev/plans/daily-snapshot-streaming-2026-04-27.md`
§Phasing Phase F (F.2/F.3 detail in
`dev/plans/snapshot-engine-phase-f-2026-05-03.md`).

#### Phase E — validation + tier-4 spike (MERGED as #791)

Captures empirical validation against the Phase A.1 / B / C / D stack;
ships entirely as documentation under
`dev/experiments/m5-3-phase-e-validation/`. Key findings: (F1) end-to-end
CSV ≡ snapshot bit-equality on the `parity-7sym` fixture; (F2) Phase B
writer was O(N²) per symbol — *now fixed by #792*; (F3) tier-4 RSS is
bounded by LRU cache cap (`max_cache_mb`), not corpus size — actual peak
50–200 MB depending on cache config, ~50× under the Bar_panels-fully-
loaded baseline. Phase F unblocked from a correctness standpoint
post-#792.

#### Phase B writer perf fix (MERGED as #792)

Converted `_ema_at` / `_sma_at` / `_atr_at` / `_rsi_at` / `_weekly_prefix`
in `pipeline.ml` from prefix-rebuild-from-bar-0 (O(N²) per symbol) to
incremental updaters mirroring
`analysis/technical/indicators/{ema,sma,atr,rsi}_kernel.ml`. Drops
per-symbol cost from ~80 s on AAPL 30y to ~5 s, restoring the plan's
"~5 min wall" target on the full sp500 corpus. Unblocks V1 (sp500 5y
full-universe parity follow-up).

#### Phase D — simulator wire-in (MERGED as #790)

Wires `Daily_panels.t` runtime into the simulator's per-tick OHLCV reads
behind `--snapshot-mode --snapshot-dir <path>` feature flag. Default
mode (no flag) byte-identical to pre-PR behaviour. Adds
`Market_data_adapter.create_with_callbacks`, `Backtest.Snapshot_bar_source`
shim, `Backtest.Bar_data_source` selector, CLI flag plumbing through
`Panel_runner.run` / `Runner.run_backtest` / `backtest_runner.exe`. New
`test_snapshot_mode_parity.ml` pins per-call bit-equality. Strategy's
bar reads via `Bar_panels.t` unchanged — retirement is Phase F.

#### Phase A.1 — OHLCV columns (MERGED as #786)

Extends `Snapshot_schema.field` with `Open` / `High` / `Low` / `Close`
/ `Volume` / `Adjusted_close` appended after the original 7 indicator
scalars. Schema hash necessarily changes (content-addressable by
design); pre-existing on-disk snapshots become unreadable under the new
default and the manifest's `schema_hash` gate fires loudly.

#### Phase C — runtime layer (MERGED as #782)

Adds `weinstein.snapshot_runtime` library under
`trading/analysis/weinstein/snapshot_runtime/` with `Daily_panels.t`
(opaque cache handle wrapping per-symbol snapshot dirs; LRU eviction;
`max_cache_mb` budget) and `Snapshot_callbacks.t` (thin field-accessor
shim with `read_field` / `read_field_history` closures).

#### Phase B — offline pipeline (MERGED as #781)

Adds `weinstein.snapshot_pipeline` library
(`Pipeline.build_for_symbol`, `Snapshot_manifest`, `Snapshot_verifier`)
+ `build_snapshots.exe` CLI. Reuses validated weinstein analysers
(`Stage.classify`, `Rs.analyze`, `Macro.analyze`) on per-symbol weekly
aggregates. Manifest schema-hash drives incremental rebuild.

## Next Steps

**Follow-up (#3388):** the monthly re-key is per window (2026-10-30); the
next monthly build re-pins `pit-v12-monthly/composition.md5` (`REPIN=1`). The paired 26y read
(`dev/experiments/twin-dedupe-26y-2026-10-29/chain.sh launch`) runs after
merge.

Synth-v1 (#755) + Synth-v2 (#775) + Synth-v3 (#1028) all MERGED.
EODHD multi-market expansion MERGED (#772). M5.3 Phase F retirement
COMPLETE. 15y memory-cliff fixes MERGED (#988/#992/#993 + #1024).
broad-3000-2010-01-01 cohort MERGED (#1103, sectors.csv proxy).
**Phase 1.4 IWV scraper stack: ALL 4 PRs MERGED 2026-05-16
(#1112 / #1118 / #1120 / #1122).**

**2026-05-16 Option B pivot:** Phase 1 work is sourced from DIY
iShares IWV scrape (primary, 2006-present Russell 3000) with
fja05680 1996-1999 SP500 tail deferred. EODHD Fundamentals
parked after verification FAIL (PR #1106). Norgate retired. See
`dev/notes/vendor-comparison-historical-universe-2026-05-16.md`.

1. **Phase 1.4 — run the actual IWV scrape (ops-data, ~3-hour
   wall-clock).** Tooling complete; data is not. Dispatch `ops-data`
   to run `fetch_iwv_history.exe` over 2006-09-29 → today against
   ishares.com (polite 2s spacing), then `build_iwv_universe.exe`
   over the cache to emit
   `trading/test_data/goldens-russell-3000-historical/russell-3000-2006-2026.sexp`.
   See `dev/notes/next-session-priorities-2026-05-17.md` §P0a for
   the exact commands.
2. **Phase 1.3 re-pin** — gated on (1). Re-pin
   `goldens-sp500-historical/sp500-2010-2026.sexp` baseline on the
   IWV-derived cohort. The new cohort is wider than SP500 (Russell
   3000) so the baseline numbers will differ; this needs fresh
   sign-off, not a like-for-like comparison against the current
   510-symbol baseline. Owner: `feat-backtest` (re-pin) + `ops-data`
   (run the actual sweep).
3. **Phase 5 — screener point-in-time filter** — MERGED 2026-05-14
   (PR #1089). The `membership_at` callback is wired into
   `Screener.screen` and is opt-in via `enable_pi_filter`. No further
   feat-data work remains on this item.
4. Optional follow-ups (non-blocking):
   - Strategy-side smoke test on a Synth-v3 universe (Sharpe/MaxDD) —
     belongs in `feat-backtest`, not feat-data.
   - Real-cross-section calibration of Synth-v3 β / idio params from
     EODHD history (defaults are hand-set in #1028).
   - fja05680 1996-1999 SP500 tail seed (deferred; per
     `memory/project_strategic_pivot_broader_first.md` the
     broader-first pivot prioritizes universe breadth over deeper
     history).

## CRSP / Sharadar defer
- **CRSP / WRDS**: institutional-only ($5k+/yr). Only viable for
  100-year NYSE data (1925+). Skip until M7.1 ML training shows
  scale matters.
- **Sharadar via Nasdaq Data Link**: $150–$300/mo personal tier;
  SP500 changes since 1957. The only credible >30y step-up for
  non-institutional pricing. Deferred until 20y horizon (post Phase
  1.4 IWV scrape) proves out. See vendor-comparison-historical-universe
  doc §Option 4.

## Out of scope

- 100yr NYSE data via CRSP (deferred).
- Synth-v4 GARCH+jumps (deferred).
- GAN/VAE deep-learning synth (skipped).
- Real-time intraday data (we trade weekly).
- Fundamentals (earnings, ratios) — current strategy is pure technical.
