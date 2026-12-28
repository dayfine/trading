---
name: project_launchd_ulimit_native_picks
description: Native weekly picks under launchd hit "Too many open files" (soft limit 256); wrapper now raises ulimit -n (12-19)
metadata:
  type: project
---

12-19 Saturday picks (first native run) failed at step generate: `Too many open files` writing the snapshot. launchd soft maxfiles = 256; Docker had a high limit. Fixed in `~/.local/bin/trading-weekly-picks.sh` (local, not in repo) with `ulimit -n 65536`. Any launchd job running native OCaml binaries needs the same.

**How to apply:** if a native script fails only under launchd/cron, check `ulimit -n` first. Related: [[project_native_toolchain]].
