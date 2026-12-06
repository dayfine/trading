#!/bin/sh
# experiment_privatize.sh -- move an experiment's long data files to the
# private results repo (dayfine/trading-results), leaving a md5 manifest.
#
# CONVENTION (user decision 2026-12-05). A data file (*.tsv *.csv *.sexp *.txt
# *.log) under dev/experiments/<exp>/ with >= THRESHOLD lines (default 1000)
# lives only in trading-results, at the SAME repo-relative path. The public
# <exp>/ keeps private-manifest.md5: a '#' header line, then one
# "md5  lines  path" line per moved file. History is not rewritten: the files
# stay in old commits.
#
# USAGE
#   sh dev/scripts/experiment_privatize.sh <exp-dir> [--threshold N] [--dry-run]
#                                          [--copy-only] [--require-pushed]
#
#   --dry-run         print what would happen; change nothing
#   --copy-only       copy + verify into the private clone, nothing public changes
#                     (commit and push there, then re-run without it)
#   --require-pushed  the private copy must be identical at $TR_REF
#                     (default origin/main) -- use this before removing publicly
#
# ENV  TR=<clone of trading-results> (default: sibling ../trading-results)
#      TR_REF=<ref in TR to verify against with --require-pushed> (origin/main)
#
# KEPT PUBLIC (never moved): paths under observatory/, _ledger/, specs/ or universe/ (run inputs);
# paths listed in dev/experiments/privatize-keep.txt (exact path, or a
# directory prefix ending in '/'); and any file whose exact path is named by
# a tracked file outside dev/experiments (a test, check, golden, or a note or
# doc: markdown counts, since a writeup naming a table is a paper trail) or by
# another experiment's .sh script (a chain input, not an output).
#
# IDEMPOTENT. Files already moved are not in the tree, so a re-run is a no-op.
# REFUSES (exit 1, nothing changed) when a private copy exists with a
# different md5.
#
# EXIT 0 ok, 1 refused / verification failed, 2 usage error.
set -u

THRESHOLD=1000
DRY=0
COPY_ONLY=0
REQ_PUSHED=0
EXP=""
while [ $# -gt 0 ]; do
  case "$1" in
    --threshold) THRESHOLD="${2:-}"; shift 2 ;;
    --dry-run) DRY=1; shift ;;
    --copy-only) COPY_ONLY=1; shift ;;
    --require-pushed) REQ_PUSHED=1; shift ;;
    -*) echo "usage: $0 <exp-dir> [--threshold N] [--dry-run] [--copy-only] [--require-pushed]" >&2; exit 2 ;;
    *) EXP="$1"; shift ;;
  esac
done
case "$THRESHOLD" in ''|*[!0-9]*) echo "bad --threshold" >&2; exit 2 ;; esac
[ -n "$EXP" ] || { echo "usage: $0 <exp-dir> [options]" >&2; exit 2; }

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TR="${TR:-$ROOT/../trading-results}"
TR_REF="${TR_REF:-origin/main}"
KEEP_FILE="$ROOT/dev/experiments/privatize-keep.txt"
MANIFEST_HEADER="# Files moved to dayfine/trading-results at the same path (>= $THRESHOLD lines at the last run). md5  lines  path"

# repo-relative experiment dir, no trailing slash
EXP="${EXP#"$ROOT"/}"; EXP="${EXP%/}"
case "$EXP" in dev/experiments/?*) ;; *) echo "not under dev/experiments/: $EXP" >&2; exit 2 ;; esac
[ -d "$ROOT/$EXP" ] || { echo "no such dir: $EXP" >&2; exit 2; }
[ -d "$TR/.git" ] || [ -f "$TR/.git" ] || { echo "no trading-results clone at $TR (set TR=)" >&2; exit 2; }

if command -v md5sum >/dev/null 2>&1; then
  md5_stdin() { md5sum | awk '{print $1}'; }
else
  md5_stdin() { md5 -q; }
fi
md5_file() { md5_stdin < "$1"; }

kept_by_list() { # path -> 0 when listed in the keep file
  [ -f "$KEEP_FILE" ] || return 1
  grep -v '^#' "$KEEP_FILE" | awk -v p="$1" 'NF { if ($0 == p) f=1; else if (substr($0,length($0))=="/" && index(p,$0)==1) f=1 } END { exit !f }'
}

