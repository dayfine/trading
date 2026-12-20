# =============================================================================
# Multi-stage build:
#   Stage `ci`           — lean. Built and published as
#                          ghcr.io/dayfine/trading-ci:latest by
#                          .github/workflows/image.yml; consumed by
#                          .github/workflows/ci.yml on every PR.
#   Stage `devcontainer` — extends ci with editor tools + jj/jst + warm _build.
#                          Built locally by .devcontainer/devcontainer.json
#                          (target: devcontainer). Also published as
#                          ghcr.io/dayfine/trading-devcontainer:latest so the
#                          planned orchestrator-automation workflow can pull
#                          it (needs jj, jst, opam env to run the daily
#                          lead-orchestrator session).
#
# Why the split: a single image previously served both purposes and bundled
# ~3.8 GB of CI-irrelevant content (ocaml-lsp-server, odoc, utop, jj, jst,
# pre-warmed _build). CI's "Initialize containers" step pulled all of it on
# every PR run. Splitting trims the CI image (used by ci.yml) to roughly half
# its previous size while keeping the devcontainer image (used by local dev
# and the orchestrator job) unchanged in capability.
# =============================================================================

# =============================================================================
# Stage: ci — everything needed to compile + test from a fresh PR checkout
# =============================================================================
FROM docker.io/ocaml/opam:ubuntu-22.04-ocaml-5.4 AS ci

# -----------------------------------------------------------------------------
# Flambda switch — ubuntu-22.04-ocaml-5.4-flambda does not exist on Docker Hub
# (only the base ubuntu-22.04-ocaml-5.4 tag is available). Instead, create the
# 5.4.1+flambda variant via opam so all subsequent RUN layers use it.
# OPAMSWITCH is set as an ENV variable so it persists across Docker RUN layers.
# This enables cross-module inlining + -O3 optimisation in release builds.
# See dev/plans/v7-sweep-speedup-2026-05-26.md §Win #3.
# -----------------------------------------------------------------------------
RUN opam switch create 5.4.1+flambda --packages=ocaml-variants.5.4.1+options,ocaml-option-flambda --yes
ENV OPAMSWITCH=5.4.1+flambda

# -----------------------------------------------------------------------------
# System Dependencies
# -----------------------------------------------------------------------------
# Each dependency is annotated with which OCaml package requires it.
#
#   pkg-config, build-essential, curl  - core build tools
#   libssl-dev          - async_ssl
#   libffi-dev          - ctypes (must precede the opam packages that use it)
#   libopenblas-dev,
#   liblapack-dev,
#   liblapacke-dev      - owl
#   libplplot-dev,
#   plplot-driver-cairo - owl-plplot
#   autoconf, automake,
#   libtool             - ta-lib build system
#   jq                  - JSON parsing in shell scripts (per .claude/rules/no-python.md)
# -----------------------------------------------------------------------------
RUN sudo apt-get update && sudo apt-get install -y \
    pkg-config \
    build-essential \
    curl \
    libssl-dev \
    libffi-dev \
    libopenblas-dev \
    liblapack-dev \
    liblapacke-dev \
    libplplot-dev \
    plplot-driver-cairo \
    autoconf \
    automake \
    libtool \
    time \
    jq \
    shellcheck \
    && sudo rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# TA-Lib (Technical Analysis Library)
# -----------------------------------------------------------------------------
# Required by ta_ocaml. Not in apt; built from source.
#
# CFLAGS: pinned to x86-64-v2 baseline (Nehalem+SSE4.2, ~2009) for portability
# across the GHA runner pool. Without this, the compiler defaults to the build
# host's native CPU flags (e.g. AVX-512 on the image-build runner), producing
# a libta-lib.so that triggers SIGILL on runners without those instructions.
# x86-64-v2 is supported by all modern GHA ubuntu-latest runners.
# See issue #1129.
# -----------------------------------------------------------------------------
RUN cd /tmp && \
    curl -L https://github.com/ta-lib/ta-lib/releases/download/v0.6.4/ta-lib-0.6.4-src.tar.gz -o ta-lib.tar.gz && \
    tar xzf ta-lib.tar.gz && \
    cd ta-lib-0.6.4 && \
    ./configure --prefix=/usr CFLAGS="-O2 -mtune=generic -march=x86-64-v2" && \
    make -j$(nproc) && \
    sudo make install && \
    cd / && \
    rm -rf /tmp/ta-lib*

# -----------------------------------------------------------------------------
# Project source — needed only at image-build time so the find-based
# `opam install --deps-only` loop below has *.opam files to read. CI itself
# checks out the PR source under $GITHUB_WORKSPACE/trading and runs dune
# there; the source baked into this image is unused at CI runtime.
# -----------------------------------------------------------------------------
WORKDIR /workspaces/trading-1/trading
COPY --chown=opam:opam trading/ /workspaces/trading-1/trading/

