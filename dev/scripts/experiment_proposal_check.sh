#!/bin/sh
# experiment_proposal_check.sh <body file | issue number>
#
# Mechanical check of an experiment proposal (.github/ISSUE_TEMPLATE/experiment-proposal.md) against
# dev/rules/experiment-proposals.md. It reads the ```proposal block and the headings; it does not judge the idea.
# Prints one FAIL line per problem and NOTE lines for a human. Exit 0 = well formed, 1 = problems, 2 = usage.
#
# Reads the checkout it runs from, plus origin/observatory/lane-results' queue when that ref is present.
# Overrides go through override_check.exe, the backtest runner's own validation, when it is built:
#   sh dev/lib/run-in-env.sh dune build trading/backtest/override_check
# Without it only a name declared nowhere in the code is caught, and a NOTE says so.
# Env: REPO (dayfine/trading); PROPOSAL_ROOT, the checkout to read, and OVERRIDE_CHECK, the executable (tests).
set -eu
REPO=${REPO:-dayfine/trading}
[ $# -eq 1 ] || { echo "usage: experiment_proposal_check.sh <body file | issue number>" >&2; exit 2; }
ROOT=${PROPOSAL_ROOT:-$(cd "$(dirname "$0")/../.." && pwd)}
QUEUE_REL=dev/experiments/observatory/queue.tsv
OVERRIDE_CHECK=${OVERRIDE_CHECK:-$ROOT/trading/_build/default/trading/backtest/override_check/bin/override_check.exe}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT INT TERM

if [ -f "$1" ]; then tr -d '\r' < "$1" > "$T/body"
else
  case $1 in ''|*[!0-9]*) echo "not a file or an issue number: $1" >&2; exit 2 ;; esac
  gh issue view "$1" --repo "$REPO" --json body --jq .body > "$T/raw" || exit 2
  tr -d '\r' < "$T/raw" > "$T/body"
fi

BAD=0
fail() { echo "FAIL: $*"; BAD=$((BAD + 1)); }
note() { echo "NOTE: $*"; }

[ "$(sed -n 1p "$T/body")" != --- ] || fail "front matter: remove it; an issue body does not have one"
awk '/^```proposal[ \t]*$/ { p = 1; next } /^```/ { p = 0 } p' "$T/body" > "$T/block"
[ -s "$T/block" ] || { echo "FAIL: no \`\`\`proposal block"; exit 1; }
# Every value of a key, one per line, trimmed.
vals() { awk -v k="$1:" 'index($0, k) == 1 { v = substr($0, length(k) + 1); gsub(/^[ \t]+|[ \t]+$/, "", v); print v }' "$T/block"; }

for k in label route override baseline universe window seeds rule dial book prior; do
  vals "$k" > "$T/$k"
  if ! grep -q '[^ ]' "$T/$k"; then fail "$k: missing or empty"
  elif grep -q '^<' "$T/$k"; then fail "$k: still the template's placeholder"; : > "$T/$k"; fi
  case $k in override|prior) ;; *) [ "$(grep -c '' "$T/$k")" -le 1 ] || fail "$k: given more than once" ;; esac
done
one() { sed -n 1p "$T/$1"; }

label=$(one label); route=$(one route); rule=$(one rule)
if [ -n "$label" ]; then
  printf '%s\n' "$label" | grep -Eq '^[a-z0-9]+(-[a-z0-9]+)*$' || fail "label: '$label' is not a lower-case slug"
  [ "$label" != drift ] || fail "label: 'drift' is reserved by the lane"
  cat "$ROOT/$QUEUE_REL" > "$T/queue" 2> /dev/null || : > "$T/queue"
  git -C "$ROOT" show "origin/observatory/lane-results:$QUEUE_REL" >> "$T/queue" 2> /dev/null || :
  if awk -F'\t' -v l="$label" '$1 == l { f = 1 } END { exit !f }' "$T/queue"; then fail "label: '$label' is already in the queue"; fi
fi
case $route in ''|config-arm|kit|needs-build) ;; *) fail "route: '$route' is not config-arm, kit or needs-build" ;; esac
case $rule in ''|lane-flag|gain|no-harm) ;; *) fail "rule: '$rule' is not lane-flag, gain or no-harm" ;; esac
[ "$route" != config-arm ] || [ -z "$rule" ] || [ "$rule" = lane-flag ] || fail "rule: a config-arm is read by lane-flag"
[ "$route" != kit ] || [ "$rule" != lane-flag ] || fail "rule: a kit uses gain or no-harm"

universe=$(one universe)
case $universe in ''|top-3000-pit) ;; *) fail "universe: '$universe' must be top-3000-pit (.claude/rules/universe-discipline.md)" ;; esac
seeds=$(one seeds)
case $seeds in '') ;; *[!0-9]*) fail "seeds: '$seeds' is not a number" ;; *) [ "$seeds" -ge 5 ] || fail "seeds: at least 5" ;; esac
window=$(one window)
[ -z "$window" ] || printf '%s\n' "$window" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}\.\.[0-9]{4}-[0-9]{2}-[0-9]{2}$' \
  || fail "window: '$window' is not YYYY-MM-DD..YYYY-MM-DD"
