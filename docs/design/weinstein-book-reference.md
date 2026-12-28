# Weinstein Book Reference — Decision Rules for Implementation

**Source:** Stan Weinstein, *Secrets for Profiting in Bull and Bear Markets*

This document is a **permanent reference** for coding. Each subsection maps directly to book content so that implementers don't need to re-read the source material. For the system design and engineering docs, see the other files in this directory.

---

## 1. The Four Stages

Every stock (and every index, and every sector group) is in exactly one stage at any point in time. The stage is determined by the relationship between price and the 30-week moving average (MA), the slope of the MA, and the prior stage context.

| Stage | Name | 30-Week MA Behavior | Price vs MA | Market Meaning |
|-------|------|---------------------|-------------|----------------|
| 1 | Basing | Flattening (was declining) | Oscillates around MA | Equilibrium after decline; accumulation |
| 2 | Advancing | Rising | Consistently above MA | Demand overwhelms supply; uptrend |
| 3 | Topping | Flattening (was rising) | Oscillates around MA | Equilibrium after advance; distribution |
| 4 | Declining | Falling | Consistently below MA | Supply overwhelms demand; downtrend |

**Stage 1 detail (Ch. 2):** After several months of decline, downside momentum fades. Volume usually lessens ("dries up") during base formation but may expand late in Stage 1 even as prices stay flat — this signals that dumping by disgruntled holders is being absorbed without driving price lower. On the chart: the 30-week MA loses its downside slope and starts to flatten. Intermittent rallies and declines toss the stock above and below the MA. Swings between support (bottom of trading range) and resistance (top of range). Basing can last months or years. **Rule: don't buy in Stage 1 — money gets tied up with little movement.**

**Stage 2 detail (Ch. 2):** Begins when stock breaks out above the top of the resistance zone AND above the 30-week MA on impressive volume. After initial rally, usually at least one pullback close to the breakout point — this is a second chance to buy. The less it pulls back, the more strength it shows. At breakout point, fundamentals are often still negative. In Stage 2: MA starts turning up shortly after breakout. Each successive rally peak is higher than the last. Correction lows are progressively higher. All corrections are contained above the rising 30-week MA. **Late Stage 2 warning:** when stock sags closer to its MA, angle of MA ascent slows, stock is being "discovered" — still a "hold" but no longer a buy; reward/risk has shifted against you.

**Stage 3 detail (Ch. 2):** Advance loses momentum, starts trending sideways. Volume usually heavy, moves sharp and choppy ("churning" — sideways on heavy volume). Heavy buying from those excited by fundamentals is met by aggressive selling from early buyers heading for exits. On chart: 30-week MA loses upward slope, starts to flatten. Stock tiptoes below and above the MA (whereas in Stage 2 declines always held at or above). **Traders: exit with profits. Investors: sell half, protect remaining half with tight sell-stop below support.** Never buy in this stage — reward/risk strongly stacked against.

**Stage 4 detail (Ch. 2):** Stock breaks below bottom of support zone. Unlike upside breakouts, downside breaks do NOT need huge volume increase to be valid — stocks can fall of their own weight. But volume increase on breakdown is even more bearish. Each decline drops to new low, each rally falls short of prior peak — textbook downtrend. All below declining MA. **Absolute rule: NEVER buy or hold in Stage 4. NEVER average down.**

**Flat vs declining MA on the charts (chart audit 2026-12-24):** in his examples an MA that dips slightly while
price probes below it is still a *flat* MA — a base or a top, or "no signal" for an index dip under a still-rising
MA (8-1, 1986). He calls a short only once the MA is visibly declining (7-9: two dips below a flat or rising MA are
rejected shorts). The code's default calls a 4-week slope below −0.5 % declining, which labels several of those
dips Stage 4 (NEM 1986-07, Alcoa 1973-03, the Dow in 1986-10); see the audit note, divergence D1.

## 2. Macro Market Analysis — The "Forest" (Ch. 3, 8)

**This is the first and most important filter. Without bullish macro conditions, even great individual charts have low probability of success.**

Weinstein uses multiple long-term indicators, weighted by agreement ("Weight of the Evidence"). The key ones we can compute:

### 2.1 DJI/S&P 500 Stage Analysis (Ch. 8 — "Most Important Single Indicator")

Apply the same stage analysis to the market index itself:
- Plot DJI (or S&P 500) with its 30-week MA
- Stage 3 potential top on DJI → become cautious ("proceed with caution"); the suspension of new buying is the Stage-4 breakdown, not the Stage-3 top — see "Resolved 2026-09-16" below
- DJI breaks below 30-week MA into Stage 4 → very defensive: sell poor RS stocks, tighten stops, begin looking for shorts
- Stage 1 base forming on DJI → prepare for next bull signal
- DJI breaks above flattening/rising 30-week MA → start aggressive buying

**Key historical pattern (Ch. 8):** "No bear market in the past several decades has unfolded without this gauge flashing a negative signal." Works equally well at bottoms.

**1987 crash example:** DJI made new high in late August (A), sold off sharply (B), rallied in October (C) but failed to reach August peak. A-B-C sequence = toppy. Meanwhile 30-week MA losing upside momentum, leveling out = Stage 3. Break below MA near 2,450 = Stage 4 sell signal. Days later: worst one-day crash in history.


