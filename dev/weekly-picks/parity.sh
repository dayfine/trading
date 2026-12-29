#!/bin/sh
# parity.sh: do the weekly picks and a forward backtest shortlist the same names?
# (dev/plans/forward-track-2026-12-13.md, "Parity".) Counts only: no price or
# ticker is printed, so the output may be committed to the public repo.
#
# usage: parity.sh <picks-dir> <trade_audit.sexp> [<other-seed trade_audit.sexp>]
#   picks-dir   holds the private weekly records, <friday>.sexp
#   trade_audit a forward run's audit, e.g. art/fwd-k0-trade_audit.sexp (use the
#               seed the picks use, tiebreak_seed 0)
#   other-seed  optional yardstick: the same run under another seed. Two seeds
#               differ only in tie draws and in what they hold, so picks that
#               agree less than that point at a real difference.
#
# A shortlist is every long inside the top-N cut: for the picks the listed longs
# plus the long rows of record_would_skip, for the backtest every Long decision
# of the week. A week with no longs on either side has no overlap to measure and
# is left out of the total; the market state is compared on every shared week.
set -eu

die() { printf 'parity.sh: %s\n' "$1" >&2; exit 1; }
[ $# -eq 2 ] || [ $# -eq 3 ] || { printf 'usage: parity.sh <picks-dir> <trade_audit.sexp> [<other-seed trade_audit.sexp>]\n' >&2; exit 2; }
PICKS=$1 AUDIT=$2 OTHER=${3:-}
[ -d "$PICKS" ] || die "no picks directory $PICKS"
[ -f "$AUDIT" ] || die "no audit $AUDIT"
[ -z "$OTHER" ] || [ -f "$OTHER" ] || die "no audit $OTHER"

TMP=$(mktemp -d "${TMPDIR:-/tmp}/parity.XXXXXX")
trap 'rm -rf "$TMP"' EXIT

# One line of single-spaced text, so a field split over lines still matches.
flat() { tr '\n' ' ' < "$1" | tr -s ' '; }

# "<date> STATE <trend>" and "<date> LONG <symbol>" per week of an audit.
audit_rows() {
  flat "$1" | awk '
    { i = index($0, "(cascade_summaries"); if (!i) exit
      n = split(substr($0, i), week, /\(\(date /)
      for (w = 2; w <= n; w++) {
        date = substr(week[w], 1, 10)
        if (match(week[w], /\(macro_trend [A-Za-z0-9_]+/))
          print date, "STATE", substr(week[w], RSTART + 13, RLENGTH - 13)
        m = split(week[w], row, /\(symbol /)
        for (r = 2; r <= m; r++)
          if (row[r] ~ /^[^)]*\) \(side Long\)/)
            print date, "LONG", substr(row[r], 1, index(row[r], ")") - 1)
      } }' | sort -u
}

# The same rows for one weekly record.
picks_rows() { # <file> <date>
  flat "$1" | awk -v date="$2" '
    # The text of a top-level field, up to its matching close parenthesis.
    function field(name,   i, d, k, c) {
      i = index($0, "(" name " "); if (!i) return ""
      d = 0
      for (k = i; k <= length($0); k++) {
        c = substr($0, k, 1)
        if (c == "(") d++
        else if (c == ")" && --d == 0) return substr($0, i, k - i + 1)
      }
      return "" }
    { if (match($0, /\(regime [A-Za-z0-9_]+/))
        print date, "STATE", substr($0, RSTART + 8, RLENGTH - 8)
      m = split(field("long_candidates"), row, /\(symbol /)
      for (r = 2; r <= m; r++)
        print date, "LONG", substr(row[r], 1, index(row[r], ")") - 1)
      m = split(field("record_would_skip"), row, /\(symbol /)
      for (r = 2; r <= m; r++)
        if (row[r] ~ /^[^)]*\) \(side long\)/)
          print date, "LONG", substr(row[r], 1, index(row[r], ")") - 1) }' | sort -u
}

audit_rows "$AUDIT" > "$TMP/audit"
[ -s "$TMP/audit" ] || die "no weekly decisions in $AUDIT"
: > "$TMP/picks"
for f in "$PICKS"/[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9].sexp; do
  [ -f "$f" ] || die "no weekly records in $PICKS"
  d=$(basename "$f" .sexp)
  if grep -q "^$d " "$TMP/audit"; then picks_rows "$f" "$d" >> "$TMP/picks"; fi
done
[ -s "$TMP/picks" ] || die "no week is in both $PICKS and $AUDIT"

# Overlap of two row files, per week, then the totals.
compare() { # <left label> <left rows> <right rows>
  awk -v left="$1" '
    function lookup(t, k) { return (k in t) ? t[k] : "?" }
    FNR == NR { if ($2 == "LONG") { l[$1, $3] = 1; nl[$1]++ } else sl[$1] = $3
                if (!($1 in seen)) { seen[$1] = 1; week[++n] = $1 }
                next }
    $2 == "LONG" { nr[$1]++; if (($1, $3) in l) both[$1]++ }
    $2 == "STATE" { sr[$1] = $3 }
    END {
      printf "%-10s  %6s  %8s  %6s  %s\n", "week", left, "backtest", "shared", "market state"
      for (i = 1; i <= n; i++) {
        w = week[i]
        same = (lookup(sl, w) == lookup(sr, w))
        states += same
        printf "%-10s  %6d  %8d  %6d  %s\n", w, nl[w], nr[w], both[w], \
          (same ? "same" : lookup(sl, w) " vs " lookup(sr, w))
        if (nl[w] && nr[w]) { weeks++; shared += both[w]; base += nl[w] }
      }
      if (weeks) printf "%s shortlist: %d of %d names shared (%.0f %%) over %d weeks\n", \
        left, shared, base, 100 * shared / base, weeks
      else printf "%s shortlist: no week with longs on both sides\n", left
      printf "%s market state: same in %d of %d weeks\n", left, states, n
    }' "$2" "$3"
}

compare picks "$TMP/picks" "$TMP/audit"
if [ -n "$OTHER" ]; then
  audit_rows "$OTHER" > "$TMP/other-all"
  cut -d' ' -f1 "$TMP/picks" | sort -u > "$TMP/weeks"
  awk 'FNR == NR { w[$1] = 1; next } $1 in w' "$TMP/weeks" "$TMP/other-all" > "$TMP/other"
  [ -s "$TMP/other" ] || die "no shared week in $OTHER"
  printf '\nyardstick, another seed of the same run:\n'
  compare seed "$TMP/other" "$TMP/audit"
fi
