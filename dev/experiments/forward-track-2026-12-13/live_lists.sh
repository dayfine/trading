#!/bin/sh
# live_lists.sh -- the month-end live-rule lists of the forward window (README "The live-rule track"), built and cleaned
# by the rules of ../live-rule-universe-2026-12-27/PREREG.md, "The lists, and how they were cleaned".
#
# usage: sh live_lists.sh <out-dir> <month-end> [<month-end> ...]
# output: <out-dir>/clean/live-<date>.sexp and one "md5  file" line per new date in lists.md5.txt. A date already in
# lists.md5.txt is refused: a list is fixed once a run has used it. The rules see every raw list in <out-dir>/raw.
# Refresh the bars first (run.sh refresh): a name with stale bars is dropped as inactive.
#
#   raw      the picks' eligibility rule per date ($5, $1M/day on true dollars) -> raw/live-<date>.sexp
#   rules    foreign-calendar, placeholder-price, scale-flicker, test and gold-future tickers, plus the standing drops
#   twins    two tickers carrying one price series: candidates by shared return / volume fingerprints over the last
#            year, plus every pair the baseline lists were judged on; confirmed and resolved by lists/decide.awk
#   renames  a ticker that changed is listed under its new name before the change and dropped while its bars are
#            frozen after it: apply_lists.sh on CHANGES, the table symbol_change_scan writes on the refreshed bars
#   labels   only with LABELS (a sector table) and GONE (tickers that no longer trade) set: label_lists.sh fills blank
#            sectors, drops property companies found that way, and prints the labelled share
#
# HIST is the private work directory of the baseline lists: the rules look at a name's whole list history, so it
# supplies the earlier members, gap segments, foreign years and pair judgements. Lists are vendor-derived: they stay in
# the git-ignored out-dir (md5s are committed). Host only, POSIX sh + awk.
set -eu
[ $# -ge 2 ] || { sed -n '2,22p' "$0"; exit 2; }
OUT=$1; shift
HERE=$(cd "$(dirname "$0")" && pwd); KIT=$(cd "$HERE/../../.." && pwd)
MAIN=${MAIN:-${KIT%%/.claude/worktrees/*}}
HIST=${HIST:-$MAIN/.sweep-output/live-rule-universe}
DATA=${DATA:-$MAIN/data}
ELIGIBLE=${ELIGIBLE:-$HIST/bin/eligible-6b55d93d9.exe}
FP_FROM=${FP_FROM:-2025-06-01}
CHANGES=${CHANGES:-$MAIN/.sweep-output/symbol-change/changes.csv}
LABELS=${LABELS:-}; GONE=${GONE:-}
A=$HERE/lists; X=$KIT/dev/experiments/v12-twin-scan-2026-10-22/exclude-pairs.txt
LC_ALL=C; export LC_ALL
mkdir -p "$OUT/raw" "$OUT/work"; OUT=$(cd "$OUT" && pwd); T=$OUT/work
for f in members-td.txt segments2.txt fy.txt drops-standing.txt twin2/js.txt twin2/pairs-all.txt; do
  [ -s "$HIST/$f" ] || { echo "live_lists: $HIST/$f missing" >&2; exit 2; }
done
[ -s "$CHANGES" ] || { echo "live_lists: no rename table $CHANGES (run symbol_change_scan)" >&2; exit 2; }
[ -z "$LABELS" ] || { [ -s "$LABELS" ] && [ -s "$GONE" ]; } || { echo "live_lists: LABELS needs a sector table and GONE a ticker list" >&2; exit 2; }
for d in "$@"; do
  ! grep -qs "live-$d\.sexp$" "$HERE/lists.md5.txt" || { echo "live_lists: $d is already in lists.md5.txt" >&2; exit 2; }
done
members() { grep -o '(symbol [^)]*)' /dev/null "$@" | sed 's#.*/##; s/\.sexp:(symbol / /; s/)$//'; }
paths() { awk -v D="$DATA" '{ print $1 "\t" D "/" substr($1,1,1) "/" substr($1,length($1),1) "/" $1 "/data.csv" }'; }

# raw, at most three at a time (each reads the whole store); a failed one leaves no list
raw() {
  o=$OUT/raw/live-$1.sexp
  "$ELIGIBLE" -inventory-path "$DATA/inventory.sexp" -csv-data-dir "$DATA" -date "$1" -min-price 5.0 -min-adv 1000000 \
    -true-dollar-volume -output-path "$o.tmp" > "$OUT/raw/$1.log" 2>&1 && mv "$o.tmp" "$o"
}
raws=""; n=0
for d in "$@"; do
  raws="$raws $OUT/raw/live-$d.sexp"
  [ -s "$OUT/raw/live-$d.sexp" ] || { raw "$d" & n=$((n + 1)); [ $((n % 3)) -ne 0 ] || wait; }
done
wait
for o in $raws; do [ -s "$o" ] || { echo "live_lists: raw list $o failed (see its .log)" >&2; exit 1; }; done

# rules
members "$OUT"/raw/live-*.sexp > "$T/new.txt"
cut -d' ' -f2 "$T/new.txt" | sort -u | paths > "$T/files.txt"
awk 'NR == FNR { n[$1] = 1; next } !($1 in n)' "$T/new.txt" "$HIST/members-td.txt" | cat - "$T/new.txt" > "$T/members.txt"
awk -f "$A/segments2.awk" "$T/files.txt" > "$T/seg-new.txt"
awk 'NR == FNR { n[$2] = 1; next } !($2 in n)' "$T/seg-new.txt" "$HIST/segments2.txt" | cat - "$T/seg-new.txt" > "$T/segments2.txt"
awk -v MEM="$T/new.txt" -f "$A/barcheck.awk" "$T/files.txt" > "$T/barcheck-all.txt"
cp "$HIST/fy.txt" "$T/fy.txt"
awk -f "$A/clean-rules.awk" "$T/segments2.txt" "$T/fy.txt" "$T/barcheck-all.txt" "$T/members.txt" \
  | awk 'NR == FNR { n[$1] = 1; next } $1 in n' "$T/new.txt" - > "$T/drops-rule.txt"
cut -d' ' -f2 "$HIST/drops-standing.txt" | sort -u > "$T/standing.txt"
awk 'NR == FNR { s[$1] = 1; next } $2 in s { print $1, $2, "standing" }' "$T/standing.txt" "$T/new.txt" > "$T/drops-standing.txt"
awk 'NR == FNR { d[$1, $2] = 1; next } !(($1, $2) in d)' "$T/drops-rule.txt" "$T/new.txt" \
  | awk 'NR == FNR { d[$1, $2] = 1; next } !(($1, $2) in d)' "$T/drops-standing.txt" - > "$T/kept.txt"

# twins
cut -d' ' -f2 "$T/kept.txt" | sort -u | paths | cut -f2 > "$T/fp-files.txt"
votes() { # stdin "KEY SYM", $1 the fewest shared keys -> "A B"; a key 2-6 names share votes for each of their pairs
  sort -S 2G | awk -v m="$1" 'function emit(i, j) { if (k >= 2 && k <= 6) for (i = 1; i < k; i++) for (j = i + 1; j <= k; j++) c[s[i] < s[j] ? s[i] " " s[j] : s[j] " " s[i]]++ }
    $1 != key { emit(); key = $1; k = 0 } { s[++k] = $2 } END { emit(); for (x in c) if (c[x] >= m) print x }'
}
xargs -n 400 awk -v FROM="$FP_FROM" -f "$A/retfp.awk" < "$T/fp-files.txt" | votes 3 | sed 's/$/ ret/' > "$T/cand.txt"
xargs -n 400 awk -v FROM="$FP_FROM" -f "$A/volfp.awk" < "$T/fp-files.txt" | votes 3 | sed 's/$/ vol/' >> "$T/cand.txt"
awk '{ k = $1 " " $2; s[k] = s[k] (s[k] == "" ? "" : ",") $3 } END { for (k in s) print k, s[k] }' "$HIST/twin2/pairs-all.txt" "$T/cand.txt" | sort > "$T/pairs.txt"
awk 'NR == FNR { h[$2] = h[$2] " " substr($1, 6); next }
  ($1 in h) && ($2 in h) { split("", z); m = split(h[$1], x, " "); for (j = 1; j <= m; j++) z[x[j]] = 1
    m = split(h[$2], x, " "); o = ""; for (j = 1; j <= m; j++) if (x[j] in z) o = o " " x[j]; if (o != "") print $1, $2, $3 o }' \
  "$T/kept.txt" "$T/pairs.txt" > "$T/colisted.txt"
while read -r a b src dates; do
  awk -v A="$a" -v B="$b" -v SRC="$src" -v DATES="$dates" -f "$A/judge.awk" \
    "$(echo "$a" | paths | cut -f2)" "$(echo "$b" | paths | cut -f2)"
done < "$T/colisted.txt" > "$T/judged.txt"
new=$(cut -d' ' -f1 "$T/new.txt" | sort -u | sed 's/live-//' | tr '\n' ' ')
awk -v N="$new" 'BEGIN { n = split(N, a, " "); for (i = 1; i <= n; i++) s[a[i]] = 1 } !($1 in s)' "$HIST/twin2/js.txt" | cat - "$T/judged.txt" | sort -k1,1 > "$T/js.txt"
awk '{ print $2; print $3 }' "$T/js.txt" | sort -u | paths | while IFS="$(printf '\t')" read -r s f; do
  echo "$s $(tail -1 "$f" | cut -d, -f1)"; done > "$T/lastbar.txt"
awk -f "$A/decide.awk" "$X" "$T/lastbar.txt" "$T/js.txt" "$T/js.txt" | sort \
  | awk 'NR == FNR { n[$1] = 1; next } $1 in n' "$T/new.txt" - > "$T/drops-twin.txt"

# apply, then renames
sh "$HERE/apply_lists.sh" "$T" "$CHANGES" "$DATA/sectors.csv" "$OUT/clean" $raws
if [ -n "$LABELS" ]; then
  sh "$HERE/label_lists.sh" "$LABELS" "$GONE" "$T/labelled" $(for d in "$@"; do echo "$OUT/clean/live-$d.sexp"; done)
  for d in "$@"; do mv "$T/labelled/live-$d.sexp" "$OUT/clean/"; done
fi
members $(for d in "$@"; do echo "$OUT/clean/live-$d.sexp"; done) > "$T/members-clean.txt"
for d in "$@"; do
  c() { awk -v l="live-$d" '$1 == l { n++ } END { print n + 0 }' "$T/$1"; }
  echo "LIST $d raw $(c new.txt) rules -$(c drops-rule.txt) standing -$(c drops-standing.txt) twins -$(c drops-twin.txt) renames $(c renames.txt) clean $(c members-clean.txt)"
done
for d in "$@"; do
  f=live-$d.sexp
  echo "$(md5 -q "$OUT/clean/$f" 2> /dev/null || md5sum "$OUT/clean/$f" | cut -d' ' -f1)  $f"
done >> "$HERE/lists.md5.txt"
