#!/bin/sh
# native_env_setup.sh -- build the host (macOS arm64) opam switch that replaces the trading-1-dev
# container for local builds. Mirrors the `ci` stage of .devcontainer/Dockerfile; CI keeps using
# that image and stays the build of record. Idempotent: re-running installs only what is missing.
#
#   sh dev/lib/native_env_setup.sh            # switch name from TRADING_NATIVE_SWITCH, default trading-native
#
# Owl on Apple silicon needs three workarounds (found 2026-12-16):
#   - Apple clang 21 segfaults compiling owl_ndarray_maths_stub.c, so owl's C stubs are built
#     with Homebrew GCC (a `cc` shim on PATH for that one install);
#   - GCC >= 14 rejects owl 1.2's pre-C23 prototypes and pointer mixes: -std=gnu17 and two
#     -Wno-error flags;
#   - GCC compiles owl's OpenMP pragmas, so libgomp is linked explicitly.
set -eu

SW=${TRADING_NATIVE_SWITCH:-trading-native}
# Keep in step with the CI image (.devcontainer/Dockerfile `opam switch create`).
OCAML_VERSION=5.4.1
REPO=$(cd "$(dirname "$0")/../.." && pwd)
MATCHERS="git+https://github.com/dayfine/matchers.git#$(sed -n 's/^MATCHERS_SHA=//p' "$REPO/.devcontainer/pin_matchers.sh")"
OCAMLFORMAT=$(sed -n 's/^version *= *//p' "$REPO/trading/.ocamlformat")

say() { echo "native_env_setup: $*"; }
[ "$(uname -s)" = Darwin ] || { say "macOS only; Linux hosts use the devcontainer image"; exit 2; }
command -v brew >/dev/null || { say "Homebrew is required"; exit 2; }
command -v opam >/dev/null || { say "opam is required (brew install opam)"; exit 2; }

say "Homebrew libraries"
for f in openblas plplot ta-lib libffi openssl@3 zlib gmp pkgconf gcc coreutils gnu-sed findutils gawk grep gnu-time; do
  brew list "$f" >/dev/null 2>&1 || brew install "$f"
done
BREW=$(brew --prefix)
GCC="$BREW/bin/gcc-$(brew list --versions gcc | awk '{print $2}' | cut -d. -f1)"
[ -x "$GCC" ] || { say "no Homebrew GCC at $GCC"; exit 2; }

if ! opam switch list --short | grep -qx "$SW"; then
  say "creating switch $SW (OCaml $OCAML_VERSION + flambda, as the CI image)"
  opam switch create "$SW" --packages="ocaml-variants.$OCAML_VERSION+options,ocaml-option-flambda" --yes --no-switch
fi
# An existing switch on another compiler is not upgraded in place: opam would recompile owl without
# the workarounds below. Rebuild it instead.
HAVE=$(opam exec --switch="$SW" -- ocamlc -version)
[ "$HAVE" = "$OCAML_VERSION" ] || {
  say "switch $SW has OCaml $HAVE, want $OCAML_VERSION: run 'opam switch remove $SW --yes', then re-run this script"
  exit 2
}
export OPAMSWITCH="$SW"
export PKG_CONFIG_PATH="$BREW/opt/openblas/lib/pkgconfig:$BREW/opt/zlib/lib/pkgconfig:$BREW/opt/libffi/lib/pkgconfig:$BREW/opt/openssl@3/lib/pkgconfig"
export C_INCLUDE_PATH="$BREW/include:$BREW/opt/openblas/include"
export LIBRARY_PATH="$BREW/lib:$BREW/opt/openblas/lib"

say "matchers pins ($MATCHERS)"
for p in status matchers status_matchers ppx_test_matcher; do opam pin add -n -y "$p" "$MATCHERS" >/dev/null; done

say "packages (the Dockerfile's list, owl last)"
opam install --yes --assume-depexts \
  async async_ssl async_unix base bos cohttp-async core core_unix csv ctypes ctypes-foreign fpath \
  ounit2 plplot.5.12.0 ppx_deriving ppx_jane ppx_let sexplib sexp_pretty uri yojson \
  memtrace status matchers status_matchers ppx_test_matcher "ocamlformat.$OCAMLFORMAT"

# Owl's workarounds stay in force for every install from here on: any later install that makes opam
# recompile owl would otherwise rebuild it with Apple clang and crash.
say "owl (GCC shim: $GCC)"
SHIM=$(mktemp -d)
trap 'rm -rf "$SHIM"' EXIT
ln -s "$GCC" "$SHIM/cc"
ln -s "$GCC" "$SHIM/gcc"
GCC_LIB=$(dirname "$("$GCC" -print-file-name=libgomp.dylib)")
export PATH="$SHIM:$PATH"
export OWL_CFLAGS="-g -O3 -std=gnu17 -Wno-error=incompatible-pointer-types -Wno-error=int-conversion -mcpu=apple-m1 -funroll-loops -fno-math-errno -DSFMT_MEXP=19937 -fno-strict-aliasing"
export OWL_LDFLAGS="-L$GCC_LIB -Wl,-rpath,$GCC_LIB"
export OWL_LDLIBS="-lgomp"
opam install --yes --assume-depexts owl.1.2 owl-plplot.1.1

say "opam-file dependencies"
find "$REPO/trading" -name '*.opam' -type f ! -path '*/_build/*' -exec dirname {} \; | sort -u |
  while read -r d; do opam install --yes --assume-depexts "$d" --deps-only --with-test >/dev/null 2>&1 || say "WARN deps $d"; done

say "done: switch $SW. Builds pick it up automatically (dev/lib/env_mode.sh); TRADING_ENV=docker forces the container."
say "Never run a bare 'opam install' into $SW: one that recompiles owl needs this script's environment."
