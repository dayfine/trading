#!/bin/sh
# Tests for experiment_privatize.sh. Each case runs against a throwaway repo
# pair (public + private clone with a bare origin), so nothing here depends on
# what is committed under dev/experiments/ today.
set -u

SCRIPT="$(cd "$(dirname "$0")" && pwd)/experiment_privatize.sh"
PASS=0
FAIL=0
BASE=$(mktemp -d)
trap 'rm -rf "$BASE"' EXIT INT TERM

if command -v md5sum >/dev/null 2>&1; then
  sum_of() { md5sum < "$1" | awk '{print $1}'; }
else
  sum_of() { md5 -q < "$1"; }
fi

ok() { PASS=$((PASS + 1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL + 1)); echo "  FAIL: $1"; }
expect() { # name condition-exit-status
  if [ "$2" = 0 ]; then ok "$1"; else bad "$1"; fi
}
gitq() { git -c user.email=t@t -c user.name=t "$@"; }

# fresh <name>: public repo $PUB with the script and a fixture experiment,
# private clone $PRIV whose origin is a bare repo.
fresh() {
  D="$BASE/$1"; PUB="$D/pub"; PRIV="$D/priv"
  mkdir -p "$PUB/dev/scripts" "$PUB/dev/experiments/e1/results" \
           "$PUB/dev/experiments/e1/specs" "$PUB/dev/experiments/observatory" \
           "$PUB/dev/experiments/_ledger" "$PUB/trading"
  cp "$SCRIPT" "$PUB/dev/scripts/"
  seq 1 1500 > "$PUB/dev/experiments/e1/results/big.tsv"
  seq 1 999 > "$PUB/dev/experiments/e1/results/small.tsv"
  seq 1 2000 > "$PUB/dev/experiments/e1/results/kept.sexp"
  seq 1 2000 > "$PUB/dev/experiments/e1/results/cited.txt"
  seq 1 2000 > "$PUB/dev/experiments/e1/specs/spec.sexp"
  seq 1 2000 > "$PUB/dev/experiments/observatory/log.tsv"
  seq 1 2000 > "$PUB/dev/experiments/_ledger/ledger.sexp"
  mkdir -p "$PUB/dev/experiments/e1/universe"; seq 1 2000 > "$PUB/dev/experiments/e1/universe/top.sexp"
  seq 1 3000 > "$PUB/dev/experiments/e1/results/second.csv"
  echo "dev/experiments/e1/results/kept.sexp" > "$PUB/dev/experiments/privatize-keep.txt"
  echo "cat dev/experiments/e1/results/cited.txt" > "$PUB/trading/reader.sh"
  mkdir -p "$PUB/dev/notes"; seq 1 2000 > "$PUB/dev/experiments/e1/results/noted.csv"
  echo "see dev/experiments/e1/results/noted.csv" > "$PUB/dev/notes/w.md"
  gitq -C "$PUB" init -q . && gitq -C "$PUB" add -A && gitq -C "$PUB" commit -qm init
  git init -q --bare "$D/origin.git"
  git clone -q "$D/origin.git" "$PRIV" 2>/dev/null
  echo seed > "$PRIV/README.md"
  gitq -C "$PRIV" add -A && gitq -C "$PRIV" commit -qm seed && gitq -C "$PRIV" push -q origin HEAD:main 2>/dev/null
  gitq -C "$PRIV" fetch -q origin
}
run() { (cd "$PUB" && TR="$PRIV" sh dev/scripts/experiment_privatize.sh "$@") ; }

BIG=dev/experiments/e1/results/big.tsv

echo "case 1: dry run changes nothing"
fresh c1
out=$(run dev/experiments/e1 --dry-run 2>&1); rc=$?
expect "dry-run exits 0" $rc
[ -f "$PUB/$BIG" ] && [ ! -f "$PRIV/$BIG" ] && [ ! -f "$PUB/dev/experiments/e1/private-manifest.md5" ]
expect "dry-run touches nothing" $?
echo "$out" | grep -qF "would move: $(sum_of "$PUB/$BIG")  1500  $BIG"
expect "dry-run lists md5, lines, path" $?

