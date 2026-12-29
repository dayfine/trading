---
name: project-live-rule-universe
description: "USER 12-26: build month-end backtest universe lists with the live picks rules ($5, $1M ADV, no size cap, no REIT/preferred), 2000-2026; becomes the new baseline if data checks pass, whichever way the return moves"
metadata:
  type: project
---

User approved 2026-12-26: replace the yearly top-3000 lists in the record backtest with month-end lists from the live builder (`build_eligible_universe_runner.exe`: close >= $5, average dollar volume >= $1M, REITs and preferreds excluded, no top-N). Stage 1 is a short 2025-06 to 2026-06 diagnostic (is AXTI bought, and if not what blocks it); stage 2 is the 26-year K=5 run against the current record.

**Why:** the backtest should test what is traded. The May 31 yearly lists miss a name whose run falls between two rebuilds: AXTI is on the 2024 list, off 2025, on 2026; live rules first admit it on Friday 2025-10-03.

**How to apply:** this is a fidelity change, decided before the run: adopt if the data checks pass, not if the return is higher. It is not a return lever; the monthly top-3000 refresh was INCONCLUSIVE ([[project_floor_and_refresh_screens]]). Never add AXTI by hand (hindsight). Related: [[project-universe-depth-audit]], [[project_pit_universe_migration]].

**Stage 1 result (2026-12-26, local, June 2025 - June 2026, one seed, wiring check only, NOT a return measurement):**
the live-rule lists work in `universe_schedule`, and AXTI is still never bought. With AXTI forced onto every weekly
list (hindsight), trades.csv is byte-identical, so the list was not the only blocker. Stage 2 began (our rule) late June
2025; four top-N-eligible Fridays then ranked 46-272 against the cap of 20. The 5.8x-volume week of 08-22 failed
Stage_setup at 8 weeks in Stage 2 (limit 4). From 10-03 (first live-eligible Friday) best rank was 37 (10-31). At 12 of
13 capped Fridays it also had No_structural_stop; the one buyable week (2026-02-06) ranked 461.
Live-rule vs yearly list overlap: a third of live-rule names are not on the yearly list by May 2026.
The current live-size baseline has a $100k entry dollar-volume floor, not $1M (later override wins).
**How to apply:** do not sell the live-rule universe as the AXTI fix; its case is matching live. Related levers were
already tested: [[project_gate_before_cap_run]] (HARM), [[project_floor_after_breakout_pattern]].
Stage 2 lists: `/Users/difan/Projects/trading-1/.sweep-output/live-rule-universe/`.

