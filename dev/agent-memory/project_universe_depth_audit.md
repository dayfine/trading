---
name: project-universe-depth-audit
description: "Universe depth: rerun on repaired pit-v13 (#3751, 11-29) U4 vs S3 INCONCLUSIVE median +0.125 3/5; picks stay top-3000; depth displaces (cap before stop gate)"
metadata:
  node_type: memory
  type: project
  originSessionId: 4d3e3170-bdbe-449b-b0b1-b2b366fa3e92
  modified: 2026-11-23T19:58:41.242Z
---

User 11-23 (after NAV-scale read, #3704): "expand the universe (the limit is fidelity?), with no structural floor etc".

Audit (feat-data agent, scratch `scratchpad/universe-depth/` of session 4d3e3170, not committed):
- Store pool eligible per anchor year is only 4.8–5.7k names, so top-5000 does not exist pre-2005 and rank 5000 ≈ $0 later.
- Joint store+EODHD bulk ranking (3 dates per anchor): rank 5000 ADV $0.11–0.43M, rank 6000 $0.03–0.13M. Names ≥ $1M ADV: 3.3–4.2k/yr, so top-4000 ≈ "everything the $1M floor admits".
- **Current top-3000 lists have holes:** 99–262 names/yr missing from the store (32–100 major-exchange commons, e.g. WFT 2008, RDS-B, CDAY, DSW).
- Defect rate (any hard defect): ranks 1–3000 0.7 %, 3001–4000 2.4 %, 4001–5000 33 % (dead / sub-penny / zero-volume, not vendor corruption). CMRE ×5.1 and BFH ×4.0 (run entry vs local raw close) are a store-vs-warehouse disagreement (#3705), NOT explained by their later reverse splits: 45 of 47 later-reverse-split pairs enter at ~1× raw.
- Fetch cost: ~3k names to top-4000 (~9k calls), 5–6k to top-5000, 9–10k to top-6000; `symbol_types.sexp` (May) must be refreshed first (1,836 missing names absent from it). EODHD delisted bars patchy.

Structural-stop prior: `require_structural_stop false` = old hybrid (4 % fallback stops, 26y +133 %/DD 55 % vs +624 %/31 %); spine item 5, not promotable. User still wants the arm.

**How to apply:** fetch to top-4000 first (also fixes top-3000 holes), rebuild PIT lists + warehouse, then pre-register S/U/N/UN at $100k live-size K=5. Related: [[project-nav-scale-participation]], [[project-trait-y-low-price]], [[project-warehouse-vintage-coverage]].

**11-23 done (uncommitted):** fetched 2,683 major + 1,649 OTC/PINK-now names (~19.7k calls; store 16,203 symbols; symbol_types merged 58,341). pit-v13 lists top-{3000,4000}-{1998..2026} at `trading/test_data/backtest_scenarios/pit-v13/composition/` (untracked), built with `--true-dollar-volume`, NOT twin-aliased. v13 top-3000 adds 156–717 names/yr vs v12 (30–65 % now OTC/PINK = fallen names). Open before use: (1) twin scans/alias dedupe; (2) v12 vs v13 ranking basis differs (true-dollar) — confound for an S-on-v12 comparison; (3) 4 junk ADV names left (DNGFF, HLAN, MDFI, SYNI); 12 quarantined in scratch v3/quarantine.

**Gotcha (11-24):** the 11-23 re-fetch overwrote the SGP_old1 store edit (tail cut at 2009-11-03; v12/v13 warehouse preflight requires it). Re-applied locally 11-24; R2 `data-20261123` still lacks it (cloud build patched its copy; preflight aborts loudly). Any bulk re-fetch must re-apply store edits.

11-24 04:31 PT: run launched. #3712 (v13 aliased lists, warehouse v13pit-12710) and #3714 (kit) merged; SC_SHA ca42b914. Five one-shot cloud routines, one per seed, connectors cleared: k0 trig_01VUk3ET12yguXyPK7Bjt5Xf, k1 trig_01UhCPCUrCBCbWimAwTTpGuV, k2 trig_0138yboRKSBzTyBXqjNiRgAr, k3 trig_01PkWoenfJ9BubbM4GtKecX2, k4 trig_01Wimqdw5NiqoECxp6L5YfGM. ~13–15 h each (PAR 1). Each pushes public results to branch results/universe-depth-kK (no PR); dispatcher collects, then results-analyst + qc-results. Follow-up #3713 (v13 twin-check dune rule).
11-24 05:12 PT: k0/k1/k3 stopped at setup (no dockerd; k0's dockerd start refused by classifier; brief said stop if docker info fails). Relaunched as -r2: k0 trig_01UN6m3VP6Fbuf9MjPJu1eVD, k1 trig_01XWnBM62sMYEeJkedfXsbA6, k3 trig_012m5scHcBbRAnUxCMjQXB5Y (13:15Z). k2/k4 original sessions running (started dockerd themselves). Cloud lesson: dockerd is NOT running at session start despite howto line 26; briefs must say to start it.

**2026-11-24 progress:** all five tripwires MATCHED (md5 f7746eb8…, 563 lines). k0 and k3 aborted once on the v13 warehouse pull (the last ~1,870 files missing, most likely proxy throttling with 5 concurrent pulls); a plain relaunch resumed and passed. Retry fix: #3717. Full cells started 15:16–15:52Z, and the runs should be DONE at about 01:00–04:00Z on 11-25.

**Addendum #3719 (merged 11-24, written blind, decided with the user via grill-me):**
- A U4 PASS also needs a trace: deep-band round trips make up at least half of Δ on at least 3 positive seeds, plus a walk of the top 5 names.
- A defect among the top 5 caps U4 at INCONCLUSIVE and triggers a rerun of the affected seeds.
- The confirmation is two fresh starts, 2009-03 and 2017-01, K=5 each, and both must pass.
- An N3 PASS leads only to a book check, then possibly a pre-registered 30-week-MA fallback arm.

**2026-11-25 READ (PR #3721, RESULTS.md): all three reads INVALID.** V6 DIFFER on 15/15 pairs: the v13 lists re-admitted rename twins (GLPG/LKFT in every S3 cell; CMD/CMN, KONA/KONAQ, NCS/CNR_old2 in U4; EURN/CMBT in UN4). 439 of 512 v12 top-3000 twin-drop rows have both legs back in v13; the 11-23 fetch also brought new aliases (LKFT, KONA, NCS). `pit_twin_cooccur_check.sh` compares a list only with its own drops file, so it can't catch either class (extend #3713 with a cross-vintage check).
Shapes (not verdicts): U4−S3 median +0.045 (3/5), noise-sized; K=5 power about 0.68 at +0.3 log. N3−S3 median −1.09 (0/5), DD +16 pp; 87 % of N3 entries use Buffer_fallback, cash binds every Friday, tail entries crowded out. UN4−U4 −2.10 (0/5); depth × fallback interaction −0.78. S3 v13 vs P-100k v12 −0.26 (confounded).
Status: picks stay on top-3000; v13 lists blocked for any measured run until the twin dedupe is repaired. Decision parked for the user: repair lists then rerun S3+U4 only (recommended) / all 20 / stop.

**2026-11-27 list repair + rerun prep.** User chose rerun S3+U4 only (11-25, 13:00 PT). The live picks never used the PIT lists: weekly.sh screens every US stock above $5 / $1M ADV (live-size: $100k), so this question is backtest-only.
- #3727 re-applied the v12 drops, scanned for new aliases (2,025 rows) and added a cross-vintage twin check.
- #3734 restored top-3000 ⊂ top-4000. #3727 had broken nesting in 71 name-years; qc-results caught it on rerun kit #3732. composition.md5 is now 140ae53e; unions S3 9,583, U4 12,221.
- #3735, ADV mis-scaling extent: the per-split restatement rule in `dollar_volume_basis.ml` mis-scales mixed files (120 in v12, 179 in v13; PPHM 2004 7×, CISS rank 6 in v12 top-1000-2024).
  - Whole lists: CONTAINED, 0.16–0.22 % of cells change band, per-file worst case ≤1.21 %.
  - The 3001–4000 band (the U4 estimand) is NOT contained: ≤1.44 % under the vote, worst year 2.48 %, 3.65 % at the corner. Both arms share the rule, so it is not a between-arm confound, and the rerun proceeds with it pre-registered as a known confound.
  - Builder fix tracked in #3736.
Kit #3732 is in rework iteration 1, then the cloud launch (5 sessions).

**2026-11-29 RERUN READ (PR #3751): U4 vs S3 INCONCLUSIVE, picks stay on top-3000.** Kit #3732 at e7412f20, image 3f6295d1efe4; tripwire 5/5, V6 agree 5/5, U4 live 5/5 (124–137 deep-band round trips).
- Δ per seed −0.102 / −0.047 / +0.400 / +0.492 / +0.125; median +0.125, 3/5 positive, median ΔDD −0.15 pp. A2: no defect in top-5 deep contributors.
- WHY: depth displaces, doesn't add. The 20-row shortlist is cut before the structural-stop gate and the book is cash-bound, so deep names (~24 % of rows, same ~90 % gate-fail and ~7 % placement) replace top-3000 placements one for one; the sign follows which monster (APPS, MSTR, CLS, ADMA) each path lands.
- Endpoint fragile: PASS shape at end-2025 (+0.268, 4/5) and at 9/27 year-ends. Not evidence for PASS.
- Same cap-before-gate shape as the live picks (#3749: 2 sized of 177 eligible on 09-25). A gate-before-cap change would be a separate pre-registered lever.
- Analyst defects D1–D10 in RESULTS.md (pack SPY scaled to $1M vs $100k NAV; MDS vendor splice; SWAY ticker reuse; `<` vs `<=` stop breach mismatch pack vs sim).
