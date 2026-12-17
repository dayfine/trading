# Next-session priorities, 2026-12-16

Supersedes `next-session-priorities-2026-12-13.md` (its research items still stand; this adds the toolchain change).

## Decided (user, 12-16)

Get rid of Docker locally. Done: the OCaml toolchain runs natively on the Mac and the Docker disk image is deleted.

## Done

- **#3843 merged: native toolchain.** `dev/lib/env_mode.sh` picks the `trading-native` opam switch (OCaml 5.3 +
  flambda, Owl via a Homebrew GCC shim); `run-in-env.sh`, `docker_dune.sh`, the weekly picks job and the agents build
  through it. Rebuild the switch only with `sh dev/lib/native_env_setup.sh` (a bare `opam install` into it breaks
  Owl). Docker stays a fallback (`TRADING_ENV=docker`); CI is unchanged and remains the build of record. All OCaml
  suites pass natively; six devtools checks fail only on the Mac (Node, shellcheck, dash versions).
- **Docker.raw deleted** (32 GB). Docker Desktop is still installed, with an empty disk. Free disk 65 GB.
- **Disk:** old weekly-picks dirs and `.sweep-output` removed; repo ~8 GB.
- **#3833 merged** (macro_dump).

## Open

- **#3844**: the scripts that still called `docker exec` (promote_config, review_pack, perf_pit_smoke,
  run_delisted_pipeline, the warehouse builders, the forward-track kit) go native. In the gate loop.
- **12-19 Saturday picks: first native run.** Check `tail -3 ~/Library/Logs/trading-weekly-picks.log` and the run's
  `ensure.log` for "native toolchain: Docker not needed".
- #3842 reorg 1.4 and #3835 ad_splice_rescale: need the gate loop.
- `launch_sweep.sh` / `sweep_disk_watcher.sh` are still docker-only (sweep-hygiene.md says so).
- Carried from 12-13: #3821, pacer status reconcile, #3809, #3803.

## Decisions waiting

- Uninstall Docker Desktop entirely? Nothing local needs it after #3844; reinstall is cheap if a docker-mode run is
  ever wanted. Recommendation: uninstall after the 12-19 native picks run succeeds.
