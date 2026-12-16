# env_mode.sh -- pick where the OCaml toolchain runs: natively on the host, or in the
# trading-1-dev container. Sourced (POSIX sh) by run-in-env.sh,
# docker_dune.sh and the weekly picks job (ensure_container.sh and container_idle_stop.sh stay docker-only).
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
