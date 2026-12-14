# breadth_extend.sh -- extend the committed synthetic A-D breadth rows through a later date,
# on the same names, without touching data/breadth/ or the committed files. Sourced, never run:
# no shebang. The sourcing script defines die() (print a message, exit non-zero).
#
# Why: Ad_bars reads <data dir>/breadth/synthetic_{advn,decln}.csv, and the committed rows
# (trading/test_data/breadth/) end where compute_synthetic_adl was last run. A macro read past
# that date sees a frozen A-D line. The rows were computed on a fixed name set
# (dev/lib/breadth_names.txt: the sp500-historical 2000/2010/2015/2020 union, SPY and the
# sector SPDRs, + META, - POM Q LIFE; provenance in the forward-track README, #3819), so new
# rows are computed on that set too, or the series would change scale at the splice.
#
# The three steps, between which the caller runs compute_synthetic_adl in its own container:
#   breadth_stale_names  names of the set whose last bar is in [committed last date, end):
#                        re-fetch these first, or the new rows undercount
#   breadth_prepare      a scratch data dir for compute_synthetic_adl: sectors.csv with only the
#                        set's names, the bar shards linked from <main>/data, the NYSE files
#   breadth_splice       per series, gate the recomputed rows against the committed ones over
#                        the committed rows' last calendar year, then write the committed rows
#                        plus the recomputed rows after their last date into <out>, with the
#                        other committed breadth files beside them (a complete breadth/ dir)
#
# Users: dev/weekly-picks/weekly.sh (step breadth, issue #3753).

BREADTH_MIN_IDENTICAL_PCT=90   # overlap gate: share of days whose counts are identical, per series
BREADTH_MAX_DIFF=2             # overlap gate: largest |recomputed - committed| on any day

# breadth_last_date <committed breadth dir>: the committed rows' last date, YYYYMMDD.
breadth_last_date() { tail -1 "$1/synthetic_advn.csv" | cut -d, -f1; }

# breadth_bar_path <data dir> <symbol>: the symbol's CSV under the first/last-letter shards.
breadth_bar_path() {
  _f=$(printf %s "$2" | cut -c1); _l=$(printf %s "$2" | rev | cut -c1)
  printf '%s/%s/%s/%s/data.csv' "$1" "$_f" "$_l" "$2"
}

# breadth_stale_names <names> <main> <committed breadth dir> <end YYYY-MM-DD> <out>
breadth_stale_names() {
  _last=$(breadth_last_date "$3" | sed 's/\(....\)\(..\)\(..\)/\1-\2-\3/')
  while read -r _s; do
    _p=$(breadth_bar_path "$2/data" "$_s")
    [ -s "$_p" ] && printf '%s %s\n' "$_s" "$(tail -1 "$_p" | cut -d, -f1)"
  done < "$1" | awk -v a="$_last" -v e="$4" '$2 >= a && $2 < e { print $1 }' > "$5"
}

# breadth_prepare <names> <main> <scratch data dir, under main> <committed breadth dir>
# The shard links are relative, so they resolve on the host and in the container alike.
breadth_prepare() {
  case "$3" in "$2"/*) ;; *) die "breadth_prepare: $3 is not under $2" ;; esac
  rm -rf "$3"; mkdir -p "$3/breadth"
  { echo "symbol,sector"
    awk -F, 'NR == FNR { k[$1]; next } FNR > 1 && ($1 in k)' "$1" "$2/data/sectors.csv"; } > "$3/sectors.csv"
  _up=$(printf '%s\n' "${3#"$2"/}" | awk -F/ '{ for (i = 1; i <= NF; i++) printf "../" }')
  for _d in "$2"/data/?; do ln -s "${_up}data/$(basename "$_d")" "$3/$(basename "$_d")"; done
  cp "$4/nyse_advn.csv" "$4/nyse_decln.csv" "$3/breadth/"
  printf 'breadth_prepare: %s of %s names in sectors.csv\n' "$(($(wc -l < "$3/sectors.csv") - 1))" \
    "$(wc -l < "$1" | tr -d ' ')"
}

# breadth_overlap <committed csv> <recomputed csv> <from YYYYMMDD>
#   -> "<days> days from <from>: <n> identical, max |diff| <m>"
breadth_overlap() {
  awk -F', *' -v f="$3" 'NR == FNR { o[$1] = $2; next } ($1 in o) && $1 >= f { n++; d = $2 - o[$1]; if (d < 0) d = -d
    if (d == 0) s++; if (d > m) m = d }
    END { printf "%d days from %s: %d identical, max |diff| %d\n", n, f, s, m }' "$1" "$2"
}

# breadth_splice <committed breadth dir> <recomputed breadth dir> <out breadth dir>
breadth_splice() {
  _last=$(breadth_last_date "$1"); _from=$(echo "$_last" | cut -c1-4)0101
  rm -rf "$3"; mkdir -p "$3"
  cp "$1"/*.csv "$3/"
  for _k in advn decln; do
    _ov=$(breadth_overlap "$1/synthetic_$_k.csv" "$2/synthetic_$_k.csv" "$_from")
    echo "$_ov" | awk -v p="$BREADTH_MIN_IDENTICAL_PCT" -v m="$BREADTH_MAX_DIFF" '{ exit !($1 > 0 && $5 * 100 >= p * $1 && $9 <= m) }' \
      || die "breadth $_k overlap is not close ($_ov; gate: >= $BREADTH_MIN_IDENTICAL_PCT % identical, max |diff| <= $BREADTH_MAX_DIFF); not splicing"
    awk -F, -v l="$_last" '$1 > l' "$2/synthetic_$_k.csv" >> "$3/synthetic_$_k.csv"
    printf 'breadth_splice: %s overlap %s; %s -> %s\n' "$_k" "$_ov" "$_last" "$(tail -1 "$3/synthetic_$_k.csv" | cut -d, -f1)"
  done
}
