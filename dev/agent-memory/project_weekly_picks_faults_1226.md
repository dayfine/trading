---
name: project-weekly-picks-faults-1226
description: 12-18/12-24 picks published at 354c52025 after four faults (partial prices on 429, shorts cap, Thursday replay, manual publish); how to rerun and check a weekly list
metadata:
  type: project
---
Picks for 2026-12-18 and 12-24 (three profiles) were published 2026-12-26 at `354c52025` (#3899), replacing the partial 12-18 lists at `4f4917439`.

- **429s counted as missing names (#3896):** a refused EODHD download silently shrank the stock list to about a third. Look at the eligible count: about 3,300 record, 3,700 live-size.
- **Shorts cap (#3897):** the cap cuts by score BEFORE names without a structural stop are dropped, so 100 hid UNM and the banks. Now 1000, shorts profile only.
- **Holiday-week list (#3898):** a Thursday as-of replayed 52 Thursdays. Still open: tickets first placed from a holiday-week list never show later (next 2027-01-01).
- **Watchlist "invalidated" is false for fallback-stop skips:** their stop is a 4 % placeholder, often already breached.

**Why:** each fault passed validation with 0 findings; only reading the lists caught them. A rerun I started published a broken 12-25 list, since reverted.
**How to apply:** before publishing a list, check eligible count, standing-ticket dates (all Fridays) and known names by hand. The Saturday job publishes on its own. Related [[project-candidate-tracking-weekly]].