**Stage 2 list checks (2026-12-26 night): first 319 lists must be rebuilt.**
- The $1M gate used close x volume with volume restated for later splits (look-ahead, the #3136 class; the top-3000 builder already has `--true-dollar-volume`). Rough count of listed names under $1M in true dollars: 180 of 2,945 (2000-06), 64 of 3,348 (2008-06), 41 of 3,717 (2015-06). Names wrongly left out are not counted. Builder flag in progress on `feat/eligible-universe-true-dollars`.
- The store labels some foreign and futures series as NYSE common stock (HSBA pence, SBER, CELSIA, ISA, HUB at 30,049, GC = gold at 1,647). Nearly all are in pit-v13 too, so the CURRENT RECORD trades some: 7-12 of ~600 trades per seed on asr-REF k0-k4, -0.1 % to +5 % of summed trade P&L. Displacement effect unmeasured.
- Rough detector: liquid months missing at least one US session, >= 10 % of months over >= 24 months: 481 names, 441 in pit-v13. It over-flags thin OTC ADRs, so it needs a second test before anything is dropped. The store strips US holidays, so holiday bars do not detect them.
- **Split files were stale (fixed 2026-12-27):** store `splits.csv` dated from 2026-10-06 / 11-23 while bars ran to December, so true-dollar scoring dropped e.g. SNDK (8:1, 2026-11-20). Added 86 rows dated >= 2026-10-01 only (list and backups in `.sweep-output/live-rule-universe/splits-added.txt`, `splits-backup-2026-12-27/`). Older splits and all dividends were NOT refreshed: the vendor has rewritten history (ACH is a reused ticker; 95 of the first 1,500 names have restated dividends). Refresh splits before any later true-dollar list build; `fetch_corporate_actions.exe -parallel 3 -sleep-ms 400` avoids 429s (parallel 6 / 100 ms does not).
- Twin scan of the first lists: 641 confirmed pairs share at least one live list; per-list twin drops are needed after the rebuild (reuse `build_monthly_universe_warehouse.sh` twinscan phase). Builder flag PR: #3910.
- **Foreign-series rule found (2026-12-27), replaces the 481-name flag** (that flag also caught thin real US names). ~200 store tickers carry a foreign listing's bars, often under a ticker a delisted US company used earlier (PBG 2006-12, DTY = London, KDH = Vietnam, NIND = Kuwait), so drop by NAME AND YEARS, not whole name. Test: a year with >= 4 separate missing US trading days in liquid months, >= 50 % the same dates as an unrelated name (not twin / same issuer). >= 2 matched years = 206 names. Per-year scores are bimodal. Tests that do NOT work: vendor listing currency/country (all USD/USA), bars on US holidays (vendor strips them). Known miss: GC (gold future) matches one year only.
- Exposure in the current record under this rule: 3-7 of ~600 trades per seed, -0.1 % to +4.3 % of summed trade P&L (SK 2010 is most of it). Files: `.sweep-output/live-rule-universe/foreign-test/{yrmatch,foreign2}.txt`, awk scripts beside them.
- #3910 merged 2026-12-27 (`19749395`); lists rebuilt with `-true-dollar-volume` into `lists-td/`.

**Final lists and kit (2026-12-27, supersedes the counts above):** `lists-v2/`, 318 used (1999-12-31 .. 2026-05-31), LR union 12,193 (`lists-clean/` and R2 `live-rule-lists-2026-12-27` still hold twins; do not use). Kit PR #3911, `dev/experiments/live-rule-universe-2026-12-27/`, both arms on one new warehouse `live-rule-13158` (R2, with `corpact-2026-12-27`, `data-20261227`, `live-rule-lists-2026-12-27b`).
- Dropped (names / list entries): foreign 207 / 19,177; twins 86,879 distinct entries (84,384 + 2,495 in a second pass after review: per-list match on the last 20 shared returns, `twin-pairs.txt` in the kit, chain aborts on a hit; AZN is an off-exchange series, AZN_old the NYSE one; warrants carrying the common's volume remain); scale flicker 115 / 872; placeholder price 19 / 364; GC 1 / 297; test tickers 5 / 119; BASFY + SYNI 394.
- No dollar-volume or one-off-high junk rule: later reverse splits inflate old values, so such a rule is look-ahead.
- No sector cap acts in the backtest: `max_unknown_sector_positions` and `max_sector_concentration` are declared but nothing reads them; `max_sector_exposure_pct` is off. A blank sector is just Neutral.
- 48-65 of ~700 placed longs per seed in the record are in names the live rules would not have offered.
- My addition, not the user's: the bar walk fails the data check if defective trades hold >= 5 % of summed |w| in any LR seed.

**Launched 2026-12-27 04:27 PT:** five cloud seeds on kit `8eb345220`, publishing to `results/live-rule-universe-k{0..4}`. k0, k1, k4 published. k2 and k3 were refused `add_repo` and never published; both rerun 2026-12-27 15:10 PT with trading-results attached at launch (push check OK), due 20:00-22:00 PT. Never ask the user for this (see [[feedback-cloud-runs-never-wait-on-user]]). Session links are in `dev/notes/next-session-priorities-2026-12-27.md`. Cloud task creation is refused while the launching session is on Remote Control, and turning it back on needs Claude in front on the Mac.

2026-12-27 07:15 PT check: REF k2 = 572.09 % with max drawdown 25.65 %, vs 31.25 % at the same return in the index-prior-stage control (older warehouse v13pit-12710 vs live-rule-13158). REF k4 = 566.9 % vs 634.7 %. REF is not expected to reproduce older cells (PREREG), but find which bars moved k2's drawdown when its equity curve publishes, as part of the data checks.

**Control mismatch vs the index-prior-stage A/B (checked 2026-12-27):** REF specs are identical apart from comment, name and description, and #3903 (sector slope band) is inert for the record config (no `stage_config` override). REF old -> new, return / DD: k0 1157/43.8 -> 984/35.5, k1 865/37.7 -> 904/37.7, k2 572/31.3 -> 572/25.7, k3 495/28.8 -> 509/29.1, k4 635/25.4 -> 567/25.5. Leading suspect is data (new warehouse, bar store, corporate actions); not proven. Diff trades.csv per seed once k* publish.

**RESULT (2026-12-28, PR #3919): data checks PASS, narrowly, so LR becomes the baseline (separate PR, not yet made).**
- Defective trades (VTIQ 2020 all seeds, LACO 2020 in three) hold 3.76-4.07 % of summed |w| vs the 5 % line. Second blind read also passes; pooling every doubt of both reads puts k4 at 5.25 %. Files on a wrong constant price scale (24-38 trades) are not covered by the rule; counting them fails every seed.
- Returns within path noise: REF/LR % 984/595, 904/657, 572/638, 509/475, 567/549, median -0.070 log. SPY total return +706 %: all five LR and three of five REF seeds end below it.
- The cells ran with `index_prior_stage_from_bars` off and all hold MMYT 2023-10-06, so they cannot pin main: rerun LR on current defaults and repeat the bar walk, or pin false. Route is the user's choice.
- k2/k3 published 2026-12-27 evening after the rerun with trading-results attached.

**RERUN on current defaults (2026-12-28, PR #3929, kit `live-rule-rerun-2026-12-28`, build `59cbe3c51`): data checks PASS, so LR becomes the baseline (user: "Rerun, then switch"; switch MERGED 2026-12-28, #3930 `afdefa549`; specs in `dev/experiments/record-live-rule-2026-12-28/`).**
- Defective trades (VTIQ 2020 all seeds, LACO 2020 in k1/k2/k4, GRA 2015 in k3/k4) hold 3.81/4.15/4.12/4.16/4.30 % of summed |w| vs 5 %. With uncertain trades 4.62 % at most (MRUS cleared in review by the company's SC 14D9/A). Wrong-constant-scale files still fail every seed if counted (7.5-8.2 %); OGZPY 2004 as a defect would too, and it is clean (bars and applied factor both 2.5; the earlier 10-share ratio and date are unsourced).
- Return k0-k4 513/536/574/431/551 %, max DD 30-35 %; median -0.098 log vs the flag-off cells, all MMYT 2023-10-06 not bought. SPY total return +701 %: every seed below it.
- New seed band for pre-registrations: 1.67-1.91 log, median 1.85, SD 0.09. The old record's quoted +859 % median is not comparable ($1M start, other floors, lists and data stage).
- Left after the switch: capture-section reference list from LR's warehouse, forward-track decision, list-fault rules (#3239).

**Forward track on LR started 2026-12-28 (#3935)**, see [[project-trade-and-improve-decision]].
