#!/bin/sh
# fetch_buckets.sh -- the parallel fetch of weekly.sh's `fetch` step. Runs INSIDE the dev
# container (weekly.sh calls it through dev/lib/run-in-env.sh).
#
# usage: fetch_buckets.sh <fetch_symbols.exe> <data-dir> <bucket-dir> <log-dir>
#
# One fetch_symbols.exe per <bucket-dir>/batch_NN.txt (one symbol per line), all in parallel.
# The buckets are shard-disjoint (weekly.sh buckets by first + last letter, Csv_storage's
# shard key): Csv_storage's per-shard manifest read-modify-write is not safe across
# processes (#3645). The API key comes from $EODHD_API_KEY and is never printed; the exe
# takes it only as -api-key argv, so it is visible to `ps` inside the container.
#
# EODHD refuses requests past its per-minute limit (1200) with "429 Too Many Requests". Each
# round's refused symbols are fetched again after FETCH_RETRY_WAIT seconds (default 61), in the
# same buckets, for at most FETCH_MAX_ROUNDS rounds (default 10). Round 1 logs to
# <log-dir>/batch_NN.log, round K to <log-dir>/round_K/batch_NN.log.
# Exit 0 only when every process exited 0, every log ends in a "Done:" line (a process
# that died on the manifest race leaves no such line), and no symbol is still refused.
set -u

[ $# -eq 4 ] || { echo "usage: fetch_buckets.sh <exe> <data-dir> <bucket-dir> <log-dir>" >&2; exit 2; }
EXE=$1
DATA=$2
BUCKETS=$3
LOGS=$4
WAIT=${FETCH_RETRY_WAIT:-61}
MAX_ROUNDS=${FETCH_MAX_ROUNDS:-10}
[ -n "${EODHD_API_KEY:-}" ] || { echo "fetch_buckets: EODHD_API_KEY is not set" >&2; exit 1; }

rc=0
n_buckets=0
unfinished=0
errors=0
refused=0

# refused_symbols <log>: the symbols whose fetch was answered with a 429, one per line.
refused_symbols() {
  awk '/^Fetching .* \.\.\.$/ { s = $2 } /429 Too Many Requests/ && s != "" { print s; s = "" }' "$1"
}

# run_round <bucket-dir> <log-dir> <retry-dir>: fetches every bucket, adds to n_buckets and
# unfinished, sets errors (this round's, 429s excluded) and refused, and writes the refused
# symbols to <retry-dir>/batch_NN.txt.
run_round() {
  mkdir -p "$2" "$3"
  rm -f "$2"/batch_??.log "$3"/batch_??.txt
  pids=""
  for b in "$1"/batch_??.txt; do
    [ -f "$b" ] || continue
    n=$(basename "$b" .txt)
    "$EXE" -symbols "$(paste -sd, "$b")" -data-dir "$DATA" -api-key "$EODHD_API_KEY" \
      > "$2/$n.log" 2>&1 &
    pids="$pids $!"
    n_buckets=$((n_buckets + 1))
  done
  for p in $pids; do wait "$p" || rc=1; done
  refused=0
  for l in "$2"/batch_??.log; do
    [ -f "$l" ] || continue
    r="$3/$(basename "$l" .log).txt"
    refused_symbols "$l" > "$r"
    k=$(grep -c . "$r")
    [ "$k" -gt 0 ] || rm -f "$r"
    refused=$((refused + k))
    e=$(tail -n 3 "$l" | sed -n 's/^Done: [0-9]* fetched, \([0-9]*\) errors\./\1/p')
    if [ -n "$e" ]; then errors=$((errors + e - k)); else unfinished=$((unfinished + 1)); fi
  done
}

rm -rf "$LOGS"/round_* "$LOGS"/retry_*
run_round "$BUCKETS" "$LOGS" "$LOGS/retry_1"
first_buckets=$n_buckets
round=1
while [ "$refused" -gt 0 ] && [ "$round" -lt "$MAX_ROUNDS" ]; do
  echo "fetch_buckets: round $round: $refused symbols refused (429); retrying in ${WAIT}s"
  sleep "$WAIT"
  prev=$round
  round=$((round + 1))
  run_round "$LOGS/retry_$prev" "$LOGS/round_$round" "$LOGS/retry_$round"
done

echo "fetch_buckets: $first_buckets buckets, $unfinished without a Done line, $errors per-symbol errors"
[ "$refused" -eq 0 ] || echo "fetch_buckets: $refused symbols still refused (429) after $round rounds" >&2
[ "$rc" -eq 0 ] && [ "$unfinished" -eq 0 ] && [ "$refused" -eq 0 ]
