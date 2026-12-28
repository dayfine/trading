---
name: project-index-prior-stage-ab
description: "#3883 defect 1 (macro never knew the index's previous stage): 26y K=5 A/B INCONCLUSIVE, median -0.105 log, 5/5 negative, all from one missed trade (MMYT); USER 12-27: turn it on (PR #3917)"
metadata:
  type: project
---
Flag `index_prior_stage_from_bars` (added default-off #3894; default ON by user decision 2026-12-27, PR #3917, merged `e2778c7cf`), kit #3895, results PR #3914 (merged 2026-12-27, `16a30926d`).

Result: delta per seed -0.138 / -0.038 / -0.105 / -0.076 / -0.122, median -0.105, 5/5 negative; drawdown change 0. INCONCLUSIVE under the pre-set rule. The whole loss is MMYT (listed 2023-10-06, +154.5 %), never bought with the flag on. Without it the direct effect is -0.002 to +0.037.

Cause: all ten closed Fridays come from the code voting Bearish when the index is in Stage 3; the book (reference section 2.1) calls that caution, not a veto.

Options put in RESULT.md for the user: keep off, adopt as is, correct both halves together (previous stage + neutral Stage 3 vote, needs a new default-off field and pre-registration, nearly inert at the gate), or stop.

**Decision:** user said "Turn it on" 2026-12-27, after being told I recommended leaving it off.
**Why:** faithfulness fix, taken knowingly; not an Accept, no return claim.
**How to apply:** pin `false` to reproduce any run made before the flip. The A/B ran with shorting off; in the 7-stock lifecycle test the flag opened 3 extra losing shorts. The Stage 3 = Bearish vote is still open. Related [[project-momentum-index-period]], [[project-26y-path-noise-floor]], [[project-live-rule-universe]].
