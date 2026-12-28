---
name: project-native-toolchain
description: Since 2026-12-16 (#3843) local builds run natively on macOS via the trading-native opam switch; Docker optional, slated for deletion
metadata:
  type: project
---

Local OCaml builds run natively (PR #3843, merged 2026-12-16). `dev/lib/env_mode.sh` picks the host opam switch
`trading-native` when it exists, else the trading-1-dev container; `TRADING_ENV=docker` forces the container; CI
still runs in the Linux image (`TRADING_IN_CONTAINER`). `run-in-env.sh`, `docker_dune.sh` and the weekly picks job
follow it; the local Saturday wrapper `~/.local/bin/trading-weekly-picks.sh` skips Docker in native mode.

- Rebuild the switch only with `sh dev/lib/native_env_setup.sh`, never a bare `opam install`: owl needs Homebrew GCC
  (Apple clang 21 segfaults on owl_ndarray_maths_stub.c), -std=gnu17 and libgomp; an install that recompiles owl or
  async_ssl without that script's env breaks the switch (seen 12-16).
- Native tests: all OCaml suites pass with `TRADING_DATA_DIR=<tree>/trading/test_data` after
  `dev/scripts/fetch_test_bars.sh` (650 bar files + split_corpus bars are not in the public repo). Six devtools
  shell/JS checks fail only on the host (dash vs bash /bin/sh, shellcheck and Node versions); CI is their gate.
- Git temp repos in checks need `safe.directory` (the image sets it globally); pass it via GIT_CONFIG_* env.
- #3844 (merged 12-16) moved promote_config, review_pack, perf_pit_smoke, run_delisted_pipeline, both warehouse
  builders and the forward-track kit to env_mode helpers (trading_croot, trading_sh, TRADING_GNU_TIME = Homebrew
  gtime, reports kB correctly on macOS). Still docker-only: launch_sweep, sweep_disk_watcher. Docker.raw deleted
  2026-12-16; Docker Desktop uninstalled 12-16 (USER); only ~/Library/Group Containers/group.com.docker is left (macOS blocks scripted removal). Reinstall only if a docker-mode run is ever needed.

**Why:** Docker (x86 image emulated on Apple silicon) cost ~32 GB disk, swap pressure, and hung on 12-16.
**How to apply:** build with `dev/lib/run-in-env.sh dune ...` from inside the tree; don't start Docker for builds.
Related: [[project-docker-on-demand]], [[feedback-docker-vs-host-dune]].
