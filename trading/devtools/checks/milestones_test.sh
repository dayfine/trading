#!/bin/sh
# Offline test for dev/scripts/milestones.sh, the milestone counter dev/harness-contract.conf names for the
# agent-harness team report. A fake gh (MILESTONES_GH) answers from JSON fixtures by running the script's own --jq
# filter through jq, so the filters are tested too. Pins: since <= t < until on merged_at, closed_at and the commit's
# committer date; an unmerged closed PR counts nowhere and a PR is never an issue; only the cloud session's author
# email counts as a cloud backtest; an id listed twice counts once; DETAIL is sorted and as long as COUNT; the window
# is the sum of its halves; an empty window prints zeros and calls nothing; a failed gh call exits non-zero; the repo
# comes from origin when MILESTONES_REPO is unset.
set -eu
. "$(dirname "$0")/_check_lib.sh"
ROOT=$(repo_root)
M="$ROOT/dev/scripts/milestones.sh"
[ -f "$M" ] || { echo "FAIL: $M missing" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "SKIP: jq not installed"; exit 0; }

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
FAILS=0
fail() { echo "FAIL: $1" >&2; FAILS=$((FAILS + 1)); }
same() { [ "$1" = "$2" ] || { fail "$3"; printf '    expected:\n%s\n    got:\n%s\n' "$2" "$1" | sed 's/^/    | /' >&2; }; }

# 2026-12-20T00:00:00Z, 12:00:00Z, and 2026-12-21T00:00:00Z
SINCE=1797724800
MID=1797768000
UNTIL=1797811200
TAB=$(printf '\t')

cat > "$W/issues.json" <<'EOF'
[
 {"number": 100, "closed_at": "2026-12-20T00:00:00Z", "pull_request": {"merged_at": "2026-12-20T00:00:00Z"}},
 {"number": 100, "closed_at": "2026-12-20T00:00:00Z", "pull_request": {"merged_at": "2026-12-20T00:00:00Z"}},
 {"number": 99, "closed_at": "2026-12-20T13:00:00Z", "pull_request": {"merged_at": "2026-12-20T13:00:00Z"}},
 {"number": 98, "closed_at": "2026-12-20T05:00:00Z", "pull_request": {"merged_at": null}},
 {"number": 97, "closed_at": "2026-12-21T00:00:00Z", "pull_request": {"merged_at": "2026-12-21T00:00:00Z"}},
 {"number": 96, "closed_at": "2026-12-19T23:59:59Z", "pull_request": {"merged_at": "2026-12-19T23:59:59Z"}},
 {"number": 50, "closed_at": "2026-12-20T12:00:00Z"},
 {"number": 51, "closed_at": "2026-12-19T10:00:00Z"},
 {"number": 52, "closed_at": "2026-12-20T06:00:00Z"}
]
EOF
cat > "$W/commits.json" <<'EOF'
[
 {"sha": "aaaaaaaaa111", "commit": {"author": {"email": "noreply@anthropic.com", "date": "2026-12-20T07:00:00Z"},
                                    "committer": {"date": "2026-12-20T07:00:00Z"}}},
 {"sha": "bbbbbbbbb222", "commit": {"author": {"email": "owner@example.com", "date": "2026-12-20T08:00:00Z"},
                                    "committer": {"date": "2026-12-20T08:00:00Z"}}},
 {"sha": "ccccccccc333", "commit": {"author": {"email": "noreply@anthropic.com", "date": "2026-12-21T00:00:00Z"},
                                    "committer": {"date": "2026-12-21T00:00:00Z"}}},
 {"sha": "ddddddddd444", "commit": {"author": {"email": "noreply@anthropic.com", "date": "2026-12-19T20:00:00Z"},
                                    "committer": {"date": "2026-12-20T20:00:00Z"}}}
]
EOF

# The fake gh: logs each endpoint, then runs the --jq filter over the fixture the endpoint names.
cat > "$W/gh" <<EOF
#!/bin/sh
[ -z "\${FAKE_GH_FAIL:-}" ] || { echo "gh: HTTP 502" >&2; exit 1; }
endpoint= filter=
while [ \$# -gt 0 ]; do
  case "\$1" in
    --jq) filter=\$2; shift 2 ;;
    api|--paginate) shift ;;
    *) endpoint=\$1; shift ;;
  esac
