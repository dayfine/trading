#!/bin/sh
# Tests for prior_cell_check.sh.
#
# Every case below was mutation-verified: the assertion was confirmed to FAIL
# against a deliberately broken copy of the script before being committed. A
# test that cannot fail is not a test — see dev/scripts/pr_gate_status_test.sh,
# where three cases turned out to be vacuous for exactly that reason.
set -u
# A TR left in the caller's environment would change what the fixture searches.
unset TR

SCRIPT="$(cd "$(dirname "$0")" && pwd)/prior_cell_check.sh"
PASS=0
FAIL=0

# Each case runs against a throwaway tree so the assertions do not depend on
# what happens to be committed under dev/experiments/ today.
FIXTURE=$(mktemp -d)
trap 'rm -rf "$FIXTURE"' EXIT INT TERM
mkdir -p "$FIXTURE/dev/experiments/sample-2026-01-01" \
         "$FIXTURE/dev/experiments/sample-2026-01-01/results" \
         "$FIXTURE/dev/notes" "$FIXTURE/dev/scripts"
cp "$SCRIPT" "$FIXTURE/dev/scripts/"
cat > "$FIXTURE/dev/experiments/sample-2026-01-01/results.txt" <<'EOF'
00-core s0 => return 281.707836178685 | trades 1147 | maxDD 39.034688012227853
01-alt  s0 => return 355.11 | trades 1094 | maxDD 27.68
EOF
cat > "$FIXTURE/dev/experiments/sample-2026-01-01/results/actual.sexp" <<'EOF'
((total_return_pct 42.4242424242) (max_drawdown_pct 9.99))
EOF

# --- fixtures for the three search-surface elements (cases 9-11) -------------
# Each of these was an UNPINNED element of the find expression: deleting it
# from the script killed ZERO test cases. That is exactly how the prefix-only
# `results*.txt` glob shipped, silently missing a real file of measured cells
# (dev/experiments/clock26-golden-ab-2026-08-19/raw-results.txt). One element
# of the search surface was pinned; the category was not.
cat > "$FIXTURE/dev/experiments/sample-2026-01-01/raw-results.txt" <<'EOF'
suffix-named table => return 77.7777777777 | trades 12
EOF
cat > "$FIXTURE/dev/notes/some-read-2026-01-01.md" <<'EOF'
notes-dir results table => return 88.8888888888
EOF
cat > "$FIXTURE/dev/experiments/sample-2026-01-01/deep-results.md" <<'EOF'
md results table => return 99.9999999999
EOF

check() { # name expected_rc expected_substring command...
  name=$1; want_rc=$2; want_sub=$3; shift 3
  out=$("$@" 2>&1); rc=$?
  if [ "$rc" = "$want_rc" ] && { [ -z "$want_sub" ] || echo "$out" | grep -qF -- "$want_sub"; }; then
    PASS=$((PASS + 1)); echo "  PASS: $name"
  else
    FAIL=$((FAIL + 1))
    echo "  FAIL: $name (rc=$rc want=$want_rc)"
    echo "$out" | sed 's/^/        /'
  fi
}

S="$FIXTURE/dev/scripts/prior_cell_check.sh"

# 1-2. The load-bearing direction: a draw already on record must exit 1 (the
#      guard trips), and must name the file so the reader can go look.
check "known draw exits 1 (found)" 1 "PRIOR RECORD FOUND" sh "$S" 281.707836178685
check "known draw names its file" 1 "sample-2026-01-01/results.txt" sh "$S" 281.707836178685

# 3. The dangerous false-OK direction: an unseen draw must exit 0, or the guard
#    cries wolf on every genuinely-new cell and gets ignored.
check "unseen draw exits 0" 0 "no prior record" sh "$S" 123.456789012345

# 4. Substring semantics, pinned as they are. `grep -F` means a short needle
#    DOES match a longer draw it prefixes: "281.70" reports a hit on
#    281.707836178685. That is a documented limitation, not desired behaviour —
#    it errs toward a false "already measured", which costs a wasted look at a
#    real file rather than a missed one. The case exists so the behaviour is
#    pinned and a future exact-match change is deliberate, not silent.
check "short prefix matches (documented substring semantics)" 1 "PRIOR RECORD FOUND" \
  sh "$S" 281.70

# 5. actual.sexp files are searched too, not just results.txt tables — the
#    metrics of a committed cell live there.
check "actual.sexp is searched" 1 "actual.sexp" sh "$S" 42.4242424242

# 6. --metrics prints the metrics that ARE on record. This is the whole point:
#    the 2026-08-20 miss was claiming a metric unmeasured when the file had it.
check "--metrics lists recorded metrics" 1 "maxDD 39.034688012227853" \
  sh "$S" --metrics 281.707836178685

# 7. Usage errors are distinguishable from both outcomes (rc 2, not 0 or 1) —
#    a mistyped invocation must never read as "no prior record".
check "no args exits 2" 2 "usage:" sh "$S"
check "too many args exits 2" 2 "usage:" sh "$S" a b

# 9-11. Each search-surface element gets its own case. Before these, removing
#       `*results*.md`, or `dev/notes/`, or widening `results*.txt`, changed no
#       test outcome — the coverage stopped at one element of a three-element
#       category, and a real file was invisible to the guard as a result.
check "suffix-named *-results.txt is found" 1 "raw-results.txt" \
  sh "$S" 77.7777777777
check "dev/notes/ is searched" 1 "some-read-2026-01-01.md" \
  sh "$S" 88.8888888888
check "*results*.md is searched" 1 "deep-results.md" \
  sh "$S" 99.9999999999

# 12-14. The private results repo (trading-results) is searched when present
#      and the output says whether it was. A \"no prior record\" that silently
#      skipped the private tree would read stronger than it is.
PRIV="$FIXTURE-private"
mkdir -p "$PRIV/dev/experiments/sample-2026-01-01/results"
cat > "$PRIV/dev/experiments/sample-2026-01-01/results/private-results.txt" <<'EOF'
private-only table => return 66.6666666666 | trades 9
EOF
SIB=$(mktemp -d)
trap 'rm -rf "$FIXTURE" "$PRIV" "$SIB"' EXIT INT TERM
check "no clone: output says the private repo was not searched" 0 "private results repo not searched" \
  sh "$S" 66.6666666666
check "TR clone: private-only draw is found" 1 "[private] dev/experiments/sample-2026-01-01/results/private-results.txt" \
  env TR="$PRIV" sh "$S" 66.6666666666
check "TR clone: output says the private repo was searched" 1 "private results repo searched" \
  env TR="$PRIV" sh "$S" 66.6666666666

# 15. TR unset: the clone is found as a sibling of this checkout ($ROOT/../trading-results).
mkdir -p "$SIB/checkout/dev/scripts" "$SIB/checkout/dev/experiments" "$SIB/trading-results/dev/experiments/sib-2026-01-01"
cp "$SCRIPT" "$SIB/checkout/dev/scripts/"
echo "sibling-only table => return 55.5555555555" > "$SIB/trading-results/dev/experiments/sib-2026-01-01/results.txt"
check "sibling clone, TR unset: private-only draw is found" 1 "[private] dev/experiments/sib-2026-01-01/results.txt" \
  sh "$SIB/checkout/dev/scripts/prior_cell_check.sh" 55.5555555555
check "sibling clone, TR unset: output says searched" 1 "private results repo searched" \
  sh "$SIB/checkout/dev/scripts/prior_cell_check.sh" 55.5555555555

echo
echo "prior_cell_check_test: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ] || exit 1