echo "case 2: full move"
fresh c2
want=$(sum_of "$PUB/$BIG")
run dev/experiments/e1 >/dev/null 2>&1; rc=$?
expect "move exits 0" $rc
[ ! -f "$PUB/$BIG" ] && [ "$(sum_of "$PRIV/$BIG")" = "$want" ]
expect "public copy removed, private copy identical" $?
MF="$PUB/dev/experiments/e1/private-manifest.md5"
grep -qF "$want  1500  $BIG" "$MF" && head -1 "$MF" | grep -q '^# '
expect "manifest has header and md5/lines/path line" $?
grep -qF "dev/experiments/e1/results/second.csv" "$MF"
expect "second qualifying file is in the manifest" $?
[ -f "$PUB/dev/experiments/e1/results/small.tsv" ]
expect "file under threshold stays" $?
[ -f "$PUB/dev/experiments/e1/universe/top.sexp" ] && [ -f "$PUB/dev/experiments/e1/specs/spec.sexp" ] && [ -f "$PUB/dev/experiments/observatory/log.tsv" ] && [ -f "$PUB/dev/experiments/_ledger/ledger.sexp" ]
expect "specs/, universe/, observatory/, _ledger/ stay" $?
[ -f "$PUB/dev/experiments/e1/results/kept.sexp" ]
expect "privatize-keep.txt entry stays" $?
[ -f "$PUB/dev/experiments/e1/results/cited.txt" ]
expect "file named by a script outside dev/experiments stays" $?
[ -f "$PUB/dev/experiments/e1/results/noted.csv" ]
expect "file named only by a markdown note outside dev/experiments stays" $?
gitq -C "$PUB" status --porcelain | grep -q "^D  $BIG"
expect "public removal is a staged git rm" $?

echo "case 3: idempotent re-run"
before=$(cat "$MF")
run dev/experiments/e1 >/dev/null 2>&1; rc=$?
expect "re-run exits 0" $rc
[ "$(cat "$MF")" = "$before" ]
expect "re-run leaves the manifest unchanged" $?

echo "case 4: refuses on a differing private copy"
fresh c4
mkdir -p "$PRIV/dev/experiments/e1/results"; echo different > "$PRIV/$BIG"
run dev/experiments/e1 >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ]; expect "exit 1" $?
[ -f "$PUB/$BIG" ] && [ ! -f "$PUB/dev/experiments/e1/private-manifest.md5" ] && [ ! -f "$PRIV/dev/experiments/e1/results/second.csv" ]
expect "nothing changed publicly or copied" $?

echo "case 5: identical private copy already there"
fresh c5
mkdir -p "$PRIV/dev/experiments/e1/results"; cp "$PUB/$BIG" "$PRIV/$BIG"
run dev/experiments/e1 >/dev/null 2>&1; rc=$?
expect "exit 0 and public copy removed" $(( rc + $( [ -f "$PUB/$BIG" ] && echo 1 || echo 0 ) ))

echo "case 6: copy-only then require-pushed"
fresh c6
run dev/experiments/e1 --copy-only >/dev/null 2>&1; rc=$?
expect "copy-only exits 0" $rc
[ -f "$PUB/$BIG" ] && [ -f "$PRIV/$BIG" ] && [ ! -f "$PUB/dev/experiments/e1/private-manifest.md5" ]
expect "copy-only keeps the public copy, writes no manifest" $?
run dev/experiments/e1 --require-pushed >/dev/null 2>&1; rc=$?
[ "$rc" = 1 ] && [ -f "$PUB/$BIG" ]
expect "require-pushed refuses before the private commit is pushed" $?
gitq -C "$PRIV" add -A && gitq -C "$PRIV" commit -qm data && gitq -C "$PRIV" push -q origin HEAD:main 2>/dev/null; gitq -C "$PRIV" fetch -q origin
run dev/experiments/e1 --require-pushed >/dev/null 2>&1; rc=$?
[ "$rc" = 0 ] && [ ! -f "$PUB/$BIG" ]
expect "require-pushed removes once pushed" $?

echo "case 7: threshold"
fresh c7
run dev/experiments/e1 --threshold 3000 >/dev/null 2>&1
[ -f "$PUB/$BIG" ] && [ ! -f "$PUB/dev/experiments/e1/results/second.csv" ]
expect "--threshold 3000 moves only the 3000-line file" $?

echo "case 8: usage errors"
fresh c8
run >/dev/null 2>&1; [ "$?" = 2 ]; expect "no dir exits 2" $?
run dev/notes >/dev/null 2>&1; [ "$?" = 2 ]; expect "dir outside dev/experiments exits 2" $?
run dev/experiments/e1 --threshold x >/dev/null 2>&1; [ "$?" = 2 ]; expect "bad threshold exits 2" $?

echo "experiment_privatize_test: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
