#!/bin/sh
# experiment_proposal_check_test.sh -- pins dev/scripts/experiment_proposal_check.sh, the gate an agent runs before
# posting an experiment proposal (dev/rules/experiment-proposals.md). No network: every case is a body file.
#
# The good body is the committed template with its placeholders filled in, so a heading or key renamed in one of the two
# files breaks this test. Each bad case changes one line and must fail with its own message.
#
# Run: sh trading/devtools/checks/experiment_proposal_check_test.sh <override_check.exe>
set -eu
. "$(dirname "$0")/_check_lib.sh"
REPO_DIR="$(repo_root)"
SCRIPT="$REPO_DIR/dev/scripts/experiment_proposal_check.sh"
TEMPLATE="$REPO_DIR/.github/ISSUE_TEMPLATE/experiment-proposal.md"
[ -f "$SCRIPT" ] || { echo "FAIL: script not found: $SCRIPT" >&2; exit 1; }
[ $# -eq 1 ] && [ -x "$1" ] || { echo "FAIL: usage: experiment_proposal_check_test.sh <override_check.exe>" >&2; exit 1; }
EXE=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
[ -f "$TEMPLATE" ] || { echo "FAIL: template not found: $TEMPLATE" >&2; exit 1; }
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT INT TERM

# A small checkout: two declared fields, a queue with one arm, one ledger record, and a lane-results branch whose queue
# has a second arm.
R=$T/root; mkdir -p "$R/trading" "$R/dev/experiments/observatory" "$R/dev/experiments/_ledger"
echo 'type t = { screening_config : s; max_buy_candidates : int; tiebreak_seed : int }' > "$R/trading/config.mli"
printf 'label\toverrides\tledger\tstatus\ncap-40\tx\ty\tdone@abc\n' > "$R/dev/experiments/observatory/queue.tsv"
echo '()' > "$R/dev/experiments/_ledger/old.sexp"
g() { git -C "$R" -c user.name=t -c user.email=t.invalid -c commit.gpgsign=false "$@"; }
Q=dev/experiments/observatory/queue.tsv
g init -q; cp "$R/$Q" "$T/queue"; printf 'lane-only\tx\ty\tdone\n' >> "$R/$Q"
g add "$Q"; g commit -qm lane; g update-ref refs/remotes/origin/observatory/lane-results HEAD; cp "$T/queue" "$R/$Q"

FAILED=0
CHECK=$EXE
run() { RC=0; OVERRIDE_CHECK="$CHECK" PROPOSAL_ROOT="$R" sh "$SCRIPT" "$1" > "$T/out" 2>&1 || RC=$?; }
expect() { # name, exit code, text
  if [ "$RC" = "$2" ] && grep -qF -- "$3" "$T/out"; then echo "OK: $1"
  else echo "FAIL: $1: wanted exit $2 and '$3', got exit $RC:" >&2; cat "$T/out" >&2; FAILED=$((FAILED + 1)); fi
}
# edit NAME KEY LINE: the good body with KEY's line replaced (an empty LINE drops it).
edit() { awk -v k="$2:" -v l="$3" 'index($0, k) == 1 { if (l != "") print l; next } { print }' "$T/good" > "$T/$1"; run "$T/$1"; }

sed '1,/^---$/d' "$TEMPLATE" > "$T/blank"
run "$T/blank"; expect "the unfilled template fails" 1 "label: still the template's placeholder"
expect "an empty section fails" 1 "section 'Question': empty"
expect "an unfilled Done when fails" 1 "section 'Done when': still the template's placeholder"

awk '
  /^label: /    { print "label: cap-60"; next }
  /^route: /    { print "route: config-arm"; next }
  /^override: / { print "override: ((screening_config ((max_buy_candidates 60))))"; next }
  /^rule: /     { print "rule: lane-flag"; next }
  /^dial: /     { print "dial: numeric threshold"; next }
  /^book: /     { print "book: §4.6"; next }
  /^prior: /    { print "prior: dev/experiments/_ledger/old.sexp"; next }
  /^- \[/       { sub(/<.*>$/, "a condition"); print; next }
  { print }
  /^## / && !/Done when/ { print "Text." }' "$T/blank" > "$T/good"
run "$T/good"; expect "the filled template passes" 0 "OK: well formed"

edit e label "";                       expect "a missing key" 1 "label: missing or empty"
edit e label "label: Cap 60";          expect "a label that is not a slug" 1 "not a lower-case slug"
edit e label "label: cap-40";          expect "a label already queued" 1 "already in the queue"
edit e label "label: lane-only";       expect "a label queued only on the lane branch" 1 "already in the queue"
edit e label "label: drift";           expect "the lane's reserved label" 1 "is reserved by the lane"
edit e route "route: lane";            expect "an unknown route" 1 "is not config-arm, kit or needs-build"
edit e rule "rule: best";              expect "an unknown rule" 1 "is not lane-flag, gain or no-harm"
edit e rule "rule: gain";              expect "a config-arm with a kit rule" 1 "a config-arm is read by lane-flag"
edit e route "route: kit";             expect "a kit with the lane rule" 1 "a kit uses gain or no-harm"
edit e universe "universe: sp500";     expect "an index universe" 1 "must be top-3000-pit"
edit e seeds "seeds: 3";               expect "too few seeds" 1 "seeds: at least 5"
edit e seeds "seeds: 7";               expect "a config-arm with other seeds" 1 "a config-arm runs 5"
edit e window "window: 2010..2020";    expect "a malformed window" 1 "is not YYYY-MM-DD..YYYY-MM-DD"
edit e window "window: 2010-01-01..2020-12-31"; expect "a config-arm with another window" 1 "runs the record window"
edit e baseline "baseline: other";     expect "a config-arm with another baseline" 1 "runs against record"
edit e prior "prior: dev/no-such";     expect "a prior path that does not exist" 1 "prior: no such path"
edit e prior "prior: /etc/hosts";      expect "an absolute prior path" 1 "is not a repo path"
edit e prior "prior: dev/../dev";      expect "a prior path with .." 1 "is not a repo path"
edit e override "override: ((screening_config ((max_buy_candidates 60)))"; expect "unbalanced parentheses" 1 "not one balanced"
edit e override "override: ((screening_config ((max_buy_candidates 60) (other_field 1))))"; expect "two fields in one form" 1 "sets more than one field"
edit e override "override: ((screening_config ((tiebreak_seed 3))))"; expect "the seed as an override" 1 "tiebreak_seed is set per seed"
edit e override "override: ((max_buy_candidates 60))"; expect "a field without its parent" 1 "no config field 'max_buy_candidates'"
edit e override "override: ((stops_config ((max_buy_candidates 60))))"; expect "a field under the wrong parent" 1 "no config field 'stops_config.max_buy_candidates'"
edit e override "override: ((screening_config ((stop_pct 3))))"; expect "a word in the code that is no field" 1 "no config field 'screening_config.stop_pct'"
edit e override "override: ((screening_config ((max_buy_candidates many))))"; expect "a value of the wrong type" 1 "the runner refuses it"
sed 's/^route: .*/route: needs-build/' "$T/e" > "$T/e2"; run "$T/e2"; expect "a wrong value fails on needs-build too" 1 "the runner refuses it"
edit e override "override: ((screening_config ((made_up_field 3))))"; expect "an unknown field on a config-arm" 1 "no config field 'screening_config.made_up_field'"
sed 's/^route: .*/route: needs-build/' "$T/e" > "$T/e2"; run "$T/e2"; expect "an unknown field on needs-build" 0 "'screening_config.made_up_field': read as new"
CHECK=$T/not-built
run "$T/good"; expect "without the executable the output says so" 0 "NOTE: override: field paths and values NOT checked"
run "$T/e"; expect "without it an undeclared name still fails" 1 "no config field 'made_up_field'"
CHECK=$EXE
# Every key and heading the template has is one the checker requires, so neither file can gain one alone.
awk '/^```proposal/ { p = 1; next } /^```/ { p = 0 } p { sub(/:.*/, ""); print }' "$T/blank" > "$T/keys"
while IFS= read -r k; do edit e "$k" ""; expect "key $k is required" 1 "$k: missing or empty"; done < "$T/keys"
sed -n 's/^## //p' "$T/blank" > "$T/heads"
while IFS= read -r h; do grep -vxF "## $h" "$T/good" > "$T/e"; run "$T/e"; expect "section $h is required" 1 "section '$h': missing"; done < "$T/heads"
sed "s/^label: .*/&\\
label: other/" "$T/good" > "$T/e"; run "$T/e"; expect "a key given twice" 1 "label: given more than once"
{ echo ---; cat "$T/good"; } > "$T/e"; run "$T/e"; expect "front matter left in" 1 "front matter: remove it"
sed "s/^Text\.$/Not measured./" "$T/good" > "$T/e"; run "$T/e"; expect "unmeasured evidence is noted" 0 "NOTE: evidence: not measured"
grep -v '^- \[merge\]' "$T/good" > "$T/e"; run "$T/e"; expect "no merge item" 1 "no [merge] item"
grep -v '^- \[after-merge\]' "$T/good" > "$T/e"; run "$T/e"; expect "no after-merge item" 1 "no [after-merge] item"
echo "no block here" > "$T/e"; run "$T/e"; expect "no proposal block" 1 'no ```proposal block'
run nonsense; expect "neither a file nor a number" 2 "not a file or an issue number"

[ "$FAILED" -eq 0 ] || { echo "FAIL: experiment_proposal_check: $FAILED case(s)" >&2; exit 1; }
echo "OK: experiment_proposal_check -- all cases pass."