done
echo "\$endpoint" >> "$W/calls"
case "\$endpoint" in
  repos/*/issues\?*) jq -r "\$filter" "$W/issues.json" ;;
  repos/*/commits\?*) jq -r "\$filter" "$W/commits.json" ;;
  *) echo "fake gh: unknown endpoint \$endpoint" >&2; exit 1 ;;
esac
EOF
chmod +x "$W/gh"

count() { # count SINCE UNTIL -> stdout; exit code in RC
  RC=0
  REPORT_SINCE_EPOCH=$1 REPORT_UNTIL_EPOCH=$2 MILESTONES_GH="$W/gh" MILESTONES_REPO=o/r sh "$M" || RC=$?
}

# 1. the window: bounds, kinds, the cloud identity, duplicates, sorted DETAIL
out=$(count $SINCE $UNTIL)
same "$out" "*${TAB}PRs merged${TAB}2${TAB}99,100
*${TAB}issues closed${TAB}2${TAB}50,52
*${TAB}cloud backtests completed${TAB}2${TAB}aaaaaaaaa,ddddddddd" "the day's counts"
grep -q '^repos/o/r/issues?state=closed&since=2026-12-20T00:00:00Z&per_page=100$' "$W/calls" \
  || fail "issues endpoint: $(cat "$W/calls")"
grep -q '^repos/dayfine/trading-results/commits?since=2026-12-19T00:00:00Z&until=2026-12-22T00:00:00Z&per_page=100$' \
  "$W/calls" || fail "commits endpoint, widened a day each side: $(cat "$W/calls")"

# 2. DETAIL has as many ids as COUNT, on every line
printf '%s\n' "$out" | awk -F '\t' 'NF == 4 && split($4, a, ",") != $3 { bad = 1 } END { exit bad }' \
  || fail "a DETAIL whose length is not its COUNT"

# 3. the halves add up, and each half holds what it should
same "$(count $SINCE $MID | cut -f 2,3)" "PRs merged${TAB}1
issues closed${TAB}1
cloud backtests completed${TAB}1" "first half"
same "$(count $MID $UNTIL | cut -f 2-)" "PRs merged${TAB}1${TAB}99
issues closed${TAB}1${TAB}50
cloud backtests completed${TAB}1${TAB}ddddddddd" "second half (closed_at at the split goes here)"

# 4. a window of no time counts nothing and calls nothing
rm -f "$W/calls"
same "$(count $MID $MID)" "*${TAB}PRs merged${TAB}0
*${TAB}issues closed${TAB}0
*${TAB}cloud backtests completed${TAB}0" "empty window"
[ ! -e "$W/calls" ] || fail "empty window called gh: $(cat "$W/calls")"

# 5. gh fails -> non-zero exit, no zeros printed
out=$(FAKE_GH_FAIL=1; export FAKE_GH_FAIL; count $SINCE $UNTIL 2>/dev/null; echo "rc=$RC")
case "$out" in
  "rc=0") fail "a failed gh call exited 0" ;;
  rc=*) ;;
  *) fail "a failed gh call printed counts: $out" ;;
esac

# 6. the repo comes from origin (ssh form) when MILESTONES_REPO is unset
git init -q "$W/clone"
git -C "$W/clone" remote add origin git@github.com:acme/widgets.git
rm -f "$W/calls"
(cd "$W/clone" && REPORT_SINCE_EPOCH=$SINCE REPORT_UNTIL_EPOCH=$UNTIL MILESTONES_GH="$W/gh" sh "$M" > /dev/null) \
  || fail "run from a clone with an ssh origin"
grep -q '^repos/acme/widgets/issues?' "$W/calls" || fail "repo from origin: $(cat "$W/calls" 2>/dev/null)"

if [ "$FAILS" -gt 0 ]; then
  echo "FAIL: milestones_test: $FAILS check(s) failed" >&2
  exit 1
fi
echo "OK: milestones_test -- 11 checks passed"
