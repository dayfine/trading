---
name: project-symbol-change-rerun
description: "Rerun 2026-12-30 on lists that follow renamed companies (VTIQ to NKLA) with true_dollar_volume: data checks PASS, becomes the record; band 1.64-1.92 log, median 1.91; the change in return is inside noise"
metadata:
  type: project
---

User on VTIQ: "fix and correct?". Rule on every list, then five-seed rerun, switch if data checks pass whichever way the return moves. Results PR #3972 (`2ef0c0e63`); switch merged as #3973 (`9168dddd7`), #3957 closed; record = `dev/experiments/record-live-rule-2026-12-30/`; forward track `live-rule-9168dddd7`. Build `1c9369011`, warehouse `live-rule-13161`.

- Data checks PASS: faulty trades 0.65-0.96 % of results per seed (limit 5 %; the previous record had 3.81-4.30 %).
- Returns to 2026-06-26: 542/575/585/415/581, median 575 % vs 536 % on the previous record (median delta +0.044 log, inside noise). Drawdown 33-39 %, median 35. SPY with dividends 701 %.
- List rule alone: -0.195 log, because NKLA's stored volume was 30x too low (later reverse split) so it could not be bought. Adding the volume flag: +0.237, nearly all NKLA. NKLA sets the maximum drawdown in 4 of 5 seeds.
- `true_dollar_volume` was my choice as kit author, not the user's request. The code default is still off.

**Why:** a comparison decided by one name twice running is not evidence about a rule.
**How to apply:** use the new band in pre-registrations; print each delta with and without its largest trade. The flag reads volume from the bar store, so leftover `fetch_test_bars.sh` files change trades. Related: [[project-live-rule-universe]], [[project_true_dollar_gate_chain_w]].