# -----------------------------------------------------------------------------
# Opam repository — switch to the live remote (the base image's local snapshot
# may lag behind upstream).
# -----------------------------------------------------------------------------
RUN opam repository set-url default https://opam.ocaml.org && opam update

# -----------------------------------------------------------------------------
# dayfine/matchers — status, matchers, status_matchers and ppx_test_matcher,
# pinned at one commit by .devcontainer/pin_matchers.sh (they used to live
# in-tree under trading/base and trading/devtools). Installed before the deps
# loop below so every later layer resolves them. ci.yml runs the same script,
# so a PR that bumps the commit is tested before this image is rebuilt.
# -----------------------------------------------------------------------------
COPY --chown=opam:opam .devcontainer/pin_matchers.sh /tmp/pin_matchers.sh
RUN sh /tmp/pin_matchers.sh && rm /tmp/pin_matchers.sh

# -----------------------------------------------------------------------------
# owl portable SIMD flags (issue #1955)
# -----------------------------------------------------------------------------
# owl's configure defaults to -march=native on x86_64 (owl.1.2
# src/owl/config/configure.ml), so its C stubs inherit the IMAGE-BUILD host's
# ISA. When the weekly image rebuild lands on an AVX-512 runner, dllowl_stubs.so
# embeds AVX-512 instructions and every owl-linked test binary SIGILLs on the
# (majority) non-AVX512 CI runners — the ~50-90% build-and-test "rerun lottery"
# of 2026-07-13. Same failure class and same fix as ta-lib above (#1129):
# pin -march=x86-64-v2 -mtune=generic. OWL_CFLAGS fully REPLACES owl's default
# flag list, so this mirrors the default set with only the arch pinned.
# Must be set before ANY opam layer that may build owl (the deps-only loop
# below can pull it in, not just the pinned install).
# -----------------------------------------------------------------------------
ENV OWL_CFLAGS="-g -O3 -march=x86-64-v2 -mtune=generic -mfpmath=sse -msse2 -funroll-loops -fno-math-errno -fno-rounding-math -fno-signaling-nans -fexcess-precision=fast -DSFMT_MEXP=19937 -fno-strict-aliasing"

# -----------------------------------------------------------------------------
# OCaml Dependencies
# -----------------------------------------------------------------------------
# Iterate every *.opam file in the source and install its --deps-only.
# -----------------------------------------------------------------------------
RUN find /workspaces/trading-1/trading -name "*.opam" -type f ! -path "*/_build/*" \
    -exec dirname {} \; | sort -u | while read dir; do \
        echo "Installing deps from: $dir"; \
        opam install "$dir" --deps-only --with-test --yes || true; \
    done

# -----------------------------------------------------------------------------
# Pinned Dependencies
# -----------------------------------------------------------------------------
# owl.1.2 / owl-plplot.1.1 / plplot.5.12.0 are the versions known to work with
# OCaml 5.4 — the solver may otherwise pick an older line constrained to < 5.x.
# -----------------------------------------------------------------------------
RUN opam install --yes \
    async async_ssl async_unix \
    base bos \
    cohttp-async core core_unix csv ctypes ctypes-foreign \
    fpath \
    ounit2 \
    plplot.5.12.0 owl.1.2 owl-plplot.1.1 \
    ppx_deriving ppx_jane ppx_let \
    sexplib sexp_pretty \
    uri yojson

# -----------------------------------------------------------------------------
# Verify owl stubs are AVX-512-free (issue #1955) — fail the IMAGE build (the
# only place the bad binary can be produced) rather than lottery-failing CI.
# Mirrors the ci.yml ta-lib objdump check (#1129).
# -----------------------------------------------------------------------------
RUN OWL_SO=$(find /home/opam/.opam -name 'dllowl_stubs.so' -type f | head -1) && \
    test -n "$OWL_SO" && \
    echo "owl stubs found at: $OWL_SO" && \
    if objdump -d "$OWL_SO" 2>/dev/null | grep -q 'zmm\|evex\|knc'; then \
        echo "FAIL: dllowl_stubs.so contains AVX-512 instructions — will SIGILL on non-AVX512 runners"; \
        exit 1; \
    else \
        echo "OK: dllowl_stubs.so contains no AVX-512 instructions"; \
    fi

