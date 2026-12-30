#!/bin/sh
# Flatten each market's trade_audit.sexp.gz. Usage: flatten_audit.sh <art-dir> <out-dir> [seed ...]
# orders-<seed>.tsv   one line per order placed: symbol placed position_id stage weeks late volume_ratio rs
#                     entry_level close_at_decision ma installed_stop floor_kind score age_at_fill age_at_cancel
#                     cancel_reason exit_date exit_trigger stage_at_exit dist_ma_at_exit mfe mae fill_price limit
# refused-<seed>.tsv  one line per "no structural stop" refusal: date symbol entry_level
#                     (entry_level = the refused fallback stop / (1 - its distance), i.e. the breakout level E)
set -eu
art=$1; out=$2; shift 2
[ $# -gt 0 ] || set -- $(cd "$art" && ls pw-*-trade_audit.sexp.gz | sed 's/pw-//; s/-trade.*//')
mkdir -p "$out"
for seed in "$@"; do
  gzip -dc "$art/pw-$seed-trade_audit.sexp.gz" | tr '\n' ' ' | tr -s ' ' |
  sed 's/((entry ((symbol /\
((entry ((symbol /g; s/(cascade_summaries/\
(cascade_summaries/; s/((date \([0-9-]*\)) (total_stocks/\
((date \1) (total_stocks/g' |
  awk -v OFS='\t' -v orders="$out/orders-$seed.tsv" -v refused="$out/refused-$seed.tsv" '
    function get(s, re, skip,   v) {
      if (match(s, re)) { v = substr(s, RSTART + skip, RLENGTH - skip); gsub(/[()]/, "", v); return v }
      return ""
    }
    BEGIN { printf "" > orders; printf "" > refused }
    /^\(\(entry / {
      e = $0; x = ""; i = index(e, "(alternatives_considered")
      head = i ? substr(e, 1, i - 1) : e
      j = index(e, " (exit_ "); tail = j ? substr(e, j) : ""
      k = index(tail, " (execution "); ex = k ? substr(tail, 1, k - 1) : tail; exe = k ? substr(tail, k) : ""
      n = index(exe, " (stop_decisions "); if (n) exe = substr(exe, 1, n - 1)
      if (index(head, "(side Long)") == 0) next
      wk = get(head, "\\(stage \\(Stage2 \\(weeks_advancing [0-9]+", 32)
      late = index(head, "(late true)") ? 1 : 0
      trig = get(ex, "\\(exit_trigger \\(?[A-Za-z_]*", 14)
      if (trig ~ /StrategySignal|Strategy_signal/) trig = trig ":" get(ex, "\\(label [A-Za-z0-9_]*", 7)
      if (trig == "") trig = get(tail, "\\(external_exit .*exit_trigger \\(?[A-Za-z_]*", 0)
      print get(head, "symbol [^)]*", 7), get(head, "\\(placement_date [-0-9]*", 16), get(head, "\\(position_id [^)]*", 13), \
        2, wk, late, get(head, "\\(volume_ratio \\([-0-9.e]*", 15), get(head, "\\(rs_value \\([-0-9.e]*", 11), \
        get(head, "\\(suggested_entry [-0-9.e]*", 17), get(head, "\\(close_at_decision [-0-9.e]*", 19), get(head, "\\(ma_value [-0-9.e]*", 10), \
        get(head, "\\(installed_stop [-0-9.e]*", 16), get(head, "\\(stop_floor_kind [A-Za-z_]*", 17), get(head, "\\(cascade_score [-0-9]*", 15), \
        get(head, "\\(ticket_age_weeks_at_fill [0-9]*", 26), get(head, "\\(ticket_age_weeks_at_cancel [0-9]*", 28), get(head, "\\(cancel_reason [A-Za-z_]*", 15), \
        get(ex, "\\(exit_date [-0-9]*", 11), trig, get(ex, "\\(stage_at_exit \\(Stage[0-9] \\([a-z_]* [0-9]*", 16), get(ex, "\\(distance_from_ma_pct [-0-9.e]*", 22), \
        get(ex, "\\(max_favorable_excursion_pct [-0-9.e]*", 29), get(ex, "\\(max_adverse_excursion_pct [-0-9.e]*", 27), \
        get(exe, "\\(fill_price [-0-9.e]*", 12), get(exe, "\\(limit [-0-9.e]*", 7) > orders
      next
    }
    /^\(\(date [0-9-]*\) \(total_stocks/ {
      date = substr($0, 8, 10); rest = $0
      while (match(rest, /\(\(symbol [^)]*\) \(side Long\) \(outcome \(Skipped No_structural_stop\)\) \(stop_floor \(\(floor_kind [A-Za-z_]*\) \(floor_price [-0-9.e]*\) \(distance_pct [-0-9.e]*/)) {
        r = substr(rest, RSTART, RLENGTH); rest = substr(rest, RSTART + RLENGTH)
        p = get(r, "\\(floor_price [-0-9.e]*", 13); d = get(r, "\\(distance_pct [-0-9.e]*", 14)
        printf "%s\t%s\t%.4f\n", date, get(r, "symbol [^)]*", 7), p / (1 - d) > refused
      }
    }'
  echo "$seed orders $(wc -l < "$out/orders-$seed.tsv") refused $(wc -l < "$out/refused-$seed.tsv")"
done