if [ "$route" = config-arm ]; then
  [ -z "$(one baseline)" ] || [ "$(one baseline)" = record ] || fail "baseline: a config-arm runs against record; use kit for another"
  [ -z "$window" ] || [ "$window" = 2000-01-01..2026-06-26 ] || fail "window: a config-arm runs the record window; use kit for another"
  [ -z "$seeds" ] || [ "$seeds" = 5 ] || fail "seeds: a config-arm runs 5; use kit for more"
fi

# One override that the code refuses: new on a needs-build, wrong on the other routes.
refused() { # $1 what is wrong
  if [ "$route" = needs-build ]; then note "override: $1: read as new, to be built default-off"
  else fail "override: $1; fix it, or use route needs-build for a new field"; fi
}
[ -x "$OVERRIDE_CHECK" ] || note "override: field paths and values NOT checked; build trading/backtest/override_check and run this again"

# Each override: one balanced form that sets one field, which the runner accepts.
while IFS= read -r o; do
  [ -n "$o" ] || continue
  r=$(printf '%s\n' "$o" | awk '{
    n = length($0); d = 0
    if (substr($0, 1, 2) != "((") { print "shape"; exit }
    for (i = 1; i <= n; i++) { c = substr($0, i, 1); if (c == "(") d++; if (c == ")") d--; if (d < 0 || (d == 0 && i < n)) { print "shape"; exit } }
    if (d != 0) { print "shape"; exit }
    s = $0; names = ""
    while (match(s, /^\(\([a-z_][a-z0-9_]*[ \t]+/)) {
      m = substr(s, 3, RLENGTH - 2); gsub(/[ \t]/, "", m); names = names " " m; s = substr(s, RLENGTH + 1) }
    if (names == "") { print "shape"; exit }
    if (s ~ /\)[ \t]*\([a-z_][a-z0-9_]*[ \t]/) { print "multi"; exit }
    print "ok" names }')
  case $r in
    shape) fail "override: not one balanced ((field value)) form: $o" ;;
    multi) fail "override: sets more than one field; write one line per field: $o" ;;
    ok*)
      case " ${r#ok} " in *" tiebreak_seed "*) fail "override: tiebreak_seed is set per seed by the runner"; continue ;; esac
      if [ -x "$OVERRIDE_CHECK" ]; then
        "$OVERRIDE_CHECK" "$o" > "$T/refusal" 2>&1 && continue
        bad=$(sed -n 's/^  - //p' "$T/refusal")
        if [ -n "$bad" ]; then refused "no config field '$bad'"
        else fail "override: the runner refuses it: $(sed -n 1p "$T/refusal")"; fi
      else
        for f in ${r#ok}; do
          grep -rqE --exclude-dir=_build --include='*.ml' --include='*.mli' -- "(^|[^a-z0-9_'])$f[ ]*:" "$ROOT/trading" 2> /dev/null \
            || refused "no config field '$f'"
        done
      fi ;;
  esac
done < "$T/override"

while IFS= read -r p; do
  [ -n "$p" ] || continue
  case $p in /*|*..*) fail "prior: '$p' is not a repo path" ;; *) [ -e "$ROOT/$p" ] || fail "prior: no such path: $p" ;; esac
done < "$T/prior"

# Each heading exists and holds text beyond comments and placeholders.
for h in Question Mechanism 'Evidence that it can matter' 'Prior art' Prediction 'Known limits' 'Done when'; do
  grep -qxF "## $h" "$T/body" || { fail "section '$h': missing"; continue; }
  awk -v h="## $h" '/^## / { p = ($0 == h); next } p' "$T/body" \
    | awk '{ while (1) { if (c) { i = index($0, "-->"); if (!i) next; $0 = substr($0, i + 3); c = 0 }
             i = index($0, "<!--"); if (!i) break; print substr($0, 1, i - 1); $0 = substr($0, i + 4); c = 1 } print }' > "$T/sec"
  if ! grep -q '[A-Za-z0-9]' "$T/sec"; then fail "section '$h': empty"
  elif grep -Eq '^(- \[[a-z-]+\] )?<[^>]+>$' "$T/sec"; then fail "section '$h': still the template's placeholder"; fi
  if [ "$h" = 'Done when' ]; then
    for t in merge after-merge; do grep -q "^- \[$t\] " "$T/sec" || fail "section 'Done when': no [$t] item"; done
  fi
  if [ "$h" = 'Evidence that it can matter' ] && grep -qi 'not measured' "$T/sec"; then note "evidence: not measured; screen it before spending a run"; fi
done

[ "$BAD" -eq 0 ] || { echo "$BAD problem(s)"; exit 1; }
echo "OK: well formed"