# -----------------------------------------------------------------------------
# memtrace — Jane Street's Gc.Memprof-based statistical OCaml allocation
# profiler. Build-time dep of [trading/backtest/bin/backtest_runner.exe], gated
# behind the [--memtrace <path>] CLI flag (default off, zero overhead when
# unused). Workstream B7 of [dev/plans/backtest-perf-2026-04-24.md] — the
# missing per-callsite attribution piece for the +95% Tiered RSS investigation.
# Kept on its own RUN line so version drift on memtrace doesn't invalidate the
# (much larger) main opam-install layer cache above.
# -----------------------------------------------------------------------------
RUN opam install --yes memtrace

# -----------------------------------------------------------------------------
# ocamlformat — pinned to match trading/.ocamlformat (version = 0.29.0). The
# CI fmt gate runs `dune fmt --check`, which fails if the formatter version
# drifts. Pin here so the image cannot silently upgrade and break CI.
# This is the ONLY tool the ci stage installs beyond runtime libraries.
#
# 2026-05-11: explicit `opam update` + `opam pin remove ocamlformat || true`
# before install so opam picks the official 0.29.0 release tarball from the
# opam-repository instead of falling back to "0.28.1 pinned to git tag 0.29.0"
# when 0.29.0 isn't yet registered in the local opam-repo cache. That
# frankenpackage build had subtly different output for docstring {[ ]} indent
# vs CI's clean 0.29.0, causing the 2026-05-08 → 2026-05-11 fmt drift incident
# (PRs #1039 + #1040 batch-fixed 22+ .mli files). See
# `dev/notes/retrospective-ci-greenness-2026-05-11.md` for the full root cause.
# -----------------------------------------------------------------------------
RUN opam update && \
    (opam pin remove ocamlformat 2>/dev/null || true) && \
    opam install --yes ocamlformat.0.29.0 && \
    opam show ocamlformat | grep "all-installed-versions" | grep -q "0.29.0" \
      || (echo "FAIL: ocamlformat post-install is not pure 0.29.0" && exit 1)

# -----------------------------------------------------------------------------
# Node.js — needed in CI by trading/devtools/checks/review_pack_test.sh, whose
# signal-predicate cases run `node -e` against dev/lib/review_pack/index.html
# (they SKIP without node, so a predicate regression would pass CI silently;
# issue #3090). The devcontainer stage inherits it (jst needs node too).
# -----------------------------------------------------------------------------
RUN curl -fsSL https://deb.nodesource.com/setup_22.x | sudo -E bash - && \
    sudo apt-get install -y nodejs && \
    sudo rm -rf /var/lib/apt/lists/*

# Drop any _build artifacts from opam install hooks so the ci stage stays lean.
RUN rm -rf /workspaces/trading-1/trading/_build

# =============================================================================
# Stage: devcontainer — extends ci with editor tools, VCS, jst, warm _build
# =============================================================================
FROM ci AS devcontainer

# -----------------------------------------------------------------------------
# Editor / dev tools — none of these are invoked by CI.
# -----------------------------------------------------------------------------
# stdune < 3.25: ocaml-lsp-server 1.26.1 (the 5.4 line) calls Pid.of_int, which stdune 3.25.0 dropped,
# and its opam file sets no upper bound (image build failed 2026-12-20 on 5.4.1).
RUN opam install --yes ocaml-lsp-server "stdune<3.25" odoc utop

# -----------------------------------------------------------------------------
# vim — useful for in-container editing during interactive sessions.
# -----------------------------------------------------------------------------
RUN sudo apt-get update && sudo apt-get install -y vim \
    && sudo rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# Jujutsu (jj) — VCS used by agents and the dev workflow. CI uses git
# directly via actions/checkout and never invokes jj.
# -----------------------------------------------------------------------------
ARG JJ_VERSION=0.39.0
RUN ARCH=$(dpkg --print-architecture) && \
    case "$ARCH" in \
      amd64) JJ_ARCH="x86_64" ;; \
      arm64) JJ_ARCH="aarch64" ;; \
      *) echo "Unsupported arch: $ARCH" && exit 1 ;; \
    esac && \
    curl -fsSL "https://github.com/jj-vcs/jj/releases/download/v${JJ_VERSION}/jj-v${JJ_VERSION}-${JJ_ARCH}-unknown-linux-musl.tar.gz" \
      | sudo tar xz -C /usr/local/bin --strip-components=0 ./jj

# -----------------------------------------------------------------------------
# jj-stack (jst) — stacked-PR submission tool used by agents at session end.
# nodejs itself comes from the ci stage (see above).
# -----------------------------------------------------------------------------
ARG JST_VERSION=1.2.1
RUN sudo npm install -g jj-stack@${JST_VERSION} && \
    sudo rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# Pre-warm dune _build so devcontainer startup is fast on first session.
# -----------------------------------------------------------------------------
RUN eval $(opam env) && dune build