externally_referenced() { # path -> 0 when named from outside <exp>: any file outside dev/experiments, or a chain script of another experiment
  git -C "$ROOT" grep -lF -- "$1" -- . ":!dev/experiments" 2>/dev/null | grep -q . && return 0
  git -C "$ROOT" grep -lF -- "$1" -- "dev/experiments/*.sh" ":!$EXP" 2>/dev/null | grep -q .
}

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT INT TERM
: > "$TMP/cands"; : > "$TMP/skipped"

git -C "$ROOT" ls-files -- "$EXP" | grep -E '\.(tsv|csv|sexp|txt|log)$' | while IFS= read -r f; do
  case "/$f" in */observatory/*|*/_ledger/*|*/specs/*|*/universe/*) continue ;; esac
  [ -f "$ROOT/$f" ] || continue
  case "$f" in *[\ \	]*) echo "$f (whitespace in path)" >> "$TMP/skipped"; continue ;; esac
  n=$(wc -l < "$ROOT/$f" | tr -d ' ')
  [ "$n" -ge "$THRESHOLD" ] || continue
  if kept_by_list "$f"; then echo "$f (privatize-keep.txt)" >> "$TMP/skipped"; continue; fi
  if externally_referenced "$f"; then echo "$f (named outside the experiment)" >> "$TMP/skipped"; continue; fi
  echo "$n $f" >> "$TMP/cands"
done

NC=$(wc -l < "$TMP/cands" | tr -d ' ')
if [ -s "$TMP/skipped" ]; then
  echo "kept public:"; sed 's/^/  /' "$TMP/skipped"
fi
if [ "$NC" -eq 0 ]; then echo "nothing to move under $EXP"; exit 0; fi

# Pass 1: check every candidate before changing anything.
: > "$TMP/plan"
while read -r n f; do
  sum=$(md5_file "$ROOT/$f")
  if [ -f "$TR/$f" ]; then
    psum=$(md5_file "$TR/$f")
    if [ "$psum" != "$sum" ]; then
      echo "REFUSED: private copy differs: $f (public $sum, private $psum)" >&2; exit 1
    fi
  fi
  if [ "$REQ_PUSHED" = 1 ]; then
    rsum=$(git -C "$TR" show "$TR_REF:$f" 2>/dev/null | md5_stdin)
    psum=$(git -C "$TR" show "$TR_REF:$f" 2>/dev/null | wc -c | tr -d ' ')
    if [ "$psum" = 0 ] || [ "$rsum" != "$sum" ]; then
      echo "REFUSED: $f is not at $TR_REF in trading-results with md5 $sum" >&2; exit 1
    fi
  fi
  echo "$sum  $n  $f" >> "$TMP/plan"
done < "$TMP/cands"

TOTAL=$(awk '{s+=$2}END{print s+0}' "$TMP/plan")
echo "$NC file(s), $TOTAL line(s) qualify under $EXP"
if [ "$DRY" = 1 ]; then sed 's/^/  would move: /' "$TMP/plan"; exit 0; fi

# Pass 2: copy and verify.
while read -r sum n f; do
  if [ ! -f "$TR/$f" ]; then
    mkdir -p "$TR/$(dirname "$f")" && cp "$ROOT/$f" "$TR/$f" || { echo "copy failed: $f" >&2; exit 1; }
  fi
  [ "$(md5_file "$TR/$f")" = "$sum" ] || { echo "md5 mismatch after copy: $f" >&2; exit 1; }
done < "$TMP/plan"
[ "$COPY_ONLY" = 1 ] && { echo "copied $NC file(s) to $TR; commit and push there, then re-run with --require-pushed"; exit 0; }

# Pass 3: manifest (merge with any existing lines, keyed by path), then git rm.
MF="$ROOT/$EXP/private-manifest.md5"
{ echo "$MANIFEST_HEADER"
  { [ -f "$MF" ] && grep -v '^#' "$MF"; cat "$TMP/plan"; } | awk 'NF { seen[$3]=$0 } END { for (p in seen) print seen[p] }' | sort -k3
} > "$TMP/manifest"
cp "$TMP/manifest" "$MF"
awk '{print $3}' "$TMP/plan" > "$TMP/paths"
while IFS= read -r f; do git -C "$ROOT" rm -q -- "$f" || exit 1; done < "$TMP/paths"
git -C "$ROOT" add -- "$EXP/private-manifest.md5"
echo "moved $NC file(s), $TOTAL line(s); manifest $EXP/private-manifest.md5"
