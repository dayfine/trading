---
name: project_ocaml54_parallelism
description: OCaml 5.4.1 DONE (#3848, 12-20); goal = domains parallelism (Fork_pool -> domain pool needs mutable-state audit); Eio declined; 5.5 = #3847
metadata:
  type: project
---

User decision 2026-12-19: go to OCaml 5.4.1 (not 5.5); the goal is OCaml 5 multicore parallelism.

- opam dry-run 12-19: 5.4.1 and 5.5.2 (+flambda) both solve with 149 recompiles, no removals (core/async v0.17, owl 1.2, cohttp-async).
- Trial switch `trading-native-54` built from a patched copy of `dev/lib/native_env_setup.sh` (script hardcodes 5.3.0 in `opam switch create`).
- Gate before adopting: full build + runtest + goldens bit-identical; then bump the `trading-ci` image and native_env_setup.sh in one PR.
- Eio replacing Async: not worth it (Async is only in ~41 data-fetcher files; no Lwt). Parallelism today is `Fork_pool` (Unix.fork, memory isolation). The parallelism question is a domain pool vs Fork_pool, which needs a shared-mutable-state audit.

**Done 2026-12-20:** #3848 merged (4ab8220df): CI image, `native_env_setup.sh` (`OCAML_VERSION=5.4.1`, refuses a switch on another compiler), Codex cloud pins the `trading-ci:ocaml-5.4.1` digest, `cc_linter` labelled-tuple fix. Goldens passed on the 5.4.1 image. Local `trading-native` rebuilt on 5.4.1. Gotchas: devcontainer needs `stdune<3.25` (ocaml-lsp 1.26.1 `Pid.of_int`); branches cut before 4ab8220df fail locally in cc_linter on 5.4.1. 5.5 = #3847 (not before 12-27).

**Why:** user wants multicore parallelism; compiler upgrade is the prerequisite.
**How to apply:** after the trial passes, plan the Fork_pool → domains work as its own design step.
