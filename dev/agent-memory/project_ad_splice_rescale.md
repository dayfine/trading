---
name: project_ad_splice_rescale
description: ad_splice_rescale (#3834/#3835) K=5 26y A/B = GATE-INERT: index moves after 2020-02-10 join, macro trend never; flip is user's data-correctness call
metadata:
  type: project
---
#3834 A/B (results PR #3879, 2026-12-24): `ad_splice_rescale` on vs off at momentum_period 40, K=5 26y top-3000.
RSWIRED 5/5 (index differs after the 2020-02-10 NYSE/synthetic join), MACRODIFF 0 of 1335 Fridays, trades identical
5/5 -> pre-registered row GATE-INERT. Momentum vote is a sign; RS and REF never have opposite signs post-join (both cross zero on the same dates; mixed-window closest REF 81.7 vs RS 279.3, 2020-11-13, k1-k4).
REF reproduced the #3831 MI40 arm byte-for-byte on a later build (strategy path unchanged since 12-16).

**Why:** enabling it is free on end value; it is purely a data-correctness call. Live picks read the synthetic tail
weekly, so a future near-zero sign could differ.

**How to apply:** #3835 stays `do-not-merge` until the user decides; a default flip is its own blast-radius PR after
#3835 merges. Related: [[project_momentum_index_period]], [[project_breadth_fix_ad_frozen]].

**USER 12-25:** lift do-not-merge, merge #3835 default-off (data-correctness call); rerun branches deleted.
