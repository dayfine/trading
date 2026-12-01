# Getting more of the fat tail into the book: a review of everything tried (2026-11-30)

Scope: every experiment and screen that tried to put more "monsters" (names that double within a year, often
low-priced) into the Weinstein strategy's book, from the June WF-CV surfaces to the gate-before-cap K=5 run that
closed today (#3758). Sources are the ledger (`dev/experiments/_ledger/`), the experiment writeups on main, the
agent memory snapshot, and two private descriptive screens (counts and rates only here). Where a source is thin
or the sources disagree, the text says so.

## 1. Summary

**Target.** The strategy's return is a few right-tail trades ridden through a long Stage 2 (APPS 2020, ADMA 2023,
MSTR 2020, MMYT 2023, ADSK 2003, AXTI 2025). The question was whether we can get more of them into the book, or
get them in at larger size, without breaking the Weinstein spine.

**Baseline.** The record is the K=5 seeded 26-year run on the PIT top-3000 lists (2000-01 to 2026-06). Since the
one-basis flip (#3664, read in #3671, 2026-11-17) the band is a median ln(1+R) of **2.48** (about +1,090 %, close
to 10 % CAGR), seed SD 0.20, median max DD 31.9 %. SPY total return over the same window is ln 2.09. The last three
K=5 runs (nav-scale, universe-depth rerun, gate-before-cap) pair against a $100k live-size variant on pit-v13
("S3"), whose median is ln 2.05 and whose max DD runs 26–43 %.

**What was tried.** About 50 levers in five families. Breadth: more names in the universe, or a different universe.
Admission: the breakout gate, the stop gate, the top-20 cap. Ordering: ranking and tiebreaks, including a cheap-name
tiebreak. Timing: the entry price and when the ticket fills. Capital: position size, concentration, funding and
leverage.

**Bottom line.** Nothing that admits more longs at the record's position size has beaten the record. Every
K=5 26-year arm in this family came out flat-to-harmful: price band +0.35 descriptive, then NO-BUILD on
confirmation; universe depth +0.13 (INCONCLUSIVE); MA-width 12/18 % at −0.27 / −0.58; cap 40 at −0.45; the stale-E
cap at −0.82; gate-before-cap at −0.76. The reasons are the same each time:

- The book is cash-bound whenever it is invested.
- The pre-gate top-20 cap is what keeps the book in cash in weak tapes.
- Any new admission therefore either displaces a later monster or adds bear-market exposure.

What is left untested is on the capital side: sizing and cash allocation designed around the tail, rather than more
names at the same size (§5).

## 2. The funnel: how a candidate becomes a position, and where monsters are lost

Weekly (Friday) pipeline at the record config (`dev/experiments/gate-before-cap-2026-11-30/specs/gbc-S3-k0.sexp`
shows the current overrides):

