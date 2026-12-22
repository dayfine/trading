#!/bin/sh
# milestones.sh -- the project's milestone counter for the agent-harness team report.
#
# dev/harness-contract.conf names this script as its MILESTONES_CMD. The report runs it with
# REPORT_SINCE_EPOCH and REPORT_UNTIL_EPOCH in the environment and reads one line per label
# for the window [since, until):
#
#   *<TAB>PRs merged<TAB>COUNT[<TAB>PR numbers]
#   *<TAB>issues closed<TAB>COUNT[<TAB>issue numbers]
#   *<TAB>cloud backtests completed<TAB>COUNT[<TAB>short SHAs in dayfine/trading-results]
#
# Every count comes from a record GitHub keeps, never from what an agent said:
#   PRs merged      a pull request of this repo whose merged_at is in the window.
#   issues closed   an issue (not a PR) of this repo, closed now, whose closed_at is in the
#                   window. A closed-then-reopened issue is not counted.
#   cloud backtests completed
#                   a commit on the default branch of the results repo (dayfine/trading-results)
#                   written by a Claude Code cloud session, by its git identity (author email
#                   noreply@anthropic.com), whose committer date is in the window. A cloud
#                   session commits there only in a run kit's `publish` step, after its cells
#                   finished (docs/howtos/claude_cloud_sessions.md); local sessions commit as
#                   the owner. One commit is one published cloud run (a seed's cells), not one
#                   cell. That branch is never force-pushed, so a past window keeps its count.
#
# Times are compared to the second, since <= t < until, so a window's counts are the sum of
# its two halves'. A failed gh call exits non-zero (the report then says "unavailable")
# rather than printing zeros.
#
# Usage:
#   REPORT_SINCE_EPOCH=... REPORT_UNTIL_EPOCH=... sh dev/scripts/milestones.sh
# Environment (for tests and other clones):
#   MILESTONES_GH              the gh command (default gh); the test puts a fake here
#   MILESTONES_REPO            owner/name of this repo (default: from `git remote get-url origin`)
#   MILESTONES_RESULTS_REPO    the results repo (default dayfine/trading-results)
#   MILESTONES_CLOUD_EMAIL     a cloud session's author email (default noreply@anthropic.com)
#
# Test: trading/devtools/checks/milestones_test.sh (offline, fake gh).

set -eu

since=${REPORT_SINCE_EPOCH:?REPORT_SINCE_EPOCH is not set}
until=${REPORT_UNTIL_EPOCH:?REPORT_UNTIL_EPOCH is not set}
case "$since$until" in *[!0-9]*) echo "milestones: the window must be whole epoch seconds" >&2; exit 2 ;; esac

GH=${MILESTONES_GH:-gh}
RESULTS_REPO=${MILESTONES_RESULTS_REPO:-dayfine/trading-results}
CLOUD_EMAIL=${MILESTONES_CLOUD_EMAIL:-noreply@anthropic.com}

repo_slug() { # owner/name of origin, from an https or ssh GitHub URL
  url=$(git remote get-url origin) || return 1
  slug=$(printf '%s\n' "$url" | sed -n 's#^.*github\.com[:/]\([^/]*/[^/]*\)$#\1#p' | sed 's#\.git$##')
  [ -n "$slug" ] || { echo "milestones: origin is not a GitHub URL" >&2; return 1; }
  printf '%s\n' "$slug"
}

iso() { # epoch -> ISO-8601 UTC (GNU date, else BSD date)
  date -u -d "@$1" +%Y-%m-%dT%H:%M:%SZ 2>/dev/null || date -u -r "$1" +%Y-%m-%dT%H:%M:%SZ
}

# count LABEL KIND < rows: rows are KIND<TAB>EPOCH<TAB>ID; prints the label's line for the window.
count() {
  awk -F '\t' -v s="$since" -v u="$until" -v kind="$2" -v label="$1" '
    $1 == kind && $2 + 0 >= s + 0 && $2 + 0 < u + 0 && !($3 in seen) { seen[$3] = 1; ids[++n] = $3 }
    END {
      # numbers ascending, else as text: one order whatever order the API gave
      for (i = 2; i <= n; i++) for (j = i; j > 1 && less(ids[j], ids[j - 1]); j--) {
        t = ids[j]; ids[j] = ids[j - 1]; ids[j - 1] = t }
      line = "*\t" label "\t" n + 0
      for (i = 1; i <= n; i++) line = line (i == 1 ? "\t" : ",") ids[i]
      print line
    }
    function less(a, b) { return (a ~ /^[0-9]+$/ && b ~ /^[0-9]+$/) ? a + 0 < b + 0 : a < b }'
}

print_all() { # print_all ROWS-FILE
  count "PRs merged" pr < "$1"
  count "issues closed" issue < "$1"
  count "cloud backtests completed" backtest < "$1"
}

rows=$(mktemp "${TMPDIR:-/tmp}/milestones.XXXXXX")
trap 'rm -f "$rows"' EXIT

# A window of no time counts nothing, with no call made.
if [ "$since" -ge "$until" ]; then
  print_all "$rows"
  exit 0
fi

repo=${MILESTONES_REPO:-}
[ -n "$repo" ] || repo=$(repo_slug) || exit 1

# Closed issues and PRs in one list: the issues endpoint lists both, and `since` bounds it by
# updated_at, which closing or merging always moves to at least closed_at / merged_at.
"$GH" api --paginate "repos/$repo/issues?state=closed&since=$(iso "$since")&per_page=100" \
  --jq '.[] | if .pull_request then
          (if .pull_request.merged_at then "pr\t\(.pull_request.merged_at | fromdateiso8601)\t\(.number)" else empty end)
        else "issue\t\(.closed_at | fromdateiso8601)\t\(.number)" end' >> "$rows"

# Commits of the results repo's default branch. The API's since/until are widened by a day
# each side; the exact window is applied above, on the committer date.
"$GH" api --paginate \
  "repos/$RESULTS_REPO/commits?since=$(iso $((since - 86400)))&until=$(iso $((until + 86400)))&per_page=100" \
  --jq ".[] | select(.commit.author.email == \"$CLOUD_EMAIL\")
        | \"backtest\t\(.commit.committer.date | fromdateiso8601)\t\(.sha[0:9])\"" >> "$rows"

print_all "$rows"
