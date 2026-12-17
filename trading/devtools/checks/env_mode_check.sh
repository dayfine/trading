#!/bin/sh
# env_mode_check.sh -- pin dev/lib/env_mode.sh and the native path of dev/scripts/docker_dune.sh (#3843).
#
# The native toolchain is the local default on macOS, but CI runs inside the image (TRADING_IN_CONTAINER),
# so nothing else exercises it. This check runs the same everywhere: a fake opam root decides whether the
# trading-native switch "exists", and stand-in opam / dune / docker commands record what was called.
#
#   mode selection   auto + switch -> native; auto, no switch -> docker; TRADING_ENV=docker wins over the
#                    switch; TRADING_IN_CONTAINER -> container; TRADING_ENV=native without the switch exits 1
#                    naming native_env_setup.sh; an unknown TRADING_ENV exits 2
#   native env       OPAMSWITCH is the native switch; TRADING_IN_CONTAINER stays unset (agents read it as GHA)
#   data default     trading_native_defaults points TRADING_DATA_DIR at the main checkout's data/ (a path under
#                    .claude/worktrees/ resolves to its parent), keeps a preset value, and does nothing outside
#                    native mode
#   docker_dune.sh   native: --dir resolves against the main checkout even from a worktree copy, dune's exit
#                    code passes through, docker is never called
#   helpers          trading_croot is the host checkout natively and in a container, the mount (or
#                    REPO_IN_CONTAINER) in docker mode; trading_sh runs locally in DIR, or as docker exec -e VAR -w DIR
#                    into TRADING_CONTAINER_NAME; TRADING_GNU_TIME is gtime natively, /usr/bin/time elsewhere
set -eu
. "$(dirname "$0")/_check_lib.sh"
ROOT=$(repo_root)
LABEL=env_mode_check
ENV_MODE="$ROOT/dev/lib/env_mode.sh"
DOCKER_DUNE="$ROOT/dev/scripts/docker_dune.sh"

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT INT TERM
PASSED=0
FAILED=0
expect_eq() { # label, expected, actual
  if [ "$2" = "$3" ]; then PASSED=$((PASSED + 1)); else
    echo "FAIL: ${LABEL} -- $1: expected '$2', got '$3'" >&2; FAILED=$((FAILED + 1)); fi
}

# Opam roots: one with the trading-native switch, one without.
mkdir -p "$T/with/trading-native" "$T/without"

# mode ROOT [VAR=VALUE...]: source env_mode.sh in a clean shell and print "<rc> <mode> <OPAMSWITCH>
# <TRADING_IN_CONTAINER or -> <TRADING_DATA_DIR after trading_native_defaults /m/.claude/worktrees/w, or ->".
mode() {
  _root=$1
  shift
  env -u TRADING_IN_CONTAINER -u TRADING_ENV -u OPAMSWITCH -u TRADING_DATA_DIR OPAMROOT="$_root" "$@" \
    sh -c '. "$1" 2>/dev/null || exit $?; trading_native_defaults /m/.claude/worktrees/w
      printf "%s %s %s %s\n" "$TRADING_ENV_MODE" "${OPAMSWITCH:--}" "${TRADING_IN_CONTAINER:--}" "${TRADING_DATA_DIR:--}"' \
    _ "$ENV_MODE" && echo "rc=0" || echo "rc=$?"
}
one() { mode "$@" | tr '\n' ' ' | sed 's/ $//'; }

expect_eq "auto with the native switch" "native trading-native - /m/data rc=0" "$(one "$T/with")"
expect_eq "auto without the switch" "docker - - - rc=0" "$(one "$T/without")"
expect_eq "TRADING_ENV=docker wins over the switch" "docker - - - rc=0" "$(one "$T/with" TRADING_ENV=docker)"
expect_eq "TRADING_ENV=native with the switch" "native trading-native - /m/data rc=0" "$(one "$T/with" TRADING_ENV=native)"
expect_eq "TRADING_IN_CONTAINER -> container, environment untouched" "container - 1 - rc=0" \
  "$(one "$T/with" TRADING_IN_CONTAINER=1)"
expect_eq "TRADING_ENV=native without the switch exits 1" "rc=1" "$(one "$T/without" TRADING_ENV=native)"
expect_eq "unknown TRADING_ENV exits 2" "rc=2" "$(one "$T/with" TRADING_ENV=podman)"
msg=$(env -u TRADING_IN_CONTAINER OPAMROOT="$T/without" TRADING_ENV=native sh -c '. "$1"' _ "$ENV_MODE" 2>&1 || true)
case "$msg" in *native_env_setup.sh*) r=yes ;; *) r=no ;; esac
expect_eq "missing switch message names native_env_setup.sh" yes "$r"
expect_eq "a preset TRADING_DATA_DIR is kept" "native trading-native - /preset rc=0" \
  "$(one "$T/with" TRADING_DATA_DIR=/preset)"
expect_eq "a main-checkout path maps to its own data/" "/r/data" \
  "$(env -u TRADING_IN_CONTAINER -u TRADING_DATA_DIR OPAMROOT="$T/with" sh -c '. "$1"; trading_native_defaults /r; echo "$TRADING_DATA_DIR"' _ "$ENV_MODE")"

