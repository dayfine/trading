#!/bin/sh
# prior_cell_check.sh — has this cell already been measured?
#
# Pre-flight for any experiment that is about to spend container time
# re-running a configuration, and post-flight for any writeup that is about to
# claim "no prior null exists for this metric".
#
# WHY THIS EXISTS. On 2026-08-20 the rt-freshness 26y writeup justified a
# six-cell design with "the 2026-08-14 run recorded return and trades and
# nothing else, so there is no null spread for MaxDD or Sharpe". A committed
# file — dev/experiments/nearfloor-26y-salts-2026-08-13/results.txt — already
# carried that exact cell at all three salts with win_rate, maxDD, sharpe and
# holding_days. The claim was wrong in a way that cost the record its strongest
# evidence: six metrics x three salts had reproduced digit-for-digit against an
# independent artefact, and the writeup claimed only three return draws.
# qc-behavioral found it by grepping. This makes that grep a command.
#
# Full-precision draws are effectively unique fingerprints, so an exact-string
# search over the archived results is both cheap and decisive.
#
# USAGE
#   sh dev/scripts/prior_cell_check.sh 281.707836178685        # by draw
#   sh dev/scripts/prior_cell_check.sh 00-core-w4              # by cell name
#   sh dev/scripts/prior_cell_check.sh --metrics 00-core-w4    # + which metrics
#
# EXIT CODES
#   0  no prior record found — the cell looks genuinely unmeasured
#   1  prior record(s) found — READ THEM BEFORE RUNNING OR CLAIMING ANYTHING
#   2  usage error
#
# Exit 1 is deliberately the "found" case: this is a pre-flight guard, so the
# non-zero exit is the one that should stop a chain script.
set -u

SHOW_METRICS=0
if [ "${1:-}" = "--metrics" ]; then
  SHOW_METRICS=1
  shift
fi

if [ $# -ne 1 ]; then
  echo "usage: $0 [--metrics] <full-precision-draw | cell-name>" >&2
  exit 2
fi

NEEDLE="$1"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"

# Archived result tables live under dev/experiments/ and dev/notes/ as *.txt
# and *.md files with "results" ANYWHERE in the name, plus per-cell actual.sexp
# files committed with a writeup.
#
# All three name globs are wildcarded on BOTH sides deliberately. The first
# version of this script used a prefix-only `results*.txt`, which silently
# missed `dev/experiments/clock26-golden-ab-2026-08-19/raw-results.txt` — a
# file of real measured cells — while the comment above it advertised
# `*-results.txt`. A guard whose documented surface is wider than its actual
# one produces exactly the false "no prior record" this script exists to
# prevent. Found by qc-behavioral on #2437; pinned by test cases 9-11.
# dev/notes/ is searched WHOLESALE, not by name glob. Its writeups routinely
# carry measured draws in prose (e.g. dev/notes/ladder-v4-read-2026-08-12.md,
# cited in #2433 for a drawdown pair) and almost none of them have "results" in
# the filename — the name-glob version reached 7 of 363 files, ~2% of the
# corpus, while claiming to search the directory. It is 3.6 MB; grep -F over it
# is instant, so there is no reason to filter by name at all.
# The private results repo (dayfine/trading-results) holds the long and
# price-bearing artifacts at the SAME repo-relative paths (see
# dev/scripts/experiment_privatize.sh). Search its dev/experiments too when a
# clone is present, and say so when it is not: a "no prior record" over the
# public tree alone is weaker than it reads.
# Clone location: $TR, else a sibling of this checkout, else a sibling of the
# main checkout (this script may run from a linked worktree).
if [ -z "${TR:-}" ]; then
  COMMON=$(git -C "$ROOT" rev-parse --git-common-dir 2>/dev/null || true)
  for cand in "$ROOT/../trading-results" "$COMMON/../../trading-results"; do
    if [ -d "$cand/dev/experiments" ]; then TR="$cand"; break; fi
  done
fi
TR_NOTE="private results repo not searched (no clone found; set TR=<trading-results clone>)"
SEARCH_TR=0
if [ -n "${TR:-}" ] && [ -d "$TR/dev/experiments" ]; then
  TR=$(cd "$TR" && pwd); SEARCH_TR=1; TR_NOTE="private results repo searched: $TR"
fi

HITS=$( { find "$ROOT/dev/experiments" -type f \
            \( -name '*results*.txt' -o -name '*results*.md' \
               -o -name 'actual.sexp' \) 2>/dev/null
          find "$ROOT/dev/notes" -type f -name '*.md' 2>/dev/null
          if [ "$SEARCH_TR" = 1 ]; then
            find "$TR/dev/experiments" -type f \
              \( -name '*results*.txt' -o -name '*results*.md' \
                 -o -name 'actual.sexp' \) 2>/dev/null
          fi
        } | xargs grep -l -F -- "$NEEDLE" 2>/dev/null | sort)

if [ -z "$HITS" ]; then
  echo "no prior record of '$NEEDLE' under dev/experiments/ or dev/notes/"
  echo "($TR_NOTE)"
  echo "(absence here is not proof — uncommitted .sweep-output/ is not searched)"
  exit 0
fi

echo "PRIOR RECORD FOUND for '$NEEDLE' — read these before running or claiming:"
echo
for f in $HITS; do
  case "$f" in
    "$ROOT"/*) rel=${f#"$ROOT"/} ;;
    *) rel="[private] ${f#"$TR"/}" ;;
  esac
  echo "  $rel"
  if [ "$SHOW_METRICS" = 1 ]; then
    grep -F -- "$NEEDLE" "$f" \
      | grep -oE '(total_return_pct|return|trades|total_trades|win_rate|maxDD|max_drawdown_pct|sharpe|sharpe_ratio|holding_days|avg_holding_days|ulcer_index|calmar_ratio|sortino_ratio_annualized) [0-9.eE+-]+' \
      | sed 's/^/      /'
  fi
done
echo "($TR_NOTE)"
echo
echo "If a prior file already carries the metric you were about to call"
echo "unmeasured, the honest statement is which metrics it DOES carry and which"
echo "it does not — and a digit-for-digit match against it is a stronger"
echo "determinism tripwire than a fresh run's self-consistency."
exit 1
