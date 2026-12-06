#!/bin/sh
# experiment_privatize_test_runner.sh -- dune-runtest shim for
# dev/scripts/experiment_privatize_test.sh (the helper that moves long
# experiment tables to the private trading-results repo). Same shim +
# (universe) pattern as prior_cell_check_test_runner.sh: dev/scripts/ is
# outside the dune workspace root and is read via repo_root() at run time.
# A missing test FAILS: it ships in the same commit, so absence is deletion.

set -eu

. "$(dirname "$0")/_check_lib.sh"

TEST="$(repo_root)/dev/scripts/experiment_privatize_test.sh"

if [ ! -f "$TEST" ]; then
  echo "FAIL: experiment_privatize_test.sh not found at $TEST" >&2
  echo "  Restore it or remove the dune rule in trading/devtools/checks/dune." >&2
  exit 1
fi

sh "$TEST"