# docker_dune.sh, native: a main checkout and a worktree copy under .claude/worktrees/, with fake opam, dune and
# docker on PATH. dune records its cwd and arguments and exits with $FAKE_DUNE_RC.
M="$T/repo"
W="$M/.claude/worktrees/w"
for d in "$M" "$W"; do
  mkdir -p "$d/dev/scripts" "$d/dev/lib" "$d/trading"
  cp "$DOCKER_DUNE" "$d/dev/scripts/docker_dune.sh"
  cp "$ENV_MODE" "$d/dev/lib/env_mode.sh"
done
mkdir -p "$T/bin"
printf '#!/bin/sh\n[ "$1" = env ] && exit 0\nexit 0\n' > "$T/bin/opam"
printf '#!/bin/sh\necho "$PWD $*" >> "%s/dune.calls"\nexit "${FAKE_DUNE_RC:-0}"\n' "$T" > "$T/bin/dune"
printf '#!/bin/sh\necho "$*" >> "%s/docker.calls"\nexit 1\n' "$T" > "$T/bin/docker"
chmod +x "$T/bin/opam" "$T/bin/dune" "$T/bin/docker"

run_dd() { # rc, then docker_dune args
  _rc=$1
  shift
  env -u TRADING_IN_CONTAINER -u TRADING_ENV OPAMROOT="$T/with" PATH="$T/bin:$PATH" FAKE_DUNE_RC="$_rc" \
    sh "$W/dev/scripts/docker_dune.sh" --quiet --log "$T/dd.log" "$@" >/dev/null 2>&1 && echo 0 || echo $?
}
expect_eq "native docker_dune passes dune's exit code (0)" 0 "$(run_dd 0 --dir trading -- build)"
expect_eq "native docker_dune passes dune's exit code (3)" 3 "$(run_dd 3 --dir trading -- build x.exe)"
expect_eq "native docker_dune: --dir resolves against the main checkout, from a worktree copy" \
  "$(cd "$M/trading" && pwd -P) build|$(cd "$M/trading" && pwd -P) build x.exe" \
  "$(sed "s|^$(cd "$M/trading" && pwd)|$(cd "$M/trading" && pwd -P)|" "$T/dune.calls" | tr '\n' '|' | sed 's/|$//')"
expect_eq "native docker_dune never calls docker" no "$([ -s "$T/docker.calls" ] && echo yes || echo no)"


# trading_croot / trading_sh / TRADING_GNU_TIME: the helpers the long-running scripts (promote_config, review_pack,
# perf_pit_smoke, run_delisted_pipeline, the forward-track kit) run their dune and executables through.
helpers() { # ROOT [VAR=VALUE...]: "<croot> | <trading_sh output> | <docker calls> | <gnu time or ->"
  _root=$1
  shift
  rm -f "$T/docker.calls"
  env -u TRADING_IN_CONTAINER -u TRADING_ENV -u REPO_IN_CONTAINER OPAMROOT="$_root" PATH="$T/bin:$PATH" "$@" \
    sh -c '. "$1"; mkdir -p "$2/d"
      printf "%s | %s | " "$(trading_croot /host/main)" "$(TRADING_SH_ENV="SECRET" trading_sh "$2/d" "echo \$PWD \${SECRET:-unset}" 2>&1 | sed "s|$2|T|")"
      printf "%s | %s\n" "$(cat "$2/docker.calls" 2>/dev/null | sed "s|$2|T|" || true)" "${TRADING_GNU_TIME:--}"' \
    _ "$ENV_MODE" "$T"
}
printf '#!/bin/sh\necho gtime\n' > "$T/bin/gtime"; chmod +x "$T/bin/gtime"
expect_eq "native: croot is the host checkout, trading_sh runs here in DIR, env inherited, no docker" \
  "/host/main | T/d s3cret |  | $T/bin/gtime" "$(helpers "$T/with" SECRET=s3cret)"
expect_eq "docker: croot is the container mount, trading_sh is docker exec -e VAR -w DIR" \
  "/workspaces/trading-1 |  | exec -e SECRET -w T/d trading-1-dev bash -c eval \$(opam env) 2>/dev/null; echo \$PWD \${SECRET:-unset} | /usr/bin/time" \
  "$(helpers "$T/without" SECRET=s3cret)"
expect_eq "docker: REPO_IN_CONTAINER moves croot; TRADING_CONTAINER_NAME names the container" \
  "/w2 |  | exec -e SECRET -w T/d other bash -c eval \$(opam env) 2>/dev/null; echo \$PWD \${SECRET:-unset} | /usr/bin/time" \
  "$(helpers "$T/without" REPO_IN_CONTAINER=/w2 TRADING_CONTAINER_NAME=other)"
expect_eq "container mode: croot is the given checkout, trading_sh runs locally" \
  "/host/main | T/d s3cret |  | /usr/bin/time" "$(helpers "$T/with" TRADING_IN_CONTAINER=1 SECRET=s3cret)"

expect_eq "native with no gtime on PATH: TRADING_GNU_TIME is empty (never the BSD /usr/bin/time)" "-" \
  "$(env -u TRADING_IN_CONTAINER -u TRADING_ENV OPAMROOT="$T/with" PATH="/usr/bin:/bin" sh -c '. "$1"; echo "${TRADING_GNU_TIME:--}"' _ "$ENV_MODE")"

if [ "$FAILED" -ne 0 ]; then
  echo "FAIL: ${LABEL} -- ${PASSED} passed, ${FAILED} failed." >&2
  exit 1
fi
echo "OK: ${LABEL} -- ${PASSED} assertion(s) passed."
