---
name: project-score-floor-run
description: "Score floor K=5 (min_score_override 95/96) HARM both arms (#3772); any floor >90 drops the virgin re-admission class; follow-up 85/86/90/91 run requested 12-01"
metadata:
  node_type: memory
  type: project
  originSessionId: d0b6bd60-0f4e-4e98-8f9e-846275e033c2
  modified: 2026-12-01T18:07:37.216Z
---

Score-floor K=5 (PREREG #3769 at 1033bbf10, read #3772, 2026-12-01). The user asked "buy only >=95 / >=96".

- **Result: HARM both arms.**
  - F95: median Δ −0.497 log; −0.962 / −0.767 / −0.497 / −0.360 / −0.462 on k0–k4; 0/5 seeds positive.
  - F96: median Δ −1.024; 0/5 seeds positive.
  - S3 tripwire MATCH 5/5. Cloud image sha256:11be20ea9dd4.
- **Why: the score caps later-Stage-2 names at 90.** Those names get no stage points. The virgin re-admission class (15 % of S3 trips, mean w +0.87 % NAV against +0.37 % for early Stage 2, 14 of 41 doublers) therefore can never reach 95. At the record config, per-trip payoff falls as score rises.
- **Mechanism.**
  - The list drops below 20 on 57 % (F95) and 87 % (F96) of the open Fridays.
  - Invested share: 40 / 28 % against 53 %. The loss is almost all on Bullish-read days.
  - The freed cash goes to S3's cash skips, and they are no better.
  - A floor collapses the seed spread (SD 0.088 / 0.015 against 0.311).
- **Closed, do not revive at 95/96.** `min_score_override` stays at its default `None`. A score ceiling is not recommended either: it cuts 12 doublers and fails the W1 spine check.
- **Follow-up (user, 2026-12-01):** floors 85 / 86 / 90 / 91 "to get some sense", in a score-floor-2 kit. 90 against 91 isolates the re-admission boundary.
- **Weekly 20th-name score (C3 k0, 698 Fridays).** Mode 95 (26 %), then 85 (18 %), 80 (15 %), 90 (11 %). Below 95 on 62 % of Fridays; below 96 on 88.5 %. The 96–99 band is nearly empty (8 Fridays).
- **Ops.** On a parallel launch, three of five cloud sessions hit `ABORT: pull-dir` (R2). A relaunch restarts the download from zero. Stagger launches and retry.

- **Score-floor-2 (kit #3773, read 2026-12-05): F85 HARM −0.424 (0/5), F86 INCONCLUSIVE −0.191 (0/5 positive, 5/5 negative: 0.009 short of the HARM line), F90 HARM −0.437, F91 HARM −0.531 (k3/k4 of F85/F86 from the BASFY-quarantine rerun #3780; F86 cells byte-identical, S3 lifted +0.044/+0.063).** Tripwire 5/5, V6 20/20. Every floor ≥ 85 removes S3's sub-85 tier (72 % re-admissions scored 60–80, 12/41 doublers, ~80 % of the re-admission class's Σw), incl. reopen winners ODSY 2009-10 and MMYT 2023-10 on every seed; freed cash buys S3's cash-unfundable tickets (median trip −0.45 % NAV).
- Curve kinks are named trips: 85→86 = APPS/INVX/HLIT crowded out by 85-tier positions (85 tier: 238 trips, 0 doublers); 86→90 = INVX/PEGA/HLIT (score 88); 90→91 = MSTR (tie seed k0/k1). Mass points 85/90/95 = 42 % of entries → a floor is a recipe filter. Score payoff not monotone (sub-85 = only positive median).
- Axis: 3 HARMs ≠ the PREREG's 4 → no axis-close proposal; knob stays `None`, keep-as-axis. Contradicts tail-admission §5 "reserve-only-for-A+" as framed (sub-85 holds the reopen tail).
- **BASFY data defect**: one-bar 0.25× print 2017-10-06 (`data/B/Y/BASFY`, split 4:1 dated 10-17) stops S3/F85 k3/k4 at −74 % (w −5.5 %) → record k3/k4 low by +0.044 / +0.063 log (measured, BASFY-quarantine rerun #3780; issue #3775); biases udr-U4 and sf F95/F96 k3/k4 toward the variant. F86 bound was −0.186 / −0.200; rerun put F86 at −0.191. Issue #3775 (kind/finding) open.

Related: [[project-gate-before-cap-run]], [[project-edge-is-the-fat-tail]].