**Resolved 2026-09-16 — veto or vote? (tier 2, local read of Ch. 8 "Stage Analysis for the Market Averages"):**
The index stage is a **veto on new buying once the index is in Stage 4**, not one weighted vote among the Ch. 8
gauges. Weinstein calls it the one gauge you "have no choice" about — "if you keep up just one long term
indicator, this is it" — and on the Stage-4 breakdown below the 30-week MA his instruction is explicit and
unconditional: "Suspend buying even if you see a few stocks breaking out on their charts", sell poor-RS holdings,
tighten stops. A Stage-3 top on the index is **caution, not a veto** ("proceed with caution"); the veto is the
Stage-4 breakdown. The Weight-of-the-Evidence majority governs how *aggressive* to be (Ch. 8 opening, and the
P/D-ratio passage: "if all of our other long-term indicators are still bullish, continue to play the long side"),
but that sentence is about a *sentiment* gauge, never about overriding a Stage-4 index. The re-entry side is
symmetric: after Stage 4, a temporary pop above a still-falling MA is not enough ("it's not enough for the
industrials to temporarily pop above the MA … if the average continues pointing lower"); buy aggressively only once
the levelled MA is penetrated on the upside.

Implementation consequence: `Macro.analyze`'s composite (index stage weight 3.0 of 10.0, `confidence > 0.65 →
Bullish`) can read Bullish with the index in Stage 4 (2022: SPX below a falling 30-week MA Jan–Nov, `trend` Bullish
25+ weeks, 126 entries, 82 % losers — `dev/experiments/pit-universe-2026-09-14/README.md` §"Drawdown dissection").
A faithful implementation blocks new long entries while `index_stage.stage = Stage4` regardless of composite
confidence, and leaves the composite governing everything else. Lands default-off as `index_stage_veto_blocks_longs`
(experiment-flag-discipline R1/R2); promotion needs the ledger.

**Previous stage of the index (resolved 2026-12-27, #3883):** a flat 30-week average is Stage 3 after an advance and
Stage 1 after a decline, so the label needs the index's previous stage. Until this change the macro never had one and
read every flat index as Stage 1. `index_prior_stage_from_bars` works it out from the index's own weekly bars and is **on
by default**, by user decision on 2026-12-27. It is a faithfulness fix, not a return claim: the 26-year top-3000 5-seed
A/B (#3914, `dev/experiments/index-prior-stage-2026-12-26/`) read INCONCLUSIVE, median −0.105 log end NAV, 5 of 5 seeds
negative, all of it one missed trade (MMYT, October 2023). **Known gap:** the macro counts a Stage 3 index as a Bearish
vote, which is harsher than the "caution, not a veto" above. That vote closed the long gate on ten Fridays in the A/B. With
shorting on it can also open shorts while the index is only in Stage 3; the A/B ran with shorting off and did not measure that.

### 2.2 NYSE Advance-Decline Line (Ch. 8)

Cumulative daily figure: (advancing issues) − (declining issues), added to running total.

**Bearish divergence (top signal):** A-D line peaks and starts trending lower WHILE DJI continues making new highs. The longer the divergence, the more significant the eventual reversal. Historically, the A-D line peaks 5-10 months before the DJI. This showed up in: 1961 (7-month lead), 1965 (9-month lead), 1972 (10-month lead), 1987 (5-month lead, peaked March while DJI went to 2,746 in August).

**Bullish divergence (bottom signal):** DJI hits bottom and refuses to make new lows, while A-D line continues lower. This means some sectors are starting to improve even as others continue falling. Seen in: 1932-33, 1957, 1962, 1970, 1984.

**Implementation note:** Can be approximated using weekly data too. Daily A-D data may be available from EODHD or computable from individual stock data.

### 2.3 Momentum Index (Ch. 8)

200-day moving average of NYSE advance-decline daily net figures.

**Rules:**
1. Most important signal: crossing the zero line in either direction. Up through zero = bullish; down through zero = bearish.
2. Longer time in positive/negative territory → more meaningful when it crosses.
3. Deepest readings before crossing → most significant signals.
4. In bull market, MI peaks before DJI — sharp drop from peak reading is early warning even while still positive.

**Sell signals:** Jan 1962, early 1969, early 1972, spring 1981, Jan 1984, Oct 1987.
**Buy signals:** Feb 1961, spring 1963, Apr 1967, Jan 1971, early 1975, Aug 1982, Jan 1985.

**Implementation (resolved 2026-12-22, #3831):** the strategy feeds the Momentum Index weekly A-D bars
(`Ad_bars_aggregation.daily_to_weekly`), so `momentum_period` counts weeks. The default is **40 weekly bars ~ the
book's 200-day MA**. Until this change it was 200, which averaged 200 weekly bars (~4 years): a units mix-up
between days and weekly bars. The user chose the book over the measured result ("200d -- just follow the book
faithfully", 2026-12-22). Measured cost of the fix on the 26-year top-3000 5-seed A/B (PR #3872,
`dev/experiments/momentum-index-period-2026-12-15/`): median −0.113 log end NAV, 4/5 seeds negative, all of it from
the 2001–02 bear, where the 40-week mean was positive and opened the gate the 4-year mean kept shut.

**Chart-audit check (2026-12-24, `dev/notes/weinstein-chart-audit-2026-12-24.md`):** the committed NYSE breadth
files reproduce the book's printed level (1987-11-11: book −63, ours −61.4 on the daily 200-day average) and its
mid-1986 peak. Our 40-weekly-bar zero crossings match seven of the ten dated signals within a month (1967, 1969,
1971, 1981, 1984, 1985, Oct 1987); early 1975 and Aug 1982 come 2–3 months late (Aug 1982 also late on the daily
average, so a data difference), early 1972 ~3 months early. Rules 2–3 (duration and depth before the crossing) are
not implemented: the code acts on the sign alone, and the weekly series whipsaws across zero six times in
1986-12..1987-06.

**Rules 2–3 are left out on purpose (2026-12-26, #3883 N5).** Too few crossings qualify to test them, and the clearest one
argues against them. On our composed series (NYSE, then synthetic from February 2020) the 40-week average crossed zero 41 times
from 2000 to 2026-06, but only 7 of those ended a stretch of 26 weeks or more: up on 2001-01-12 and 2009-07-02, down on
2002-09-27, 2007-11-23, 2015-09-04, 2018-12-14 and 2022-05-20. By rules 2–3 the January 2001 crossing was among the strongest
of the period (77 weeks below zero, the second-deepest reading), and it opened the gate into the 2001–02 bear, the whole cost
of the 40-week setting in the A/B above. A filter on length or depth would have kept that signal. It would mostly mute short
crossings: 20 of the 41 fell in 2022-05 to 2023-11, 19 of them after fewer than 26 weeks. No returns were screened.

### 2.4 New Highs minus New Lows (Ch. 8)

Weekly (preferred): new 52-week highs minus new 52-week lows on NYSE.

**Rules:**
1. Consistently positive = favorable long-term; consistently negative = unhealthy.
2. **Divergence is key:** If DJI making new highs but this gauge trending lower → negative divergence → bearish foreshadowing.
3. If DJI making new lows but this gauge trending higher → positive divergence → bullish foreshadowing.

### 2.5 Global Market Confirmation (Ch. 8)

The most profitable US market moves occur when the overwhelming majority of world markets agree. Apply stage analysis to foreign indices (London, Japan, France, Germany, Australia, etc.). If foreign markets are breaking down from Stage 3 tops while US is still rallying → bearish warning. If foreign markets turning up from Stage 1 bases → bullish confirmation.

### 2.6 Presidential Cycle (Ch. 3)

Four-year cycle with remarkable historical regularity:
- Year 1 (post-election): usually bad. Bear markets in 1969, 1973, 1977, 1981.
- Year 2: bear continues until mid-year bottom (e.g. Aug 1982). Second half bullish.
- Year 3: best year of cycle.
- Year 4 (election year): choppy, weakness first half, strength second half.

**Use as tilt/aggressiveness dial, not a hard signal.**

### 2.7 Seasonal Patterns (Ch. 3)

- **Best months:** Nov, Dec, Jan (year-end rally is real). July/Aug also positive.
- **Worst months:** Feb, May, Jun, Sep.
- **Best day of week:** Friday. **Worst:** Monday ("Blue Monday" — especially in bear markets).
- **Pre-holiday:** Usually bullish (~68% of the time).

**Use for fine-tuning entry/exit timing, not for primary signals.**

### 2.8 Participation percentage (Ch. 3) — resolved 2026-09-06

**Question:** what is the book antecedent for a "percent of the universe in an uptrend" breadth series, and does Weinstein read such a gauge *directionally* (improving vs deteriorating) rather than only by level?

**Answer — yes, and the antecedent is Ch. 3, not the Ch. 8 breadth instruments.** The Chart 3-11 footnote describes calculating weekly the "percentage of stocks" on the NYSE "in Stages 1 and 2", charted against the DJI (with the S&P groups offered as a shortcut). Ch. 3 then reads it by direction: through the first half of 1982 the averages trended lower while that "percentage of bullish charts" was "slowly but surely improving" — one of the indicators behind his July 1982 bullish turn, a month before the Dow's low. His stated rationale is that the "subsurface condition of the market" often moves opposite to the averages.

**Consequences for our code.** `Breadth_bars`' `n_above150` — the share of a point-in-time top-3000 universe above its 150-day (≈ 30-week) MA — is an **adaptation** of that gauge: his statistic counts Stage 1 + Stage 2 membership, ours substitutes a single MA test. `Breadth_direction`'s `Recovering` rule (weak participation, rising over the lookback) is the directional read he demonstrates; `Deteriorating` is its mirror. Separately, §2.4's new-highs/new-lows gauge is a **net** (new highs minus new lows); our `nl_pct` carries the new-low share only, which is likewise an adaptation.

## 3. Sector / Group Analysis — The "Trees" (Ch. 3)

**Second filter. Two equally bullish individual charts will perform very differently depending on sector health. Favorable chart in bullish group → 50-75% advance. Same chart in bearish group → 5-10% gain.**

### 3.1 Sector Stage Analysis

Apply same stage analysis to industry group charts (S&P sector indices):
- Check what stage the group is in using 30-week MA
- Investors: concentrate buying in groups breaking out of Stage 1 bases
- Traders: lean toward continuation moves in existing Stage 2 uptrends
- **Never buy a stock from a Stage 3 or Stage 4 group, no matter how good the individual chart**
- **Never short a stock from a Stage 2 group, no matter how weak the individual chart**

**Exception:** If group is in Stage 2 but individual stock breaks below support → sell it (just don't short it).

### 3.2 Sector Relative Strength

Each group has an RS line vs the market. Bullish if:
- RS line trending higher
- RS line in positive territory (above zero line)
- RS moving from negative to positive territory on breakout

### 3.3 Cross-Confirmation

When scanning individual stock charts, if several stocks from one group are simultaneously turning bullish (or bearish) → strong sector signal. The group with the most excellent individual charts is likely the A+ sector.

**Real examples from book:** Casino stocks in 1978 (every single chart bullish → 105-560% gains). Mobile homes in 1982 (all 8 stocks bullish → avg 260% gain). Oil in 1986 (crude at $10, bearish headlines, but charts screamed buy → all winners).

### 3.4 What Makes a Strong vs Weak Group Signal

| Factor | Bullish | Bearish |
|--------|---------|---------|
| Group MA | Rising / breaking out of Stage 1 | Declining / breaking down from Stage 3 |
| Group RS | Positive, trending higher | Negative, trending lower |
| Individual charts | Many bullish patterns | Many bearish patterns |
| Volume | Expanding on group rally | Expanding on group decline |

## 4. Individual Stock Buy Criteria (Ch. 3, 4, 5)

Only after macro and sector pass do we evaluate individual stocks.

### 4.1 Basic Entry Requirements

1. Stock breaks out above resistance AND above 30-week MA
2. 30-week MA is no longer declining (flat or rising)
3. Breakout must NOT occur below a declining MA — **this is a trap, not a buy** (Ch. 3: Western Union example — broke out of trading range below declining MA, crashed from 45 to 8½)

### 4.2 Volume Confirmation (Ch. 4)

**"Never trust a breakout that isn't accompanied by a significant increase in volume."**

- Breakout-week volume ≥ 2× average volume of prior 4 weeks, OR
- Volume build-up over 3-4 weeks that is ≥ 2× average of prior several weeks, with at least some increase on breakout week
- On pullback: volume should contract by 75%+ from peak levels → bullish confirmation for second entry

**Chart audit (2026-12-24):** the chart examples agree — about 2× the base-period average is the least he shows on
a breakout he buys (3-1, 2-2, 3-24), and the "heavy" winners run 4–10×. The code's default accepts 1.5× (Adequate)
and measures the largest week of the last eight rather than the breakout week; see the audit note, divergence D3.

**Real examples:** Puerto Rican Cement — 10× volume on breakout → +300%. Texas Industries (same group) — volume contracted on breakout → crashed to 22. Allied Signal — volume didn't reach 2× → stalled at resistance. Goodyear — nearly triple volume → pulled back on low volume → another buy signal → doubled.

**The low-volume-breakout SELL rule (buy-stop fills without confirmation):**
When a buy-stop order fills on a breakout whose volume does NOT confirm, the
book's instruction is to exit, not hold. **PRIMARY-VERIFIED (2026-08-21,
local book text, Ch. 4 "Refining the Buying Process"):** *"Whatever the exact
number, if there is no significant increase in volume when the breakout
occurs, then avoid that stock. If you have purchased it with a buy-stop
order, then sell it for a fast profit when it advances after the breakout
(which it will usually do)."* Note the primary wording sells **into the
post-breakout advance** ("for a fast profit when it advances"), slightly
softer than the secondary paraphrase's "first rally or on break below the
breakout level". This is the passage that licenses F5
`volume_confirm_at_fill`'s eject branch (async-v2 plan §3-F5): a held
volume-unconfirmed breakout is a spine item-3 violation; the eject is
inseparable from the flag. Known implementation nuance: the F5 runner sells
at the next open unconditionally rather than into the advance — a timing
dial, not a faithfulness violation of the sell rule itself.

**Resolved question (2026-08-21) — which week does at-fill confirmation
measure?** The fill week's *completed weekly bar*, which under
screen-below-the-anchor entry (rt) is the breakout week itself — the same bar
§4.2's rules above address. A pre-breakout screening week's ratio (measured by
the screener) and the fill/breakout week's ratio are different weeks and can
legitimately disagree. The daily-chart variant is a footnote in Ch. 4: *"look
for a volume increase on the breakout day of better than twice the average
volume of the prior week"* — daily is the exception, weekly the default
instrument. Consequence observed in backtest: in quiet-volume melt-up regimes
(e.g. 2019H1) most breakouts genuinely fail 2×, so a high eject rate is the
faithful cost of the gate, not a defect
(`dev/notes/inspect-6mo-trade-dissection-2026-08-21.md`).

### 4.3 Overhead Resistance (Ch. 4)

**Grading system:**
- **A+ (Virgin territory):** Stock has never traded above this price, or hasn't in 10+ years. No sellers wanting to "get even." Most explosive potential. (Example: Allegis 1987 — new 10-year high, rocketed 30 points)
- **A (Clean):** No significant resistance on 2.5-year chart. Minor old resistance only.
- **B (Moderate):** Some resistance overhead but not dense.
- **C (Heavy):** Dense trading zone just above breakout. Stock will use up buying power getting through this zone. (Example: Pan Am 1987 — resistance at 6½, 7, 8 → mediocre performance vs Allegis)

**Key concept:** "Support, once broken, later becomes resistance." Prior trading ranges above the breakout are ceilings the stock must push through.

**Long-range perspective:** Check 10-year price history. If breakout is a new 10-year high → strongest signal.

**Older resistance is less potent.** Over time, more investors take losses, reducing the supply at old price levels.

### 4.4 Relative Strength (Ch. 4)

Formula: `RS = price_of_stock / price_of_market_average` (computed weekly, same day each week, preferably Friday).

**Rules:**
- Positive RS trend + positive other criteria → buy
- Negative RS in negative territory → NEVER buy, no matter how good other factors
- RS crossing from negative to positive territory while all other criteria met → A+ bonus signal
- Strong RS on a stock that breaks DOWN → don't short it (but still sell if you own it)
- Weak RS on a stock that breaks UP → be suspicious, likely mediocre performer

**Mansfield zero line:** RS divided by its own long-term average. Above 1.0 = positive territory, below = negative.

**Territory and direction are two separate reads** (resolved against the book 2026-08-25, issue #2380). Being above the zero line is not by itself a buy qualification — a *declining* RS line disqualifies a stock even in positive territory: "when you see inferior action in the RS line compared to the price performance, don't ever buy that stock" (Ch. 4). Chart 4-16 is the worked case: price trending sideways in a range while "the RS line is telling us to look out below. It is trending lower." Conversely the zero line is not an absolute veto in either direction — "don't think, however, that you can never buy a stock below the zero RS line, or that you can never short a stock above the zero line. If the relative strength is in good shape and improving and all other criteria are positive, then go for it" (Ch. 4) — the hard rule is only: never buy when RS "is in negative territory *and it remains in poor shape*."

*Implementation gap this exposes:* `Weinstein_types.rs_trend` has no positive-territory-declining state, so `Rs._classify_trend` collapses that case into `Positive_flat`, which the screener admits. Adding the state changes admission + scoring for a real cohort and so needs an experiment-gated change rather than a drive-by. (Addressed by #2556: `Positive_declining`, behind default-off `enable_rs_positive_declining`.)

**Short side — the direction read is the permission clause (resolved against the book 2026-08-26, PR #2563 review).** The §4.4 long-side text above only reaches the short side by inference ("in good shape *and improving*" — a falling line fails the second conjunct). Ch. 7's short-selling criterion 4, "Relative Strength", states the rule directly and is the stronger authority:

> "Never sell a stock short that has very positive relative strength (RS), especially if the RS line is trending higher. If such a stock breaks down and you own it, of course you'll sell it; but you do not want to sell that stock short. **While it's OK if the relative strength is above the zero line on the Mansfield chart, it must have clearly topped out and started trending lower.** It is even more negative if a breakdown on the price chart is accompanied by a drop into negative territory by the RS line." (Ch. 7)

So being above the zero line is *not* by itself a short veto — it is a veto only until the line has "clearly topped out and started trending lower". That yields a three-way split over the positive-territory states, all of it book-stated rather than inferred:

| RS state | short? | why |
| --- | --- | --- |
| `Positive_rising` | **blocked** | "especially if the RS line is trending higher" |
| `Positive_flat` | **blocked** | has not "clearly topped out and started trending lower" — fails the permission clause |
| `Positive_declining` | **allowed** | above the zero line, topped out, trending lower — the permission clause verbatim |

Chart 7-20 (U.S. Steel 1974) is the counter-case the criterion is built on: strong, still-healthy RS at the support violation, and the short did not work. Chart 7-21 (Allen, late 1972) is the positive case — RS "weakened badly and pierced the zero line" (the "even more negative" variant, i.e. a *further* qualification beyond the minimum, not the minimum itself).

### 4.5 Big Winner Detection — Triple Confirmation (Ch. 5)

A stock gets A+ rating if ALL THREE present:

1. **Volume explosion:** Breakout volume ≥ 2× recent average (preferably 3×+), AND volume remains heavy in following weeks
2. **RS breakout:** RS line moves from near the zero line into positive territory on the breakout
3. **Pre-breakout advance ≥ 40%:** Stock already advanced significantly during Stage 1 base before breaking out — shows accumulation by smart money

**Book examples:** Anthony Industries (volume 3×, RS crossed zero, pre-breakout advance >40% → +300%). National Semiconductor 1973 (tripled during base, RS went positive, volume 3× → +150% in 3 months, during a bear market). Blocker Energy (volume 5×, RS went positive, +200% pre-breakout → +600%).

"When you find one of these special big-winner patterns, invest much more heavily in it because the probabilities are great that you have a grand-slam home run on your hands."

**Low prices disguise big winners (Ch. 5, resolved 2026-11-13).** Several of the chapter's big winners broke out at low prices: Blocker Energy at about $1 ("although the low price disguises it, there was one heck of an advance before the breakout"), Keystone Consolidated from under $5, Anthony Industries at about $10. The sentence just before "invest much more heavily" is about price level: on the arithmetic Mansfield scale, "when a low-priced stock advances sharply, the low-priced action looks miniscule even though the percentages are large." The book gives no price rule. What it records is that the chapter's tail cases are often cheap and that their percentage moves are easy to under-read. The default-off `Price_band_seeded` screener tie-break (`Screener_ranking`) cites this passage. It adjusts the tie-break dial and changes no spine item.

### 4.6 Continuation Buys (Ch. 3, ~lines 2214–2238)

A second category of buy signal that occurs within an established Stage 2 uptrend — distinct from the initial breakout.

> "There is one other very profitable time to do new buying. It occurs after a Stage 2 advance is well underway, when the stock drops back close to its MA and consolidates. It then breaks out anew above the top of its resistance zone... This is called a continuation buy."

**Trader-vs-investor framing:**

> "This type of buy is more suited to traders than investors. But investors, too, should be willing to do some late Stage 2 buying when the overall market is very strong and there aren't many initial breakout opportunities left."

**MA-trending-up requirement (mandatory):**

> "The moving average should be clearly trending higher. This is important! Just as a marathon runner needs something left in reserve for the finish, so does a Stage 2 advancing stock. If the MA starts to roll over and flatten out, you don't want that stock."

**Key distinctions from initial breakout:**

- Greater risk of false breakout (stock is further along in Stage 2).
- Probabilities are "overwhelmingly high" that the advance will be rapid if conditions hold.
- Volume confirmation still required; pullback-to-MA on low volume is the setup.
- **Inapplicable in early bull markets** (plenty of initial breakouts; no need to chase continuation buys).
- **Most relevant in late bull markets** (1986–1987 example: few first-time Stage 2 buys left, continuation variety still occurring).

**Implementation note:** Continuation buys are a distinct buy_reason enum value from initial breakouts — they share the same volume + RS checks but the MA-slope check is stricter (MA must be *clearly* trending higher, not merely flat-to-rising). Source: Ch. 3, ~lines 2214–2238.

**Resolved question (2026-09-29, #3038) — does a trader classify stages and
qualify buys on a 10-week MA instead of the 30-week?** No. The glossary entry
"Moving Average" (opening chapter) says "a 30-week moving average (MA) is the
best one for long-term investors, while the 10-week MA is best for traders to
use", but the same passage defines the trader's buy against the **30-week**
MA: "For a trader, who wants action, the ideal time to buy a stock is when it's
already above its 30-week MA, when the MA is rising. The trader's ideal entry
point is after a stock consolidates in a new trading range and pulls back close
to the moving average, then breaks out again above resistance". That is the
continuation buy above. The book mentions the 10-week MA only there and in a
footnote defining it ("this Friday's closing price … added to the prior nine
Friday closings and then divided by 10"). It never says what the trader
applies it to.

So a faithful trader preset keeps stage classification and buy qualification
on the 30-week MA, and uses continuation buys as its characteristic entry.
Using the 10-week MA for trade management (e.g. the trailing stop) is an
adaptation, not a book rule, and must be labelled as one. A 10-week *stage*
MA is not supported by the book. The 2026-06-01 SPY-only "trader 10wk" test
changed exactly that, and its REJECT speaks to that interpretation only.

**Resolved question (2026-10-03, #3069) — where does the initial stop go on a
continuation buy: below the consolidation (pullback) low, or below the original
Stage 1 base?** Below the consolidation low. The book gives no
continuation-specific stop rule: Ch. 3's continuation passage covers the MA
condition, the false-breakout risk, and sizing ("the proper tactic when dealing
with this type of breakout is to buy your entire position when it overcomes its
significant resistance"), and says nothing about the stop. The stop comes from
the general Ch. 6 rule, which is stated against the trading range the stock
breaks out *of*: "Stock XYZ was in a trading range of 18¼ to 20¼ before it
broke out … the initial stop was set under the round number", and "When you
set your initial stop, pay less attention to the MA and more to the prior
correction low … the stop should be placed right below the significant floor
of support." For a continuation buy that range is the consolidation near the
MA ("drops back close to its MA and consolidates. It then breaks out anew
above the top of its resistance zone"), so the floor is the consolidation /
pullback low. The original base is many weeks and often 100 %+ below; it is not
the range the breakout leaves, and a stop there would contradict the §5.1
sizing logic (risk measured from the breakout to the floor just under it).
This is an application of the general rule, not a quoted continuation rule;
label it as such in code docstrings. Because the consolidation sits close to
the rising MA, the consolidation low and "below the MA" usually coincide.

### 4.7 Order Mechanics — GTC Buy-Stop-Limit (Ch. 3 ~lines 2450–2490, Ch. 4 checklist ~line 4178)

Weinstein's prescribed order for entering a breakout is fully specified — and
neither half of it matched our implementation until 2026-08-05:

> "Enter buy-stop orders for all three stocks on a good-'til-canceled (GTC)
> basis. This means that you have a standing order with the specialist until
> you either cancel the orders or they are actually executed... You may be
> surprised two or three weeks later when you find out that you bought 2,000
> shares of Widget Technology. Here's how your buy order should now read:
> **Buy 1,000 XYZ at 12⅛ stop – 12⅜ limit – GTC.**"

Ch. 4 buying checklist repeats it: *"Put in your buy-stop orders for half of
your position... Use buy-stop orders on a good-'til-canceled (GTC) basis."*

**The two load-bearing properties:**

1. **GTC persistence.** The order rests for WEEKS until executed or cancelled —
   a slow breakout still fills (the "surprised two or three weeks later" case).
   NOTE (2026-08-05 diagnosis): the simulator's pending orders already persist
   at the engine level (TIF is inert — pinned by
   `test_gtc_entry_persistence.ml`), but this property is currently moot
   because sim entry triggers sit at the CURRENT CLOSE and fill within a bar
   (see below). GTC-persistence semantics only become meaningful for a live
   weekly-re-issued ticket (which DOES lapse between reports) or for a sim
   whose triggers rest at the breakout level E — see
   `dev/notes/bke-order-diagnosis-2026-08-05.md`.
2. **Tight limit band (~+2% in his example: 12⅛ stop / 12⅜ limit).** A gap
   through the band is NOT chased — but under GTC a refused gap is not a lost
   trade either; the resting order fills on a pullback into the band. The band
   is do-not-chase; GTC is don't-miss. The two work as a pair.

**Volume is judged AT the fill, not at placement.** The GTC ticket is written
before the breakout, so breakout-week volume cannot be known when the order is
placed; §4.2's confirmation applies to the week the ticket fills. When the
fill's volume does NOT confirm, the book says sell quickly (see §4.2, "the
low-volume-breakout SELL rule" — SECONDARY-VERIFIED provenance there). This is
the §4.7 half of F5 `volume_confirm_at_fill` (async-v2 plan §3-F5).

**What the book does NOT sanction:** buying inside the trading range below the
breakout level (an order anchored at the current price when the designed
ticket's stop is above, at the graded resistance). As of 2026-08-05 the
simulator does this BY DESIGN on every entry — `effective_entry_price` (G14
fix B) anchors `CreateEntering.entry_price` to the latest close, not the
screener's `suggested_entry`, so even the #2202 StopLimit arm triggers at the
current price while the weekly report prints "BUY STOP @ E". See
`dev/notes/bke-order-diagnosis-2026-08-05.md` — the three layers (report=E,
sim=current close, book=E+GTC) diverge, and reconciling them is an open
design decision.

**Entry level within the range:** the checklist anchors the buy-stop at the top
of the CURRENT trading range ("write down the price that each would need to
break out"), with deep overhead resistance a discard criterion only when
NEARBY. Our resistance mapper's 520-week graded top is a deliberately
conservative alternative anchoring (false-virgins protection) — an open design
axis, not book-settled.

**Resolved (2026-08-30, BOOK-CHECK from PR #2587): what cancels a resting GTC
buy-stop?** The book's only cancellation criterion is **pattern change plus
discretion, never elapsed time**. Ch. 3 quiz answer 5: *"A GTC order means
just that—good-'til-canceled. But don't forget to keep records and cancel it
if the pattern changes and you later change your mind."* No time-based cancel
appears anywhere; there is also **no weekly-lapse protocol** — the "surprised
two or three weeks later" passage assumes orders rest multi-week unattended,
so an unbounded sim rest is not obviously a simulation artifact. Consequences
for the two mechanisms tested under #2405: (a) the **condition-based** cancel
(weekly re-screen of the resting ticket) is the closer reading of the book's
criterion — it was measured at −137pp and REJECTED (ledger
`2026-08-18-entry-ticket-rescreen`); (b) a **time-based backstop** is NOT a
book rule but is a faithful *adaptation* only in the outer-bound sense: a
base that has produced no fill for 52 weeks (~17× the book's stated rest
horizon) has, with near certainty, "changed" in the book's sense, so a
52-week backstop approximates the record-keeping discipline the book demands
without re-introducing the rejected re-screen. Shorter clocks (13/26w) sit
closer to trading-range noise and carry no such argument.

### 4.8 Choosing among qualifying candidates (Ch. 4, Ch. 6) — resolved 2026-12-06

Question (from `dev/notes/scoring-review-2026-12-06.md`): does the book rank
candidates by a score, and what does it use to choose between stocks that all
pass?

- **The book narrows a list by elimination; it never adds points.** Ch. 4,
  "Quick Reference Guide on Buying": list the stocks in favourable groups,
  "Discard those that have overhead resistance nearby", then "Narrow the list
  further by checking relative strength", then place buy-stops "for those few
  stocks that meet our buying criteria". The book's "A+" grades two specific
  things, overhead resistance (§4.3) and the triple confirmation (§4.5). The
  screener's additive score and letter grade are engineering constructs.
- **The last discriminator is the stop distance.** Ch. 6: calculating the stop
  before the order gives "an additional filter working for you when you narrow
  down your list of buy candidates". With "three great buys" whose stops sit
  11 %, 15 % and 5 % below the breakout, "all other factors being equal, stock
  C is your best choice from a reward/risk point of view". The same passage
  carries §5.1's 15 % limit.
- **Base size is the book's one statement about upside.** Ch. 4: "the bigger
  the base, the bigger the move"; Ch. 3: "the bigger the base, the greater the
  upside potential". No number is given. Not computed by the screener as of
  2026-12-06. Screened 2026-12-26 (#3890,
  `dev/experiments/base-length-screen-2026-12-26/`): no build on a flat-average
  measure of base length, which misfiles breakouts from long bases. A fair test
  needs a base label that ends at the breakout.
- **Distance above the 30-week MA is not limited or scored.** The chart examples
  break out within about 15 % of it. Screened 2026-12-26 (#3892,
  `dev/experiments/entry-distance-screen-2026-12-26/`): no build. Names listed
  20 % or more above doubled 17.1 % of the time against 3.7 % within 15 %, while
  the typical far trade did worse (median −7.1 against −1.5 %).
- **Sizing is equal dollars, heavier for the big-winner pattern.** Ch. 4
  (diversification): "use approximately equal dollar amounts", 10 to 20 stocks
  for a six-digit portfolio and five or six for a small one. Ch. 5 adds "invest
  much more heavily" for the triple confirmation (§4.5). The code's
  fixed-risk-per-trade sizing (`Portfolio_risk.risk_per_trade_pct`) is an
  adaptation: it gives a narrow-stop position more dollars than a wide-stop one.

### 5.1 Initial Stop Placement

- Place below the significant support floor (prior correction low) BEFORE the breakout
- **Round number rule:** If stop lands near a round number (e.g. 18⅛), place it just BELOW the round number (17⅞). Buy orders accumulate at round numbers creating support — if that level is violated, real trouble.
- Same applies at half-points (18⅝ → place at 18⅜)
- Enter stop immediately as GTC (good-til-canceled) when you buy
- **Pre-calculate stop before buying.** If stop requires >15% risk from entry → prefer other candidates.
- **No automatic percentages for investors** (Ch. 6: "investors should never use automatic percentages"). The 4–6%-below-breakout stop when no reaction low exists is the trader's fallback — see the resolved question under §5.3.

**Resolved question (2026-09-02) — can a stop entered at purchase be
triggered by the entry bar's pre-fill range?** No. The book's instruction
(Ch. 6) is to enter the protective GTC sell-stop *as soon as the stock is
bought*, so that the position is never unprotected; the stop is a resting
order that exists only from the fill forward. A low printed earlier on the
entry day — which for an E-anchored buy-stop is the normal case, since the
fill happens on the way up through E — cannot execute an order that did not
yet exist. The simulator's step order (fills before the strategy) had been
judging the freshly-filled position against that day's completed bar and
stopping it on the pre-fill low (`dev/experiments/arc-rerun-2026-09-01/README.md`
§D2: 173 of 3,029 entries on the 26y arc). Implementation:
`stops_config.stop_skip_entry_bar` (PR #2642; default-on since 2026-09-03, PR #2648, with paired goldens);
post-run guard V14 (PR #2641). Settled by qc-behavioral review 5096349477
reading the source text (local session).

**Resolved question (2026-09-15) — is a portfolio drawdown-breaker exit
(`force_liquidation`) a stop-discipline failure in every stage, long or
short?** Yes. Ch. 6 makes the protective stop non-optional: the sell-stop is
entered GTC the moment a position is opened ("never be left unprotected"),
the stop level is computed *before* the buy and used as a candidate filter,
and purchases are limited to cases where the initial stop sits no more than
~15 % below the purchase price. Ch. 6 closes with the pledge to never hold
any stock, long or short, without a protective stop, so that "no single
position will cripple your portfolio". A position that survives to be
liquidated by a portfolio-level breaker therefore failed the per-position
stop discipline regardless of its stage at exit — the book's rule is about
protecting the position from the first bar, not about the stage it was in
when the damage arrived. Implementation: trade-audit rating R7 = `Fail` for
`force_liquidation` exits (PR #2813). Settled by qc-behavioral review of
#2813 reading the source text (local session). Open design question (not a
book question): whether the breaker shape should stay under R7 or get its
own rating id — R7 now carries two meanings (stop never placed / breaker
exit); nothing in `docs/design/` defines the R1–R8 taxonomy, so this is a
`dev/status/trade-audit.md` decision, not a faithfulness one.

### 5.2 Trailing Stop — Investor Method

State machine with explicit transitions:

```
STATE: INITIAL
  stop = below prior correction low / below round number
  WAIT for first substantial correction (8-10%+)

STATE: FIRST_CORRECTION
  stock corrects 8-10%+, then starts rallying back toward prior peak
  WHEN stock rallies back near prior peak:
    IF correction_low < MA:
      new_stop = below(MA)
    ELSE:
      new_stop = below(MA)  -- keep below MA even if correction held above
    TRANSITION to TRAILING

STATE: TRAILING (repeat for each correction cycle)
  AFTER each correction (8-10%+) + recovery back near prior peak:
    new_stop = below(min(correction_low, MA))
    -- "the sell-stop was always kept below the MA even if the correction
       low held above it" (Ch. 6, Merck example)
    -- "Continue moving the sell-stop up as the MA advances (points E, G, I)"
       — each successive ratchet uses the current (risen) MA, so stops
       trend upward across correction cycles
    -- always below round numbers
  BETWEEN corrections: stop stays put
    -- "give stock plenty of room while MA is rising sharply"
    -- "don't raise stop until stock rallies well off the low"

STATE: STAGE3_TIGHTENING
  TRIGGER: MA flattens out, stock oscillating around MA
  CHANGE: pull stop tighter — below correction_low even if ABOVE MA
  Rationale: higher risk zone, protect profits aggressively

STATE: EXITED
  stop is hit → sell, no questions asked
  IF whipsaw (stock later breaks out again): acceptable to re-buy
    — treat the lost points as insurance premium
```

**Resolved question (2026-08-23, from #2492's BOOK-CHECK-NEEDED):** *When a
correction cycle completes but the stop it implies is at/below the resting
stop, does the reference point advance to the new cycle's structure, or stay
pinned to the older, deeper low?* — **It advances.** In the Ch. 6 XYZ
walk-through every successive raise is computed from that cycle's own
correction low and the current (risen) MA ("The next decline to point G
terminates right at the MA at 32⅛… the stop should be raised to 31⅞"), and a
cycle whose implied raise is trivial still hands the reference to the new
structure — the stop simply doesn't move: "Since point M is at 46½, which is
so close to the 46 stop, you need not raise the stop for such a trivial
change." There is no case where a reference stays anchored to an older low
across completed cycles. The never-lower rule constrains the STOP, not the
anchor. (Implication: an implementation whose anchor is a monotone min seeded
at entry, never resetting on a completed-but-non-improving cycle, is an
artifact — the book's anchor is per-cycle. See issue #2486 / PR #2492.)

**Resolved question (2026-09-26, `tightened_can_ratchet`, #2974):** *In the
Stage-3 tightening zone, which lows does the stop move under, and when?* —
**Each successive correction (reaction) low, once the stock has rallied back
off it.** Ch. 6 XYZ: after the MA "flattened out after point I", the stop
moves "under the correction low at point K even though it is above the MA";
a later low only trivially above the stop need not be used ("such a trivial
change", point M). The timing rule is the same as in Stage 2: don't raise
"until after the stock rallies well off the low ... back close to prior peak"
(Skyline: the stock "dropped a bit, and then advanced", and only then is the
stop raised to that low, L). The book gives **no separate
depth** for a topping-zone reaction — its only correction figure is "at least
8 to 10 percent" — so the implementation defaults the depth knob to 8% and
keeps it separately sweepable.

### 5.3 Trailing Stop — Trader Method

More aggressive than investor:
- Don't wait for MA violation — exit when pattern deviates from plan
- Use 4-6% initial stop if no nearby prior peak (place above round number)
- Lower stop after each rally peak that fails and stock drops to new low
- Never stay with a short that moves above its 30-week MA, even momentarily
- Use downsloping trendlines as additional stop guide (when ≥3 touches form)

**Resolved question (2026-09-25) — is the 4–6% flat initial stop an investor
rule or a trader-only fallback?** Trader-only, on both sides. Ch. 6 ("When to
Sell"), in the trader's XYZ breakout example: set the stop under the closest
prior reaction low; "If there isn't any, then you can play the following
numbers game. While investors should never use automatic percentages", the
big-winner breakouts rarely pull back more than 4 to 6 percent below the
breakout point, so the trader may place it there. Ch. 7 repeats the split for
shorts: "the initial buy-stop should not be handled in the same manner as for
the investor" — the trader uses a close prior peak, else 4–6% above the
breakdown level. The investor's initial stop is always structural (§5.1:
below the prior correction low; §6.3: above the prior rally peak), and if that
needs >15% risk the instruction is to prefer other candidates, not to
substitute a percentage. Implementation: `require_structural_stop`
(default off) skips candidates whose initial stop is the `Buffer_fallback`
automatic percentage (skip reason `No_structural_stop`).

### 5.4 Don'ts for Selling (Ch. 6)

1. **Don't base selling on tax considerations.** (Resorts International story: held from 20→65, wouldn't sell for taxes, rode it back to 20.)
2. **Don't base selling on dividend yield.** If stock enters Stage 4, the price decline wipes out years of dividends.
3. **Don't hold hoping it will "come back."** The market doesn't know or care what you paid.

### 5.5 Swing Rule — Target Projection (Ch. 6, 7)

For estimating upside/downside targets:
```
BUY target:  low_in_base (A) → peak forms → drops to new low (B)
             → rally exceeds peak → target = peak + (peak - A)

SHORT target: high_in_top (B) → drops to low (A)
              → if stock breaks below A:
              → target = A - (B - A)
```

"Usually quite accurate" — use to know when to take partial profits.

### 5.7 Stop trigger vs. stop update — resolved 2026-09-05 (Ch. 6, "Stop-Loss Rules")

**Question (from the #2678 review):** does Weinstein's protective stop fire only on a
weekly close below the level, or intraday when the level trades?

**Answer: intraday, as a resting order.** Ch. 6 describes the protective sell-stop as a
good-til-cancelled order placed with the broker at a specific price that executes when that
price is hit (it converts to a market sell at that moment). What is *weekly* in the method is
the re-evaluation of the stop's LEVEL: the trailing stop is moved up only after a weekly bar
confirms a new correction low above the previous one (§5.2/§5.3). So the two cadences are
separate concerns — trigger = continuous, level update = weekly — and the implementation
contract in `trading/trading/weinstein/strategy/lib/stops_runner.mli` (`stop_update_cadence`:
`Daily` raises the trail every tick, `Weekly` raises it only on the week's final trading day;
both check the trigger every tick) mirrors the book. An earlier version of the qc-behavioral
L3 row ("stop triggers on weekly close, not intraday") conflated the two and is retired.

Measured consequence (`dev/experiments/stop-width-cadence-surface-2026-09-05/`, §Correction):
under `Weekly` the trail rests lower between Fridays, so at wide initial widths fewer shakeout
lows reach it — a level effect, not a timing effect; stop exits fall on Mon–Thu in the same
proportion under both cadences.

### 5.6 Laggard Rotation (Ch. 4, ~lines 4929–4933)

An active position-management rule that fires *before* the trailing stop is hit — exits a lagging position mid-Stage-2 to redeploy into a stronger candidate. Complements §5.2 STAGE3_TIGHTENING, which tightens the stop once the MA flattens; laggard rotation operates earlier in the position lifecycle, while the MA is still rising.

**Surrounding context:**

> "The proper way to look at your stocks is to make believe that each position is the only one you have. If it's acting fine, great, ride with it. But if it's lagging badly and acting poorly, lighten up on that position even if the sell-stop isn't hit. Move the proceeds into a new Stage 2 stock with greater promise."

**Key rules:**

- Evaluate each position in isolation — do not let winners subsidize laggards.
- "Lagging badly and acting poorly" is the trigger, not a stop breach. Poor relative action mid-Stage-2 is sufficient.
- Proceeds move immediately into a fresh Stage 2 breakout with better RS and volume characteristics.
- Does NOT replace the trailing stop — the stop remains in place; this rule fires earlier as a discretionary exit.

**Implementation note:** Laggard rotation is a separate exit_reason from stop_hit and stage3_tightening. It is optionally configurable (some investors prefer to let stops do all the work); the default Weinstein method uses it. Source: Ch. 4 §portfolio sizing, ~lines 4929–4933.

## 6. Short-Selling Criteria (Ch. 7)

**Mirror image of buying, with key differences:**

### 6.1 Short Entry Checklist

1. **Market** trend is bearish (DJI in Stage 4, majority of long-term indicators negative)
2. **Group** is negative (below 30-week MA, RS trending lower, several individual charts weak)
3. **Individual stock** had substantial prior advance, now in Stage 3 with flat/declining MA
4. Stock breaks below support AND below 30-week MA → Stage 4 entry
5. **RS has at minimum "clearly topped out and started trending lower"** — NEVER short a stock whose RS is strong *and rising*, even if it breaks down. Negative-and-deteriorating RS is the *ideal* ("even more negative"), not the threshold: above the zero line is acceptable once the line has topped and turned down. Full quote + the three-way state mapping: §4.4 "Short side — the direction read is the permission clause"
6. Minimal nearby support below breakdown point (steep prior advance with small congestion = ideal)

### 6.2 Key Differences from Buying

- **Volume NOT required for valid breakdown.** "Stocks can truly fall of their own weight." Volume increase is more bearish, but absence doesn't invalidate. (Jonathan Logan 1973: ultra-low volume on breakdown → crashed 90%)
- **Pullbacks less frequent.** Only ~50% of breakdowns pull back to the breakdown level (vs. >50% on breakouts). Traders should short full position on breakdown. Investors can do half on breakdown, half on pullback.
- **Head-and-shoulder tops:** Most bearish formation. After sharp Stage 2 advance, left shoulder → head → right shoulder with declining volume on right shoulder. "The bigger the top, the bigger the drop." Wide swing from neckline to peak = more vulnerable.

### 6.3 Short Stop (Buy-Stop) Rules

- Initial buy-stop: above prior rally peak (above round number)
- Trail down as stock declines, lowering after each rally peak that fails
- When MA levels out (Stage 1 base forming): place stop above resistance even if below MA
- Use downsloping trendlines for partial profit-taking

**Resolved question (2026-10-06, PR #3157 review) — when, and to where, is an investor's short buy-stop
lowered?** Only after a failed rally, never bar by bar. Ch. 7 (the protective buy-stop walk-through,
Chart 7-34): while the short is below its declining 30-week MA, "give it plenty of room to swing". After
the first selloff low and "the first significant oversold rally of at least 8 percent", you "get set to
lower" the stop, but "don't actually alter the buy-stop until after the rally reaches its peak" and the
stock "moves back toward its prior low". The new level is right above that rally peak (round number), and
while the MA is still declining it goes above the MA if the peak fell short of it. "When the MA levels
out, become more aggressive" — press the stop right above the rally peak. Once a Stage 1 base forms and
the MA no longer declines, the stop goes above the significant resistance even if that is below the MA.
A nudge slightly above the declining MA is "only a cause for concern if it moves significantly above
it". Implementation: `tightened_can_ratchet = true` (`ratchet_tightened_swing`, both sides: 8 % reaction
plus recovery) is the faithful short trail. `short_tightened_ratchet_follows_decline` (#3145, default off)
anchors on the running minimum of single-bar highs — side-correct but tighter than the book (any bar
~0.5 % above the lowest high exits, no failed rally required); it is a stop-study arm, not the faithful
baseline.

## 7. Order Execution Notes (Ch. 3, 7)

- **Buy entries:** Use GTC buy-stop orders. `Buy 1,000 XYZ at 25⅛ stop – 25⅜ limit – GTC` (limit ¼ point above stop for active stocks)
- **Short entries:** Use wider limit due to uptick rule. `Sell short 1,000 XYZ at 29⅞ stop – 29⅜ limit – GTC` (limit ½ point below stop)
- **Weekend homework:** Scan chart book each weekend (~1 hour). Make list of potential buys. Enter GTC orders. Everything automatic, non-emotional.
