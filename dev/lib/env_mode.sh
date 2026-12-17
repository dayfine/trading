# env_mode.sh -- pick where the OCaml toolchain runs: natively on the host, or in the
# trading-1-dev container. Sourced (POSIX sh) by run-in-env.sh, docker_dune.sh, the weekly picks job and the
# scripts that run dune or the executables themselves (promote_config, review_pack, perf_pit_smoke,
# run_delisted_pipeline, the two warehouse builders, the forward-track kit). ensure_container.sh,
# container_idle_stop.sh, launch_sweep.sh and sweep_disk_watcher.sh stay docker-only.
#
# Modes (TRADING_ENV):
#   native  the host's opam switch $TRADING_NATIVE_SWITCH (default trading-native), built by
#           dev/lib/native_env_setup.sh. No Docker involved.
#   docker  the trading-1-dev container (the pre-2026-12 default).
#   auto    (default) native when that switch exists, else docker.
# Inside a container or on GHA (TRADING_IN_CONTAINER set) the toolchain is already local, so the
# mode is reported as "container" and nothing here changes the environment.
#
# After sourcing: TRADING_ENV_MODE is native | docker | container. In native mode OPAMSWITCH and
# the Homebrew include/library paths that C stubs (ta-lib, openblas) need are exported.
#
# TRADING_IN_CONTAINER is deliberately NOT set in native mode: agents read it as "this is a GHA
# run, use git rather than jj".

TRADING_NATIVE_SWITCH=${TRADING_NATIVE_SWITCH:-trading-native}

_trading_native_switch_exists() {
  [ -d "${OPAMROOT:-$HOME/.opam}/$TRADING_NATIVE_SWITCH" ]
}

if [ -n "${TRADING_IN_CONTAINER:-}" ]; then
  TRADING_ENV_MODE=container
else
  case "${TRADING_ENV:-auto}" in
    native) TRADING_ENV_MODE=native ;;
    docker) TRADING_ENV_MODE=docker ;;
    auto)
      if _trading_native_switch_exists; then TRADING_ENV_MODE=native; else TRADING_ENV_MODE=docker; fi
      ;;
    *)
      echo "env_mode: TRADING_ENV=${TRADING_ENV}: expected native, docker or auto" >&2
      return 2
      ;;
  esac
fi

if [ "$TRADING_ENV_MODE" = native ]; then
  if ! _trading_native_switch_exists; then
    echo "env_mode: TRADING_ENV=native but opam switch '$TRADING_NATIVE_SWITCH' is missing; run: sh dev/lib/native_env_setup.sh" >&2
    return 1
  fi
  OPAMSWITCH=$TRADING_NATIVE_SWITCH
  export OPAMSWITCH
  if command -v brew >/dev/null 2>&1; then
    _brew_prefix=${HOMEBREW_PREFIX:-$(brew --prefix)}
    C_INCLUDE_PATH="$_brew_prefix/include${C_INCLUDE_PATH:+:$C_INCLUDE_PATH}"
    LIBRARY_PATH="$_brew_prefix/lib${LIBRARY_PATH:+:$LIBRARY_PATH}"
    export C_INCLUDE_PATH LIBRARY_PATH
    # GNU coreutils, sed, find, awk and grep ahead of the BSD ones: the scripts and devtools checks are
    # written against the image's GNU tools (dev/lib/native_env_setup.sh installs them).
    for _g in coreutils gnu-sed findutils gawk grep; do
      if [ -d "$_brew_prefix/opt/$_g/libexec/gnubin" ]; then PATH="$_brew_prefix/opt/$_g/libexec/gnubin:$PATH"; fi
    done
    export PATH
  fi
fi
export TRADING_ENV_MODE

# TRADING_GNU_TIME: GNU time, for the scripts' peak-RSS reads (-f %M, in kB). The image's /usr/bin/time is GNU; macOS's
# is BSD (no -f), so natively it is Homebrew gnu-time's gtime (dev/lib/native_env_setup.sh installs it). Empty when
# the host has none: perf_pit_smoke then reports RSS as ?; the forward-track kit and the monthly warehouse builder
# refuse to start.
if [ "$TRADING_ENV_MODE" = native ]; then TRADING_GNU_TIME=$(command -v gtime 2>/dev/null || true)
else TRADING_GNU_TIME=/usr/bin/time; fi
export TRADING_GNU_TIME

# trading_native_defaults REPO_ROOT: in native mode, point TRADING_DATA_DIR (when unset) at the main
# checkout's data/, as the container's default /workspaces/trading-1/data did (the container mounts the main
# checkout there; a jj workspace or worktree under .claude/worktrees/ resolves to its parent). Tests still
# want TRADING_DATA_DIR=<repo>/trading/test_data, as CI sets.
trading_native_defaults() {
  [ "$TRADING_ENV_MODE" = native ] || return 0
  if [ -z "${TRADING_DATA_DIR:-}" ]; then
    TRADING_DATA_DIR="${1%%/.claude/worktrees/*}/data"
    export TRADING_DATA_DIR
  fi
}

# trading_croot HOST_MAIN: the main checkout's path as the toolchain sees it. The container mounts it at
# /workspaces/trading-1 ($REPO_IN_CONTAINER); natively, and inside a container or on GHA, it is HOST_MAIN itself.
# Scripts that build container paths with ${path#$HOST_MAIN} prefixes then work unchanged in every mode.
trading_croot() {
  if [ "$TRADING_ENV_MODE" = docker ]; then printf '%s' "${REPO_IN_CONTAINER:-/workspaces/trading-1}"
  else printf '%s' "$1"; fi
}

# trading_sh DIR CMD: run the bash command CMD in DIR (a trading_croot-side path) with the opam env loaded,
# wherever the toolchain runs: `docker exec` into $TRADING_CONTAINER_NAME (default trading-1-dev) in docker
# mode, a host bash otherwise. Variables named in TRADING_SH_ENV (space-separated, e.g. EODHD_API_KEY) are
# passed into the container; a host bash inherits the environment anyway. Returns CMD's exit status.
trading_sh() {
  if [ "$TRADING_ENV_MODE" = docker ]; then
    _tsh_e=
    for _tsh_v in ${TRADING_SH_ENV:-}; do _tsh_e="$_tsh_e -e $_tsh_v"; done
    # shellcheck disable=SC2086  # word-split the -e NAME pairs
    docker exec $_tsh_e -w "$1" "${TRADING_CONTAINER_NAME:-trading-1-dev}" bash -c "eval \$(opam env) 2>/dev/null; $2"
  else
    (cd "$1" && bash -c "eval \$(opam env) 2>/dev/null; $2")
  fi
}