| # | stage | rule (record config) | where monsters are lost (evidence) |
|---|---|---|---|
| 1 | Universe | yearly May-31 PIT top-3000 by dollar volume | Monthly-refresh entrants carry 18 % of the > +300 % rows on 8.8 % of member-months, but 45 of 60 such names never reach any top-20 (#3446). |
| 2 | Macro gate | Bearish → no long candidates | 2008: S entered nothing while the gate was Neutral in the spring rally. That brake is worth keeping (#3621). |
| 3 | Sector, stage, breakout | Stage 1→2 or early Stage 2, close over resistance, volume ≥ 2× | Monster funnel v2 (#2490/#2519): **51 % of book-defined monster episodes die at the production breakout gate**. For cheap names the drop is `Stage_setup` at lift ≈ 1, so it reflects breadth, not anti-selection (#3602). The RS gate drops none. |
| 4 | Score, grade, rank | cascade score; ties broken by the Seeded order (#3425) | Ranking has no skill on magnitude (R² 0.0034, n = 118,729, 07-08). The top-20 cut lands inside a score tie on 84 % of open dates (#3602). |
| 5 | **Top-20 cap** (`max_buy_candidates`) | first 20 by rank | **36 % of monster episodes are cut here** (#2490). The cap binds in 99 % of weeks, with about 34 A+ names a week falling below it (#2900). |
| 6 | Entry assembly gates | liquidity (entry ADV ≥ $1M), bar recency, delisting, declining MA | Cheap-specific: 9.5 % of cheap admitted rows are `Not_reached`, against 1.9 % and 0.5 % in the higher bands, and 313/319 of those fall below the $1M ADV floor (screen 11-18). |
| 7 | **Structural-stop gate** | a support floor must exist within 15 % below E (`require_structural_stop`) | **The universal binding gate: about 91 % of admitted rows and 95 % of top-20 slots never fund**, mostly `No_structural_stop` (#3602, #3631). Cheap names fund 3.0 % against 5.8 %. Under this flag the width gate and the structural gate are one gate (#3631). |
| 8 | Cash and sizing | 1 % NAV risk per trade, ≤ 14 % NAV a position, 70 % long exposure; median position ~8.7 % NAV (k0) | 61 of 66 admitted monsters got no ticket (#2490; 24k `Insufficient_cash` skips). In the invested state (744/1,099 open Fridays at 6+ positions) the book is cash-bound (#3631). |
| 9 | Resting ticket and fill | StopLimit at E, rests up to 52 weeks (#2587) | ~2 % of monster episodes fill; 0.6 % (8 episodes) are held 13 weeks or more (#2490 v2). |
| 10 | Hold and exit | structural stop with ratchet, laggard rotation (hysteresis 2), extension stop | Laggard rotation can eject an early fill inside an unbroken base (ROL 2016, #3621). |

The funnel has two states, and they need opposite fixes (#3631):

- **Empty book** (after a bear read or a stop-out wave). The top 20 is 96 % A+ and 94 % `No_structural_stop`, since
  fresh highs have no qualifying dip. Buyable names exist deeper in the list: about 2 % at ranks 1–20 rising to 13 %
  past rank 200. The private 11-29 multi-Friday screen saw 10 buyable names in 11 Bullish weeks' top-20s (0 on 6 of
  the 11 dates), against 346 buyable anywhere in the lists.
- **Invested book.** Cash binds, so any new admission displaces a later ticket.

## 3. Inventory of levers tried

Columns: Δ is the paired median ln(NAV_arm / NAV_base) per seed over 26 years unless stated. "+n/5" counts the
positive seeds. ΔDD is the change in max drawdown. A K=5 PASS needs a median of at least +0.20 and 4/5 positive.
"Screen" means a name-level replay with no portfolio or cash model.

### 3.1 Universe and breadth

| lever | what it changed | test (PR) | result | verdict | why |
|---|---|---|---|---|---|
| Monthly universe refresh (arm SM) | monthly top-3000 by 60-d ADV, not the yearly list | K=6 paired, 2019–24 (#3446) | Δ −0.193; 8/36 cross pairs; DD +5.5 pp | INCONCLUSIVE; yearly lists stay | ~70 % of the gap is which arm's cash caught APPS/ADMA/BBWI. Entrants' own trades realise worse than those they displace (0/123 above +100 %). |
| Universe depth (U4, top-4000) | adds ranks 3001–4000 | K=5 26y, $100k; first run invalid (rename twins, #3721), rerun #3751 | +0.125, 3/5, ΔDD −0.15 pp | INCONCLUSIVE; picks stay top-3000 | Depth displaces rather than adds: deep names fail the stop gate at the same ~90 % rate and replace top-3000 placements one for one. The PASS shape appears only at some year-ends (9/27). |
| No structural stop (N3; UN4 with depth) | `require_structural_stop false` (4 % fallback stops) | same K=5 (#3721, **invalid run**, shapes only) | N3 −1.09, 0/5, DD +16 pp; UN4 vs U4 −2.10, 0/5 | not promotable (spine item 5) | 87 % of N3 entries took the fallback stop; cash binds every Friday; tail crowded out. |
| Lower the entry ADV floor for cheap names | $1M entry ADV floor | screen 11-18 (memory only, no ledger row) | expected ≈ +0.06 log over 26y | NO-BUILD | Blocked cheap monsters would be ~46 % of ADV at backtest NAV. They are capacity-bound, so the floor works as designed. |
| NAV-scaled participation cap + live-size profile | `max_entry_adv_participation` 0.10 at $100k / $1M / $10M | K=5 26y (#3704) | P-100k +0.002, 3/5; P-1M −0.024, 2/5; P-10M −0.74, 0/5 | INCONCLUSIVE; flag default-off | At $100k the cap removed no trade, and `No_structural_stop` took back 238/249 sub-$1M-ADV rows. Capacity bites between $1M and $10M. |

### 3.2 Breakout gate and stage admission

| lever | what it changed | test (PR) | result | verdict | why |
|---|---|---|---|---|---|
| Early-admission dual MA | admit Stage 2 off a faster MA (7/10/13 wk) | WF-CV 27y, 51 folds (05-31; sp500-PIT, before the sp500 rule) | baseline Sharpe .681 vs .654 best | REJECT | A post-2009 bull artifact, whipsawed in 2000–02 and 2008. |
| `early_stage2_max_weeks` 2/6/8 | width of the early-Stage-2 window | broad WF-CV, 13 folds (07-06) | all fail the gate; w8 Sharpe .405 vs .597 | REJECT; ≤ 4 validated | Widening admits stale entries and pays a bear tax. Tightening starves. |
| `failed_breakout_tolerance_pct` 0.05 (fbt-05) | old live-picks gate | observatory K=5 26y (#3658) | −1.945, 0/5, DD +39.5 pp (≈ +26 after a bad-bar fix) | HARM | Mostly a basis-mix look-ahead (adjusted close vs raw high, #3659, fixed #3661). |
| Cascade reweight (`w_early_stage2`) | rank early Stage 2 above the confirmed breakout | broad WF-CV (06-10, #1512) | dominated; monotone worse | REJECT | The breakout premium is what earns the tail. |
| Continuation buys (trader) | buy pullback re-breakouts | 5y cells, 3 salts (10-02) | ACCEPT by rule, but each window is one ticket (FNSR, ADMA) | not promotable | tail lottery |

### 3.3 Ranking and selection inside the list

| lever | what it changed | test (PR) | result | verdict | why |
|---|---|---|---|---|---|
| RS-primary tiebreak; earliness-primary tiebreak | order of equal scores | breadth WF-CV grids (06-29) | Calmar lower in all 3 cells; earliness dominated | REJECT ×2 | RS picks extended names; earliness picks unconfirmed ones. |
| Arbitrary tiebreak controls | reverse-alpha, length, hash | noise-floor grid (06-30) | informative sorts sit inside the control band | diagnostic | No sort beats unbiased sampling. |
| Seeded tie order | replace the alphabetical cut | path stability K=6 (#3419) → default (#3425) | path SD 0.21 vs 0.017 | ACCEPT, correctness | Alphabetical froze one draw. |
| Entry-feature screen | 162,632 tickets, all features | powered screen (07-08) | R² 0.0034 on return; AUC 0.745 on win | selection closed | Win frequency is sortable; magnitude is not. |
| Grade A+ vs A | grade as a ranking lever | gate funnel Rule 2 (#3631) | +0.73 / −0.14 pp; monsters 1.07× | no ranking lever | |
| **Price band (cheap first in ties)** | `Price_band_seeded` | K=5 26y (#3595) | +0.348, 5/5, DD +5.6 pp, Ulcer worse 5/5 | NOT LIVE as pre-registered → INCONCLUSIVE | Proxy mis-set; the gap is a few cheap names (MERC, WAL, DINO, REGN, ADMA). |
| ↳ binding read | one S-k0 cell with candidate log | (#3602) | 84 funded tickets re-drawn in 26y ≈ +0.10–0.18 log expected | CLOSE-AXIS, keep-as-axis | 95 % of top-20 slots never fund. |
| ↳ confirmation cells | C1 top-3000 2013–26; C2 top-1000 2000–26 | K=5 each (#3610) | C1 +0.139, 3/5, DD +3.8 pp; C2 −0.280, 1/5 | NO-BUILD, keep-as-axis | C1 re-synchronised with the parent paths. C2 tests scope (cheap names sit below the top 1,000), not validity. |

### 3.4 Cap size and cap position

| lever | what it changed | test (PR) | result | verdict | why |
|---|---|---|---|---|---|
| Top-N 40 | `max_buy_candidates` 20 → 40 | 3 salts PIT (#2900); grid (#2945) | 2/3 salts on rule; grid cell 3 (top-1000) dominated | ACCEPT(mechanism); REJECT-as-default, keep-as-axis | Re-draws which resting tickets trigger first. 46 % of arm-only entries were names the null had already admitted. |
| Cap 40 (observatory) | same, record HEAD | K=5 26y (#3667) | −0.451, 1/5, ΔDD +6.2 pp | flag none | Loss concentrated in 2000–02/2008/2022–23 (−0.34 against −0.10 elsewhere). Pre-#3664 mixed basis. |
| Gate funnel P1 | count buyable names below the cap | one 26y cell (#3631) | X = the empty-book state | PARK | 52 % of the extra value sits on 74 zero-position Fridays, 90 % within 26 weeks of a Bearish read. |
| Multi-Friday and reopen screens | gate-before-cap at name level | private, 11 Bullish + 4 reopen dates (11-29) | reopen G5 doubles 25 % vs 9.6 % (16 fills, 4 doublers); Bullish G5 8.5 vs 7.7 % | descriptive → PROCEED | Buyable names double 9.0 vs 8.0 %: the gate selects stop geometry, not winners. |
| **Gate before cap** | `cap_longs_after_stop_gate` (#3754) | K=5 26y (#3755 → #3758) | **−0.760, 0/5, ΔDD +17.3 pp**; bear windows −0.58, rest −0.18 | **HARM, do-not-revive** | Invested 76 % vs 53 %; the extras lose in 2000–08. Bullish extras earn, but take the cash S3's winners need (ODSY 5/5; APPS, ADMA, MMYT, MSTR on most seeds). |

### 3.5 Stop side: admission through the stop

| lever | what it changed | test (PR) | result | verdict | why |
|---|---|---|---|---|---|
| Stop gate at 12 % (msd-12) | `max_stop_distance_pct` 0.15 → 0.12 | observatory K=5 26y (#3642) | −0.272, 0/5, ΔDD −1.7 pp | flag none (yearly sign 50/50) | More brake, less tail (APPS 2020). |
| Stop gate at 18 % (msd-18) | 0.15 → 0.18 | observatory K=5 26y (#3648) | −0.580, 0/5, ΔDD +0.8 pp | flag none | Loses in bull years. Admits net +9–17 cheap trades and loses S's ADMA/APPS to displacement. |
| Nearest floor anchor (SN) | `support_floor_anchor_scope Nearest` | K=6, 2019–24 (#3423) | −0.407, 0/6, DD +5.2 pp | NOT LIVE; keep-axis | Converted tickets (mean −1.4 %) displaced better ones (mean +10.4 %). |
| Nearest floor grid | same | 3-cell grid (08-16) | 0/3 cells clear their null | not promoted | A crash-depth dial, not a stop dial. |
| `stop_anchor_at_entry_base` | flat stop for far bases | 2019–23 surface (#2658) | edge = one admission (DDS 2020) | REJECT as promotion | one monster × one artifact |
| Book-literal pre-breakout floor | floor before the breakout × 0.96 | screen, 5 seeds × 9 cells (#3594) | gate on −101..−261 NAV-% a seed; drops 6 of k0's 8 doublers | NO-BUILD | The post-breakout floor is what lets the code buy extended leaders at all. |
| MA-fallback initial stop for NSS rows | 30w WMA × 0.99 stop | screen 11-29 (scratch, no ledger row) | 71 % would pass; passers double 3.1 % vs funded 5.9 % | CLOSE | Admits ~10k episodes at 0.6× the doubler rate, competing for the same cash. |
| Crash-recovery cohort (AXTI class) | — | ladder v3/v4 (08-12 to 08-16) | AXTI needed a 57 % stop | structural exclusion | §5.1's "prefer other candidates" doing its job. |

### 3.6 Entry timing and entry price

| lever | what it changed | test (PR) | result | verdict | why |
|---|---|---|---|---|---|
| H1 skip extended | skip if close > X over MA | screen, 5 seeds (#3594) | negative at every X, 5/5 | NO-BUILD | The ≥ 50 % extended bucket earns the most per trade. |
| H2 E = last-N-week high | replace E | same | −57..−121 NAV-% a seed | NO-BUILD | Demands a new high; a third never fill. |
| H3 pullback limit | buy-limit near the MA | same | ~80 % never pull back and carry the monsters | NO-BUILD | Pullbacks select the weak names. |
| Post-stop re-entry | re-buy after a stop-out | same | one trade (GME 2020) | NO-BUILD | |
| Stale-E cap screen | E′ = min(E, 4-wk high × 1.005) | same | +6.8..+12.0 NAV-%, 5/5 | ESCALATE | 37–66 % of the gain was a size channel the replay could not fund. |
| **Stale-E cap C** | cap as built (`entry_cap_local_range_weeks 4`) | K=5 26y (#3608 → #3621) | **−0.819, 0/5, max DD 25–32 % → 41–45 %** | NO-BUILD | The capped E′ opens the 15 % gate: ~25 more names a year, 20–23 of them in the 2008 rally (0 won), crowding out ADSK/APPS/MMYT. |
| Stale-E cap G | cap, gate on the uncapped E (#3609) | same | −0.038, 2/5 | INCONCLUSIVE | An earlier fill gets ejected by laggard rotation (ROL 2016). |
| Do-not-chase entry cap | StopLimit refuses gaps > cap | WF-CV sp500 2010–26 (08-04) | Sharpe .79 vs ~.52 | REJECT | Refuses the gap-and-go launches. |
| Ticket rest clock 52 wk | cancel tickets older than 52 wk | 3 cells (08-27) → default (#2587) | top on return, Sharpe and DD in all 3 cells | ACCEPT, promoted | Robust part is DD; return regime-dependent. A short TTL (4 wk) cuts the long-resting tickets that carry the tail. |
| Ticket re-screen cancel | cancel on stage/sector/macro flip | 3 salts (08-18) | best draw 83 pp below the null's worst | REJECT | Discards pullback-then-resume winners. |
| Recovery local-range anchor | anchor E on 4/13/26-wk high | 5d + 5r × 3 salts (10-02) | dilutes 6/6 | no phase 2 | The anchor move is global, not post-crash; filled recovery entries whipsaw. |

### 3.7 Sizing, funding, concentration, leverage

| lever | what it changed | test (PR) | result | verdict | why |
|---|---|---|---|---|---|
| Per-position cap (sp500) | `max_position_pct_long` 0.14–0.40 | WF-CV (06-25) | knife-edge spike at 0.25 | INCONCLUSIVE | path-dependent funding order |
| Per-position cap (broad) | 0.14 / 0.30 / 0.50 | WF-CV top-3000, 13 folds (06-25) | 0.30 best on 9/13 folds, CAGR +3 pp/yr | ACCEPT (goldens re-pin; not applied to the record) | see §6, disagreement 1 |
| Concentration on the record | 0.14 → 0.25 (c1); exposure 0.85 + cash floor 0.15 (c2) | 26y, 3 salts (09-14) | c1 fails 3/3; c2 bit-identical | REJECT; c2 inert | Fewer names (trades −1/3), so the book was emptier per slot when NVDA/BBWI 2020 screened in. |
| Smaller cap 0.14 → 0.07 | per-position cap | probe (memory only; PR not located) | return ~6× lower for ~5 pp DD | — | "The monsters need size." |
| Scale-in (half size, add on strength) | explore/exploit sizing | WF-CV 2 cells (07-03) | gate fail | REJECT | The half-size entry is itself a tail tax. |
| Continuation add (full size + add) | | WF-CV (07-05) | flat | REJECT; scale-in program closed | |
| Cash reserve 10/20/30 % | entry funding reserve | broad WF-CV (07-06) | 30 %: Sharpe .44 vs .60 | REJECT | non-monotone funding reshuffle |
| Funding retries / resize / reserve | G2a / G2b / G3 | 26y grid (#2473); at-fill resize (#3383) | top-line = monster reshuffle; resize mean −0.047, 0/3 | G2 keep-axis; G3 REJECT terminal | Saved tickets earn on average, but displacement is monster-sized. |
| Resize 0.5 / cap 0.07 as stabilisers | | path stability (#3419) | SR does not stabilise; SC fails do-no-harm | — | |
| Leverage (dawn-conditional, margin) | | WF-CV (07-24, 07-26) | Sharpe falls monotonically | REJECT | The tail cannot be scaled, even conditionally. |
| 10-week MA | faster stage MA | 1998–26 (06-21) | Sharpe .54 → .21, one trade = most of NAV | NO-BUILD | capacity mirage |

A correctness change also moved the tail. The one-basis virgin/supply flip (#3664, vsb-1 #3671) read −0.35, 0/5,
ΔDD +6.4 pp: the old record's virgin test compared a raw breakout with an adjusted 520-week high. Up to 31–47 % of
the summed contribution per seed passed only through that mix (an upper bound). It was flipped anyway, on
correctness grounds, and today's record band (2.48) is the post-flip band.

## 4. Laws the results imply

1. **The edge is the fat tail, and anything that touches winners taxes it.** Harvest-rotate, scale-in half-sizing,
   cash reserve, do-not-chase, the shorter TTL and pullback-only entries were all rejected for the same reason:
   they act on the positions that make the return (`project_edge_is_the_fat_tail`, 12+ confirmations).

2. **Accuracy at entry is unreachable, so ranking cannot find monsters.** Evidence: return R² 0.0034 on 118k
   tickets, informative tiebreaks inside the arbitrary-sort noise band, A+ vs A at 1.07×. Winners and losers look
   alike at entry. Low price is the one trait that shifts the monster rate (2–4×, win rate flat), and it reaches the
   book only through the arithmetic in law 4.

3. **26-year path noise is large, and an untraced delta is one draw.** The seed SD is 0.20–0.225 log, so a single
   cell's floor is about 0.45 log at 2 SD (#3467, refining #3266's 0.2). The K=5 paired bar is a median of +0.20
   with 4/5 seeds. Any candidate-set or cash change re-draws which monster each path lands: one name moved a
   26-year end NAV by 0.204 log (#3266). Nested windows on the parent's seeds re-synchronise within 2–6 years
   (#3610), so confirmation periods must be disjoint.

4. **A re-order reaches the book through about 5 % of its swaps.** 95 % of top-20 slots never fund (mostly
   `No_structural_stop`). The price band's 1,744 swaps re-drew only 84 funded tickets in 26 years, worth about one
   expected doubler, or +0.10–0.18 log (#3602). The same arithmetic applies to floor anchors, refresh, cap width and
   depth.

5. **The pre-stop-gate cap is the bear-market exposure brake.** In weak tapes the top 20 are fresh highs with no
   structural stop, so the book stays in cash. Every lever that walks past them buys into bear rallies:
   - Gate-before-cap: 76 % vs 53 % invested, 77 vs 42 % on Neutral reads, Δ_BW −0.58 (#3758).
   - Stale-E cap C: 20–23 entries in 2008, 0 won (#3621).
   - Cap 40: bear windows −0.34 (#3667).

   msd-12 tightens the brake (bear-year +0.12) and pays for it in the tail.

6. **At fixed size, admitting more longs crowds out the large winners through cash.** The pattern held in Nearest
   SN, monthly refresh, cap 40, depth U4/N3, stale-E C, msd-18 and gate-before-cap. Extra admissions are ordinary
   trades, while the tickets they displace include APPS, ADMA, MMYT, MSTR and ODSY. The same holds the other way
   round: concentrating into fewer names (c1 0.25) loses the breadth needed in the weeks when monsters screen in.

7. **Name-level screens have no capital path, and they over-predict.**
   - Stale-E screen +7..+12 NAV-% → K=5 −0.82.
   - Reopen G5 doubler rate 25 % → K=5 HARM.
   - Price-band screen ×3 monsters → +0.10–0.18 expected.
   - Floor-screen conversions → SN −0.41.

   A screen can decide what to test, but it cannot give a verdict on an admission lever.

8. **The stop gate selects geometry, not winners.** Buyable names double at 9.0 % vs 8.0 % for everything screened.
   Names skipped as "floor > 15 %" double at 11.7 %, the highest non-cheap rate (multi-Friday screen). The
   width/structure gate drops volatile winners on purpose: it is §5.1's risk rule, and loosening it (msd-18,
   stale-E C) or replacing it (MA fallback, N3) brings in more losers than winners.

9. **Cheap monsters are capacity-bound at backtest NAV.** Their cheap-specific leak is the $1M entry-ADV floor.
   Lifting it would put positions at about 46 % of ADV. At $100k live size the floor does not bind, but
   `No_structural_stop` still takes back nearly everything (#3704).

10. **Basis defects can fake tail edge.** fbt-05's HARM, the false-virgin crash-recovery monsters and the #3664 mix
    were all look-ahead through adjusted/raw price mixing. Check the price basis before quoting a tail figure as edge.

## 5. What is genuinely open

Closed with a do-not-revive or a "new mechanism argument required" note: gate-before-cap; stale-E and
anchor levers; price ordering; the MA-fallback and book-literal stop floors; Nearest as a promotion; funding
retries; scale-in; cash reserve; leverage; cap width as a default; universe depth and monthly refresh as return
levers.

Still open, or never tested in the form that matters:

- **Sizing and cash allocation designed for the tail.** Every capital test so far changed one number for every
  position: the per-position cap, a cash reserve, half size, a reserve for all resting tickets. None tested:
  - cash that favours monster-shaped admissions (the funding grid's own forward note: "protect monster entries
    specifically, e.g. reserve-only-for-A+");
  - sizing that grows a position as it proves itself without touching the entry (the continuation add was flat, but
    it was tested only at the faithful trigger's low power);
  - position count as a function of NAV (`feedback_position_count_capital_scaling`).

  Any such design has to answer law 6 (who gets displaced) and law 5 (bear exposure).
- **Concentration on the current record basis.** Broad WF-CV favoured 0.30 over 0.14 (06-25), the 26-year probe of
  0.25 lost on 3/3 salts (09-14), and the record still runs 0.14. No K=5 read on the one-basis record exists.
- **Keep-as-axis flags.** All default-off and available for presets, but none has a pending run: `Price_band_seeded`,
  `max_buy_candidates`, Nearest, `stop_anchor_at_entry_base`, `initial_stop_buffer` 0.98 (regime dial), the
  12 %-weekly stop, G2a/G2b, and `max_entry_adv_participation`.
- **Live-versus-backtest parity.**
  - The snapshot path read 6 of 10 backtest reopen Fridays as Bearish, while the backtest read all 10 as Neutral
    (reopen screen). This is unexamined.
  - P-100k is live-sized only over 2000–08.
  - The live picks screen every US stock above the price and ADV floors, not the PIT lists.
- **Recovery re-entry.** It cannot be tested on this history, because the turns are the sample (#3631). It needs a
  book argument first.
- **Open data defects on this path.** #3736 (ADV builder mis-scaling, 3001–4000 band), #3705 (store vs warehouse),
  #3215 (spin-offs uncredited).

**What any future proposal must show up front:**

1. The funnel stage it acts on, and its **per-decision binding rate**, with the liveness bar set from that rate
   rather than from a headline multiplier.
2. **A capital path**, with each of these counted and pre-registered:
   - positions held and exposure, by macro state;
   - the S tickets it displaces;
   - the bear-and-reopen windows, read separately.
3. **Binding arithmetic**: expected funded tickets re-drawn × doubler rate, against the +0.20 bar. If that lands
   under the bar, do not run it.
4. A **spine check** (W1/W2) with a book citation, and a **price-basis check** (no adjusted/raw mix).
5. A K=5 paired 26-year broad run with V6, plus a trace showing that arm-only trades carry at least half of Δ.
   Confirmation cells must be disjoint in period, and the top-1000 scope cell should run early.
6. A **new mechanism** argument for anything in the closed list above.

## 6. Where sources disagree or are thin

1. **Concentration.** Ledger `2026-06-25-capacity-concentration-BROAD` is an ACCEPT (0.30 > 0.14 on broad WF-CV),
   and `2026-09-14-concentration-deploy-probe` REJECTs 0.25 on the 26-year record. The memories
   (`project_capacity_concentration_surface`, `project_concentration_deploy_probe_reject`) cite only the sp500
   "knife-edge" and omit the broad ACCEPT. The bases differ (WF-CV two-year folds on the catstop base vs a 26-year
   path on the record), so the conflict is unresolved, not refuted.
2. **Top-N 40.** `index.sexp` lists `top-of-funnel-capacity` as Accept. The standing classification is
   REJECT-as-default / keep-as-axis, which sits only in that entry's amended notes (grid amendment 2, #2945).
3. **Noise floor.** The memory `project_26y_path_noise_floor` description says 0.2 log, while its body (and #3467)
   says about 0.45 for a single cell. The 0.2 figure is the K=5 paired median bar, not the untraced single-draw floor.
4. **Missing ledger rows.** These verdicts come from `observatory/surface.tsv` or memory only: observatory lanes
   msd-12, msd-18, fbt-05 and cap-40; the MA-fallback and ADV-floor screens (scratch, uncommitted); the multi-Friday
   and reopen screens (private); the funding grid (`dev/notes/funding-grid-writeup-2026-08-22.md`); and the 0.07
   entry-cap probe (no PR found).
5. **Universe depth, first run.** The ledger says Inconclusive; the memory says INVALID. The ledger note explains that
   the verdict type has no Invalid value. This is consistent.
6. **Where cheap monsters are lost.** An earlier memory placed the loss at the 15 % width gate. msd-18 (#3648) and
   the 11-18 dissection moved it to `No_structural_stop` (all price bands) plus the $1M ADV floor (cheap only).

## Appendix: references

| item | PRs | path / ledger slug |
|---|---|---|
| Record band (one-basis) | #3467, #3664, #3671 | `record-kseed-2026-10-27/`; `virgin-supply-one-basis-correctness`; `observatory/reads/vsb-1.md` |
| Monster funnel | #2490, #2519, #2533/#2550 | `instrumented-record-2026-08-23/results/monster-ep{100,200}-outcomes.tsv` |
| Gate funnel P1 | #3628, #3631 | `gate-funnel-p1` |
| Gate before cap | #3754, #3755, #3758 | `gate-before-cap-2026-11-30/RESULTS.md`; `gate-before-cap` |
| Multi-Friday and reopen screens | — | private `trading-results/dev/experiments/screen-multi-friday-2026-11-29/` |
| Universe depth | #3707, #3714, #3719, #3721, #3727, #3732, #3734, #3751 | `universe-depth-2026-11-23/`, `universe-depth-rerun-2026-11-26/RESULTS.md`; `universe-depth`, `universe-depth-rerun` |
| NAV scale | #3695, #3698, #3699, #3704 | `nav-scale-participation-2026-11-23/`; `nav-scale-participation` |
| Monthly refresh, Nearest | #3418, #3423, #3436, #3446 | `floor-nearest-2026-10-25/README.md`; `floor-nearest`, `floor-refresh-sm` |
| Price band | #3587, #3588, #3595, #3597, #3602, #3598, #3610 | `price-band-{tiebreak,binding,confirm}-2026-11-13/`; same slugs |
| Entry timing, stale E | #3594, #3604/#3608, #3609, #3621 | `entry-timing-screen-2026-11-12/`, `stale-e-cap-k5-2026-11-14/`; `entry-timing-screen`, `stale-e-cap-screen`, `stale-e-cap-k5`, `prebreakout-floor-screen`, `post-stop-reentry-screen` |
| Observatory lanes | #3622, #3642, #3648, #3658, #3667, #3671 | `observatory/surface.tsv`, `observatory/reads/` |
| Top-N 40 | #2897, #2900, #2935, #2945, #2947 | `top-of-funnel-2026-09-21/`, `top-n-grid-2026-09-22/`; `top-of-funnel-capacity` |
| Concentration | — | `dev/notes/capacity-concentration-{surface,broad}-2026-06-25.md`, `concentration-deploy-2026-09-13/`; `capacity-concentration-surface`, `-BROAD`, `concentration-deploy-probe` |
| Tiebreaks, selection | #1786/#1788, #3404/#3406/#3419/#3425 | `tiebreak-noise-floor-2026-06-30/`, `feature-screen-2026-07-08/FINDINGS.md`; `candidate-ranking-tiebreak-grid`, `earliness-ranking-tiebreak-grid`, `tiebreak-noise-floor`, `path-stability` |
| Stop anchors, widths | #2258, #2352, #2371, #2658, #2659 | `nearfloor-confirmation-grid-2026-08-16/`, `stop-anchor-rebase-2026-09-03/`, `stop-width-surface-2026-09-03/` |
| Funding grid | #2473, #3383 | `funding-grid-2026-08-22/`, `dev/notes/funding-grid-writeup-2026-08-22.md` |
| Scale-in, reserve, admission windows | #1512, #1829–#1833, #1862, #1867 | `scale-in-v1-surface`, `continuation-add-v2-surface`, `cash-reserve-surface`, `early-stage2-window-surface`, `early-admission-deep-27y`, `cascade-w-early-stage2-reweight-top3000` |
| Entry clock, do-not-chase | #2202, #2384, #2405, #2587 | `entry-rest-weeks-surface`, `entry-ticket-rescreen`, `entry-ticket-clock26-promotion`, `sim-entry-stoplimit-surface` |
| Framing rules | — | `.claude/rules/weinstein-faithful-core.md`, `dev/rules/mechanism-validation-rigor.md`, `dev/rules/promotion-confirmation.md`, `.claude/rules/universe-discipline.md` |

## Addendum: strong price-weight re-rank screen (2026-11-30, private screen)

Question: does a score bonus large enough to beat real score differences (cap kept at 20, so the exposure brake stays) put
materially more funded cheap names into the top 20? Offline re-rank of C3 k0's uncapped walked list (#3758), plan and rule
committed first (private results repo c65cbcd, results 0a8eaf9). Rule: PROCEED only if some arm gains ≥ 250 cheap (≤ $14)
stop-passers over 26y AND they double ≥ 5 pp more often than the passers they displace AND total passers in the top 20 rise
≤ 10 %.

| arm | cheap passers gained | passers displaced | passers in top 20 vs baseline | doubling: gained / displaced |
|---|---|---|---|---|
| W10 (+10 score ≤ $14, +5 $14–33) | 88 | 125 | +2.0 % | 16.9 % / 2.4 % |
| W20 (+20 / +10) | 219 | 263 | +3.9 % | 16.2 % / 3.8 % |
| WX (every ≤ $14 name first) | 1,111 | 871 | +18.9 % | 13.6 % / 6.8 % |

**Rule outcome: CLOSE** (W10, W20 miss the count; WX breaks the brake). W20 is borderline and the miss is partly a data gap:
scores exist only on the 698 Fridays where C3 placed a name (of 1,099), and on 57 % of Fridays C3's walk stopped before
seeing every name, so all gains are lower bounds (scaled to all Fridays W20 is ~345). Unlike the mild tiebreak (~1 extra
doubler), W20 gains 48 name-level doublers and displaces 10. Caveats: name-level outcomes, no cash, sizing or fill model
(the law above: such screens over-predict); and a +20 weight ranks on price over relative strength (spine item 7) and needs
a book argument. A clean retest needs one cell with the scored candidate list emitted on every Friday.
